# Pass Speed (W1 to W5) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the cell world's powder, gas and heat passes walk only the parts of the world that can change, so a tick with a pool moving costs at most 60 percent of what it costs at `40d9f59`, with every result identical.

**Architecture:** Five rules, each inside the pass it speeds up: a flag a chunk for powder (W1), a live flag a column segment for advection (W2), a cached sole gas a cell for diffusion (W3), a flag the sleeper writes for heat (W4), and the gas field's refresh as one loop over a list (W5). Each of W1 to W4 has a boolean switch, on by default, and one count of its last run; a soak runs whole ticks with every switch on against every switch off and compares the state after every tick. Nothing a rule adds is state: nothing is hashed or saved.

**Tech Stack:** Godot 4.8, GDScript, integer fixed-point (`src/cells`); the unit runner `tests/unit/run_unit_tests.gd` through `tests/godot_safe.sh`; the probes under `tests/perf/`.

**Spec:** `docs/superpowers/specs/2026-12-28-pass-speed-design.md` ("the design"; approved by the owner on 2026-12-28). Its numbers are used here as they stand: goals V1 to V4, rules W1 to W5, gates E1 to E5 and M1 to M3, calls C1 to C15, risks 1 to 8. This plan's own decisions are L1 to L14 (below); its ledger's rulings are numbered PS-R1 up.

## Where this plan fits

