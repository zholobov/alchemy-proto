# Task B1 report: part 1 (Steps 1 to 8)

Implementer: Opus 5.5, 2026-12-22. Base 1625393. Commit c5837b3
`test(liquids): the settling probe's width boxes take the tick's boundary; two tests hold the film front's cause`.
Status: PART_1_DONE. Steps 9 to 13 not done (the controller's run, then part 2).

Scratch: `/private/tmp/claude-501/s/920716249564/scratchpad/b1` (every log named below is there).

## What was implemented, file by file

- `tests/perf/liquids/settling/settling_scenes.gd`
  - `static func takes_boundary(scene: String) -> bool`: `scene.begins_with("width:") and scene != "width:vessel"` (the twenty boxes), after `form`.
  - `ticks`: the boxes' line is now 400 to 33 columns, 800 to 64, 1600 above (`var w := _box_width(p)`; `400 if w <= 33 else (800 if w <= 64 else 1600)`).
  - Header: the FORM_TWIN paragraph says the twenty width boxes take the tick's boundary after every twelfth substep (`takes_boundary`; amendment 2, C25, amending R193 for these boxes alone: a bare twin keeps what the boundary's walk would divide, and a film's front kept so pumps, a form the game never runs), every other FORM_TWIN scene bare. The `width` paragraph's caps read 400 at 16 and 33, 800 at 64, 1 600 at 90 (C26, with the 90 oil box's first sleep at tick 1 291 as the reason).
- `tests/perf/liquids/settling/settling_probe.gd`
  - `_boundary` is now `var _boundary_mode := ""`. In `_init`, after the set and scene refusals and before the opening line: a given `--boundary` that is not `on` or `off` prints `settling_probe: --boundary takes on or off, not '<value>'` and quits with 2 (`--boundary=` included). The opening line's suffix: none unset, `, a boundary a tick` for on, `, no boundary` for off.
  - `func _with_boundary(scene: String, sink: bool) -> bool`: false under off; else `SettlingScenes.takes_boundary(scene) or (sink and _boundary_mode == "on")`.
  - FORM_TWIN run: `var bounded := _with_boundary(scene, sink)`, `var live_rises := 0`; the tick's end block is the brief's verbatim (boundary for any bounded scene, `live_falls` / `live_rises`, the tracer's re-reading only for a sink). The row's merge is `if bounded: row.merge({"boundary": 1, "live_falls": live_falls, "live_rises": live_rises})`. The scene line's extra keys gain `"live_rises"` after `"live_falls"`.
  - Header: the usage line gains `[--boundary=on|off]`; the `--boundary` paragraph gives the three values (unset: each set's own form, the boxes with a boundary and the sink set bare; on: the sink set as well, its tracer followed by substance and kind; off: no bare twin takes one, the record of 2026-12-20's form and the way to see the pump again; any other value refused with status 2); the FORM_TWIN paragraph says which scenes take the boundary (`SettlingScenes.takes_boundary`), that a bare twin is a measuring form that keeps what the walk would divide so a new bare scene with a film's front may pump (risk 43), and names `"boundary"`, `"live_falls"` and `"live_rises"` (the division at work).
  - A side effect worth naming: before, `--boundary=on` on a non-sink FORM_TWIN set merged `"boundary": 1` into its row though no boundary ran there; now the key is written only where a boundary ran.
- `tests/unit/test_settling_measure.gd`: `const WIDTH_CAPS := {16: 400, 33: 400, 64: 800, 90: 1600}` beside `WIDTH_HALF`; `_test_scenes_width_boxes_relaid` now checks, for each of the twenty boxes, FORM_TWIN, `ticks == WIDTH_CAPS[w]` and `takes_boundary`, each miss appended with what was read (the old half-box-only `400 if w <= 33 else 800` line is gone), and that the sorted names of every set for which `takes_boundary` is true equal the twenty, sorted. The comment's derivation and Break sentence gain the caps (C26), the twenty-and-no-other rule (C25, the vessel a FORM_TICK scene) and the three new breaks.
- `tests/unit/test_liquid_settle_scenes.gd`: the constants after `EDGE_RUN` verbatim (`FRONT_SCENE`, `FRONT_WIDTH`, `FRONT_TICKS`, `FRONT_TOTAL`, `FRONT_BARE`, `FRONT_BOUNDARY`); `static func front_box(with_boundary: bool) -> Dictionary` as the brief describes; `_test_width_box_bare_keeps_lump_at_front` and `_test_width_box_with_boundary_levels_to_wall`, added to `run_tests`, with the derivations the brief lists; the file header gains a sentence that the pair runs the probe's FORM_TWIN order, the substeps and then the boundary.
  - Adjustments the brief allowed ("typing ... may be adjusted"): `var ok: bool =` in place of `var ok :=` (the right side has Variant operands); the local `film` renamed `film_row` in `front_box` and both tests, because `film` shadows the file's existing `static func film(...)` (line 515) and the analyzer warned (see Step 3). No assertion changed.
- `tests/COVERAGE.md`: two rows after the last row of "6 Reproducibility", spec `settling 6.11 / amendment 2, C27`, status `pinned`, one per test.

## TDD evidence

### Step 3, red (the two tests swapped, the stub in place)

Command: `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null > <scratch>/unit_step3b.log 2>&1`

The first red run (`unit_step3.log`) gave the expected totals and the three expected failures, but also three analyzer warnings: `The local variable "film" is shadowing an already-declared function at line 515`. I renamed the local to `film_row` and ran the red run again (`unit_step3b.log`), which is the run of record for this step:

- `Total: 1033  Passed: 1030  Failed: 3`, no `SCRIPT ERROR`, no `WARNING`.
- `[FAIL] scenes_width_boxes_relaid` with `"width:16:Water: form 1 ticks 400 boundary false"` ... `"width:90:Oil: form 1 ticks 800 boundary false"` ... and `the scenes that take the boundary [], expected [...]`.
- `[FAIL] width_box_bare_keeps_lump_at_front`: got laid 23068672, kept 23068672, `[67, 1433972325552695852, 16, 131072, 0, 199]`.
- `[FAIL] width_box_with_boundary_levels_to_wall`: got laid 23068672, kept 23068672, `[63, 1915649483234027728, 15, 410258, 2, 176]`.
- Wrapper: `godot_safe: no script error (Godot's exit status 1).`

The stub was written `takes_boundary(_scene: String)` for the red run: with `scene` unused the analyzer would have warned (UNUSED_PARAMETER) and the red run would not have been warning-free. Step 4 gives the parameter its name back.

### Step 4, green

`unit_step4.log`: `Total: 1033  Passed: 1033  Failed: 0`, no `SCRIPT ERROR`, no `WARNING`; `godot_safe: no script error (Godot's exit status 0).`

### Step 5, the mutant copy

`git archive HEAD | tar -x -C <scratch>/mutant`; the tree's three changed files copied over; in the copy's `src/liquids/twin/stage_merge_split.gd` line 334 replaced by `		if amount > 4 * FixedMath.FRAC_ONE:` (the diff against HEAD is that one line); `godot --headless --import --path <copy>` (status 0, no error line); `pair.gd` written into the copy's root as the brief gives it.

Run: `<copy>/tests/godot_safe.sh --path <copy> --headless -d --script pair.gd` (log `mutant_pair.log`):

- `[PASS] width_box_bare_keeps_lump_at_front`
- `[FAIL] width_box_with_boundary_levels_to_wall` — got laid 23068672, kept 23068672, `[63, 1915649483234027728, 15, 410258, 2, 176]`, the film's row ending `..., 406517, 0]` (the column at the far wall dry): every pin moved.
- Wrapper: `godot_safe: no script error (Godot's exit status 0).`
- One analyzer line in that log, from the mutant itself: `WARNING: The parameter "count" is never used in the function "_split()"` (the replaced condition was the only reader of `count`). It is the copy's, not the tree's.

`git diff --stat HEAD -- src` on the tree: empty.

## Step 7, the probe's checks (no `-d`, `< /dev/null`, `SETTLING_DIR=<scratch>/smoke`)

1. `SETTLING_JOBS=2 SETTLING_TIMEOUT=600 tests/perf/liquids/settling/run_arm.sh own width@width:16:Oil sink@sink:1`: `done` twice, `arm own: queue empty, 0 job(s) cut`. The box: `"books": 0 "boundary": 1 "first_sleep": 67 "fixed": 1 "hash": 1433972325552695852 "live_falls": 0 "live_rises": 12 "rest": 67 "ticks_run": 87 "wakes": 0`, all as the brief expects. sink:1: no `"boundary"`; `"hash": 2388894800219281962`, `"first_sleep": 8`, the same as `logs/record/sink__sink_1.log` (and the rest of its read keys equal too).
2. `... run_arm.sh off --boundary=off width@width:16:Oil`: `"first_sleep": 63`, `"hash": 1915649483234027728`, no `"boundary"` anywhere in the log; the ROW line with `"ms": <n>` cut equals the record's (`diff` of `smoke/off_row.txt` and `smoke/record_row.txt` empty). Opening line `=== settling probe: set width, 1 scenes, no boundary ===`.
3. `... run_arm.sh on --boundary=on sink@sink:1`: `done`; the ROW holds `"boundary": 1`, `"live_falls": 0`, `"live_rises": 0`; the first `===` line is `=== settling probe: set sink, 1 scenes, a boundary a tick ===`.
4. `timeout 120 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=width --scene=width:16:Oil --boundary=maybe < /dev/null`: `settling_probe: --boundary takes on or off, not 'maybe'`, `status 2`. The same with `--boundary=` (the Review Focus case): `settling_probe: --boundary takes on or off, not ''`, `status 2` (`smoke/refuse_maybe.log`, `smoke/refuse_empty.log`).
5. No line with `SCRIPT ERROR`, `ERROR:` or `WARNING` in any log of the three arms or the two refusals. The queue files hold status 0 four times. Nothing was written under the repo's `tests/perf/liquids/settling/logs/`.

## Step 8, the gate

- `godot --headless --import --path .`: status 0, no error or warning line (`import_step8.log`).
- Unit suite (`unit_step8.log`): `Total: 1033  Passed: 1033  Failed: 0`, no `SCRIPT ERROR`, no `WARNING`, `godot_safe: no script error (Godot's exit status 0).`
- Integration runner (`integration_step8.log`): `Total: 11  Passed: 1  Failed: 0  Skipped: 10`, `godot_safe: no script error (Godot's exit status 0).`
- `git diff --stat 1625393 -- src`: empty.
- No Godot crash report in `~/Library/Logs/DiagnosticReports/` since Dec 16.

## The commit

c5837b3, the five paths only (`tests/COVERAGE.md`, `settling_probe.gd`, `settling_scenes.gd`, `test_liquid_settle_scenes.gd`, `test_settling_measure.gd`; 256 insertions, 36 deletions). `project.godot` not staged; `git status --short` shows ` M project.godot` alone after it.

Trailer: the constraints file gives `Co-Authored-By: Claude Fable 5.2`, but this task was implemented by Opus 5.5, so the commit carries `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` with the given `Claude-Session` line. If the ledger wants the file's line word for word, the controller can amend the message.

## Processes

None stopped. Every Godot run was in the foreground or a background command of this session that ended by itself; no wait loop is left running. At most two probe processes at once (Step 7, check 1); no probe run and suite run together. The probe lock was checked absent before every Godot run.

## Self-review and concerns

- Review Focus: a bad `--boundary` (`maybe`, empty) is refused with one line and status 2; the sink set stays bare by default (check 1); `--boundary=off` gives the record's bare row but for `ms` (check 2); `takes_boundary` is true for the twenty boxes alone, held over every set by `scenes_width_boxes_relaid`.
- Deviations from the brief's text, none changing an assertion: the stub's `_scene` parameter (red run only); `film` -> `film_row` (shadowing warning); `var ok: bool =`; the trailer's model line; the probe's usage line gains `[--boundary=on|off]`.
- The first red run (`unit_step3.log`) had the three shadowing warnings. It is superseded by `unit_step3b.log`, kept for the record.
- No figure differed from the brief's anywhere.
- Mutant copy left at `<scratch>/mutant` for the controller to remove with the round's scratch.

# Part 2 (Steps 10 to 13)

Implementer: Opus 5.5, 2026-12-22, resumed after the controller's Step 9 run (arm `logs/record_width/`, on c5837b3). Commit d0342c5
`docs(liquids): the width boxes' record with the tick's boundary; the film-front pump closed with its cause`. Status: DONE.

## Figures checked before writing

- `logs/record_width/rows.md` was held to every log's `ROW` line, and each box's bare first sleep to `logs/record/`, by a scratch script (`<scratch>/check_rows.py`, output `<scratch>/table.md`): 20 rows, 0 differing. Each row also has `"boundary": 1` and a spread under (w - 1) * 2 047. `rows.md` equals `diagnosis/pump/rehearsal/rows.md` line for line. The vessel's log is byte for byte the one in `record_a/`. Every arm log has the closing line, and none holds `SCRIPT ERROR`, `ERROR:` or `WARNING`. `logs/record/gates.log` has 109 GATE lines, and its width lines read "17 at rest".
- The queue's start is computed from `queue.txt`: the first seven jobs each began at 19:39:57 (end minus seconds), and the last ended at 20:05:41.
- The items of the cause were each read from their record: item 2 from `diagnosis/a7/task-A7-diag3-logs/dcells_33oil_400.log` (cell (30, 3), one particle of 404 742 q) and `logs/record/width__width_16_Oil.log`; item 3 from `src/cells/cell_tick.gd:262` (`bridge.apply` every tick) and `src/cells/liquid_bridge.gd:902` (`solver.apply`); item 5 from `diagnosis/pump/controller/logs_ctl/c_v1_t_w{33,90}_Oil_e3_b1_trace.log` (0 RELIEF lines, end hashes equal to this arm's); item 8 from `rehearsal/mutant_a/` and `mutant_b/` ROW lines (72/269/1 510, 195 179/197 659/205 247; the 16 box on 1915649483234027728, the 33 box awake at 400 with 30 of 33 columns).
- **Not found in any record, and left out:** amendment 2's item 5 says that bare, the 33 box "offers 104 227" reliefs against a flowing face, and that with the boundary 0 are "offered". I found neither count in `diagnosis/pump/` or `diagnosis/a7/`. The relief traces I could read print reliefs taken, not offered. So the report says only that, on the instrumented copy, no relief line is printed with the boundary.

## What was written where

`tests/perf/liquids/settling/REPORT.md` (line numbers after the commit). Additions only: four existing lines were extended with a dated parenthesis, and none was rewritten.
- l. 27, "How a scene is run", the FORM_TWIN bullet: a dated sentence (2026-12-22) saying the twenty boxes take the boundary after every twelfth substep, the other FORM_TWIN scenes stay bare, and `--boundary=off` runs the boxes bare.
- l. 41, "The command": a dated sentence on `--boundary=on|off`, giving the three forms, the refusal, and that a run of record leaves it unset.
- l. 2460, "At a glance": a last bullet, "Finding 2 closed (2026-12-22)", saying how and where.
- l. 2541, at the end of "#### 2. A film's front can pump ...": the paragraph "Closed (2026-12-22)".
- l. 2560, under the table of "The rows that end never asleep": a dated parenthesis. The four width rows of classes (b) and (c) are at rest from 246, 1 291, 750 and 678.
- l. 2729, at the end of "The re-laid width boxes": a bullet "Run again with the tick's boundary (2026-12-22)" that points to the new section.
- l. 2785, the last bullet of "What the record does not show": a dated note.
- l. 3357 to the end: the new section "## The width boxes as the game runs a tick: finding 2 closed (2026-12-22)". It holds:
  - what changed and why: C24, C25, C26 and the three values of `--boundary`;
  - the command, the commit c5837b3, the engine, the queue's 19:39:57 to 20:05:41 and the five longest jobs;
  - the table of the twenty boxes: bare first sleep, the first sleep with the boundary, at rest from, ticks run, reach, above `SIZE_MAX_Q`, largest particle, spread, live, rises and end hash;
  - what was measured, and the match with the rehearsal;
  - the five gate lines verbatim, and the vessel's copy and why it was not run again;
  - finding 2 closed with its cause (items 2, 3, 5 and 8, each with its record), the read-not-traced note, and the two unit tests by name;
  - risks 39 to 43 as the amendment words them;
  - the 141 rows not run again, and the gate count staying 109.

`docs/superpowers/specs/2026-11-23-liquid-settling-design.md`:
- l. 293, after the last bullet of 6.11: the brief's paragraph word for word, ending "the width boxes do from 2026-12-22 (section 10.2)" (ruling 1).
- l. 427, after the list of sets in 10.2: "Amended 2026-12-21 (amendment 2, ..., C25 and C26)". It says the probe runs a scene as the sandbox runs a tick or as a bare twin, that the width boxes take the boundary from 2026-12-22, gives the caps 400/400/800/1 600, and points to 6.11's amendment.
- l. 535, at the end of risk 2 (section 12, item 2): "Amended 2026-12-21 (amendment 2, C25 and C29)". It gives water's first sleeps (28, 93, 275, 473) and oil's (67, 246, 750, 1 291) from `rows.md`, and points to the report's new section.

`docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`:
- l. 306, at the end of 8.5: "Amended 2026-12-21 (amendment 2, ..., C25 and C26)". It says the boxes are measured with the boundary and the 90 boxes run to 1 600, the figures above are a bare twin's, and the half boxes are at rest at 27, 94, 279 and 479 (`rows.md`).

## Step 12, the last gate

- `godot --headless --import --path .`: status 0, no error or warning line (`<scratch>/import_step12.log`).
- Unit suite (`<scratch>/unit_step12.log`): `Total: 1033  Passed: 1033  Failed: 0`, no `[FAIL]`, `SCRIPT ERROR` or `WARNING`; `godot_safe: no script error (Godot's exit status 0).`
- Integration runner (`<scratch>/integration_step12.log`): `Total: 11  Passed: 1  Failed: 0  Skipped: 10`; `godot_safe: no script error (Godot's exit status 0).`
- `git diff --stat 1625393 -- src`: empty. Before staging, `git status --short` showed ` M project.godot`, the three changed documents, and `?? logs/record_width/` (24 files).

## Step 13, the commit

d0342c5 stages exactly the four paths named: `logs/record_width` (24 files), `REPORT.md`, and the two designs; 27 files, 852 insertions, 6 deletions (the 6 deletions are the six extended lines). The trailer is `Co-Authored-By: Claude Opus 5.5` plus the Claude-Session line (ruling 2). Afterwards `git status --short` shows ` M project.godot` alone.

## Processes

None stopped. The gate ran as one background command of this session, and it ended by itself. No wait loop is left. No probe process was run in this part, and the probe lock was checked absent before the gate.

## Self-review and concerns

- The text of 2026-12-20 and 2026-12-21 is unchanged: the diff's only removed lines are the six extended in place, each still holding its old text whole.
- Every figure in the new section was read from `logs/record_width/`, `logs/record/` or the named records under `diagnosis/`, not from the brief. The one figure in no record, the 104 227 offers, is left out (above).
- A wording choice to check: item 5 is backed by the traces of approach 2's instrumented copy (V1), as amendment 2 cites them. The report says so ("the copy of approach 2 instrumented to print ... every relief it takes") and notes that its end hashes equal this arm's.
- The note in "The command" says "a run of record leaves it unset", where the old text used "off" for unset. Since `--boundary=off` now means something, "off" would be ambiguous.

# Fix round 1

Implementer: Opus 5.5, 2026-12-22. Base 657b965 (the controller's corrections and `diagnosis/pump/pincheck/front_check.{gd,log}`). Commit 719d519
`docs(liquids): the bare film's front particle as measured (406 517 q); the replay pins named; the relief counts with their records`. Text only: no assertion, constant, pin or code changed. Nothing under `diagnosis/` was edited.

## What was read

- `diagnosis/pump/pincheck/front_check.log`: bare `width:16:Oil` at first sleep tick 63, hash 1915649483234027728, 176 live. The two particles above `SIZE_MAX_Q` are 406 517 q in (15, 3) and 410 258 q in (13, 3). Cell (13, 3) holds 1 particle, (14, 3) holds 2, (15, 3) holds 1, and (16, 3) is dry.
- `gzip -dc tests/perf/liquids/settling/diagnosis/pump/spike-pump-logs/logs/trace3_v0_t_w33.log.gz | grep -c 'WOULD-REFUSE'` gives **104227**. The log's head reads `=== pump w 33 Oil eighths 3 ticks 1270 boundary 0 ...`; its end reads `END first_sleep 1260 last_wake -1 ran_to 1262 ... hash 2112695692109813350`, `exit 0`.
- `grep -c 'WOULD-REFUSE' .../controller/logs_ctl/c_v0_t_w33_Oil_e3_b1_trace.log` gives **0**. Head `pump w 33 Oil eighths 3 ticks 1500 boundary 1`; end `first_sleep 246 ... ran_to 248 ... hash -9026395124073475609`.
- `grep -c 'WOULD-REFUSE' .../c_v0_t_w90_Oil_e3_b1_trace.log` gives **0**. Head `pump w 90 Oil eighths 3 ticks 2600 boundary 1`; end `first_sleep 1291 ... ran_to 1293 ... hash -9071139663642443665`.
- All three counts equal the controller's.
- The logs give the box, the film's eighths, the cap, bare or with the boundary, and how far each ran. They do not name their copy inside. That V0's trace copy made them is said by their file names (`v0_t`), by `diagnosis/pump/README.md` ("the two oil boxes on V0's instrumented copy") and by `spike-pump-report.md` ("For V0: `trace_v0_t_300.log` and `trace3_v0_t_w33.log.gz` ... The V0 trace copy prints what V2a's clause would refuse, and refuses nothing").
- `WOULD-REFUSE` means: V2a's clause (`spike-pump-report.md`, "V2a") drops a candidate when `dcomp < 0 and pair.against(net)`, where `against` holds when the face word is at least `REST_SPEED_Q` toward one side and the net runs the other way. The V0 trace copy prints each such candidate and refuses none.

## The changes

1. `tests/unit/test_liquid_settle_scenes.gd`, l. 1296 to 1309, the bare test's comment. It now reads: "the film stops one column short of the far wall (15 of 16 columns, (16, 3) dry), and the box sleeps so at tick 63. Its front cell, (15, 3), is a lone particle of 406 517 q (0.39 of a cell), and the largest particle, 410 258 q, stands alone two columns back in (13, 3); these two are the particles above SIZE_MAX_Q (262 144 q). That placing is measured (tests/perf/liquids/settling/diagnosis/pump/pincheck/front_check.log) and held here only through the hash: the test pins the largest size and the count above SIZE_MAX_Q, not where they stand. The amount (22 cells, 23 068 672 q) is counted from the layout; that the film stops at 15 columns is decided by the run, so the reach is a replay pin here, as are the count above SIZE_MAX_Q, the tick, the hash, the largest particle and the live count, the probe's row named at FRONT_BARE."
2. The same file, l. 1336 to 1340, the boundary test's comment: "The amount (22 cells, 23 068 672 q) is counted from the layout, and a reach of 16 of 16 is the whole row; the count above SIZE_MAX_Q (0), the tick, the hash, the largest particle and the live count are replay pins, the probe's row named at FRONT_BOUNDARY." The constants' comment (l. 171 to 179) already lists all six figures as the replay's pins, so it was left as it is.
3. `tests/COVERAGE.md`:
   - l. 502, the bare row, now reads: "... (15 of 16 columns), a lone particle of 406_517 q at its front, the largest, 410_258 q, alone two columns back, these 2 above `SIZE_MAX_Q`, 176 live as laid; the amount counted from the layout; the reach, the count above `SIZE_MAX_Q`, the tick, the hash, the largest particle and the live count pinned by replay (the probe's row of the record of 2026-12-20; the placing measured, `tests/perf/liquids/settling/diagnosis/pump/pincheck/front_check.log`, held only through the hash)".
   - l. 503, the boundary row: "... 199 live; the amount counted from the layout and the reach the whole row; the count above `SIZE_MAX_Q`, the tick, the hash, the largest particle and the live count pinned by replay; ...".
4. `tests/perf/liquids/settling/REPORT.md`, the section of 2026-12-22 only:
   - a. l. 3422, item 2, sentence added: "At its first tick asleep (tick 63, the same hash) its front cell, (15, 3), is a lone particle of 406 517 q (0.39 of a cell), and the particle of 410 258 q stands alone in (13, 3), two columns back; these two are the particles above `SIZE_MAX_Q`, and (16, 3) is dry (`diagnosis/pump/pincheck/front_check.log`)."
   - b. l. 3424, item 5, sentences added: "The reliefs offered against a flowing face are counted on the committed laws' trace copy (V0's), which refuses nothing and prints a `WOULD-REFUSE` line for every candidate that V2a's clause would drop: one that lowers the compression term and whose net runs against a face word of at least the rest speed (`diagnosis/pump/spike-pump-report.md`, "V2a" and "The variants' check"). Bare, the 33 box of oil, run to tick 1 262 with its first sleep at 1 260, prints 104 227 such lines (`diagnosis/pump/spike-pump-logs/logs/trace3_v0_t_w33.log.gz`, compressed; `gzip -dc <file> | grep -c 'WOULD-REFUSE'`). With the boundary the same copy prints none, in the 33 box (run to tick 248, first sleep 246) or in the 90 box (run to tick 1 293, first sleep 1 291), each on this record's end hash (`diagnosis/pump/controller/logs_ctl/c_v0_t_w33_Oil_e3_b1_trace.log`, `c_v0_t_w90_Oil_e3_b1_trace.log`)."
   - c. l. 3429: "(the task's report, `task-B1-report.md`, in the plan's workspace)".

## Gate

- Import: status 0, no error or warning line (`<scratch>/import_fix1.log`).
- Unit (`<scratch>/unit_fix1.log`): `Total: 1033  Passed: 1033  Failed: 0`, no `[FAIL]`, `SCRIPT ERROR` or `WARNING`; `godot_safe: no script error (Godot's exit status 0).`
- Integration (`<scratch>/integration_fix1.log`): `Total: 11  Passed: 1  Failed: 0  Skipped: 10`; `godot_safe: no script error (Godot's exit status 0).`
- `git diff --stat 1625393 -- src`: empty.

## Commit and processes

719d519 holds exactly the three paths. `git status --short` shows ` M project.godot` alone. No process stopped, and no wait loop is left running. The lock was checked absent before the gate.

## Concern

The three trace logs do not name their copy inside the log. "V0's trace copy" rests on their file names, the pump README and the spike's report, all of which agree.
