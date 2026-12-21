# Task A8 report: stage 8 judges its changed flag over the whole solve

Status: DONE_WITH_CONCERNS (minor; section 9). Commits: none.

Logs: `.superpowers/sdd/2026-11-23-liquid-settling/task-A8-logs/`. Scratch:
`/private/tmp/claude-501/s/920716249564/scratchpad/a8/` (mutant copies
removed; its scripts are kept as `.txt` beside the logs: `focused.gd.txt`,
`run.sh.txt`, `printer.gd.txt`, `gate.sh.txt`, and the file as found,
`stage_jacobi.before.gd.txt`).

## 1. Steps

1. Read the common notes, the brief, the defect note's "What happens" and
   "Remedy A" (and the draft wording beside it), the liquids design 6.3 and
   6.4, `stage_jacobi.gd`, both test files, the driver's stage order
   (`liquid_twin_solver.gd` `_run_substep`) and `tests/COVERAGE.md`.
2. Baseline on the tree as found (`r0_asfound.log`, the focused runner on
   `test_liquid_pressure.gd` and `test_liquid_probes.gd`): 27 run, 1
   failed, `twin_lone_tracer_pool_rests` ("got rest -1, hash
   3189890036079805101, displaced 7, ..., above 0, row 10"), no script error.
3. Tests 1 to 3 written first in `test_liquid_pressure.gd`, run on the
   present source (`r1_red_pressure.log`): test 1 RED, 2 and 3 pass (their
   RED is a mutant, section 3).
4. Test 5 written in `test_liquid_probes.gd` with placeholder pins and run
   on the present source (`r2_red_probes.log`; a first try met a parse
   error, "Cannot infer the type of ok", the run invalid; fixed by typed
   locals and rerun into the same log name): tests 4 and 5 RED, both "got
   rest -1".
5. The three hunks applied verbatim to `stage_jacobi.gd` (by an exact
   string replacement script; diff in section 5). First run on it
   (`r3_green_first.log`): tests 1 to 3 pass; test 4 fails on its old pins
   alone with exactly the brief's figures; test 5 reports 30 cells, 11
   quanta, the solve's field true, flags [1, 0, 0].
6. Replay facts for the comments with a scratch printer
   (`printer.gd.txt`, `p1_printer.log`), section 2.
7. Pins set (`TRACER_REST` 80, `TRACER_HASH` 3189890036079805101,
   `TRACER_ABOVE` 0, `TRACER_LIVE` stays 336; `TRACER_SWING_CELLS` 30,
   `TRACER_SWING_Q` 11), comments rewritten (section 4). Focused run
   (`r4_green.log`): 31 run, 0 failed, no script error, no warning.
8. Five mutants on copies (section 3), all killed as the brief names.
9. Code-equality check against g1 (section 6): empty.
10. The gate (section 7).

## 2. RED and GREEN per test

| test | RED | GREEN |
|---|---|---|
| `jacobi_alternation_leaves_flag_clear` | present source, `r1_red_pressure.log`: "got ... run(s, 1): p [.., 40, 100, ..], flag 1; run(s, 2): p [.., 100, 40, ..], flag 1; run(s, 3): ... flag 1; run(s, 40): ... flag 1" (the even counts set the flag) | `r3_green_first.log`, `r4_green.log`, the gate |
| `jacobi_change_in_first_sweep_sets_flag` | passes on the present source (as the brief says); RED is M2 | same |
| `jacobi_first_sweep_reads_no_scratch` | passes on the present source; RED is M3 | same |
| `twin_lone_tracer_pool_rests` | present source: "got rest -1, hash 3189890036079805101, displaced 7, amount 44040192, live 336, above 0, row 10, counts [-1, -1]; held hash 0" | on the change, before re-pinning (`r3_green_first.log`): "got rest 80, hash 3189890036079805101, displaced 7, amount 44040192, live 336, above 0, row 10, counts [80, 12]; held hash 3189890036079805101, counts [92, 0]", the brief's figures word for word; re-pinned, passes in `r4_green.log` and the gate |
| `twin_tracer_pool_solve_alternates_at_rest` | present source (`r2_red_probes.log`): "got rest -1, ..., the flags [-1, -1, -1]" (that first form skipped stage 8 without a rest; the final form drives TRACER_REST substeps whatever the verdict, and M1 shows its flags read [1, 1, 1]) | `r4_green.log`, the gate |

Replay facts of the sink scene (printer, `p1_printer.log`, the scene and
driver of the test): rest 80, hash 3189890036079805101; the mercury is in
row 4 to substep 12, row 5 from 13 and one row lower every 13 substeps, in
the floor row 10 from substep 78; the last change of any particle word is
in substep 78; displaced: the mercury (3, 4) to (3, 10) and the six waters
of its sub-column, each one row up ((3, 5) to (3, 4), ..., (3, 10) to
(3, 9)). One sweep of stage 8 alone from the rest pressure changes the 30
cells of rows 6 to 10, columns 1 to 6, by alternating signs (a
checkerboard), 2 to 11 quanta, 11 in row 10. This agrees with the defect
note's account.

Test 5's input check: stage 8's inputs (`div`, `inv_rho`, `type`,
`p_air`) are written by stages 3 to 7 only; a grep of stages 9 to 15
(`stage_gradient`, `stage_extrapolate`, `stage_viscosity`,
`stage_wall_zero`, `stage_g2p`, `stage_buoyancy`, `stage_advect`,
`stage_settle`, `stage_surface`, `settle_*`) finds reads of them and no
store; `p_next` is written by stage 8 alone. The test asserts that one
sweep from the rest pressure gives exactly the `p_next` the last substep's
solve left (its 39th sweep's field), which ties the inputs to that solve.
The pool rests on an alternating solve (one sweep changes 30 cells), not a
converged one, so the BLOCKED condition of the brief does not arise.

## 3. Mutants (copies of the tree under the scratch directory, run with the main checkout's wrapper; `mut_m*.log`, `mutants_summary.log`)

Each copy is the working tree (without `.git`, `build`, `.superpowers`,
`.claude` and the diagnosis directory) with one line of
`stage_jacobi.gd` changed; the focused runner on the two suites, imported
first; no run met a script error.

- M1, `if out != cur:` (the rule before). Fails 3: `jacobi_alternation_leaves_flag_clear` ("run(s, 2): ... flag 1; ... run(s, 40): ... flag 1"), `twin_lone_tracer_pool_rests` ("got rest -1, hash 3189890036079805101, ..., counts [-1, -1]; held hash 0"), `twin_tracer_pool_solve_alternates_at_rest` ("got rest -1 ...; the flags [1, 1, 1]": the two-sweep and 40-sweep flags set). The copy also printed two UNUSED_PARAMETER warnings for the now unread parameters, expected for that mutant.
- M2, `k >= 2`. Fails 1: `jacobi_change_in_first_sweep_sets_flag` ("got run(s, 2): p [.., 3274, .., 6550, ..], flag 0; ... run(s, 40): ..., flag 0").
- M3, `k >= 0`. Fails 5: `jacobi_first_sweep_reads_no_scratch` ("run(s, 2) over p_next [1000, ..., 1014]: p [...], flag 1; run(s, 40) ...: flag 1"), also `jacobi_alternation_leaves_flag_clear` (run(s, 2) and run(s, 40) flag 1: sweep 0 compares with the zero scratch), `threshold_pair_drives_face_under_rest_speed`, `water_on_mercury_is_a_fixed_point` and `twin_pool_rests`.
- M4, last-sweep comparison `false`. Fails 3: `jacobi_alternation_leaves_flag_clear` ("run(s, 1): p [.., 40, 100, ..], flag 0; ... run(s, 3): p [.., 40, 100, ..], flag 0"), `jacobi_pressing_air_side` ("flag 0" after one sweep), `twin_tracer_pool_solve_alternates_at_rest` ("the flags [0, 0, 0]").
- M5, `k == iterations - 1` (every count). Fails 3: `jacobi_alternation_leaves_flag_clear` ("run(s, 2): ... flag 1; run(s, 40): ... flag 1"), `twin_lone_tracer_pool_rests` (rest -1), `twin_tracer_pool_solve_alternates_at_rest` (rest -1, flags [1, 1, 1]).

No mutant survived; no assertion had to be added. The test 4 Break line
("set the flag where a sweep stores a pressure other than the one it read
... the pool does not rest within SCENE_LIMIT") is M1's message.

## 4. Files changed

- `src/liquids/twin/stage_jacobi.gd`: the three hunks verbatim; comments:
  the header's passage from "The write is the one place besides
  LiquidState.set_particle" to "sets nothing" rewritten to the rule (the
  rule, the p(k) argument for why a clear flag means the solve ended where
  it began, the alternation case, the stale non-FLUID cell as it now
  happens: sweep 0 sets nothing, sweep 1 stores the 0 over the stale value
  and sets it, a count of 1 sets it by the last sweep's comparison; the
  copy after an odd count sets nothing, kept); `run`'s doc comment (which
  sweeps compare with what); `_sweep`'s doc comment (the two new
  parameters). Widest comment line 76 columns, as before.
