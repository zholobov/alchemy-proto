# Review of Task 15 (the risk probes on the committed tree), 1db86a1 on f241285

Reviewer, 2026-12-22. Read-only on the checkout; my scripts and outputs are under /private/tmp/claude-501/s/920716249564/scratchpad/t15-review/.

### Spec Compliance
- ❌ Issues found:
  - R194's judgement for the width set is not in REPORT.md. The context file asks the new section to say, for the width set and for each `odd` scene, whether the scene as laid exercises its risk, with the figure that shows it. The paragraph "Whether each scene shows its risk (rulings R194 and R195)" (`REPORT.md:3581`) covers the four `odd` scenes only. The width judgement exists only in the hand-back (task-15-report.md, "Judgement").
  - The sealed box's judgement misreads its figures (`REPORT.md:3581`): "holds 135 469 q over its room in two rows, five cells over a cell". From the END FILL lines (`logs/risks/odd/odd__odd_sealed.log`), the box holds 1 572 864 q (1.5 cells) over its room, and 16 cells are over a cell: 12 in the top two rows, by 126 212 to 135 469 q each, and four in y 3 by at most 958 q. 135 469 q is the fullest cell's excess (the section's own earlier paragraph says this correctly). 5 is the row's `over` count, the cells over a cell plus their own largest particle, not "cells over a cell". The verdict (C14 holds) is not affected.
  - Every brief step and every restated step of the context file is otherwise met: Step 1 read from record_width and record, half-cell boxes read apart, playtest item named; Step 2 flips counted by a traced run; Step 3 deep run on to rest, known items named as known; Step 4 four `odd` rows, the C14 verdict, where the pocket's excess goes; Step 5 fixtures homed, rerun, count beside the old; Step 6 one section at the end, three dated sentences above, nothing rewritten, `src/` untouched, `project.godot` not committed, commit message as specified.
- ⚠️ Cannot verify from diff: that the scratch mirror import and `check_forms.sh` never overlapped so as to make nine Godot processes (the report says import first, then 4 + 4 beside the four long jobs). That green unit run 2 ran on exactly the committed tree. The scratch logs say 1 036 of 1 036, no SCRIPT ERROR, no WARNING, but the tree they ran on cannot be tied to 1db86a1 from the logs alone.

### Strengths
- The homed fixtures match R152's originals line for line where it matters (R-a below), and the old logs are byte copies (checked with `cmp` against `fix1/logs`, `fix2/logs`).
- Every one of about 430 figures I checked (width 152, flips 50, deep 50, odd 104, pockets 70, timings 9) matches its log. I found no arithmetic error in the square law, the ratios, the exponents or "2 of 40 against 1 of 40".
- Neutrality is shown, not asserted. The base mirror's probe/scenes/measure files are byte-equal to f241285's, and the ROW lines before and after are equal but `ms`. Every traced row equals the record's row (and record_a's) but for the trace's own fields.
- The trace is a reading from outside the stage. `rest_push` restates `LiqG2p.run`'s sampling, still-field rule and blend exactly, and the run carries its own check (`odd`: 744 of 5 082 754 and 1 611 of 2 839 127).
- The tests were written first and the red run is on disk with the four expected names. Each new test has a hand derivation I re-did by hand, and all of them hold.
- The report is candid about what it does not show (`odd:three` in turn, the mask change unprobed, slow particles not read).

### Issues
#### Critical (Must Fix)
None.

