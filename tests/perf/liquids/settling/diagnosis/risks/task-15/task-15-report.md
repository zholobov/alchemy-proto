# Task 15 report: the risk probes on the committed tree

Implementer, 2026-12-22. Base `f241285`, branch `feature/liquids`, in place. Commit: `1db86a1` test(liquids): the settling design's risk probes, recorded.

## Steps

1. **Read** the brief, the context file, both global constraint files, CLAUDE.md; the record's logs (`logs/record/`, `logs/record_width/`, `diagnosis/a7/task-A7-remedy-logs/record_a/`); R152's fixtures and their logs in the liquids plan's workspace (`.superpowers/sdd/2026-11-02-liquids-integer-solver/review-22s-probes/s1src/fix1/`, `fix2/`). Checked: the record's `flips`, `deep` and `odd` ROW lines equal record_a's but the milliseconds; `git diff --stat 4aee27a f241285 -- src` empty.
2. **Test first.** Added to `tests/unit/test_settling_measure.gd`: `pockets: 40` in `SET_COUNTS`; `scenes_pockets_are_r152s_fixtures`; `measure_type_flips`; `measure_rest_push`. Stubs in `settling_scenes.gd` (`POCKET_REST_SUBSTEPS := 0`, `pockets_made_at_rest`, `pocket_cells`, `make_pockets` returning nothing) and `settling_measure.gd` (`type_flips`, `rest_push` returning empty/zero). Import, then the unit suite through the wrapper.
3. **Code.** `settling_scenes.gd`: set `pockets` (40 scenes, `_gas_pool`, `pockets_made_at_rest`, `pocket_cells`, `make_pockets`, constants), FORM_TWIN, 20 ticks, stop 0, no boundary. `settling_measure.gd`: `type_flips`, `rest_push`. `settling_probe.gd`: `--trace=flips|push|fills` (anything else exit 2), the pockets' rest phase, error counter, stop at the first error, `POCKETS TABLE`. `run_arm.sh`: `pockets` in the default list. Import, unit suite green.
4. **Neutrality.** One scene of each form (eruption FORM_ROW, trap FORM_TWIN, sliver:8:50 FORM_STATE, fill:7/16 FORM_TICK) on a `git archive f241285` copy (scratch mirror, imported) and on the tree: ROW lines byte-equal but `"ms"` (`logs/risks/check/`). Traced runs equal the record's rows but trace fields and ms: flips (4), odd pocket/sealed/pile (3), deep:Mercury 60 ticks with push (1).
5. **Risk runs** (`logs/risks/run_risks.sh`): flips `--trace=flips`; odd pocket/sealed/pile `--trace=fills`; pockets; deep Water and Mercury `--ticks=400 --trace=push`; deep_check Mercury `--ticks=60 --trace=push`. Gates over each dir (`gates.log` in each).
6. **REPORT.md**: new section "## The risk probes (2026-12-22)" at the end; three dated sentences above (risk 21's "The probe prints no count of type flips", class (d)'s paragraph of "The rows that end never asleep", the `deep` bullet of "What the record does not show"). Old fixture logs copied byte for byte into `logs/risks/pockets/r152/`.
7. Integration suite, final unit suite, self-review, commit.

## Commands, start and end, process counts