- `src/liquids/liquid_state.gd` (comment only): the changed-flags note
  said the flag is set "by LiqJacobi's store of p when the kept value
  differs from the current"; now states the whole-solve rule and points
  to LiqJacobi's header. See concern 1.
- `tests/unit/test_liquid_pressure.gd`: header names the changed flag
  among what the file tests; helpers `_pair` and `_column_at_rest`; tests
  1 to 3 after `jacobi_mirror`.
- `tests/unit/test_liquid_probes.gd`: the sink's constants re-pinned with
  a new note (TRACER_REST 80, TRACER_HASH 3189890036079805101,
  TRACER_ABOVE 0, TRACER_LIVE 336, new TRACER_SWING_CELLS 30 and
  TRACER_SWING_Q 11); the shared scene note's "which rests only under R26"
  dropped (no longer true: R26's correction is gone at the settle stage);
  `twin_lone_tracer_pool_rests`'s comment rewritten to the laws in force;
  `_solve_from` helper and test 5.
- `tests/COVERAGE.md`: five rows at the end of Part B's section 6
  (Reproducibility, beside the P5 rows and the liquid bridge's P6 row), one
  per new test and one for the re-pinned tracer test. See concern 2.

Comments searched for the old per-sweep rule (grep of `src/` without
`src/shaders/` and of the two test files for "differs from the current",
"the value it read", "a sweep that writes", "kept value differs", and for
"sweep" near "flag"/"changed"):
- `src/liquids/liquid_state.gd:214`: stage 8's flag, changed (above).
- `src/liquids/liquid_constants.gd:129` (P_SETTLE_Q: "a Jacobi write is
  kept only when it differs from the current value by more than one
  quantum"): the stopping rule, not the flag; true as is, unchanged.
- `tests/unit/test_liquid_pressure.gd:198` (`jacobi_two_iterations_three_cells`,
  "Each write differs from the current value by more than P_SETTLE_Q"):
  the stopping rule; unchanged.
- `jacobi_pressing_air_side`'s "One sweep ... setting the changed flag; 40
  more sweeps change nothing and leave the flag clear" and
  `threshold_pair_drives_face_under_rest_speed`'s "after 1 sweep and after
  JACOBI_ITERATIONS, the changed flag clear": both true under the new rule
  (one sweep is an odd count, whose last sweep compares with what it
  read); unchanged.
- Old tracer figures elsewhere in `test_liquid_probes.gd`: none besides
  the constants (138, 7411580745302388603 and 2 appeared only there).

## 5. The code change

```
-	for _k in range(iterations):
-		_sweep(s, src, dst)
+	for k in range(iterations):
+		_sweep(s, src, dst, k >= 1, k == iterations - 1 and iterations % 2 == 1)
-static func _sweep(s: LiquidState, src: PackedInt32Array, dst: PackedInt32Array) -> void:
+static func _sweep(s: LiquidState, src: PackedInt32Array, dst: PackedInt32Array, against_over: bool, against_cur: bool) -> void:
-			if out != cur:
+			if (against_over and out != dst[c]) or (against_cur and out != cur):
```

## 6. Code equality with the record's copy

```
G=/private/tmp/claude-501/s/920716249564/scratchpad/g1/src/liquids/twin/stage_jacobi.gd
strip() { grep -v -E '^[[:space:]]*##|^[[:space:]]*#|^[[:space:]]*$' "$1"; }
diff <(strip src/liquids/twin/stage_jacobi.gd) <(strip $G) > task-A8-logs/code_equality.diff
```
Output: exit 0, `code_equality.diff` 0 bytes. (Only g1's file was read;
nothing under g1 was run or changed.)

## 7. Gate

Script `gate.sh.txt`, summary `gate_summary.log`, one process at a time:

1. `timeout 400 godot --headless --import --path . < /dev/null`
   (`gate_import.log`): exit 0; 0 lines matching SCRIPT ERROR, Parse
   Error, WARNING or ERROR.
2. `GODOT_SAFE_TIMEOUT=900 tests/godot_safe.sh --path . --headless -d
   --script tests/unit/run_unit_tests.gd` (`gate_unit.log`): last line
   "godot_safe: no script error (Godot's exit status 0)"; "Total: 1031
   Passed: 1031  Failed: 0"; 0 WARNING lines, 0 SCRIPT ERROR lines; no
   FAIL line (failing names before: `twin_lone_tracer_pool_rests`, after:
   none; taken by grepping the runner's "[FAIL]" lines). Wall 282 s, over
   the 203 s of the hand-over: test 5 adds one replay of the sink scene
   (80 substeps, about 8 s in the focused runs, where
   `test_liquid_probes.gd` took 24.5 to 27.4 s); the rest is likely
   machine load (other Godot processes run here; the focused runs of the
   same suite varied 24.5 to 43 s across the mutant copies).
3. `GODOT_SAFE_TIMEOUT=600 tests/godot_safe.sh --path . --headless -d
   --script tests/integration/run_integration_tests.gd`
   (`gate_integration.log`): "no script error (Godot's exit status 0)";
   "Total: 11  Passed: 1  Failed: 0  Skipped: 10"; 0 WARNING lines.

## 8. Self-review

- The law's code is the three hunks and nothing else; the code-equality
  diff is empty.
- Every new assertion is an integer equality; tests 1 to 3 derive every
  value by hand (test 1 with water's real inv_rho 65_536 and the terms
  asserted; tests 2 and 3 cite `jacobi_settle_fixed_point` for the
  column's fixed point and `jacobi_wall_skipped_air_zero` for the AIR
  side); tests 4 and 5 say which figures are pinned by replay. Each test's
  message prints every observed value.
- Test 1 uses a walled 4x3 state (two cells walled in): the fixtures'
  `state` puts the obstacle ring on every cell of a 2x1 grid, so the
  brief's fallback was taken.
- Test 5 drives exactly TRACER_REST substeps (`_drive(solver, false, 0,
  TRACER_REST)`, which returns the first clear-verdict substep) so stage
  8's readings are taken whatever the verdict; under M1 its flags read
  [1, 1, 1], as the brief wants of its two-sweep assertion.
- The replay ran on the tree more than twice (r3, r4, the gate), and test
  4 itself runs a skip-off twin at the same hash.
- No `@warning_ignore`, no float, no `static var`; no warning line in any
  run of the finished tree.

## 9. Concerns

1. The brief says one source file changes; its comment-grep instruction
   also asks to bring other comments that describe stage 8's flag to the
   new rule, and `src/liquids/liquid_state.gd` had one. I changed that
   comment (comment lines only, no code) and list it here so the
   controller can check it against the brief's file list.
2. `tests/COVERAGE.md` has no rows for stage 8 or for the probe scenes
   (the liquids rows are left to the settling plan's Task 22 and the
   liquids plan's coverage audit), so there was no "place and form the
   file uses for stage 8 and for the probe scenes" and no tracer row to
   correct. I added the five rows in Part B section 6 beside the P5 rows
   and the liquid bridge's P6 row, spec column "P5 / liquids 6.x"; the
   controller may want them moved when Task 22 lays out the liquids
   section.
3. The settling REPORT and the liquids design still cite the tracer's old
   figures (the design's 6.4 history paragraph, `tests/perf/liquids/
   REPORT.md` 2775); the brief keeps documents to the controller.

## 10. Processes stopped

None. Every Godot run went through `tests/godot_safe.sh` (or, for the
imports, `timeout 400 godot --headless --import` with no `-d`), under
`timeout`, one at a time; nothing was signalled.
