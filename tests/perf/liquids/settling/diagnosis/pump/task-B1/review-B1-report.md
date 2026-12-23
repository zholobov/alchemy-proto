# Review of Task B1 (1625393..d0342c5): the width boxes take the tick's boundary; finding 2 closed

Reviewer: Opus 5.5 (high), 2026-12-22. Read-only on the checkout. Scratch files only under `/private/tmp/claude-501/s/920716249564/scratchpad/b1-review/`. No Godot run was made.

### Spec Compliance
- ❌ Issues found (one, plan-mandated):
  - `tests/unit/test_liquid_settle_scenes.gd:1297` and `tests/COVERAGE.md:502` place the 410 258 q particle at the film's front ("behind a lone particle of 410 258 q", "a particle of 410_258 q at its front"). The record of the same replay says otherwise (Important 1 below).
  - Otherwise compliant. The probe's three-way switch, `takes_boundary`, the caps, `live_rises`, the two tests and their pins, the record, the gate lines, the report's new section, the seven dated notes in REPORT.md and the four in the designs all match the brief, the rulings R278/R279 and amendment 2 (C24 to C29, acceptance 1 to 5).
- ⚠️ Cannot verify from diff: nothing material. Everything the focus names was checked against the committed records or the implementer's scratch logs (below). Two things rest on the implementer's scratch logs only, which sit in a temporary directory: the red run and the mutant pair. I read those logs.

### Strengths
- The probe change is small and exact. `_with_boundary` is the one decision point. The tracer's follow-by-substance block stays under `if sink:` inside `if bounded:`, so it only runs for a sink under `on`. `"boundary"` is now written only where a boundary actually ran, which fixes an old quirk: `on` used to stamp any FORM_TWIN row. The refusal comes before the opening line and before any scene runs, and it covers the empty value.
- The default sink run is the record's row, byte for byte apart from `ms`. The `--boundary=off` row of `width:16:Oil` is also the record's apart from `ms` (both diffed: empty).
- `scenes_width_boxes_relaid` is a real pin. It checks the form, the cap from `WIDTH_CAPS` and `takes_boundary` for each of the twenty boxes. Then, over every scene of all 18 sets in `SettlingScenes.SETS`, it checks that the scenes taking the boundary are exactly the twenty, which excludes `width:vessel` and every other set.
- The tests replay the brief's form exactly: `run_substeps(0, SUBSTEPS)`, then `apply(LiquidEdits.new(), <typed empty>, s.spigot.duplicate(), tick)`, stopping on the first fully skipped tick with its boundary applied. The assertions include laid, kept, the six figures and the far-wall column. The comments carry the layout derivation, the breaks, the "not a miss" mutant and the pinned-not-the-reading caveat.
- TDD was done correctly:
  - The brief's stub would have raised UNUSED_PARAMETER, so the implementer wrote `_scene` for the red run.
  - The first red run had three shadowing warnings. It was fixed at the cause (the `film_row` rename) and run again, and only the clean run was counted.
  - Every counted run went through `godot_safe.sh` with "no script error".
- The record and the texts are careful. Every figure I checked has its record: 20 of 20 table rows, all five gate lines, the queue, items 2, 5 and 8 of the cause, and the bare counts. The old text is untouched except for six lines that each keep their old text whole and gain a dated note.

### Issues

#### Critical (Must Fix)
None.