- Lock `PROBE_OF_RECORD.lock` checked absent before every Godot launch.
- `timeout 600 godot --headless --import --path .` (three times: after the tests and stubs, after the code; exit 0, no error or warning line).
- Red unit run: `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` (one process, no probe running).
- Green unit run 1: same, 21:06 to about 21:11 (one process, no probe).
- Risk runs: began 21:11:44 (`run_risks.sh`): flips 1 + odd 3 + pockets 1 + deep 2 + deep_check 1 = 8 probe processes at most. Ends (queue.txt): odd 21:11:47 / 21:11:51 / 21:12:26 (3, 7, 42 s); flips 21:12:57 (73 s); pockets 21:19:49 (485 s); deep_check Mercury 21:20:07 (503 s); deep Mercury 21:20:26 (522 s); deep Water 21:33:08 (1 283 s). All status 0.
- Mirror import (one process, `timeout 900`) and `check_forms.sh` (4 probes before, then 4 after, 21:13:4x to 21:13:57) ran while pockets, deep x2 and deep_check were running: at most 4 + 4 = 8 probe processes.
- Gates (`--gates=<dir>`, one process each, `timeout 300`): flips, odd, pockets while deep:Water ran; deep and deep_check after.
- Integration: `GODOT_SAFE_TIMEOUT=900 timeout 960 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd`, 21:33:54 to 21:33:56, after every probe ended.
- Final unit run: after a comment edit and a blank-line removal, no probe running.

## Test-first evidence

Red run (`unit_red.log`, scratch): `Total: 1036  Passed: 1032  Failed: 4`; wrapper last line `godot_safe: no script error (Godot's exit status 1).`; 0 SCRIPT ERROR, 0 WARNING. Failing: `scenes_sets_are_whole` (pockets count 0 against 40), `scenes_pockets_are_r152s_fixtures` (names [], forms [0, 300, 0, false, false]), `measure_type_flips` (got [[], []]), `measure_rest_push` (got [[0, 0] x3]).

Green run 1 (`unit_green1.log`): `Total: 1036  Passed: 1036  Failed: 0`; `godot_safe: no script error (Godot's exit status 0).`; 0 SCRIPT ERROR, 0 WARNING.

Final run (`unit_green2.log`): `Total: 1036  Passed: 1036  Failed: 0`; `godot_safe: no script error (Godot's exit status 0).`; 0 SCRIPT ERROR, 0 WARNING.

Integration: `Total: 11  Passed: 1  Failed: 0  Skipped: 10`; `godot_safe: no script error (Godot's exit status 0).`; 0 SCRIPT ERROR, 0 WARNING.

