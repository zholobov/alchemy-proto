# Liquid Settling, Amendment 2: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The settling probe measures the width boxes as the game runs a tick (twelve substeps, then the tick boundary), the second open finding of the run of record (the film-front pump) is closed with its measured cause, and two unit tests hold that cause. No law changes.

**Architecture:** One task, B1, in two parts with a run of the machine between them. Part 1 changes the probe's scene library and runner under `tests/perf/liquids/settling/` and adds the tests. The controller then runs the twenty boxes on the tree. Part 2 writes the record into `REPORT.md` and the dated notes into the two designs. Nothing under `src/` is touched.

**Tech Stack:** Godot 4.8, GDScript; the headless unit runner `tests/unit/run_unit_tests.gd` and the integration runner `tests/integration/run_integration_tests.gd`, both through `tests/godot_safe.sh`; the settling probe `tests/perf/liquids/settling/settling_probe.gd` and its queue `run_arm.sh`.

**Spec:** `docs/superpowers/specs/2026-12-21-liquid-settling-amendment-2-design.md` ("amendment 2"; approved by the owner on 2026-12-21; cited by its calls, C24 to C29). It amends `2026-11-23-liquid-settling-design.md` ("the design") and `2026-12-14-liquid-settling-amendment-1-design.md` ("amendment 1"). Its evidence is under `tests/perf/liquids/settling/diagnosis/pump/` (`README.md` first).

**Where this plan fits:** In place on `feature/liquids`. Before B1 the controller commits the approved amendment, this plan and the records under `diagnosis/pump/` alone (`docs(liquids): settling amendment 2, its plan and the pump's records`); that commit is B1's base. The ledger is the settling plan's, `.superpowers/sdd/2026-11-23-liquid-settling/progress.md`; B1's brief, report and review go beside it as `task-B1-*`; rulings go on from R277. After B1 the settling plan goes on from the GPU exactness probe and its Task 15.

## Global Constraints