#### Important (Should Fix)
1. `tests/perf/liquids/settling/run_arm.sh:72`: `pockets` was added to the default job list. As a result, a whole default run followed by `--gates` now prints `GATE H2 pockets: FAIL (passes closed by N5 in: none; script errors in the set's log: 2)` by construction while B4 is open, and the gate lines go from 109 to 114.
   - The design calls this set "a record, not a gate" (spec 7.4, brief Step 5). The global constraints make a lost hard gate stop a task, so any later task that runs the whole list (the liquids plan's later records) will meet this FAIL and must recognise it as known.
   - H2 is worded "no assert of section 7.3 fires" (design line 450). The assert counted here is the viscosity's Laplacian (`stage_viscosity.gd:168`, B4), not a 7.3 bound. `_gates_of_logs` counts every `SCRIPT ERROR` line of the log, so the gate mislabels it.
   - No existing text is made false: "all 109 gate lines pass" (`REPORT.md:2451`) is dated to the run of 2026-12-20, and neither the probe's header nor `run_arm.sh` claims every set passes.
   - Remedy is the controller's. Either run `pockets` by name only (out of the default list), or make the gates read `pockets` as a record (no H2 verdict on its script errors).
2. `REPORT.md:3581`: the width set's R194 judgement is missing (Spec Compliance above). Fix: add the hand-back's judgement to the paragraph with its figures. The tail grows with the width (water asleep at 28, 93, 275 and 473 at 16 to 90 columns), so the set exercises risk 2. At 90 columns the tail's spread passes a particle (167 977 to 178 533 q against 129 967 to 131 049 q).
3. `REPORT.md:3581`: the sealed box's figures are misread (Spec Compliance above). Fix: "holds 1 572 864 q (a cell and a half) over its room, in its two top rows, 126 212 to 135 469 q a cell; five cells over a cell and their largest particle (`over` 5)".

#### Minor (Nice to Have)
1. `tests/unit/test_settling_measure.gd:1053-1054`: `measure_type_flips` names "a wall's change ... counted" as a break it catches, but no cell of its fixture changes to or from WALL (cell 2 is W|W). An implementation that drops the AIR/FLUID membership test passes. Add a cell `W|A` or `A|W` expected in neither list.
2. `tests/unit/test_settling_measure.gd:1086`: `measure_rest_push` uses uniform face fields, so the sample's place is not held. A wrong stencil offset (no `- HALF`, or the axes' offsets swapped) still passes. A field linear in x on `u` would hold the offset.
3. `tests/unit/test_settling_measure.gd:1005` (`_gas_pool_wrong`) checks particle 0's place and the steam count by cell. Laying the particles column by column instead of row by row (`settling_scenes.gd:1212` claims "particle for particle and in their order") would pass. Checking one particle past the first cell (n = 8 or n = 48) would hold the order. `REPORT.md:3450`'s "three built boxes cell for cell" overstates what is checked.
4. `settling_probe.gd:414`: the `PUSH` line's "particles at rest read" prints every particle at rest when the substep began, before the FLUID-cell filter. The row's `push[5]` ("read") counts only those read. The same words name two counts: the PUSH lines sum to 5 113 841 against the row's 5 082 754 (water), and 2 847 537 against 2 839 127 (mercury). The REPORT's table uses the row, so its figures are right.
5. `REPORT.md:3588-3596`: in the pockets table, the new percent-of-a-word figures are rounded (312 835 493 shows "15 %", floor 14; 35 440 044 and 34 985 478 show "2 %", floor 1). The old column's are floored as the fixtures printed them (248 735 067 "11 %", rounded 12). Use one rule within the table.
6. `logs/risks/check_forms.sh:4` and `run_risks.sh`: they are committed with session-scratch paths (the base mirror and the arms' outputs under `/private/tmp/claude-501/s/.../t15/`). The record cannot be replayed from the repo as written. A line saying how the mirror was made (`git archive f241285`) would do.
7. `settling_probe.gd` grows from 924 to 1 167 lines. The trace (`_traced_substep`, `_read_pushes`, `_flips_row`: lines 512-590, plus the `traced` dictionary of dictionaries read through `int()` casts) and the pockets' own code (`_pocket_start`, `_pocket_watch`, `_pockets_table`) are a second responsibility in a file that already runs the sets, prints tables and reads gates. The trace state belongs in a small class beside `SettlingMeasure` (for example `SettlingTrace`, holding the per-run tallies and producing the row fields), with the probe calling it. This is in keeping with "one responsibility per class, keep scripts small". It is not wrong as built.
8. `settling_measure.gd:674`: `rest_push` calls `LiqG2p._blend`, an underscored static of `src/`. It is the only way to reuse the stage's own blend without touching `src/` in this task. Note it for a later `src` task (make the blend public) rather than duplicating it.
9. `--trace=flips|push` on a FORM_TWIN scene, or `--trace=fills` on a FORM_TICK one, is silently a no-op. The header says which forms each acts on, but a one-line notice would avoid an empty traced run.
10. `REPORT.md:3465`: "No log but `pockets.log` holds a line with `SCRIPT ERROR` ..." is true of the risk runs. The two copied old logs under `pockets/r152/` hold such lines too, so say "of this task's runs".

### Named risks
- **R-a.** Checked: `f10_fixture_pocket.gd`, `g6_cold_pools_split.gd` and `g7_pocket_pressure.gd` against `_gas_pool`, `pocket_cells`, `make_pockets`, `_pocket_start` and `_run_twin`'s loop (`settling_probe.gd:684-833`), plus `LiquidTwinSolver.setup`, `run_substeps`, `_run_substep` and the `settle_flags` default. Every element matches:
  - the box: 8 wide, height = depth + 4, ring, seed 7, `L.props()`;
  - rows 3 to floor, x 1 to 6, eight eighths at energy 0, the same `n`, `31*laying` and `17*laying` formulas, the same order;
  - the pocket cells `(h-3)*8+3` and `-8+2`;
  - cold: skip on (the default, unchanged by `setup`), 240 substeps;
  - rest: skip off (`setup` does not reset it), `run_substeps(0, 240)`, then particles in the pocket cells turned to steam/gas, then 240 substeps;
  - the stop: the first substep after which the counter holds more lines than before the run, index from 0 (old `first_error = k`).
  - Differences, none count-moving: the substep index passed is `n % 12`, not `k`, but `_run_substep` uses the index only for the spigot, which is off. `make_pockets` skips dead particles (g7 retyped them too); dead particles are absent to every stage. The counter is registered after the build, not before `setup`; `setup` logs nothing on the fixture's table. The rest phase runs before the tally is handed in; `settle_flags` defaults to 0, the value handed.
  - Old counts from the copied logs: g6 cold 1 of 24 (10 deep, 1 pocket, laying 4, substep 43); g7 rest 0 of 16. Every "the old" figure of the table matches.
  - The new and old counts are counts of the same thing (the same 40 runs and the same stop rule), on different laws and engines (4.6.2, pre-settle, against 4.8, as committed).
- **R-b.** Checked: `pockets.log:76-93` has exactly two `SCRIPT ERROR: Assertion failed: LiqViscosity: the Laplacian does not fit a signed word`, `at: LiqViscosity._laplacian (res://src/liquids/twin/stage_viscosity.gd:168)`, from `run` (:111), `_run_substep` and `_run_twin` (settling_probe.gd:753). They are followed by the SCENE lines of `pockets:rest:10:2:0` and `:1`, and the POCKETS TABLE gives 30 and 5. I ran `pockets:rest:10:2:1` alone without `-d` (`--set=pockets --scene=pockets:rest:10:2:1`): the same error line, `stopped` 5, `face_most` 782 528 961 and hash -2607806209453112845, the same as the set's row.
- **R-c.** Checked:
  - `diff` of the ROW lines with `ms` cut: before and after are equal for eruption (2 rows), trap, `sliver:8:50` and `fill:7/16`. The mirror's three probe files are byte-equal to `git show f241285:`.
  - With no `--trace` every new path is off: `_trace.is_empty()` takes the old `t.run_substeps(k,1)`; pockets code is behind `scene.begins_with("pockets:")`; new row keys print only when present.
  - `LiqG2p.sample`, `field_at_rest` and `_blend` are pure (they read their arguments and assert); `_traced_substep` and `_read_pushes` only read the state.
  - Traced rows equal the record's but for trace fields and `ms` (my script, with a control showing it sees the fields): flips 4 of 4, odd 3 of 3, `deep:Mercury` at 60 ticks with push.
  - Record and record_a ROW lines are equal for flips, odd and deep.
- **R-d.** Checked: `_gates_of_logs` (settling_probe.gd:274-300) reads every `.log` of the directory and stamps each row with that file's `SCRIPT ERROR` count, and `SettlingGates.gates_of_run` runs H1 to H5 over every set present. So a whole default run then `--gates` prints `GATE H2 pockets: FAIL (... script errors in the set's log: 2)` among 114 lines. The set's own log prints H2 PASS (it defers the asserts to `--gates`).
  - No existing text says every set passes in a future run: REPORT's "all 109 gate lines pass" is dated 2026-12-20, and the probe header and `run_arm.sh` make no such claim.
  - The FAIL is a by-construction FAIL of a "record, not a gate", and it mislabels a B4 assert as H2's (7.3). See Important 1.
- **R-e.** Checked by script: width 16 rows by 7 plus half 4 by 5 (132), the exponents, ratios, flat-to-sleep spans, spread per gap, (90-1)*2047; vessel ticks 184, 218, 219, 263, 90 395, 41 701, 157 680 and no moving particle from 219; flips table and per-tick sums; deep tables and the PUSH-line windows (ticks 41, 43, 51, 61, 120, 121, 122, the 15 ticks before 57); odd table and END FILL derived figures; pockets per-shape maxima, ratios 0.46 to 0.71, 5 lower and 3 higher, 14 of 24 sleeping at 16 to 20, rest pressures; queue timings.
  - About 430 figures in all. Mismatches: none in the tables or arithmetic. One misread in prose: the sealed sentence (Important 3). Inconsistent rounding: pockets percent (Minor 5).
  - "2 of 40 against 1 of 40" is right: 0 + 2 against 1 + 0, said with "in the other kind of pool".
  - The vessel log is a byte copy of record_a's, not record's. The REPORT's "the record's" means the record of the laws as committed, which the earlier section names that way.
- **R-f.** Re-derived all three hand derivations: type_flips [0,3,4,6,7,8] and [0,8]; rest_push [50,0], [30,-30], [1265,0]; first places (99 981, 210 573) and (122 003, 240 787). Each fails under the wrong implementations its comment names, except "a wall's change counted" (Minor 1). Not held: the sample's offset (Minor 2) and the laying order across cells (Minor 3).
  - `type_flips` and `rest_push` are the functions `_traced_substep` and `_read_pushes` call, so they pin what the runs report.
  - The aggregation (`_flips_row`, the moving/kept/late/odd logic) is probe code with no unit hold. The `odd` count is its run-time check.
- **R-g.** The `odd` judgement is there with figures: pocket 10 292 q, sealed (misread, Important 3), three "in turn, not together", pile sorted in 12 ticks. The mask-change gap is named as unprobed. Each verdict is supported by its row once the sealed figures are corrected. The width set's judgement is missing from REPORT.md (Important 2).

### Assessment
**Task quality:** Needs fixes
**Reasoning:**
- The probes, the homed fixtures and the figures are sound and verified, and the code leaves existing rows unchanged.
- Two REPORT sentences need fixing: the missing width judgement and the misread sealed figures.
- The controller must rule on `pockets` in the default job list, which now makes every whole run's gates print an H2 FAIL by construction.

### What I ran
- Start 21:45:10, end 21:51:58 (`date`, PST, 2026-12-22).
- Reading: `cat`, `sed`, `grep`, `awk`, `cmp`, `diff`, `git show`, `git log`, `git diff --stat` (read-only) over the ledger, the diff, the logs, the fixtures and the named `src/` functions.
- Python, run with `-I`, scripts written in one command and run in the next: `rowcmp.py` (ROW equality with keys cut), `width_check.py`, `push_check.py`, `pockets_check.py`, plus one inline sum of the sealed box's excess.
- One Godot process, after checking that the lock file was absent: `timeout 600 godot --path /Users/zholobov/src/gd-alchemy-proto --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=pockets --scene=pockets:rest:10:2:1 < /dev/null > .../t15-review/rest_10_2_1.log 2>&1`, 21:46:19 to 21:46:31, status 0, no `-d`.

Processes stopped: none.