#### Important (Should Fix)
1. **The bare test's comment and its COVERAGE row put the 410 258 q particle at the film's front, and the replay's own record says the front is a different cell** (plan-mandated: the brief's Step 3 "Bare" bullet and Step 8's row word it so).
   - Where: `tests/unit/test_liquid_settle_scenes.gd:1296-1298` ("the film stops one column short of the far wall (15 of 16 columns, (16, 3) dry) behind a lone particle of 410 258 q (0.39 of a cell)") and `tests/COVERAGE.md:502` ("a particle of 410_258 q at its front").
   - What the records show: `diagnosis/pump/pincheck/pin_check_committed.log` (bare line) gives the film's row at the first sleep as `[434178, 432194, 430209, 428214, 426211, 424209, 422194, 420151, 418222, 416215, 414224, 412242, 410258, 408509, 406517, 0]`. The implementer's red run printed the same row (`b1/unit_step3b.log`).
     - The front cell, (15, 3), holds 406 517 q.
     - The fill of 410 258 q, the largest particle, is cell (13, 3), two columns back.
     - What does hold: the front ends in more than a quarter of a cell. With two particles above `SIZE_MAX_Q` and (13, 3) holding exactly the largest, (15, 3) is most likely the second one, about 0.39 of a cell.
   - What the spec says: amendment 2 (item 2, C27) only says that the box "ends with a particle of 410 258 q", the largest. The location is the brief's addition. The REPORT.md bullet for item 2 (line 3422) keeps the amendment's wording and is correct.
   - Why it matters: a test comment and a coverage row state a figure that the replay record contradicts. It is also not pinned: the test asserts the largest size, not where it is.
   - Fix: say "the largest particle 410 258 q (0.39 of a cell)" with no location. If the front should be named, say "the front cell (15, 3) holding 406 517 q, above `SIZE_MAX_Q`" and cite `pin_check_committed.log`'s film row. This needs the controller's word, since the brief gave the text.

#### Minor (Nice to Have)
1. **The comments label the bare reach as derived** (spec-mandated wording: C27 says "the total and the two reach counts are checked by hand from the layout").
   - Where: `tests/unit/test_liquid_settle_scenes.gd:1299` and `:1329-1330`, "The amount and the reach are counted from the layout".
   - What is wrong: 16 of 16 can be read from the layout, but the bare 15 of 16 is decided by the run. The count above `SIZE_MAX_Q` (2 and 0) is in neither list. The file's own header, and T1, ask that run-decided figures be labelled as replay pins.
   - Fix: "the amount is counted from the layout; the reach (15, run-decided) and the count above `SIZE_MAX_Q` with the tick, the hash ... are replay pins". Or leave it as the spec has it, by the controller's word.
2. **A bare `--boundary` with no `=` is silently ignored and gives the default form** (`settling_probe.gd:178-180`, the existing parser keeps only `--k=v`). The plan's focus case is covered (`--boundary=` and `--boundary=maybe` are refused). Still, `--boundary` typed alone to mean `on` would run the sink set bare with no word. This predates the task, but the switch is now three-way. A one-line refusal of any `--boundary` argument without `=` would close it.
3. **REPORT.md:3429 cites the TDD evidence and the suite's 1 033/1 033 to `.superpowers/sdd/2026-11-23-liquid-settling/task-B1-report.md`**, which is git-ignored (`.gitignore:21`). The report's earlier citations of the workspace say "in the plan's workspace" (e.g. lines 2545, 2810). This one does not, so a reader may look for it in the repo. Add "in the plan's workspace", or move the record into the repo with the round's other SDD records.

Judged and not findings:
- The mutant copy's one WARNING (unused `count` in `_split`) is caused by the brief's own replacement line. It is in a run that is meant to fail and is not counted, the wrapper said "no script error", and the tree's suite runs have no warning.
- The first red run with three warnings was not counted, and the warnings were fixed at their cause.
- The extras (usage line, `var ok: bool =`, `film_row`) are sound and change no assertion.
- The trailer follows R278. The offered-relief counts are R280's.

### Checks run
Each check outside the diff, with the risk it was for:
1. **Risk: src/ or the frozen files changed.** `git diff --stat 1625393 d0342c5 -- src data settling_gates.gd settling_measure.gd diagnosis logs/record`: empty. `git log -1 d0342c5 -- src`: 4aee27a, as the section says. `@warning_ignore` and `float(` in the diff: none.
2. **Risk: an old `_boundary` use left with changed meaning, or a parse gap.** `git show d0342c5:settling_probe.gd | grep boundary` and the parse lines 176-200. No other use. The refusal comes before the opening line. A bare `--boundary` is ignored (Minor 2).
3. **Risk: the set list misses a set, so the over-every-set pin is partial.** Read `SETS`, `WIDTHS`, `WIDTH_LIQUIDS`, `WIDTH_ROWS` and `_box_width` in `settling_scenes.gd`: 18 sets, 4 by 4 plus 4 half boxes, the film row y = 3.
4. **Risk: counted runs invalid or with warnings.** Grepped the implementer's logs `b1/unit_step3{,b}.log`, `unit_step4/8/12.log`, `integration_step8/12.log`, `mutant_pair.log` and `import_step8/12.log`:
   - Red (3b): 1033/1030/3, the three named fails with the brief's got-figures, no WARNING, no SCRIPT ERROR, "no script error".
   - Green, step 8 and step 12: 1033/1033, no warning, "no script error".
   - Integration: 11, 1 passed, 10 skipped, "no script error".
   - Mutant pair: `[PASS]` bare and `[FAIL]` boundary with `[63, 1915649483234027728, 15, 410258, 2, 176]` and the far column 0. Its one WARNING comes from the mutant edit.
   - The mutant copy's `stage_merge_split.gd` differs from c5837b3 in the one line only. Its three test files are byte-identical to the tree's.