The `--trace` refusal is not unit tested (the probe's argument parsing has no unit hold elsewhere); it was seen by hand: `--trace=bogus` prints `settling_probe: --trace takes flips, push or fills, not 'bogus'`, exit 2.

## `git diff --stat f241285 -- src`

Empty.

## Findings

- **Risk 2 (width), read from the record.** With the boundary water sleeps at 28, 93, 275, 473 (16/33/64/90); the design's square law (30 at 33 -> ~223 at 90) is off at both ends: 3.1x at 33, 2.1x at 90; growth 33->90 is 5.1x (water) against the square's 7.4x (exponent 1.5 to 1.7). Oil 2.6 to 2.7 times water from 33 columns. **Known (the record's own logs), reading new:** no 90 box is flat within a particle at its end (spread 167 977 to 178 533 q, top rows' largest ~130 000 q; under the dead band bound 182 183); no gate reads it. Half-cell boxes read apart: with the boundary within 1 to 6 ticks of the 3/8 water boxes. Playtest item named (vessel: 3.4 s visible motion, 4.5 s levelling with no velocity, rests 0.086 cell off level).
- **Risk 4 (flips), new count.** Top-row AIR/FLUID flips: 221, 189, 313, 58 in the four scenes; up to 41 on one cell; flips end 4 to 8 ticks before the first sleep; no wake. The threshold acts as the risk says and no longer keeps the scenes awake.
- **Risk 7 (deep).** deep:Water asleep and at rest from 127 (148 run), deep:Mercury from 57 (78 run); both fixed, books 0, no wake; gates H1 to H5 pass with 2 at rest. **Known (amendment 1 risk 34; REPORT "The rows that end never asleep" class (d)):** deep:Water not asleep within 60 ticks (K1's slack clause applied to the deep probe). Pushes on particles at rest: largest (65 563, 25 842) in water at ticks 49 and 29 while flowing; after tick 60 (3 326, 4 771), last set moving at 120 (water), 41 (mercury). No new failing figure.
- **Risk 8 (odd).** All four rest (16, 5, 251, 36), H1 to H5 pass in the record. odd:sealed meets C14's verdict (row spreads 7 985, 8 011, 958, 0 against 10 235); the excess sits in the two top rows. odd:pocket: the pocket under the plate is full (up to 10 292 q over) and the excess goes sideways and up into the open columns, a quarter cell into the plate's row; `flat_from` -1 because the spread reads the capped columns with the open ones. No new failing figure.
- **Risk 9 / amendment 1 risk 25 (pockets), new record.** 0 of 24 cold pools stop the twin (old 1 of 24); **2 of 16 pockets made at rest stop it (old 0 of 16)**, both 10 deep with two pockets (substeps 30 and 5), the same assert (`LiqViscosity: the Laplacian does not fit a signed word`, stage_viscosity.gd:168). Largest pressure lower than the old in every shape (0.46 to 0.71 of it); largest face lower in 5 of 8 shapes, higher in 3 (782 528 961, 36 % of a word, in a stopped run). H2 over the set fails on the two script errors. A record, not a gate (B4 stays open).

## Judgement (R194, R195)

- **width (R194):** the set shows risk 2: the tail grows with the width (16 to 90 columns: water 28 to 473 ticks), measured to the tick; it also shows the tail's spread passing a particle at 90 columns. The square law over-forecasts the growth; the starting figure under-forecasts. No re-lay.
- **odd (R195):** pocket shows the ceiling; sealed shows the over-full closed region; pile shows sediment into a resting pool; three shows three liquids in one pool but pours them in turn, not together (a partial match to the design's "poured together"; reported, not re-laid). Risk 8's fifth gap, a mask change under a resting pool, has no probe in the design or the set.

## Concerns

- The pockets set's two stops are new beside the old count (in the other kind of pool). B4 is open and the probe is a record; the owner or controller rules on it.
- `rest_push` calls `LiqG2p._blend` (an underscored static of the stage) so the reading is the stage's own law; no analyzer warning, but it reaches into a private name.
- `odd:three` pours in turn, not together; mask change under a resting pool unprobed.
- deep:Water traced takes 21 minutes (the push trace reads every resting particle each substep).
- `tests/COVERAGE.md` has no rows for the probe's own tests (as for the earlier scenes and measures), so no row was added.

## Processes stopped

None. No wait loop left running: every wait was a bounded `sleep` in the foreground or a background job that ended (the risk runs' driver, the unit and integration runs).

## Self-review

- `git diff --stat f241285 -- src` empty; no `.tres`; `settling_gates.gd` untouched; nothing under `diagnosis/`, `logs/record/`, `logs/record_width/` changed.
- REPORT.md: the earlier sections changed only by three dated sentences in parentheses; the new section is at the end.
- Every figure in the section traced to a log under `logs/risks/`, `logs/record/` or `logs/record_width/` (or `logs/risks/pockets/r152/` for the old count); the design's figures (30 -> 220, AX's 60/78/91, spike 3's (593, 886)) are quoted from the design as the design's.
- No warning or script error in the unit or integration output.
- Existing rows: one scene of each form before and after, byte-equal ROW lines but ms.
- Staged by name: REPORT.md, logs/risks/, settling_scenes.gd, settling_measure.gd, settling_probe.gd, run_arm.sh, tests/unit/test_settling_measure.gd. Not staged: project.godot.

## Fix round 1

After the review (`review-15-report.md`, against 1db86a1) and the controller's rulings. Base 1db86a1. Commit: `6cddc25` test(liquids): the risk probes after their review: pockets run by name, the width set's judgement, the sealed box as its log reads.

### What changed, item by item

1. **R283, pockets out of the default list.** `run_arm.sh`: `pockets` removed from the default job list. The header now says the set is run by name (`run_arm.sh <arm> pockets`) and why: the design makes its rerun a record and not a gate (7.4, section 12 item 9, amendment 1's risk 25); while B4 is open, the assert it counts (the viscosity's, not one of 7.3's) would print a failed H2 in a whole run's gates by construction. No unit test or other text holds the default list (searched `tests/unit`, `docs`, `REPORT.md`). The one text that held it was this task's own REPORT bullet ("joins the default job list"), now rewritten. REPORT's pockets "The count" paragraph now says the set is run by name and not in the default list. It also says what the committed `GATE H2 pockets: FAIL (... script errors in the set's log: 2)` line of `logs/risks/pockets/gates.log` is: `--gates` counting every `SCRIPT ERROR` line of a set's log. Here those are the two viscosity asserts B4 is about, not a 7.3 assert, so the line is the record's count read by a gate and not a lost gate.
2. **The width set's judgement (R194)** added to REPORT as a paragraph at the end of risk 2. It says the set shows risk 2. Water is first asleep at 28, 93, 275 and 473 ticks; the other three liquids grow the same way. The square law's forecast sits beside it (30 at 33 to about 220 at 90; ×7.4 against water's ×5.1). At 90 columns the spread at rest is 167 977 to 178 533 q, against the top rows' largest particle of 129 967 to 131 049 q. No box is to be re-laid.
3. **The sealed box**, re-derived from `END FILL` in `logs/risks/odd/odd__odd_sealed.log`. Total 26 738 688 q in 24 open cells, against a room of 25 165 824 q, so 1 572 864 q (1.5 cells) over. y 1 holds 781 227 q of it and y 2 holds 788 782 q, every cell 126 212 to 135 469 q over. y 3 holds 2 855 q over in four cells (at most 958); y 4 is exactly full. 16 cells hold more than a cell. `over` (5) counts cells above a cell plus their own largest particle plus `OVER_Q` 256 q, so its five are among the top rows' twelve. Both REPORT texts are corrected: the sealed paragraph and the judgement sentence. The odd table's figures (over 5, fullest cell 1 184 045) were already right.
4. **`measure_type_flips`**: cell 2 is now W|A and cell 5 A|W. The expected lists are unchanged ([0,3,4,6,7,8], [0,8]). The comment's break list is now what the fixture catches: any change of type counted (2 and 5 in both lists); the types read on one side only (5 or 2); an unchanged cell (1); and row 0 read past the top (0 read under the wrapped 6).
5. **`measure_rest_push`**: case (d) is added. Every face of u and v holds 200·i + 2000·j at its lattice place, with u_old = u and v_old = v. Hand derivation: u at (2.5, 2.0) gives (4400 + 4600)/2 = 4500, so x = 225; v at (2.0, 2.5) gives (4400 + 6400)/2 = 5400, so y = 270. The expected answer is [225, 270]. The break list adds 275, 220 and 270.
6. **`scenes_pockets_are_r152s_fixtures`**: the three built boxes now hold the places of particles 0, 8 and 48, derived by hand in the comment for layings 0, 5 and 3. Particle 8 is the first of the second cell of row 3; particle 48 is the first of row 4. A column-major laying or the rows laid from the floor up fails. REPORT's "cell for cell" is gone. It now lists what the test holds and says the other particles' places were read against the fixtures' code, not tested.
7. **Percents and the error-line sentence.** Each table percent is now the integer part of face × 100 / (2^31 − 1), the fixtures' own rule (g6 line 80). The rule is stated under the table. Changed: 312 835 493 → 14 %, 35 440 044 → 1 %, 34 985 478 → 1 %. The old column already followed this rule. The "No log but pockets.log" sentence is now limited to this task's runs. It also names the copied old logs' error lines: 3 in `f10_fixture_pocket.log`, 3 in `g6_cold_pools_split.log`, 0 in `g7_pocket_pressure.log`.
8. **`logs/risks/run_risks.sh`, `check_forms.sh`**: each script now finds the repo's root from its own place (six levels up). Outputs and the mirror go under `SETTLING_RISKS_OUT` (default `${TMPDIR:-/tmp}/settling_risks`). `run_risks.sh` takes the arms' log directory from `SETTLING_RISKS_LOGS`, which defaults to the repo's `logs`, as recorded. The lock comes from `SETTLING_PROBE_LOCK`; when it is unset, no lock is checked. `check_forms.sh` makes the mirror when it is missing, the way it was made: `git archive f241285`, then the working project.godot copied in, then an import. Each header says it is the record of the 2026-12-22 run and how to run it again. Neither script was run again; both pass `bash -n`. A REPORT sentence notes the changed paths.

### The mutant run (items 4 to 6, after the tests were changed)

The mutant copy is the working tree, rsync'ed without `.git`, `.godot`, `.superpowers` or `build` into `/private/tmp/claude-501/s/920716249564/scratchpad/t15/mutant/`. No commit was made for it. It carries three wrong edits (`task-15-fix1/mutant_edits.diff`):
- `type_flips` counts any change of type (only `was == now` is skipped).
- `rest_push` samples u at `(x_q, y_q)`, without its half step down.
- `_gas_pool` lays the cells column by column (x loop outside, y inside).

I imported the copy and ran the whole unit suite under `-d` through its `tests/godot_safe.sh`, 21:58:53 to 22:04:38 (`task-15-fix1/mutant_unit.log`). Result: `Total: 1036  Passed: 1033  Failed: 3`, wrapper `godot_safe: no script error (Godot's exit status 1).`, no SCRIPT ERROR and no WARNING. The three failures, each by its own edit:
- `measure_type_flips`: got [[0,2,3,4,5,6,7,8],[0,2,5,8]].
- `measure_rest_push`: the fourth case is [275, 270].
- `scenes_pockets_are_r152s_fixtures`: particles 8 and 48 are at the column-major places, e.g. laying 0 gives (75 888, 305 976) and (173 184, 211 600).

No other test failed. In particular `scenes_sets_are_whole` passes under the column-major laying, because it reads counts and builds, not places.

### The gate (real tree, after all edits; one Godot process at a time, no probe running)

- `timeout 600 godot --headless --import --path .`: exit 0, no error or warning line (22:05:05).
- Unit, through the wrapper, ended 22:10:45 (`task-15-fix1/fix1_unit.log`): `Total: 1036  Passed: 1036  Failed: 0`, `godot_safe: no script error (Godot's exit status 0).`, 0 SCRIPT ERROR, 0 WARNING.
- Integration, ended 22:10:46 (`task-15-fix1/fix1_integration.log`): `Total: 11  Passed: 1  Failed: 0  Skipped: 10`, `godot_safe: no script error (Godot's exit status 0).`, 0 SCRIPT ERROR, 0 WARNING.
- `git diff --stat f241285 -- src`: empty.

After the gate I edited one REPORT sentence (the scripts' note in "The commands"). It is text only and no test reads it.

### The mirror's import and check_forms.sh (answered from the command history and the files' times)

They did not overlap. The mirror's import was its own command and returned before `check_forms.sh` was started: `mirror_import.log` was born 21:13:35 and last written 21:13:39. The check logs were born 21:13:47 (before side, last written 21:13:48 to 21:13:52) and 21:13:52 (after side, last written 21:13:53 to 21:13:57). At that time 4 of the risk runs' probe processes were running: pockets (ended 21:19:49), deep:Water, deep:Mercury and deep_check. flips (ended 21:12:57) and odd (ended 21:12:26) had already finished. So: 5 Godot processes during the import (4 + 1); at most 8 from 21:13:47 to 21:13:57 (4 risk + 4 check, one side at a time, since each side waits for its four); never 9.

### Processes stopped

None. No wait loop left running.