Branch `feature/pass-speed`, from `experiment/blocky-grid` at `40d9f59`. The design's section 8 fixes the order: W5, W3, W2, W1, W4, the soak, the gates and the record, the coverage audit. Task 0 is this plan's own addition (L1). After Task 8 comes the whole-branch review, and then the merge into `experiment/blocky-grid`, which the owner called on 2026-12-28 for before the playtest of 2027-01-03 once the gates are green (local, nothing pushed). Further speed-ups (the design's section 9, spike 2) are later short plans and no part of this one.

## Global Constraints

- **Stopping processes (the owner's rule, word for word):**

  > Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop.
  >
  > - Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). On macOS an option after the pattern of `pkill`/`pgrep` is read as a second pattern: `pkill -f name -n` once ended every other terminal tab and browser tab here (2026-12-15).
  > - Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit.
  > - Put this rule in every subagent's brief. When a subagent says it stopped something, check what its command could match before calling it harmless.
  > - The hook `~/.claude/hooks/signal-guard.py` enforces this for shell commands. When it refuses a command, do not rephrase the command to get it through: ask me.

  Other Godot processes on this machine belong to other projects: never signal them and never change their priority. An implementer whose command the hook refuses reports it to the controller, who asks the owner. Text that holds these words (a brief, a report, this plan) is written with the file tool, never through a shell command.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail included (a failing-first run, a mutation check). A run the wrapper calls INVALID or STOPPED is not a green run. Never set `GODOT_SAFE` by hand. A new script entry point under `tests/` or `tools/` carries the entry guard (`tests/unit/test_entry_guard.gd` holds that); this plan adds none.
- **V1: every result unchanged.** No golden, no pinned figure and no `.tres` changes. No existing test is edited, except the one edit Task 1 names (`gas_field_exact_at_tick_end`). `H.half_awake`, `heat_visits_transport_active` and `heat_exact_sleeping` stay byte for byte.
- **Files this plan never touches:** `project.godot` (it carries the owner's uncommitted line: never staged), `src/liquids/**`, `src/shaders/**`, `data/**`. No stage text changes, so no windowed run is owed; a task that finds it must change one of these stops and reports.
- **Git.** Work on `feature/pass-speed` in place. Stage by path, never `git add -A` or `git add .`. Never push. A new `.gd` file is committed with the `.gd.uid` the import writes for it. Each commit message ends with `Co-Authored-By: <your model's name> <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV`.
- **Code.** GDScript only; integer arithmetic only in `src/cells` (no `float(`, which `tests/unit/test_static_guards.gd` enforces); never `@warning_ignore`; no new warning. Nothing a rule adds is hashed or saved. Each switch is a member that is `true` by default, and its off road is the same code without the rule's test.
- **Tests.** The suites' form: `static func _test_x() -> Dictionary` returning `H.result(name, ok, msg)`, listed in the suite's `run_tests()`. Every expected value is an integer derived in the test's comment from the laws' chains, every assertion an exact equality; each test's comment ends with its `Break:` line. A rule counts as held only by a test that was seen to fail with the rule broken: every mutation check is run through the wrapper and its log kept, and the task's report names the mutation, the test that failed and the log. A mutation that raises a script error ends as a run the wrapper calls invalid, with the test listed as failed (Task 0): that is its expected outcome, and the report says so.
- **Runs.** The commands, from the repository root:
  - import, after adding a script: `timeout 1800 godot --headless --import --path . < /dev/null`
  - the unit suite (the only run of record): `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null`, green when it prints `Total: N  Passed: N  Failed: 0`, no `WARNING` line and the wrapper's last line `godot_safe: no script error (Godot's exit status 0).`
  - one suite (Task 0; for failing-first and mutation runs only, never a run of record): the same with `-- --suite=<file name>` before `< /dev/null` and `GODOT_SAFE_TIMEOUT=900`
  - Every commit of code is preceded by a green run of the whole suite. The norm at `40d9f59` is 1077; each task states its own.
  - Milliseconds are never taken from one take: only ratios of alternating takes, with the load (`uptime`) written beside each.
- **Records.** Every report, log and result is saved unasked: a task's report and logs go to the plan's workspace, and the controller moves them to `docs/superpowers/sdd-records/2026-12-28-pass-speed/` before the workspace is deleted.
- **Wording.** In every document and report: "the owner", never a pronoun.
- **Tiers.** Controller and final review: Fable high. Implementers: Opus high; Task 5 (W4): Fable high. One reviewer a task, Opus high. Scoped re-checks and text-only rounds: Sonnet. Never `effort: max`. One agent at a time. An implementer dispatches no subagents.

## Review Focus

Input classes the design implies and its own test list does not name, most likely first. Each has its test in the task that owns the code.

1. **A tick saved and loaded in the middle of a run** (new passes, a new sleeper, the switches back at their defaults): the ticks after the load equal the ticks of a run that was never loaded. Task 6, `soak_loaded_mid_run`.
2. **A world whose width or height is not a multiple of the chunk size** (a partial last chunk, a short last segment): rules on and off agree. Task 3, `advection_pass_by_dead_odd_size`; Task 4, `powder_pass_by_empty_pour_exact` at 13 by 11.
3. **A pass object handed a second world of another size** (its scratch was sized for the first): it gives what a fresh pass gives. Task 1, `gas_snapshot_list_second_world`; Task 3, `advection_second_world_resizes`; Task 4, `powder_second_world_resizes`.
4. **A gas-owned slot of amount 0 beside a gas portion** (emptied, not yet compacted): `sole` says -1, as `GasPass._sole_gas` does, so the pair is listed as today. Task 1, `gas_field_sole_is_sole_gas`.
5. **`mark_all()` in the middle of a run, and a mark made between `begin_tick` and the heat pass** (a caller outside the tick's flow): heat visits everything it visits today. Task 5, `heat_after_mark_all_visits_all` and `heat_marked_since_begin_tick_visited`; and, since ledger ruling PS-R16, the same for a mark in a sleeping chunk and for a `begin_tick` with no heat run behind it: `heat_mark_in_sleeping_chunk_visits_as_today`, `heat_begin_ticks_without_heat_clear_record`.

## What the design left to the plan, decided here

- **L1 The unit runner takes one suite's name, and quits when a test met a script error (Task 0).** The runner can only run every suite, 8 to 9 minutes on the loaded machine, and this plan owes some forty failing-first and mutation runs. A partial run says so at its head and before its totals and is never a run of record. A test that meets a script error today leaves the runner unable to quit (spike 2 met it); the runner now lists it as failed and ends. Not in the design; the plan's own call, for the owner's correction.
- **L2 Names.** Switches: `PowderPass.pass_by_empty`, `GasPass.pass_by_dead` (handed to `GasAdvection.pass_by_dead` at every run), `GasPass.sole_first`, `HeatPass.by_marks`. Counts (design E3): `PowderPass.walked_chunks`, `GasAdvection.passed_segments`, `GasPass.same_sole_pairs`, `HeatPass.visited_chunks`. A fifth count, not of design E3: `PowderPass.holder_searches` (ledger ruling PS-R21). Scratch: `PowderPass._holds`, `GasAdvection._seg_listed` and `_seg_live`, `GasPass._refresh_cells` and `_refresh_n`, `HeatPass._rule_on`. The sleeper's: `ChunkSleep.neighbour_woken`, `ChunkSleep.heat_cycles`, `ChunkSleep.heat_ticks`. The field's: `GasField.sole`, `GasField.refresh_list`.
- **L3 What each count counts.** `walked_chunks`: over the run's three substeps, the chunks the rest rule walked (off: three times the active chunks). `passed_segments`: over the run's ten substeps, the listed segments of listed columns passed by as not live (off: 0). `same_sole_pairs`: the pairs the run's diffusion did not hand to the listing (off: 0). `visited_chunks`: the chunks the run's conduction visited, summed over its cycles (off: as today). `holder_searches`: the searches of the world for powder and carries the run made, one a substep while a chunk is active (three a run) and none while no chunk is active (off: 0, no search is made).
- **L4 The powder flag's search is skipped when no chunk is active, and only then** (amended on 2026-12-28 by ledger ruling PS-R21). As first decided it was never skipped: the spike's form, with which the resting tick had measured unchanged (1.230 to 1.203 ms, at a load of 15). Gate M2 measured it again on `60c4142` at a load of 12 and missed in two rows (1.111 and 1.103 against 1.10), the whole difference in the powder pass, about 0.075 ms a resting tick. With no chunk active no walk of the pass reads a flag, so the flags are left at 0 and nothing else changes; Task 4's Step 8 builds it.
- **L5 W1's off road:** the flags are filled with 1.
- **L6 `HeatPass._visits` becomes a method** reading `_rule_on`, which the run sets once at its head; nothing outside the pass and its timed double calls it.
- **L7 The timed doubles are brought in step by shared methods:** what a rule adds to a pass's `run` goes into a method that `run` and the double's `run` both call (`PowderPass._find_holders`, `HeatPass._enter` and `_leave`), so a double repeats calls and never a rule's text. Task 6 adds the test that holds the doubles' counts to the passes'.
- **L8 Where `sole` is held to `_sole_gas`:** at the end of `GasPass.run`, where the field is current (Task 1). After the gas pass the tick's handoffs and the bridge's apply write the world and the field is brought current by the next snapshot, as its other arrays are today; so the soak compares `sole` between its two runs, array for array, and does not compare it with the world.
- **L9 "No slower" for the gas probe's pour and puff (M2)** is the ratio of medians at most 1.10 over twelve rounds, the figure the design gives its other M2 rows.
- **L10 The soak's scenes** are Task 6's list; each runs until it sleeps or for 60 ticks, as the design says (as built, for the ticks the design's E1 gives scene by scene in its dated note of 2026-12-28, and with a tenth scene, `soak_burner_under_moving_pool`, added by the final review's fix wave).
- **L11 The record's layout** is Task 7's.
- **L12 The W1 tests cross a grain in the tick's third substep.** A carry remainder left by an entry in the first or second substep is cleared one substep later whatever the flag says, so only an entry in the last substep shows at the tick's end.
- **L13 "Two cycles, the rule off" is held by the count** (`visited_chunks` 4, as today): with equal cycles in both runs the rule would still give the right energies, so only the count can fail. (True of the rule as first planned, which read the chunk's own mark in the walk. Since ledger ruling PS-R16 the rule is decided once at the run's head: with the "one cycle this run" clause dropped the count reads 2 and the energies part as well, so the count and the hash both hold it; PS-R17.)
- **L14 The spike's diffs** (`tests/perf/passes/spike-1/diffs/`) are the measured shapes and may be read; the texts are written against the law functions, and the tests are what hold them.

---

### Task 0: The unit runner takes one suite's name, and ends when a test met a script error

**Files:**
- Modify: `tests/unit/run_unit_tests.gd`
- Create: `tests/unit/test_unit_runner.gd`
- Modify: `CLAUDE.md` (Key Commands: one line under the unit suite's)

**Interfaces:**
- Produces: on the runner script, `static func suite_of(args: PackedStringArray) -> String` (the value of the first `--suite=<name>` argument, else `""`), `static func wanted(file_name: String, suite: String) -> bool`, and `static func checked(r: Variant, suite: String) -> Dictionary` (the result itself when it is a Dictionary holding `name`, `pass` and `msg`; otherwise a failing result named after the suite, its `msg` saying what came back; it takes the place of the loop's `r is Dictionary` test, and `_null_result` stays for a suite that returned no Array); the command `... --script tests/unit/run_unit_tests.gd -- --suite=test_heat_pass`.

Why `checked`: a test that meets a script error returns an empty Dictionary, the runner's own print loop then meets a second error before its `quit`, and Godot runs on until its time limit. Spike 2 met exactly this (`tests/perf/passes/spike-2/logs/unit-logs-summary.txt`), and this plan's mutation runs can raise script errors.

- [ ] **Step 1: Declare the three functions returning `""`, `true` and a passing result whatever they are given, and write the failing tests** in `tests/unit/test_unit_runner.gd` (`class_name TestUnitRunner`, `const RUNNER := preload("res://tests/unit/run_unit_tests.gd")`):

```gdscript
# unit_runner_suite_of_args
RUNNER.suite_of(PackedStringArray(["--suite=test_heat_pass"])) == "test_heat_pass"
RUNNER.suite_of(PackedStringArray(["--parts", "--suite=test_x.gd"])) == "test_x.gd"
RUNNER.suite_of(PackedStringArray()) == "" and RUNNER.suite_of(PackedStringArray(["--other"])) == ""
# unit_runner_wanted
RUNNER.wanted("test_heat_pass.gd", "") and RUNNER.wanted("test_heat_pass.gd", "test_heat_pass")
RUNNER.wanted("test_heat_pass.gd", "test_heat_pass.gd")
not RUNNER.wanted("test_heat_pass.gd", "test_heat") and not RUNNER.wanted("test_heat_pass.gd", "heat_pass")
# unit_runner_checked_result
RUNNER.checked({"name": "a", "pass": true, "msg": "m"}, "test_x.gd") == {"name": "a", "pass": true, "msg": "m"}
RUNNER.checked({}, "test_x.gd")["pass"] == false and RUNNER.checked({}, "test_x.gd")["name"] == "test_x.gd"
RUNNER.checked(null, "test_x.gd")["pass"] == false and RUNNER.checked({"name": "a", "pass": true}, "test_x.gd")["pass"] == false
```

- [ ] **Step 2: Import, run the whole suite, see the three fail by their assertions.** Expected: `Total: 1080  Passed: 1077  Failed: 3`, no script error.
- [ ] **Step 3: Implement.** `_init` calls `suite_of(OS.get_cmdline_user_args())`; the discovery loop loads a file only when `wanted(file_name, suite)`, and every result a suite returns goes through `checked` before it is listed. With a suite named the runner prints `PARTIAL RUN: suite <name> only; not a run of record` as its first line and again on the line before `Total:`; when no file matched it prints `ERROR: no suite named <name>` and quits with 1. With no `--suite` and no malformed result its output is byte for byte what it is today.
- [ ] **Step 4: Run the whole suite** (expected `Total: 1080  Passed: 1080  Failed: 0`), **then one suite** with `-- --suite=test_unit_runner` (expected the `PARTIAL RUN` line twice and `Total: 3  Passed: 3  Failed: 0`), **then** `-- --suite=nothing_by_this_name` (expected the `ERROR` line, exit status 1 reported by the wrapper, no script error). **Then the check that a test's script error no longer holds the run:** with one test of `test_unit_runner.gd` made to call a function that does not exist through `call` (restored after), the one-suite run ends by itself within a minute with a `[FAIL]` line for it and its totals, and the wrapper's last line calls the run invalid.
- [ ] **Step 5: Add to `CLAUDE.md`, Key Commands,** after the unit suite's command: the one-suite command with the comment "one suite, for a failing-first or mutation run; it prints PARTIAL RUN and is never a run of record".
- [ ] **Step 6: Commit** `tests/unit/run_unit_tests.gd`, `tests/unit/test_unit_runner.gd`, its `.uid`, `CLAUDE.md`: `test(passes): the unit runner takes one suite's name and ends when a test met a script error`.

---

### Task 1: W5, the gas field's refresh in one loop, and the cached sole gas

**Files:**
- Modify: `src/cells/gas_field.gd` (`_init`, `refresh_cell`, new `refresh_list`), `src/cells/gas_pass.gd` (`_snapshot`)
- Test: `tests/unit/test_gas_field.gd`, `tests/unit/test_gas_pass.gd`

**Interfaces:**
- Produces: `GasField.sole: PackedInt32Array` (a cell: the substance of its one gas-owned slot, -1 for none or several, the slot counted whatever its amount; sized and filled with -1 in `_init`; written by `refresh_cell` and by `refresh_list`). `func refresh_list(world: CellWorld, props: CellProps, cells: PackedInt32Array, n: int) -> void` on `GasField`: the first `n` cells of `cells` refreshed, every array `refresh_cell` writes and `sole`, `kinds_changed` raised when a kind changed. `GasPass._refresh_cells: PackedInt32Array`, `GasPass._refresh_n: int`.

- [ ] **Step 1: Declare** `sole` (sized, filled with -1, written by nothing) and `refresh_list` with the body `pass`.
- [ ] **Step 2: Write the tests.**
  - `gas_field_sole_is_sole_gas` (`test_gas_field.gd`). One world holding, each in a cell of its own: nothing; air ONE; air ONE and steam ONE; air ONE and a steam slot of amount 0 left in place (Review Focus 4); water ONE as liquid and no gas; sand ONE as powder with air in its pores; a wall. After `refresh_all`:

```gdscript
for cell in range(w.cell_count):
	ok = ok and f.sole[cell] == GasPass._sole_gas(w, cell)
# and pinned: [-1, H.AIR, -1, -1, -1, H.AIR, -1] for the seven cells in that order
```
    Break: `refresh_cell` counts a gas slot only when its amount is above 0.
  - `gas_field_refresh_list_is_refresh_cell` (`test_gas_field.gd`). One world with a cell of each of: a wall; a sky cell; a closed cell (room 0, liquid exactly `CellWorld.LIQ_MIN_Q`); room 0 with liquid `LIQ_MIN_Q - 1` (the rest powder); room of one quantum with liquid above `LIQ_MIN_Q`; a pile at exactly `PowderPass.POWDER_SOLID_Q` of powder; powder at `POWDER_SOLID_Q - 1`; body coverage (a body-owned slot) making a pile with powder; a dissolved portion (a slot with a solvent); gas only, hot (energy above ambient); gas only with energy 0; an empty cell. Field A is refreshed cell by cell with `refresh_cell`; field B with one `refresh_list` over the list of every cell.

```gdscript
ok = (a.kind == b.kind and a.tau == b.tau and a.capacity == b.capacity and a.quantity == b.quantity
	and a.density == b.density and a.perm == b.perm and a.sole == b.sole and a.kinds_changed == b.kinds_changed)
for cell in range(w.cell_count):
	ok = (ok and b.kind[cell] == GasField.kind_of(w, p, cell) and b.tau[cell] == GasField.tau_of(w, cell, p)
		and b.capacity[cell] == GasField.capacity_of(w, cell, p) and b.quantity[cell] == w.gas_quantity(cell)
		and b.density[cell] == GasField.density_index_of(w, p, cell)
		and b.perm[cell] == GasField.perm_of(w, p, cell, b.kind[cell]))
# the list's length: a third field, refresh_list(w, p, cells, 3), has cells 0 to 2 equal to A's and every
# later cell as GasField.new left it; refresh_list(w, p, cells, 0) leaves a fresh field as it was
```
    The kinds of the cells are pinned by name in the test's comment and message. Break: the closed rule's `>=` written `>` in `refresh_list`.
  - `gas_field_exact_at_tick_end` (`test_gas_pass.gd`, the plan's one edit of an existing test): its loop's condition gains `and f.sole[cell] == GasPass._sole_gas(w, cell)`.
  - `gas_snapshot_list_second_world` (`test_gas_pass.gd`, Review Focus 3). One `GasPass` runs `_sealed_row_24()`, then a 16 by 16 world of air with one cell of steam, then the row again; after each run every array of its field (the eight of the test above, and `body_of`, `body_cells`, `body_start`, `body_size`, `body_touches_sky`, `body_count`) equals a fresh `GasPass`'s on a copy of the same world, and the two world hashes are equal. It passes before Step 4 as well (a differential test). Break: `_refresh_cells` sized at the pass's first world alone (the second run writes past its end).
- [ ] **Step 3: Run `-- --suite=test_gas_field`:** `gas_field_sole_is_sole_gas` and `gas_field_refresh_list_is_refresh_cell` fail by their assertions; no script error. Run `-- --suite=test_gas_pass`: `gas_field_exact_at_tick_end` fails.
- [ ] **Step 4: Implement.** `refresh_cell` writes `sole[cell]` in its walk of the slots. `refresh_list` is `refresh_cell`'s statements in one loop with no function call a cell beyond the engine's own: the world's and the table's arrays read through locals taken once before the loop; the cell's thermal mass folded into the same walk of the slots (the chains of `CellWorld.mass_of`, `thermal_mass_of`, `thermal_mass` with its wall term, `e_ambient`, `GasField.tau_of`, `_kind_from`, `_density_from`, `_perm_from`, each written in place; `FixedMath.mul_div(a, b, c)` is `a * b / c`). `_snapshot` lists into `_refresh_cells` the cells of every chunk that is active or changed, lists the active chunks' cells into `_active_cells` in today's order, calls `field.refresh_list(world, props, _refresh_cells, _refresh_n)` once, then rebuilds the bodies when `field.kinds_changed`, as today; `_refresh_cells` is sized inside `_snapshot` (L7: the timed double calls `_snapshot` and needs no edit).
- [ ] **Step 5: Run the whole suite.** Expected `Total: 1083  Passed: 1083  Failed: 0`.
- [ ] **Step 6: Mutation checks,** each restored after: the three breaks named above (the sizing one ends as an invalid run with `gas_snapshot_list_second_world` listed as failed); and `_snapshot` listing only the active chunks' cells for the refresh (expected to fail: `gas_snapshot_refreshes_changed_chunk`).
- [ ] **Step 7: Commit** the four files by path (two sources, two suites): `feat(passes): W5, the gas field's refresh in one loop over the snapshot's list, and the cached sole gas`.

---

### Task 2: W3, diffusion tests the cached sole gas before listing a pair

**Files:**
- Modify: `src/cells/gas_pass.gd` (`run`'s head, `_diffusion`), `tests/perf/liquids/timed_gas_pass.gd` (`run`'s head)
- Test: `tests/unit/test_gas_pass.gd`

**Interfaces:**
- Consumes: `GasField.sole` (Task 1), current where diffusion reads it because `_links` ends with `refresh_touched` and an advection exchange refreshes both its cells, each through `refresh_cell`.
- Produces: `GasPass.sole_first: bool = true`; `GasPass.same_sole_pairs: int`, set to 0 at the head of `run` (and of the double's `run`).

- [ ] **Step 1: Declare** `sole_first` and `same_sole_pairs` (reset at the head of `run`, counted nowhere).
- [ ] **Step 2: Write the tests.**
  - `gas_same_sole_pairs_count` (E3). `_sealed_row_24()` at ambient, every chunk awake (`H.awake`), one run: the row's 23 right-hand pairs are all air beside air, and no other pair is formed (one row; no sleeping neighbour).

```gdscript
gp.same_sole_pairs == 23            # sole_first on
gp_off.same_sole_pairs == 0         # sole_first = false, a fresh pass on a copy of the world
w.state_hash() == w_off.state_hash()
```
  - `gas_sole_current_after_exchange` (E2). A 3 by 16 world of air ONE at ambient with the air of (1, 10) replaced by steam ONE at ambient; a fresh `GasPass` with the rule on and one with it off, each on its own copy, three ticks with every chunk awake. After each tick the world hashes are equal and the fields are equal array for array (`sole` included); after tick 1 some cell holds two gas portions (diffusion mixed: the test is not vacuous) and the on run's `same_sole_pairs` is above 0. Why it can fail: steam under air exchanges at the tick's second substep, the cell above then holds steam alone, and its pair with the air beside it must be listed; in ticks 2 and 3 two mixed cells stand side by side and their pair must be listed too. Break: `refresh_cell` leaves `sole` unwritten.
- [ ] **Step 3: Run `-- --suite=test_gas_pass`:** `gas_same_sole_pairs_count` fails (0, not 23); `gas_sole_current_after_exchange` fails on `same_sole_pairs` above 0 alone.
- [ ] **Step 4: Implement** in `_diffusion`: for each of the four pairs it forms from a cell, when `sole_first` and the cell's `sole` is 0 or above and equal to the other cell's, add 1 to `same_sole_pairs` and do not call `_list_diffusion`; otherwise as today. `_list_diffusion` keeps its text, its own early return included. Add the count's reset to `TimedGasPass.run`'s head.
- [ ] **Step 5: Run the whole suite.** Expected `Total: 1085  Passed: 1085  Failed: 0`.
- [ ] **Step 6: Mutation checks:** the break named above (expected to fail: `gas_sole_current_after_exchange` and Task 1's `gas_field_sole_is_sole_gas`); and the rule's test without "0 or above" (two cells of -1 passed by; expected to fail: `gas_sole_current_after_exchange` at tick 2 or 3).
- [ ] **Step 7: Commit:** `feat(passes): W3, diffusion passes by a pair of one sole gas before listing it`.

---

### Task 3: W2, advection passes by a column segment with no live cell

**Files:**
- Modify: `src/cells/gas_advection.gd`, `src/cells/gas_pass.gd` (`run`: the switch handed on), `tests/perf/liquids/timed_gas_pass.gd` (`run`: the same line)
- Test: `tests/unit/test_gas_advection.gd`, `tests/unit/test_gas_pass.gd` (the hand-on's test, added after the task's review; ledger ruling PS-R12)

**Interfaces:**
- Produces: `GasPass.pass_by_dead: bool = true`; `GasAdvection.pass_by_dead: bool = true`, written from the gas pass's before every `advection.run`; `GasAdvection.passed_segments: int`, set to 0 at the head of `GasAdvection.run`.

- [ ] **Step 1: Declare** the two switches (the gas pass's handed on in `run` and in the double's `run`) and `passed_segments` (reset, counted nowhere).
- [ ] **Step 2: Write the tests.**
  - `advection_passed_segments_count` (E3). A 1 by 24 column of air ONE at ambient (`_air_column(w, 24)`, three segments) with `w.energy[12] = 1385` (seven quanta warm: lift 5834 toward row 11, as `advection_lift_floor` derives; rows 11 and 13 lift nothing), the field refreshed, every chunk awake, one run. The listing finds segment 1 live and segments 0 and 2 not; no carry reaches an exchange.

```gdscript
adv.passed_segments == 20           # segments 0 and 2, ten substeps
w.rise_carry[12] == 3640 and w.rise_carry_sub[12] == H.AIR
adv_off.passed_segments == 0 and w.state_hash() == w_off.state_hash()   # pass_by_dead = false
```
  - `advection_pass_by_dead_sinking_front` (E2). The suite's steam column made two columns wide (2 by 40: air in rows 0 to 3, steam in rows 4 to 39 of both columns), six ticks, in six runs: rule on and off, each sleeping (`begin_tick` a tick) and all awake (`mark_all` a tick), and the rule on with `reverse_units` in both. The hash after every tick is equal across the six; the sleeping runs meet `H.slept_while_changing`; the on runs' `passed_segments` summed is above 0. Break: the live flag of the cell below an exchanged origin is not set (the all-awake run, whose segments are all listed, stalls at the first chunk border).
  - `advection_pass_by_dead_rising_across_border` (E2). A 2 by 32 world of air (four chunk rows: at 2 by 24 every chunk neighbours the middle one, so none sleeps while the world changes and the sleeping runs could not meet `H.slept_while_changing`; ledger ruling PS-R11) with steam ONE in place of the air of (0, 12) and of (1, 14); four ticks; the same six runs, the same equalities. Break: the live flag of the cell above is not set after an exchange (the parcel stalls under row 8).
  - `advection_pass_by_dead_odd_size` (Review Focus 2). A 3 by 13 world (a short lower segment, rows 8 to 12): air, with steam in rows 9 to 12 of column 1; four ticks; on and off, both unit orders, all awake: equal hashes after every tick.
  - `advection_second_world_resizes` (Review Focus 3). One `GasAdvection` runs the 3 by 13 scene's first tick (six segments), then the 2 by 40 scene's (ten), then the first tick of a new copy of the 3 by 13 scene: after each, the world's hash equals a fresh object's on a copy. Break: the two arrays sized at the object's first world alone (the second run indexes past their end).
  - `gas_pass_by_dead_handed_on` (`test_gas_pass.gd`; the switch's road from the gas pass to its advection, which no test above walks: they all drive a `GasAdvection` directly, and the soak's off run rests on it; PS-R12). The count test's scene (a 1 by 24 column of air ONE at ambient with `w.energy[12] = 1385`), every chunk awake, one whole gas run on each of four copies: a `GasPass` and a `TimedGasPass`, each with `pass_by_dead` true and with it false.

```gdscript
gp.advection.passed_segments == 20 and timed.advection.passed_segments == 20      # as advection_passed_segments_count derives: the snapshot refreshes and the links move nothing in a free column
gp_off.advection.passed_segments == 0 and timed_off.advection.passed_segments == 0
# and the four world hashes equal
```
    Break: `GasPass.run` not handing `pass_by_dead` to its advection (the off run reads 20); the same line of the double's `run`.
- [ ] **Step 3: Run `-- --suite=test_gas_advection`:** `advection_passed_segments_count` fails (0, not 20); the two E2 tests fail on their `passed_segments` above 0 alone.
- [ ] **Step 4: Implement.** A segment is one column's cells within one chunk row, indexed `cy * world.width + x`; both arrays are sized `world.width * sleep.chunks_y` and cleared at each listing.

```gdscript
# _list_columns: a chunk row the listing walks sets _seg_listed[seg] = 1; an origin of it with a
# feeding slot sets _seg_live[seg] = 1.
# _rise_column, after the _walks test of a chunk row:
var seg := cy * world.width + x
if pass_by_dead and _seg_listed[seg] == 1 and _seg_live[seg] == 0:
	passed_segments += 1
	continue
_seg_live[seg] = 0
# _process_cell, when the cell has a feeding slot: _live(world, cell)
# _advance, after an exchange that moved something: _live(world, u), _live(world, cell), and
# _live(world, cell + world.width) when that cell exists

func _live(world: CellWorld, cell: int) -> void:
	_seg_live[(cell / world.width / CellWorld.CHUNK) * world.width + cell % world.width] = 1
```
    A segment the listing did not walk is never passed by.
- [ ] **Step 5: Run the whole suite.** Expected `Total: 1090  Passed: 1090  Failed: 0` (with `gas_pass_by_dead_handed_on`, added in the task's fix round: 1091).
- [ ] **Step 6: Mutation checks:** the three breaks named above (the sizing one ends as an invalid run with `advection_second_world_resizes` listed as failed); and `_process_cell` not setting the live flag of a feeding cell (expected to fail: `advection_passed_segments_count`, carry 364 and count 29). For `gas_pass_by_dead_handed_on`: the hand-on line deleted from `GasPass.run`, and then from `TimedGasPass.run`, each expected to fail it.
- [ ] **Step 7: Commit:** `feat(passes): W2, advection passes by a column segment with no live cell`.

---

### Task 4: W1, the powder pass passes by a chunk that holds no powder

**Files:**
- Modify: `src/cells/powder_pass.gd`, `tests/perf/liquids/timed_powder_pass.gd` (`run`)
- Test: `tests/unit/test_powder_pass.gd`

**Interfaces:**
- Produces: `PowderPass.pass_by_empty: bool = true`; `PowderPass.walked_chunks: int`, set to 0 at the head of `run`, counted in `_rest`; `func _find_holders(world: CellWorld, sleep: ChunkSleep) -> void`, called at the head of each substep by `run` and by the double's `run`.

- [ ] **Step 1: Declare** `pass_by_empty`; `walked_chunks`, reset at the head of `run` and counted in `_rest` for every chunk it walks; `_holds` and `_find_holders` filling it with 1.
- [ ] **Step 2: Write the tests.** `inc` below is the carry a full grain of sand gains a substep falling through air, derived in the tests' comments from `_speed_factor` and `_advance`; it comes out as `POS_ONE`, so such a grain falls one cell a substep and keeps its remainder.
  - `powder_walked_chunks_count` (E3). A 24 by 16 world of air (six chunks), every chunk awake, one run; then the same with sand ONE at (0, 15), which has no exit.

```gdscript
pp.walked_chunks == 0               # no powder
pp_off.walked_chunks == 18          # pass_by_empty = false: six chunks, three substeps
pp_sand.walked_chunks == 3          # the grain's chunk, three substeps
# and each world's hash equal to its off run's
```
  - `powder_entry_into_empty_chunk_rest_rule` (E2; L12). Sand ONE at (3, 5) with `fall_carry` preset to `POS_ONE - 1`: the grain falls to (3, 6), to (3, 7) and, in the tick's third substep, across the chunk border into (3, 8), with the remainder `POS_ONE - 1` each time. (The plan first asked for a preset of `POS_ONE - 2 * inc - 1` at (3, 7); at `inc = POS_ONE` that is -65_537, a carry no world holds. Ledger ruling PS-R13.) Scene A, 8 by 9: (3, 8) is the bottom row, the rest rule clears the remainder: `w.fall_carry[w.idx(3, 8)] == 0` and the lower chunk is marked. Scene B, 8 by 16: (3, 8) has an exit, the remainder is kept: `w.fall_carry[w.idx(3, 8)] == POS_ONE - 1`. In each scene four runs (rule on and off, both unit orders) end at equal hashes. Break: a grain's entry does not set its chunk's flag (scene A keeps `POS_ONE - 1`).
  - `powder_stale_carry_in_empty_chunk_cleared` (E2). A 16 by 8 world of air with `w.fall_carry[w.idx(10, 3)] = 1234` and no powder, every chunk awake (`H.awake`), one run:

```gdscript
w.fall_carry[w.idx(10, 3)] == 0 and sleep.changed == PackedInt32Array([0, 1])
pp.walked_chunks == 1               # chunk 1 in the first substep, by its carry
w.state_hash() == w_off.state_hash()
```
    Break: the flag found from the owners alone.
  - `powder_chunk_emptied_in_first_substep` (E2, risk 3). An 8 by 16 world with sand ONE at (3, 7) and the carry preset to `POS_ONE - 1`: the grain leaves the upper chunk in the first substep. Rule on and off, both unit orders, three ticks: equal hashes after every tick and equal `settled`; after the first tick `pp.walked_chunks == 4` (both chunks in the first substep, the lower one in the second and third) against 6 off. Break (the test is not vacuous): the flags found once a run (the count reads 6).
  - `powder_pass_by_empty_pour_exact` (Review Focus 2). The suite's `_pour_scenario` at 24 by 16 and at 13 by 11 (30 ticks, 20 grains, mixed), each with the rule on and off, sleeping and all awake, and the rule on with `reverse_units`: equal hashes and equal handed energy across the runs of a size; the on runs' `walked_chunks` summed is below the off runs'.
  - `powder_second_world_resizes` (Review Focus 3). One `PowderPass` runs the 13 by 11 pour's first five ticks (four chunks), then the 24 by 16 pour's (six), then a new 13 by 11 pour's, every chunk awake in all three: each world's hash equals a fresh pass's. Break: `_holds` sized at the pass's first world alone (the second pour reads past its end).
- [ ] **Step 3: Run `-- --suite=test_powder_pass`:** `powder_walked_chunks_count` fails (18, not 0), and so do the counts of `powder_stale_carry_in_empty_chunk_cleared` and `powder_chunk_emptied_in_first_substep` (6 each, not 1 and 4), and `powder_pass_by_empty_pour_exact` on its "below" alone (the two sums are equal before the rule exists).
- [ ] **Step 4: Implement.**

```gdscript
func _find_holders(world: CellWorld, sleep: ChunkSleep) -> void:
	# _holds sized to sleep.chunk_count; with pass_by_empty off: _holds.fill(1), return
	_holds.fill(0)
	var at := world.owner.find(CellWorld.OWNER_POWDER)
	while at >= 0:
		var cell := at / CellWorld.SLOTS
		_holds[sleep.chunk_of(cell)] = 1
		at = world.owner.find(CellWorld.OWNER_POWDER, (cell + 1) * CellWorld.SLOTS)
	if world.fall_carry.count(0) != world.cell_count:
		for cell in range(world.cell_count):
			if world.fall_carry[cell] != 0:
				_holds[sleep.chunk_of(cell)] = 1
```
    `_fall_column`, `_roll_pair` (each side of the pair), `_rest` and `_settle` pass by a chunk whose `_holds` is 0 exactly as they pass by one that is not active; `_mark` sets `_holds` of the destination's chunk. `TimedPowderPass.run` gains the reset of `walked_chunks` and the call of `_find_holders` at each substep's head.
- [ ] **Step 5: Run the whole suite.** Expected `Total: 1097  Passed: 1097  Failed: 0`.
- [ ] **Step 6: Mutation checks:** the four breaks named above (the sizing one ends as an invalid run with `powder_second_world_resizes` listed as failed; its reads past the array's end are some hundreds of script errors, more than the wrapper's default cap of 100, so that one run is made with the wrapper's own cap raised, `GODOT_SAFE_MAX_ERRORS=100000`; ledger ruling PS-R14).
- [ ] **Step 7: Commit:** `feat(passes): W1, the powder pass passes by a chunk that holds no powder`.
- [ ] **Step 8 (added on 2026-12-28 by ledger ruling PS-R21, after gate M2's first run): the search is skipped at rest.** Gate M2, first run on `60c4142`, missed in the bridge probe's `rest` scene (ratio of medians 1.111) and in the idle probe's unmarked row (1.103), gate 1.10, the whole difference in the powder pass (about 0.075 ms a resting tick, every other part within 0.002 ms): the three searches of `_find_holders` in a world with no active chunk. L4 is amended (above). **The change:** in `_find_holders`, behind the off road and behind the fill with 0, return when `sleep.active` holds no 1. Why nothing moves: every walk of the pass reads `_holds[c]` only where `sleep.active[c]` is 1 (`_fall_column`, `_roll_pair`, `_rest`, `_settle`), and nothing writes `active` inside a run (`ChunkSleep.begin_tick` and `mark_all` alone write it). **A count** (L2, L3): `PowderPass.holder_searches`, set to 0 where `run` sets `walked_chunks` to 0 and one more at each search made (not on the off road, not on the skip); `TimedPowderPass.run` sets it to 0 in the same place. **One test** in `tests/unit/test_powder_pass.gd`, `powder_no_search_at_rest`: a world with a grain of sand at rest; (a) no chunk active: after `run`, `holder_searches` 0, `walked_chunks` 0 and the world's hash as before the run; (b) the grain's chunk active: `holder_searches` 3 (`FALL_SUBSTEPS`); (c) as (b) with `pass_by_empty` false: 0. Written and run before the skip (the count there, the skip not): it fails with (a) reading 3. **One comparison more** in `tests/unit/test_pass_speed_soak.gd`: `soak_timed_doubles_in_step` also compares `powder.holder_searches`. **Mutation checks**, each logged and taken back: the skip's line out (fails `powder_no_search_at_rest`, (a) reads 3); the skip's condition turned round, so that it returns when a chunk is active (the report names every test that fails: the W1 tests of the powder suite and the soak's powder scenes are expected among them); `TimedPowderPass.run` not setting the count to 0 (fails `soak_timed_doubles_in_step`). **Runs:** `-- --suite=test_powder_pass` (59 pass), `-- --suite=test_pass_speed_soak` (9 pass), the whole suite (`Total: 1118  Passed: 1118  Failed: 0`). **Commit:** `perf(passes): W1's search is skipped when no chunk is active (gate M2)`.

---

### Task 5: W4, heat passes by an active chunk that was not itself marked

**Files:**
- Modify: `src/cells/chunk_sleep.gd`, `src/cells/heat_pass.gd`, `tests/perf/liquids/timed_heat_pass.gd`
- Test: `tests/unit/test_chunk_sleep.gd`, `tests/unit/test_heat_pass.gd`

**Interfaces:**
- Produces: `ChunkSleep.neighbour_woken: PackedInt32Array` (a chunk; written whole by `begin_tick`: 1 where the chunk comes out active and its own `changed` was 0, else 0; filled with 0 by `mark_all`). `ChunkSleep.heat_cycles: int` (the sleeper's record of heat's cycles: 1 when a heat run of one cycle has visited every chunk and every heat run since made one cycle, so that every chunk was last visited at one cycle; otherwise the cycles of the last run of more than one, or 0 where no run has yet visited every chunk; 0 at construction and after `mark_all`; design 5.4 as corrected on 2026-12-28, ledger ruling PS-R15). `ChunkSleep.heat_ticks: int` (the sleeper's `ticks` at the end of the last heat run; 0 at construction; `mark_all` leaves it; ledger ruling PS-R16). `HeatPass.by_marks: bool = true`. `HeatPass.visited_chunks: int`. `func _enter(sleep: ChunkSleep) -> void` (first clears the record when a `begin_tick` passed with no heat run behind it, a mark the pass never saw may have been spent: `if sleep.ticks > sleep.heat_ticks + 1: sleep.heat_cycles = 0`; then sets `_rule_on = by_marks and substeps == 1 and sleep.heat_cycles == 1 and not sleep.changed.has(1)`, the last clause leaving the rule off for a run that begins with any chunk marked since `begin_tick`; and `visited_chunks = 0`; PS-R16) and `func _leave(sleep: ChunkSleep) -> void` (writes `heat_active` from `_next_active`; then keeps the record: with `substeps` not 1, `sleep.heat_cycles = substeps`; with `substeps` 1 and `visited_chunks == sleep.chunk_count`, `sleep.heat_cycles = 1`; otherwise the record stays as it was; then `sleep.heat_ticks = sleep.ticks`; all of it, and `_enter`'s clearing, the same with `by_marks` on and off), called by `run` and by the double's `run`. `func _visits(sleep: ChunkSleep, chunk: int) -> bool`, a method.

- [ ] **Step 1: Declare** `neighbour_woken` (sized, zeros, never written), `heat_cycles` (0, never written), `heat_ticks` (0, never written), `by_marks`, `visited_chunks` (reset and counted in `run`), `_enter` and `_leave` doing today's work only.
- [ ] **Step 2: Write the tests.** `NONE` is the suite's empty list; "settled" below means: a world at ambient, `s := ChunkSleep.new(...)`, `s.begin_tick()`, one heat run, after which nothing was marked, `heat_active` is all 0 and `heat_cycles` is 1.
  - `chunk_sleep_neighbour_woken` (`test_chunk_sleep.gd`). 24 by 8: at construction `neighbour_woken == [0, 0, 0]` and `heat_cycles == 0`; after `begin_tick()` still `[0, 0, 0]` (every chunk was itself changed); after `mark_cell(0)` and `begin_tick()`: `active == [1, 1, 0]`, `neighbour_woken == [0, 1, 0]`; after another `begin_tick()`: both all 0; after `mark_cell(0)` and `begin_tick()` once more (`neighbour_woken == [0, 1, 0]` again), with `heat_cycles = 1`, `mark_all()` gives `heat_cycles == 0` and `neighbour_woken == [0, 0, 0]` (the fill seen on an array that held a 1; PS-R16). Break: `mark_all` not filling `neighbour_woken`. 24 by 24, the centre chunk's cell marked: `neighbour_woken == [1, 1, 1, 1, 0, 1, 1, 1, 1]`.
  - `heat_visited_chunks_count` (E3). 24 by 8 of air at ambient:

```gdscript
s.begin_tick(); hp.run(w, p, NONE, NONE, s)
hp.visited_chunks == 3 and s.heat_active == PackedInt32Array([0, 0, 0]) and s.heat_cycles == 1 and s.heat_ticks == 1
s.mark_cell(0); s.begin_tick(); hp.run(w, p, NONE, NONE, s)
hp.visited_chunks == 1              # by_marks on: chunk 0; chunk 1 was woken by its neighbour alone
hp_off.visited_chunks == 2          # by_marks = false, the same sequence
# the world's hash unchanged by all four runs
```
  - `heat_neighbour_woken_border_pair` (E2). Three placements, each settled first: 16 by 8 with (7, 3) written hot; 16 by 8 with (8, 3) written hot; 8 by 16 with (3, 8) written hot. The write sets the cell's energy to its thermal mass's at 373 K and marks the cell; then `begin_tick` and one run. In each: `visited_chunks == 1`; the cell across the border ((8, 3), (7, 3), (3, 7)) gained exactly the pair's flux `q`, derived in the comment from `_exchange`'s chain; the world's hash and `heat_active` equal the off run's. Break: `_conduct_chunk`'s `left_sleeps` and `up_sleeps` read "heat-active or active" instead of `_visits` (the second and third placements exchange nothing across the border).
  - `heat_marked_since_begin_tick_visited` (Review Focus 5). 16 by 8 settled; `mark_cell` in chunk 0, `begin_tick`; then (12, 3) written hot and marked; one run: `visited_chunks == 2`, (13, 3) gained its pair's `q`, hash equal to the off run's. Break: the clause "no chunk marked at the run's entry" dropped from `_enter` (chunk 1 is passed by: `visited_chunks` reads 1 and (13, 3) gains nothing).
  - `heat_mark_in_sleeping_chunk_visits_as_today` (Review Focus 5; PS-R16). 24 by 8 settled; `mark_cell(0)`, `begin_tick` (`active == [1, 1, 0]`, `neighbour_woken == [0, 1, 0]`); then (16, 3), the first column of the sleeping chunk 2, written hot and marked; one run:

```gdscript
hp.visited_chunks == 2              # a chunk was marked since begin_tick: the rule is off for this run; chunks 0 and 1 are visited as today
w.energy[w.idx(15, 3)] == e_ambient + q      # chunk 1's right pair, which no other chunk weighs (chunk 2 is not active)
w.state_hash() == w_off.state_hash() and s.heat_active == s_off.heat_active
```
    Break: the mark read for the chunk's own `changed` alone, in `_visits`, as the rule was first built (chunk 1, itself unmarked, is passed by: `visited_chunks` reads 1 and (15, 3) gains nothing).
  - `heat_begin_ticks_without_heat_clear_record` (Review Focus 5; PS-R16). Scene A, 16 by 8 settled (`heat_ticks == 1`): (3, 3) written hot and marked; `begin_tick` with no heat run behind it; a cell of chunk 1 marked, nothing written; `begin_tick` (`active == [1, 1]`, `neighbour_woken == [1, 0]`: the write's mark was spent by the first of the two). One run:

```gdscript
hp.visited_chunks == 2              # two begin_ticks since the last heat run: the record is cleared and the rule is off
w.energy[w.idx(4, 3)] == e_ambient + q
s.heat_cycles == 1 and s.heat_ticks == 3     # the run visited both chunks at one cycle: the record is 1 again
w.state_hash() == w_off.state_hash()
```
    Scene B, 24 by 8 settled: (3, 3) written hot and marked; `begin_tick`; `begin_tick` (no chunk active). Run 1: `visited_chunks == 0` and `heat_cycles == 0` (cleared; a run that visits nothing does not restore it). A cell of chunk 1 marked, nothing written; `begin_tick` (`active == [1, 1, 1]`, `neighbour_woken == [1, 0, 1]`); run 2, which finds one `begin_tick` since run 1:

```gdscript
hp.visited_chunks == 3              # the record is 0: the rule is off; chunk 0 is visited as today
w.energy[w.idx(4, 3)] == e_ambient + q
s.heat_cycles == 1 and w.state_hash() == w_off.state_hash()
```
    Break: the run that finds two `begin_tick`s leaves the rule off for itself alone and keeps the record (scene B's run 2 passes chunk 0 by and (4, 3) gains nothing).
  - `heat_two_cycles_rule_off` (E2; L13). The first placement, settled at one cycle, then written, and the second run made with `substeps = 2`: `visited_chunks == 4` (two chunks, two cycles, as today), hash and `heat_active` equal to the off run's. The same with the settling run at two cycles as well: 4 again. Break: the rule's "one cycle this run" clause dropped (the first reads 2: chunk 1 is passed by in both cycles, the rule being decided once at the run's head, and the energies part as well; as first planned, with the chunk's own mark read in the walk, it read 3).
  - `heat_cycles_change_visits_as_today` (E2, C14). 16 by 8; two neighbouring cells inside chunk 1, away from its borders, hold sand ONE as powder alone, with energies chosen, by the chain in the comment, as the least difference whose flux is 1 quantum at one cycle and 0 at two (sand's rate is its conductivity's term, 314_572 / 10 = 31_457 at one cycle and 314_572 / 20 = 15_728 at two, under the clamp 65_535: a quantum needs a temperature difference of 134 units at one cycle, where two cycles give 0; a sand cell's pair with the air beside it floors to 0 at either). Run 1 with `substeps = 2`: nothing moves, `heat_active` all 0, `heat_cycles == 2`. Then `mark_cell` in chunk 0, `begin_tick`, `substeps = 1`, run 2:

```gdscript
hp.visited_chunks == 2              # heat_cycles was 2: the rule is off for this run
w.energy[hot] == e_hot - 1 and w.energy[cold] == e_cold + 1
s.heat_cycles == 1 and w.state_hash() == w_off.state_hash()   # run 2 visited both chunks at one cycle: the record is 1 again
```
    Break: the rule's `sleep.heat_cycles == 1` clause dropped from `_enter` (the pair does not move).
  - `heat_cycles_record_outlives_idle_run` (E2, C14; PS-R15). 24 by 8 (three chunks); the sand pair of the test above inside chunk 1, away from its borders. `begin_tick`, run 1 with `substeps = 2` (every chunk visited, nothing moves): `heat_cycles == 2`. `begin_tick` with nothing marked, `substeps = 1`, run 2: `visited_chunks == 0` and `heat_cycles == 2` still (a run of one cycle that did not visit every chunk leaves the record). Then `mark_cell` in chunk 0, `begin_tick`, run 3, still at one cycle:

```gdscript
hp.visited_chunks == 2              # the record is 2: the rule is off; chunks 0 and 1 are visited as today
w.energy[hot] == e_hot - 1 and w.energy[cold] == e_cold + 1
s.heat_cycles == 2                  # chunk 2 was not visited: the record stays
w.state_hash() == w_off.state_hash() and s.heat_active == s_off.heat_active
```
    Break: `_leave` writing `sleep.heat_cycles = substeps` whatever the run visited (the design's first wording: run 2 leaves 1, run 3 passes chunk 1 by, whose pair was last weighed at two cycles, and the pair does not move).
  - `heat_after_mark_all_visits_all` (Review Focus 5). 24 by 8 settled, `mark_cell(0)`, `begin_tick`, then `mark_all()`: one run visits 3 and leaves `heat_cycles == 1`; `begin_tick` and another run visit 3 again (every chunk was itself changed).
  - `heat_by_marks_burner_exact`. A 32 by 16 world of air at ambient (four chunks by two), the burner on (`hp.burner_on = true`) under the bottom row's cells x 12 to 19 handed as the burner cells, no boundary cells, the sleeper stepped by `begin_tick` each tick, heat alone, 30 ticks, rule on and off: the world's hash and `heat_active` equal after every tick; at some tick where the hash changed the on run visited fewer chunks than the off run (the corner chunks, woken by a neighbour before any heat reaches them).
- [ ] **Step 3: Run `-- --suite=test_chunk_sleep` and `-- --suite=test_heat_pass`:** `chunk_sleep_neighbour_woken` and `heat_visited_chunks_count` fail by their assertions, with the counts and the record's values of the other new tests; no script error.
- [ ] **Step 4: Implement.** `begin_tick` writes `neighbour_woken` from the `changed` it is about to clear; `mark_all` clears it and `heat_cycles`. `_leave` keeps the record as the Interfaces block says. `_visits` returns true for a heat-active chunk, false for a chunk that is not active, and for an active one the negation of `_rule_on and sleep.neighbour_woken[chunk] == 1` (the chunk's own `changed` is not read in the walk: `_enter` leaves the rule off for a run that begins with any chunk marked; PS-R16). `run` calls `_enter` after sizing its scratch and `_leave` where it copies `_next_active` today, and counts `visited_chunks` where it calls `_conduct_chunk`. `TimedHeatPass.run` calls `_enter` and `_leave` in the same places and counts through `visited_chunks` in place of its own `_chunks`. `mark_cell` does not change.
- [ ] **Step 5: Run the whole suite.** Expected `Total: 1108  Passed: 1108  Failed: 0`. `git diff 40d9f59 -- tests/unit/cell_test_helpers.gd` is empty, and the texts of `_test_visits_transport_active` and `_test_exact_sleeping` in `tests/unit/test_heat_pass.gd` are unchanged.
- [ ] **Step 6: Mutation checks:** the eight breaks named above (seven in `test_heat_pass`, `mark_all`'s in `test_chunk_sleep`); `_leave` not recording the cycles at all, and `_leave` not recording the ticks (each expected to fail `heat_visited_chunks_count`).
- [ ] **Step 7: Commit:** `feat(passes): W4, heat passes by a chunk woken by a neighbour's mark alone`.

---

### Task 6: The differential soak (E1)

**Files:**
- Create: `tests/unit/pass_speed_helpers.gd` (`class_name PassSpeedHelpers`), `tests/unit/test_pass_speed_soak.gd` (`class_name TestPassSpeedSoak`)

**Interfaces:**
- Consumes: the four switches and four counts (L2, L3); `GasField.sole`; `ChunkSleep.heat_cycles`; `LaidPools` and `StubLiquidSolver` (as `tests/perf/liquids/bridge_probe.gd`'s `_scene` lays them); `LiquidTestHelpers.loaded`; `TimedHeatPass`, `TimedPowderPass`, `TimedGasPass`.
- Produces, on `PassSpeedHelpers`: `static func set_rules(t: CellTick, on: bool) -> void` (the four switches); `static func vessel_tick(width: int, height: int) -> CellTick` (an iron vessel full of air at ambient, no solver); `static func fields_differ(a: GasField, b: GasField) -> String` (`""`, or the name of the first array that differs, over `kind`, `tau`, `capacity`, `quantity`, `density`, `perm`, `sole`, `body_of`, `sky_adjacent`, `body_cells`, `body_start`, `body_size`, `body_touches_sky`, `body_count`); `static func run_pair(on: CellTick, off: CellTick, ticks: int, until_asleep: bool) -> Dictionary` with keys `diff_tick` (-1 when none), `what`, `ticks`, `asleep_tick` (-1 when it never slept) and `passed` (`w1` to `w4`).

`run_pair` runs the two ticks in step. After every tick it compares `on.state_hash()` with `off.state_hash()`, the two worlds' `state_hash()`, the two gas fields by `fields_differ`, and the two sleepers' flags (`changed`, `active`, `heat_active`, `neighbour_woken`, `heat_cycles`, `heat_ticks`), and stops at the first difference, `what` naming it. (The sleepers' flags since ledger ruling PS-R18: the tick's hash holds none of them, and a rule that passes work by must leave every mark and every flag as the pass without it does.) It also stops, with `what` saying so, when after a tick the off run's `gas.same_sole_pairs` is not 0 or, once its gas pass has made its advection, its `gas.advection.passed_segments` is not 0: an off run whose rules are on would make the comparison empty (PS-R12). On every tick in which the on run's world hash changed it adds to `passed`: `w1` `off.powder.walked_chunks - on.powder.walked_chunks`; `w2` `on.gas.advection.passed_segments` (0 while the gas pass has made no advection yet, and nothing on a tick whose gas pass returned before its advection, no chunk being active: the count then still reads an earlier run's; PS-R19); `w3` `on.gas.same_sole_pairs`; `w4` `off.heat.visited_chunks - on.heat.visited_chunks`. A scene's test asserts `diff_tick == -1` and that `passed` is above 0 for each rule named for it.

- [ ] **Step 1: Write the helpers and the tests,** each `soak_<name>`:

| test | scene | ticks | rules that must have passed by something |
|---|---|---|---|
| `soak_powder_across_chunks` | `vessel_tick(64, 48)`; sand ONE as powder events at columns 10, 13, 19, 22, rows 10 and 11, at tick 0 and again at tick 12; a third run with the rules on and `powder.reverse_units` equals both | 60 | w1, w3, w4 |
| `soak_pool_moving` | `LaidPools.new_tick()` with `LaidPools.moving(t, false)`'s two readbacks laid on its stub | 60 | w1, w2, w3, w4 |
| `soak_layered_pool_moving` | the same with `LaidPools.moving(t, true)` | 60 | w1, w2, w3, w4 |
| `soak_powder_into_pool` | the moving pool; sand ONE as powder events in row 20, columns 40 to 47, at tick 0 and at tick 10 | 60 | w1, w3 |
| `soak_puff_and_sinking_front` | `vessel_tick(64, 48)`; before the first tick the air of every open cell of columns 30 to 33 from row 16 down to the floor replaced by steam ONE at ambient; a steam ONE gas event at (10, 30) at tick 5 | 60 | w2, w3 |
| `soak_burner_under_liquid` | `LaidPools.new_tick()` with `LaidPools.resting(t, false)` laid; a burner-on event at tick 0 | 60 | w3, w4 |
| `soak_sleeps_and_wakes` | the scene of the tick suite's `tick_thin_pour_sleeps`, run until asleep (`asleep_tick` at 0 or above is asserted); then the same pour applied again for the next tick (the tick suite paints its blobs; here the blobs' open cells are queued as powder events, sand ONE; PS-R19) and the pair run until asleep again or for 60 ticks | as said | w1 |
| `soak_loaded_mid_run` (Review Focus 1) | `soak_powder_across_chunks`'s pair, without its second pour, for 8 ticks; each tick then replaced by `LiquidTestHelpers.loaded` of itself and `set_rules` applied again; 12 more ticks | 20 | w1 |
| `soak_timed_doubles_in_step` (risk 7; L7) | the moving pool, rules on, 10 ticks, beside a second tick whose `heat`, `powder` and `gas` are the three timed doubles: after every tick equal hashes and equal `heat.visited_chunks`, `powder.walked_chunks`, `gas.same_sole_pairs`, `gas.advection.passed_segments` and `sleep.heat_cycles` | 10 | none |

- [ ] **Step 2: Import and run `-- --suite=test_pass_speed_soak`.** Expected: nine pass. A difference here is a fault in a rule of Tasks 1 to 5 or a writer of the world that does not mark (risk 2): stop, report the scene, the tick and `what`; do not edit a scene to make it pass. A rule named for a scene whose `passed` reads 0 is reported with the scene's counts, and the controller rules whether the scene or the naming is wrong; it is not dropped silently.
- [ ] **Step 3: Mutation checks, one a rule,** each through `-- --suite=test_pass_speed_soak`, restored after: W1, a grain's entry not flagging its chunk together with the flags found once a run; W2, the live flag of the cell below an exchange not set; W3, `refresh_cell` leaving `sole` unwritten; W4, `left_sleeps` and `up_sleeps` on the old predicate; and the off run's switch: `set_rules` not writing `gas.pass_by_dead` (expected: every scene in which W2 passes a segment by stops at the first tick in which it does, by `what`; a scene whose advection passes nothing by with the rule on cannot tell an off run from an on run and does not stop: as run, six of the nine stop, and the two 64 by 48 powder scenes and the timed doubles' scene do not; ledger ruling PS-R19). The report names, for each, the scene and tick that failed. A mutation no scene catches is a hole in the soak: add the scene that catches it (for W1, a grain crossing a chunk border onto a floor in a tick's third substep) and say so.
- [ ] **Step 4: Run the whole suite.** Expected `Total: 1117  Passed: 1117  Failed: 0`. Write the suite's wall time beside the last task's in the report.
- [ ] **Step 5: Commit** the two files and their `.uid`s: `test(passes): the differential soak, every rule on against every rule off, tick for tick (E1)`.

---

### Task 7: The gates and the record (E4, E5, M1 to M3)

**Files:**
- Create: `tests/perf/passes/REPORT.md`; `tests/perf/passes/gates/` with `.gdignore`, `logs/`, the scripts used as `*.sh.txt` and `*.py.txt`, and `summary.md`
- Modify: `tests/perf/liquids/REPORT.md` (one pointer line in the section "The tick's CPU side with liquid in the world")

**Interfaces:**
- Consumes: the branch's head; `40d9f59`; the spike's alternation and summary scripts as starting points (`tests/perf/passes/spike-1/scripts/rounds.sh.txt`, `summarize.py.txt`; `controller-checks/gas_side.sh.txt`, `gas_side_sum.py.txt`).

Every probe run of this task carries no `-d`, a `timeout`, `< /dev/null`, and `uptime` written into its log before it starts. A script is written in one command and run in a later one. One Godot run at a time.

**The first run and the second (ledger ruling PS-R21, 2026-12-28).** The gates were first run on `60c4142`: E4, E5 (then 1117 tests) and M1 passed, and M2 missed in the `rest` and idle rows by W1's search at rest. L4 was amended and Task 4's Step 8 built. Every gate is run again on the head that holds Step 8, in a new `head` tree, and those runs are the runs of record; the first run's logs and summaries are kept whole under `gates/logs/first-run-60c4142/`, and the report's section (5) tells the miss, its cause by the probes' parts, and the remedy, with both runs' figures.

- [ ] **Step 1: Two scratch trees** under the session's scratchpad, `pass-gates/base` (`git archive 40d9f59`) and `pass-gates/head` (`git archive HEAD`), each imported (`timeout 1800 godot --headless --import --path <tree> < /dev/null`, no `ERROR` line).
- [ ] **Step 2: E4.** In `head`: `timeout 900 godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts < /dev/null` prints, plain and timed, `rest` -5445726393865922208, `moving` 3357900841158740455, `layered` -2226457793012063214, `layered_moving` 974940593262287895, `empty` 4583966146953827430, and its line "the two state hashes are equal" for every scene; `tests/perf/liquids/idle_probe.gd -- --parts` prints -2122350584984973696 in its three rows; `tests/perf/gas_probe.gd` in `head` and in `base` print the same lines once every `<number> ms`, every figure after "every tick" or "the build tick", and the timing gates are taken out and runs of spaces are made one (a figure's width moves its column). Any other hash or line stops the task.
- [ ] **Step 3: E5,** in the checkout: the whole unit suite (`Total: 1118  Passed: 1118  Failed: 0`, no `WARNING`, no script error) and `tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd < /dev/null` (12 run, 1 passed, 0 failed, 11 skipped).
- [ ] **Step 4: M1.** `bridge_probe.gd -- --parts --only=moving,layered_moving`, `base` then `head`, three rounds. From each log the line "the whole tick on the main thread: mean X ms" of each scene's plain pass (the first of the scene's two). Gate: mean of `head`'s three over mean of `base`'s three at most 0.60, in each scene. `head`'s heat line in `moving` reads 67.3 chunks visited on average and 68 at most; another count stops the task. If a ratio is over 0.60: twelve more rounds, the ratio over all fifteen; if still over with the count as designed, the figures are recorded as they are and the miss is reported to the controller, who brings it to the owner (design 7.3).
- [ ] **Step 5: M2.** Twelve alternating rounds: `bridge_probe.gd -- --only=rest` (the whole tick's mean a take; gate: `head`'s median over `base`'s at most 1.10); `idle_probe.gd` (its second row, the pool's chunks not marked: the same gate); `gas_probe.gd` (the pour's first tick and the puff's first tick, whole tick: the same gate, L9). A miss means a rule added cost: the task is not done; the probe's parts say where, and the finding goes to the controller.
- [ ] **Step 6: Write `tests/perf/passes/REPORT.md`:** (1) what was measured, on which trees, by which commands, on which day and at which loads; (2) equality: E4's hashes as a table of expected against printed, the gas probe's comparison, E5's totals; (3) M1: a table of every take (round, tree, load, `moving`, `layered_moving`), the means, the ratios against 0.60, the parts before and after (gas with its snapshot, advection and diffusion; powder; heat; the build) and heat's chunks line; (4) M2: the takes' medians and ratios; (5) misses and findings, or "none"; (6) what is left of the tick, with a pointer to the design's section 9. Write `gates/summary.md` with the same figures in short, and the pointer line into `tests/perf/liquids/REPORT.md`.
- [ ] **Step 7: Commit** by path: `docs(passes): the gates of W1 to W5 and the record (E4, E5, M1 to M3)`.

---

### Task 8: The documents and the coverage audit

**Files:**
- Modify: `tests/COVERAGE.md`, `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, `docs/superpowers/specs/2026-10-11-coarse-grid-core-design.md`, `CLAUDE.md`

- [ ] **Step 1: `tests/COVERAGE.md`.** Its head names the pass-speed design and this part. A new part, "Part E: pass speed (design 2026-12-28)", in the file's row form (`| section | rule | tests | status |`): a row for each of W1 to W5 with every test that holds it (its count's test, its own tests, its Review Focus tests), each test's break named; a row for the soak with its nine tests; a row for E4 and one for M1 to M3 pointing to `tests/perf/passes/REPORT.md`; a row for Task 0's three tests.
- [ ] **Step 2: The audit.** Every sentence of the design's sections 5 and 7 that states a rule or a gate is matched to a row; every test this plan added (41, by `git diff 40d9f59 --stat` and the suites' `run_tests()` lists) is named in a row; every row's tests exist under those names (`grep`). A sentence with no test is a finding: write the test in the suite that owns it, with its mutation check, or report why none can exist.
- [ ] **Step 3: The design.** Its status line reads built, with the date, this plan's path and the record's; section 12's five items each gain what was decided (L2 to L7, L10, L11) in a clause.
- [ ] **Step 4: The core design.** Where its section on chunk sleeping (6.7) or on a pass says which chunks or cells the pass walks and W1 to W4 now walk fewer, a dated line "(2026-12-28: narrowed by the pass-speed design, section 5.x; the results are unchanged)". No law's text changes.
- [ ] **Step 5: `CLAUDE.md`, Conventions,** one item: each pass-speed rule (design 2026-12-28) carries a switch, on by default (`PowderPass.pass_by_empty`, `GasPass.pass_by_dead`, `GasPass.sole_first`, `HeatPass.by_marks`), a count, and a scene in `tests/unit/test_pass_speed_soak.gd`; `GasField.refresh_list` repeats `refresh_cell`'s statements and `gas_field_refresh_list_is_refresh_cell` holds the two together, so a change to a law function of the field is made in both; the timed doubles under `tests/perf/liquids/` call the passes' shared methods and `soak_timed_doubles_in_step` holds their counts.
- [ ] **Step 6: Run the whole suite** only if a `.gd` file changed in this task; otherwise say that none did.
- [ ] **Step 7: Commit** by path: `docs(passes): coverage rows and audit for W1 to W5; the design marked built`.