5. **Risk: the probe's default sink form or the off form drifted.** `b1/smoke/`: `off_row.txt` against `record_row.txt` (diff empty). The `own/sink__sink_1.log` ROW against `logs/record/sink__sink_1.log` with `ms` cut (cmp equal). `refuse_maybe.log` and `refuse_empty.log` each hold the one refusal line.
6. **Risk: the record's figures differ from the logs.** `b1-review/check.py`:
   - The arm: 21 logs, each with one ROW and no SCRIPT ERROR/ERROR:/WARNING line. The vessel's log is byte-identical to `record_a/`'s.
   - `rows.md` against every log's ROW: 0 differences in first sleep, rest, ticks run, fixed, wakes, books, above max, largest, spread, live, rises, falls and hash. Every row has `"boundary": 1`. The bare first sleeps match `logs/record/`.
   - `rows.md` equals `rehearsal/rows.md`. The REPORT.md table against `rows.md`: 20 rows, 0 differences.
   - Every log's first line is v4.8.stable.official.6b1d9928d and its last line is the probe's closing line. `queue.txt` holds status 0 twenty times. The start is 19:39:57 (end minus seconds of the first seven jobs), the end 20:05:41, and the five longest jobs are as written.
7. **Risk: the prose figures have no record.** `b1-review/check2.py` and greps:
   - Bare above-`SIZE_MAX_Q` counts in `logs/record/`: 18 boxes, 1 to 38, the two at 0 being `16:Acid` and `half:16`. Bare dry columns: 12 of 20.
   - Vessel: rest 263, hash -3378582214554122074. `logs/record/gates.log`: 109 GATE lines, width "17 at rest".
   - Rises 7 to 140, spread 22 039 to 178 533, each under (w - 1) * 2 047.
   - Item 2: `dcells_33oil_400.log` gives (30, 3) one particle of 404 742 q, with (31..33, 3) empty.
   - Item 5: both `c_v1_t_w{33,90}_Oil_e3_b1_trace.log` have 0 relief lines, END first sleep 246 and 1291, hashes -9026395124073475609 and -9071139663642443665.
   - Item 8: in the `mutant_a/` ROWs, 72, 269 and 1510 are each held 20 ticks, with largest 195179, 197659 and 205247, every column reached and 0 above max. In the `mutant_b/` ROWs, 16 is on 1915649483234027728 with 410258 and 15 of 16, and 33 has -1 at 400 ticks with 30 of 33.
   - `spike-pump-logs/diff_v1.diff` exists.
8. **Risk: the location of the 410 258 particle (Important 1).** `pincheck/pin_check_committed.log`, the film array of the bare line, together with the film row printed in `b1/unit_step3b.log`.
9. **Risk: rewritten old text, or a note missing.** `b1-review/check3.py`: in all four documents each removed line is kept whole as the prefix of its replacement (six lines). `check4.py`: the 6.11 paragraph is the brief's word for word with R279's one replacement, placed after 6.11's last bullet and before "## 7". The five REPORT gate lines are verbatim from `gates.log`. The placement of the other notes was read in the diff.
10. **Risk: the REPORT cites a record outside the repo.** `git check-ignore` on the task report: ignored (Minor 3).
11. **Crash reports:** `~/Library/Logs/DiagnosticReports/` holds no Godot report after 2026-12-16.

Processes stopped: none. No Godot process was started.

### Assessment
**Task quality:** Needs fixes
**Reasoning:** The code, tests, record and dated notes are sound and agree with their records throughout. One plan-mandated sentence, in a test comment and its coverage row, puts the 410 258 q particle at the film's front, and the replay's own record shows the front cell holds 406 517 q. It should be corrected, with the controller's word, in the fix round that is already planned for R280.