- **No law changes (C24).** No file under `src/` changes: `git diff --stat <base> -- src` is empty at every hand-back. No substance file (`data/substances/*.tres`) changes. `settling_gates.gd` and `settling_measure.gd` are not edited: no gate's threshold or reading changes.
- **GDScript only; never `@warning_ignore`**; a warning is fixed at its cause.
- **A Godot run must never abort the engine.** Every run under `-d` goes through `tests/godot_safe.sh`, runs expected to fail and mutant runs included. A run the wrapper calls INVALID or STOPPED is neither green nor a test "seen to fail". Never set `GODOT_SAFE` by hand.
- **Stopping processes** (the owner's rule, word for word): "Signal only a process that this session started. Everything else on this Mac (other terminal tabs, other Claude sessions, browsers, games, other runs) is not yours to stop. Never run `pkill` or `killall`, with any pattern or flags, and never `kill` a pid taken from a listing (`pgrep`, `ps`, `lsof`). Stop your own run by the pid it had when you started it (`kill $!` in the same command, or the literal pid), or with TaskStop for a background task. Give every run a time limit." When the hook refuses a command, do not rephrase it: hand back and say so.
- **No wait loop is left running at a hand-back** (ruling R202): a wait loop has a bound, prints "gave up" when it passes it, and never tests a pattern its own command line holds.
- **Probe processes:** at most eight at once (the owner, 2026-12-14), never more; a run of record carries no `-d`. A unit or integration run is one process. Before any Godot process, check that the probe lock is absent: `/private/tmp/claude-501/-Users-zholobov-src-gd-alchemy-proto/e6fe5d56-2f23-429b-9707-b2c5bddbdd7b/scratchpad/PROBE_OF_RECORD.lock`.
- **Git:** `project.godot` carries a line of the owner's editor and is never staged. Stage by the paths a step names; never `git add -A` or `git add .`; never `git stash`, `git checkout`, `git restore` or `git clean`; never push.
- **The records stay.** Nothing under `tests/perf/liquids/settling/diagnosis/` or `logs/record/` is edited; nothing under `diagnosis/` is run or loaded as project code. The report's text of 2026-12-20 stays as written and gains dated notes.
- **A figure that differs goes to the controller.** A pin, a row or a count that differs from this plan's figure is reported with its log and stops the step; it is not re-pinned in the task (amendment 2, acceptance 2).
- **Commit trailer:**
  ```
  Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV
  ```
- **Tiers** (the owner's rule of 2026-11-22): B1 is a normal task, its implementer and its one reviewer at Opus high; never the max effort; one agent at a time.

## Review Focus

- **A `--boundary` value that is neither `on` nor `off`** (`--boundary=yes`, `--boundary=`). The switch is now three-way, so a mistyped value would silently pick a form. It is refused with one line and exit status 2, as an unknown set is. Checked in Step 7.
- **A PASS that is not the acceptance.** H3, H4 and H5 judge the rows at rest alone, so they pass over a box that never slept. The acceptance is the count in their lines, `21 at rest`. Checked in Step 9.
- **The sink set must not change form by default.** A default run of a sink scene stays bare and gives the record's row; only `--boundary=on` gives it the boundary. Checked in Step 7 on `sink:1`.
- **A bare run of a box must still be the record's.** `--boundary=off` gives `width:16:Oil` the row of `logs/record/` but for its time field, with no `"boundary"` key, so the pump can be shown again. Checked in Step 7.
- **Names that are not boxes.** `width:vessel` is in the width set and takes no boundary from the switch (its form has one); no scene of another set takes one. Pinned by `scenes_width_boxes_relaid` (Step 2).

## What amendment 2 left to the plan, decided here (ruling R277)

1. **The one place that says which scenes take the boundary:** `SettlingScenes.takes_boundary(scene: String) -> bool`, true for the twenty boxes (`width:<w>:<liquid>`, `width:half:<w>`) and for nothing else.
2. **The switch:** the probe's `_boundary_mode: String`, `""` (unset: each set's own form), `"on"` (the sink set as well) or `"off"` (no bare twin takes one). The opening line's suffix is none, `, a boundary a tick` (as today) and `, no boundary`.
3. **The arm:** `tests/perf/liquids/settling/logs/record_width/`.
4. **The record's run is the controller's** (machine time, no agent waiting on it), as in amendment 1's plan. The implementer hands back after Step 8 and is resumed for Steps 10 to 13.
5. **The tests' form was run before this plan was written** (`diagnosis/pump/pincheck/`): twelve substeps by `run_substeps(0, SUBSTEPS)`, then the boundary, to the first tick whose twelve substeps were all skipped. It gives the amendment's pins on the committed tree, and on the two mutant copies the figures Step 5 expects. The two tests add about 30 s to the unit suite (now about 250 s); the box stays amendment 2's, since its pins are the probe's own rows.
6. **"Seen to fail first"** for tests of a behaviour no code change makes: each test is first run on the other's form (Step 3), which is amendment 2's first mutant, and the second is run against the walk's division switched off on a scratch copy (Step 5). On that copy the pair is run alone: the whole suite there meets script errors in the division's own tests and is no valid run.
7. **`scenes_width_boxes_relaid`** (`tests/unit/test_settling_measure.gd`) pins the boxes' caps by hand and is re-derived: C26 changes them.
8. **Two rows of `tests/COVERAGE.md`** are added beside the last liquids rows (the end of the section "6 Reproducibility"); the settling plan's Task 22 places them.

## File map

- `tests/perf/liquids/settling/settling_scenes.gd`: `takes_boundary`, the 90 boxes' cap, the header's forms and its `width` paragraph.
- `tests/perf/liquids/settling/settling_probe.gd`: the three-way switch, the boundary for the boxes, `live_rises`, the header.
- `tests/unit/test_settling_measure.gd`: `scenes_width_boxes_relaid` re-derived.
- `tests/unit/test_liquid_settle_scenes.gd`: `width_box_bare_keeps_lump_at_front`, `width_box_with_boundary_levels_to_wall`, their replay.
- `tests/COVERAGE.md`: two rows.
- `tests/perf/liquids/settling/logs/record_width/`: created by the controller's run (twenty logs, `queue.txt`, the vessel's log copied in, `gates.log`, `rows.md`).
- `tests/perf/liquids/settling/REPORT.md`; `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (6.11, 10.2, 12 item 2); `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md` (8.5).
- Not changed: `src/**`, `settling_gates.gd`, `settling_measure.gd`, `run_arm.sh` (its list already holds the twenty boxes).

---

### Task B1: The width boxes take the tick's boundary; finding 2 closed

**Files:**
- Modify: `tests/perf/liquids/settling/settling_scenes.gd` (header lines 21 to 37 and the `width` paragraph near line 96; `form` at 380; `ticks` at 464)
- Modify: `tests/perf/liquids/settling/settling_probe.gd` (header lines 28 to 34 and 49 to 58; 147 to 148; 177 to 179; 530; 603 to 616; 630 to 631; 771)
- Modify: `tests/unit/test_settling_measure.gd` (`_test_scenes_width_boxes_relaid`, line 860)
- Modify: `tests/unit/test_liquid_settle_scenes.gd` (constants after `EDGE_RUN`; `run_tests`; two tests and a replay at the end)
- Modify: `tests/COVERAGE.md`, `tests/perf/liquids/settling/REPORT.md`, the two design files above
- Create: `tests/perf/liquids/settling/logs/record_width/` (the controller, Step 9)

**Interfaces:**
- Consumes: `SettlingScenes.build_twin(scene: String) -> LiquidTwinSolver`; `LiquidTwinSolver.run_substeps(first: int, count: int)`, `.apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick: int)`, `.substeps_skipped() -> int`, `.live_count() -> int`, `.state_hash() -> int`; `SettlingMeasure.measure_state(s: LiquidState) -> Dictionary` (`largest_q`, `above_max`, `live`); the test file's own `_cell_amounts(s, 0)` and `_total(amounts)`.
- Produces: `SettlingScenes.takes_boundary(scene: String) -> bool`; the probe's `--boundary=on|off`; a row's `"live_rises"` beside `"boundary": 1` and `"live_falls"`.

#### Part 1 (the implementer)

- [ ] **Step 1: The base.** `git status --short` shows ` M project.godot` and nothing else. `godot --headless --import --path .` ends with no error line. The unit suite's base is the controller's gate of 2026-12-21 on this source: 1 031 run, 1 031 passed (the brief carries it; it is not run again here).

- [ ] **Step 2: The scene library's test, and a stub.** In `settling_scenes.gd`, after `form`, add the stub (so that the test fails as a test and not as a script error):

```gdscript
static func takes_boundary(scene: String) -> bool:
	## Whether the probe runs this scene's bare twin with the tick's
	## boundary after every twelfth substep (the header's forms;
	## amendment 2 of the design, C25).
	return false
```

In `test_settling_measure.gd` add beside `WIDTH_HALF` the caps, `const WIDTH_CAPS := {16: 400, 33: 400, 64: 800, 90: 1600}`, and in `_test_scenes_width_boxes_relaid`:

  - for each width `w` and each of its five names (`width:<w>:Water`, `:Oil`, `:Acid`, `:Mercury`, `width:half:<w>`): `SettlingScenes.form(name) == SettlingScenes.FORM_TWIN`, `SettlingScenes.ticks(name) == WIDTH_CAPS[w]` and `SettlingScenes.takes_boundary(name)`, each miss appended to `wrong` with the name and what was read (this replaces the line that reads `400 if w <= 33 else 800` for the half box alone);
  - over every scene of every set (`SettlingScenes.SETS`, `SettlingScenes.names`), the names for which `takes_boundary` is true, sorted, equal the twenty names above, sorted (so `width:vessel` and every scene of another set take none); a difference is appended to `wrong` with both lists.

The comment's derivation gains: the caps are 400 ticks at 16 and 33 columns, 800 at 64 and 1 600 at 90 (amendment 2, C26: with the boundary the 90 box of oil is first asleep at tick 1 291 and a rest is a sleep held 20 ticks, so a cap of 800 would cut it); the twenty boxes take the tick's boundary and no other scene does (C25: `width:vessel` is a FORM_TICK scene, whose form has the boundary). Its "Break" sentence gains: a box that takes no boundary, a scene of another set that takes one, the 90 boxes cut at 800. (Not run alone: Step 3's run shows it fail.)

- [ ] **Step 3: The two tests of the cause, each first on the other's form.** In `test_liquid_settle_scenes.gd`, after `EDGE_RUN`:

```gdscript
## The film's front (amendment 2 of the design, 2026-12-21, C27): the
## settling probe's box width:16:Oil, the ticks it has to fall asleep in,
## the amount laid (22 cells), and the replay's pins bare and with the
## boundary: [the first tick whose twelve substeps were all skipped, the
## hash there, the columns of the film's row that hold liquid, the
## largest live particle, the live particles above SIZE_MAX_Q, the live
## count]. The pins are the probe's own rows for this box: bare, tests/
## perf/liquids/settling/logs/record/width__width_16_Oil.log; with the
## boundary, logs/record_width/ (first measured in diagnosis/pump/).
const FRONT_SCENE := "width:16:Oil"
const FRONT_WIDTH := 16
const FRONT_TICKS := 100
const FRONT_TOTAL := 22 * FixedMath.FRAC_ONE
const FRONT_BARE: Array[int] = [63, 1915649483234027728, 15, 410_258, 2, 176]
const FRONT_BOUNDARY: Array[int] = [67, 1433972325552695852, 16, 131_072, 0, 199]
```

The replay, `static func front_box(with_boundary: bool) -> Dictionary`: build `FRONT_SCENE`; read `laid`, the sum of `_cell_amounts(s, 0)`; then for `tick` from 1 to `FRONT_TICKS`: note `solver.substeps_skipped()`, `solver.run_substeps(0, SUBSTEPS)`, and with `with_boundary` then `solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)` (no edit, an empty `Array[Dictionary]` of spawns, the spigot as the state holds it, the tick's index: the probe's own call); stop after the first tick whose twelve substeps were all skipped (the skipped count rose by `SUBSTEPS`), its boundary applied. Return `"laid"`, `"total"` (the sum of the cell amounts at the end), `"film"` (the amounts of the cells `(1..FRONT_WIDTH, SettlingScenes.WIDTH_ROWS - 1)`, a `PackedInt64Array` of 16) and `"figures"`, an `Array[int]` of `[that tick or -1, solver.state_hash(), the count of film cells above 0, m["largest_q"], m["above_max"], m["live"]]` with `m` from `SettlingMeasure.measure_state(s)`.

The two tests, each with its derivation as its comment and added to `run_tests`. **Written first with the forms swapped** (`front_box(true)` in the bare test, `front_box(false)` in the other):

```gdscript
static func _test_width_box_bare_keeps_lump_at_front() -> Dictionary:
	var row := front_box(false)
	var figures: Array[int] = row["figures"]
	var film: PackedInt64Array = row["film"]
	var ok := row["laid"] == FRONT_TOTAL and row["total"] == FRONT_TOTAL and figures == FRONT_BARE and film[FRONT_WIDTH - 1] == 0
	var msg := ("expected %d q laid and kept, [first tick asleep, hash, film columns reached, largest particle, above SIZE_MAX_Q, live] = %s "
		+ "and the column at the far wall dry; got laid %d, kept %d, %s, the film's row %s") % [FRONT_TOTAL, str(FRONT_BARE), row["laid"],
		row["total"], str(figures), str(film)]
	return H.result("width_box_bare_keeps_lump_at_front", ok, msg)


static func _test_width_box_with_boundary_levels_to_wall() -> Dictionary:
	var row := front_box(true)
	var figures: Array[int] = row["figures"]
	var film: PackedInt64Array = row["film"]
	var ok := row["laid"] == FRONT_TOTAL and row["total"] == FRONT_TOTAL and figures == FRONT_BOUNDARY and film[FRONT_WIDTH - 1] > 0
	var msg := ("expected %d q laid and kept, [first tick asleep, hash, film columns reached, largest particle, above SIZE_MAX_Q, live] = %s "
		+ "and liquid in the column at the far wall; got laid %d, kept %d, %s, the film's row %s") % [FRONT_TOTAL, str(FRONT_BOUNDARY),
		row["laid"], row["total"], str(figures), str(film)]
	return H.result("width_box_with_boundary_levels_to_wall", ok, msg)
```

(The typing of `figures` and `film` may be adjusted to what the analyzer accepts without a warning; no assertion changes.) What the comments derive and say:

  - **Both:** the box is an 18 by 6 grid, a wall ring round 16 columns by 4 rows; the floor row (y = 4) is full, 16 cells; the row above (y = 3) is laid with three eighths a column, 3 * 16 = 48 eighths, as 6 whole cells at x = 1 to 6; 22 cells, 22 * 1 048 576 = 23 068 672 q, in 176 particles of an eighth (131 072 q), at rest. The film runs to the right by shares, and shares make sizes drift (the design's 6.11). The tick, the hash, the largest particle and the live count are replay pins, the probe's rows named at the constants; the amount and the reach are counted from the layout.
  - **Bare:** no boundary runs, so nothing merges or divides and the live count stays 176. The film stops one column short of the far wall behind a lone particle of 410 258 q (0.39 of a cell), with 2 particles above `SIZE_MAX_Q` (262 144 q), and the box sleeps so at tick 63. (Corrected on 2026-12-22, after the task's review, ruling R281: the particle at the front, in cell (15, 3), is a lone one of 406 517 q; the largest, 410 258 q, stands alone two columns back in (13, 3); `diagnosis/pump/pincheck/front_check.log`. The test's comment and the coverage row were put right in the task's fix round; the same round labels the bare reach of 15 columns and the count above `SIZE_MAX_Q` as replay pins, not counts from the layout.) This is the form the game never runs: `LiquidBridge.apply` gives every tick its boundary. In wider boxes of this form the front pumps a floor particle over a cell face and back (33 columns to tick 1 260, 90 columns for ever: the report's finding 2). Break: a boundary run in this replay (the figures become the other test's).
  - **With the boundary:** after every twelfth substep the twin's `apply`, whose walk divides a particle above `SIZE_MAX_Q`, and one above an eighth in a cell that holds fewer than four (6.11). The film reaches the wall, 16 of 16 columns, no particle above `SIZE_MAX_Q`, the largest 131 072 q, 199 live, asleep at tick 67. Break: the boundary's call removed, or the walk's division switched off (every pin becomes the bare test's, measured: `diagnosis/pump/pincheck/pin_check_mutant_b.log`). Not a miss: with only the clause in force switched off (a particle above `SIZE_MAX_Q` still divides) the film still reaches the wall with none above `SIZE_MAX_Q`, at tick 72 with the largest 195 179 q and 187 live (`pin_check_mutant_a.log`); the reach and the count above `SIZE_MAX_Q` are the pins that say what the boundary is for.
  - Why a divided front runs on is read from the laws and not traced (amendment 2, section 2's last paragraph); the comments say the outcome is pinned and not the reading.

Run: `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd`
Expected: `godot_safe: no script error`, no warning line, `Total: 1033  Passed: 1030  Failed: 3`. The three: `scenes_width_boxes_relaid` (the boxes take no boundary; the 90 boxes read 800), `width_box_bare_keeps_lump_at_front` (got `[67, 1433972325552695852, 16, 131072, 0, 199]`), `width_box_with_boundary_levels_to_wall` (got `[63, 1915649483234027728, 15, 410258, 2, 176]`). Any other failing name stops the task.

- [ ] **Step 4: Make them pass.** In `settling_scenes.gd`: `takes_boundary` returns `scene.begins_with("width:") and scene != "width:vessel"`; in `ticks`, the boxes' line becomes 400 to 33 columns, 800 to 64, 1 600 above. Its header: the FORM_TWIN paragraph says that the width boxes take the tick's boundary after every twelfth substep (`takes_boundary`; amendment 2, C25, which amends ruling R193 for these boxes alone, since a bare twin keeps what the boundary's walk would divide) and that the others stay bare; the `width` paragraph's caps read 400, 400, 800 and 1 600 (C26). In `test_liquid_settle_scenes.gd`: the two calls put right (`front_box(false)` bare, `front_box(true)` with the boundary), and the file's header gains a sentence that the pair runs the probe's FORM_TWIN order, the substeps and then the boundary.

Run: the unit suite as in Step 3.
Expected: `no script error`, no warning line, `Total: 1033  Passed: 1033  Failed: 0`.

- [ ] **Step 5: The mutant, on a scratch copy.** In the scratch directory the brief names: `git archive HEAD | tar -x -C <copy>`; copy the tree's three changed files over it (`settling_scenes.gd`, `test_settling_measure.gd`, `test_liquid_settle_scenes.gd`); in the copy's `src/liquids/twin/stage_merge_split.gd` replace the one line

```gdscript
		if amount > LiquidConstants.SIZE_MAX_Q or (amount > LiquidConstants.SPAWN_AMOUNT_Q and count + made < SPLIT_BELOW):
```

by `		if amount > 4 * FixedMath.FRAC_ONE:` (no particle divides; the walk's mend, merge and compaction still run); `godot --headless --import --path <copy>`. The pair is then run alone, by a runner written into the copy's root (`pair.gd`, in the copy only):

```gdscript
extends SceneTree


func _init() -> void:
	for r: Dictionary in [TestLiquidSettleScenes._test_width_box_bare_keeps_lump_at_front(),
			TestLiquidSettleScenes._test_width_box_with_boundary_levels_to_wall()]:
		print("  [%s] %s — %s" % ["PASS" if r["pass"] else "FAIL", r["name"], r["msg"]])
	quit(0)
```

Run: `<copy>/tests/godot_safe.sh --path <copy> --headless -d --script pair.gd`
Expected: `godot_safe: no script error`; `[PASS] width_box_bare_keeps_lump_at_front`; `[FAIL] width_box_with_boundary_levels_to_wall` with got `[63, 1915649483234027728, 15, 410258, 2, 176]` and the column at the far wall dry: every pin moved. The whole suite is not run on the copy: with the division off it is not a valid run (measured on 2026-12-21, `diagnosis/pump/pincheck/unit_suite_mutant_b.log`: 51 tests fail, the division's own among them, and 33 lines are script errors of tests that read a particle the split never made, so the wrapper calls the run invalid). The tree itself is not touched: `git diff --stat HEAD -- src` is empty.

- [ ] **Step 6: The probe.** In `settling_probe.gd`:

  - `_boundary` becomes `var _boundary_mode := ""`. In `_init`, with the other refusals and before the opening line: a `--boundary` that is given and is not `on` or `off` prints `settling_probe: --boundary takes on or off, not '<value>'` and quits with 2. The opening line's suffix: none unset, `, a boundary a tick` for `on`, `, no boundary` for `off`.
  - `func _with_boundary(scene: String, sink: bool) -> bool`: false when the mode is `off`; else `SettlingScenes.takes_boundary(scene) or (sink and _boundary_mode == "on")`.
  - In the FORM_TWIN run: `var bounded := _with_boundary(scene, sink)` and `var live_rises := 0` beside `live_falls`; the block at the tick's end becomes

```gdscript
		if bounded:
			# The boundary a tick (the header): the walk acts on the pool.
			var live_before := solver.live_count()
			solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)
			if solver.live_count() < live_before:
				live_falls += 1
			if solver.live_count() > live_before:
				live_rises += 1
			if sink:
				# The tracer is followed by its substance and kind from
				# here (the compaction renumbers the particles).
				prev.clear()
				for i in range(s.live):
					if (s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub
							and s.particle(i, LiquidConstants.W_KIND) == kind):
						prev[i] = s.cell_of_particle(i) / s.width
				tally.watched = _lowest_of(s, sub, kind)
```

    and the row's merge reads `if bounded: row.merge({"boundary": 1, "live_falls": live_falls, "live_rises": live_rises})`. The scene line's list of extra keys gains `"live_rises"` after `"live_falls"`.
  - The header: the `--boundary` paragraph says the three values (unset: each set's own form, the width boxes with the boundary and the sink set bare; `on`: the sink set as well, its tracer then followed by substance and kind; `off`: no bare twin takes one, the form of the record of 2026-12-20 and the way to see the film-front pump again); the FORM_TWIN paragraph says which scenes take the boundary (`SettlingScenes.takes_boundary`) and that a bare twin is a measuring form that keeps what the boundary's walk would divide, so a new bare scene with a film's front and a long share tail may pump as the boxes did (amendment 2, risk 43); the row's `live_rises` is named beside `live_falls` (the boundaries at which the live count rose: the division at work).

- [ ] **Step 7: The probe's checks**, each into the scratch directory (`SETTLING_DIR=<scratch>/smoke`), no `-d`, `< /dev/null`. A ROW line is read with `grep '^ROW' <log> | grep -oE '"(first_sleep|hash|rest|ticks_run|fixed|wakes|books|boundary|live_rises|live_falls)": -?[0-9]+'`.

  1. `SETTLING_JOBS=2 SETTLING_TIMEOUT=600 tests/perf/liquids/settling/run_arm.sh own width@width:16:Oil sink@sink:1`. Expected: `done` twice, `0 job(s) cut`. The box: `"books": 0`, `"boundary": 1`, `"first_sleep": 67`, `"fixed": 1`, `"hash": 1433972325552695852`, `"live_falls": 0`, `"live_rises": 12`, `"rest": 67`, `"ticks_run": 87`, `"wakes": 0`. The sink scene: no `"boundary"`, and its `"hash"` and `"first_sleep"` equal those of `tests/perf/liquids/settling/logs/record/sink__sink_1.log`.
  2. `SETTLING_JOBS=2 SETTLING_TIMEOUT=600 tests/perf/liquids/settling/run_arm.sh off --boundary=off width@width:16:Oil`. Expected: `"first_sleep": 63`, `"hash": 1915649483234027728`, no `"boundary"`; and the ROW line equals the one of `logs/record/width__width_16_Oil.log` once `"ms": <n>` is cut from both (`diff` of the two lines after `sed -E 's/"ms": [0-9]+//'` is empty).
  3. `SETTLING_JOBS=2 SETTLING_TIMEOUT=600 tests/perf/liquids/settling/run_arm.sh on --boundary=on sink@sink:1`. Expected: `done`; the ROW holds `"boundary": 1`, `"live_falls"` and `"live_rises"`; the log's first `===` line ends `, a boundary a tick ===`.
  4. `timeout 120 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=width --scene=width:16:Oil --boundary=maybe < /dev/null; echo "status $?"`. Expected: the line `settling_probe: --boundary takes on or off, not 'maybe'` and `status 2`.
  5. No log of the three arms holds a line with `SCRIPT ERROR`, `ERROR:` or `WARNING`.

- [ ] **Step 8: The coverage rows, the gate, the commit, the hand-back.** In `tests/COVERAGE.md`, after the last row of the section "6 Reproducibility" (the liquids rows of 2026-12-21), two rows in the table's form, spec `settling 6.11 / amendment 2, C27`, status `pinned`: the bare box (no boundary: asleep at tick 63 with the film one column short of the far wall, a particle of 410 258 q at its front (wrong: see the correction of 2026-12-22 in Step 3), 2 above `SIZE_MAX_Q`, 176 live as laid) for `width_box_bare_keeps_lump_at_front`, and the box with the boundary (asleep at tick 67, 16 of 16 columns, the largest 131 072 q, none above `SIZE_MAX_Q`, 199 live; fails on every pin with the walk's division off) for `width_box_with_boundary_levels_to_wall`, both of `test_liquid_settle_scenes.gd`.

Run: `godot --headless --import --path .`; the unit suite as in Step 3; `tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd`.
Expected: the import with no error line; `no script error`, no warning line, `Total: 1033  Passed: 1033  Failed: 0`; the integration runner 11 run, 1 passed, 0 failed, 10 skipped, `no script error`. `git diff --stat HEAD -- src` empty.

```bash
git add tests/perf/liquids/settling/settling_scenes.gd tests/perf/liquids/settling/settling_probe.gd \
  tests/unit/test_settling_measure.gd tests/unit/test_liquid_settle_scenes.gd tests/COVERAGE.md
git commit -m "test(liquids): the settling probe's width boxes take the tick's boundary; two tests hold the film front's cause"
```

(with the trailer). Write the report so far to the report file and hand back with the status `PART_1_DONE`, the commit, the suite's totals and the pair's two lines on the mutant copy.

#### The record (the controller)

- [ ] **Step 9: The twenty boxes on the tree.** The lock absent; no other Godot process of this session running. In the background, under its bound:

```bash
SETTLING_JOBS=7 SETTLING_TIMEOUT=5400 timeout 6000 tests/perf/liquids/settling/run_arm.sh record_width \
  width@width:90:Oil width@width:90:Acid width@width:90:Water width@width:half:90 \
  width@width:64:Oil width@width:64:Acid width@width:64:Water width@width:half:64 \
  width@width:90:Mercury width@width:64:Mercury \
  width@width:33:Oil width@width:33:Acid width@width:33:Water width@width:half:33 width@width:33:Mercury \
  width@width:16:Oil width@width:16:Acid width@width:16:Water width@width:half:16 width@width:16:Mercury < /dev/null
```

Expected (the rehearsal took 27 minutes): `arm record_width: queue empty, 0 job(s) cut`; twenty logs, each with the probe's closing line; `queue.txt` with status 0 twenty times; no line of any log with `SCRIPT ERROR`, `ERROR:` or `WARNING`. Then:

  - copy `diagnosis/a7/task-A7-remedy-logs/record_a/width__width_vessel.log` into `logs/record_width/` (the vessel is not run again: C28);
  - `godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=tests/perf/liquids/settling/logs/record_width < /dev/null > tests/perf/liquids/settling/logs/record_width/gates.log`. Expected: the five lines `GATE H1 width: PASS`, `GATE H2 width: PASS (... script errors in the set's log: 0)`, `GATE H3 width: PASS (21 at rest, ...)`, `GATE H4 width: PASS (21 at rest, ...)`, `GATE H5 width: PASS (21 at rest, ...)`;
  - the rows as a table, `logs/record_width/rows.md`, by the controller's reader (`diagnosis/pump/rehearsal/rows.py logs/record_width logs/record`), and held to the rehearsal's (`diagnosis/pump/rehearsal/rows.md`): for each of the twenty boxes the first sleep, the rest, `fixed` 1, `wakes` 0, `books` 0, every column reached, none above `SIZE_MAX_Q`, `live_falls` 0 and the end hash are the rehearsal's. A row that differs stops the plan here and goes to the owner with its log;
  - the count of Godot crash reports in `~/Library/Logs/DiagnosticReports/` is as before the run.

#### Part 2 (the implementer, resumed)

- [ ] **Step 10: The report.** In `tests/perf/liquids/settling/REPORT.md`, every figure read from `logs/record_width/` (`rows.md`, `gates.log`, `queue.txt`) and from the records it names, none from this plan:

  - **A new section at the end of the file**, `## The width boxes as the game runs a tick: finding 2 closed (<the run's date>)`, holding: what changed in the probe and why (C25, C26; the three values of `--boundary`); the command, the commit the run was made on, the queue's start and end and the longest jobs; a table of the twenty boxes (first tick asleep bare, from the record of 2026-12-20, and with the boundary; at rest from; ticks run; columns of the film's row reached; above `SIZE_MAX_Q`; largest particle; spread; live; boundaries at which the live count rose; end hash); the five gate lines as `gates.log` gives them, with the sentence that the vessel's row is the copy of `record_a`'s and why it was not run again; **finding 2 closed, with its cause**: the pump needs a lump above a quarter of a cell at a film's front, which only a bare twin keeps, and the boundary's division, which the game runs every tick, removes it (amendment 2, section 2, items 2, 3, 5 and 8, each with its record under `diagnosis/pump/`); the two unit tests by name; what the closure does not show (amendment 2's risks 39 to 43, among them that the device's boundary now carries the film's rest and that a wide film is long awake); that the other 141 rows of the record were not run again, no file under `src/` having changed, and that the count of gate lines stays 109.
  - **Dated notes, the text of 2026-12-20 left as written:** a last bullet in "At a glance" (finding 2 closed on that date, how, and where); a paragraph "Closed (<date>)" at the end of "#### 2. A film's front can pump ..."; a sentence under the table of "The rows that end never asleep" (with the boundary the four width rows of classes (b) and (c) are at rest, at their ticks); a sentence at the end of "The re-laid width boxes" pointing to the new section; a note on the last bullet of "What the record does not show"; in "How a scene is run" a dated sentence on the FORM_TWIN bullet (the width boxes take the boundary after every twelfth substep; `--boundary=off` runs them bare); and in "The command" a dated sentence naming `--boundary=on|off` and what each gives.

- [ ] **Step 11: Where rest is promised (C29).** Each as a dated paragraph or sentence in the document's own manner ("Amended 2026-12-21 (amendment 2, ...)"), nothing above it rewritten:

  - **The design, 6.11**, after its last bullet: "Amended 2026-12-21 (amendment 2, `2026-12-21-liquid-settling-amendment-2-design.md`, C29; its records are under `tests/perf/liquids/settling/diagnosis/pump/`): this design's claims of rest are claims about the solver as the game runs it, twelve substeps and then the tick boundary, whose walk holds the particle sizes by the rule above. A bare twin, stepped with no boundary, is a measuring form: it keeps what the boundary would have divided, and what it shows of rest is the form's as well as the laws'. Measured: in a bare box a film's front ends in a lone particle above a quarter of a cell and stops short of the wall, and in two boxes it pumps a floor particle over a cell face and back (the second open finding of the run of record of 2026-12-20); with the boundary every box levels to the wall and sleeps, and the division above `SIZE_MAX_Q` alone is enough. So a set whose reading is rest after a long levelling by shares runs with the boundary; the width boxes do from this day (section 10.2)."
  - **The design, 10.2**, after the list of the sets: a paragraph saying that the probe runs a scene either as the sandbox runs a tick or as a bare twin (`SettlingScenes`' header names each set's form), that the width boxes of risk 2 take the tick boundary after every twelfth substep from this day (amendment 2, C25), with caps of 400 ticks at 16 and 33 columns, 800 at 64 and 1 600 at 90 (C26), and that 6.11's amendment of the same day says why.
  - **The design, 12, item 2**, at its end: a sentence that the boxes are measured with the tick boundary, with water's and oil's first ticks asleep at the four widths as `logs/record_width/rows.md` gives them, and a pointer to the report's new section.
  - **Amendment 1, 8.5**, at its end: a sentence that the boxes are measured with the tick boundary and the 90 boxes run to 1 600 ticks (amendment 2, C25 and C26), that the scratch figures above are a bare twin's, and the four ticks at which the boxes at half a cell are at rest with the boundary, from `rows.md`.

- [ ] **Step 12: The last gate.** `godot --headless --import --path .`; the unit suite; the integration runner (the commands of Step 8).
Expected: as in Step 8: 1 033 run, 1 033 passed, no script error, no warning; 11 run, 1 passed, 10 skipped. `git diff --stat <base> -- src` empty. `git status --short` shows ` M project.godot` and the files of this part.

- [ ] **Step 13: Commit.**

```bash
git add tests/perf/liquids/settling/logs/record_width tests/perf/liquids/settling/REPORT.md \
  docs/superpowers/specs/2026-11-23-liquid-settling-design.md docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md
git commit -m "docs(liquids): the width boxes' record with the tick's boundary; the film-front pump closed with its cause"
```

(with the trailer). The report file gains part 2; hand back `DONE` with both commits, the suite's totals and any concern.

## Acceptance, by step

| amendment 2, section 5 | where |
| --- | --- |
| 1. `git diff --stat HEAD -- src` empty | Steps 5, 8, 12; the reviewer |
| 2. the twenty rows at rest on the rehearsal's ticks and hashes | Step 9 |
| 3. H1 to H5 pass over 21 rows, 21 at rest | Step 9 |
| 4. `--boundary=off` gives the record's bare row | Step 7, check 2 |
| 5. the suite at 1 033, each new test seen to fail, the mutants | Steps 3, 4, 5, 8, 12 |

## After B1 (the controller)

The task's one review (Opus high) over both commits. Then: `Task B1: complete` in the ledger; `carry-forward.md` gains amendment 2's risk 41 (the device tasks' parity runs take a width box with its boundaries) and the two coverage rows for Task 22; the scratch copies of the round are removed. The settling plan goes on: the GPU exactness probe and the ten windowed integration tests on Godot 4.8, then Task 15.
