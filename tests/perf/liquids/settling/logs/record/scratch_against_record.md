# The scratch figures beside the run of record (amendment 1, risk 29)

Amendment 1's figures were measured on a scratch copy of the tree, with the
laws behind switches (its risk 38). This table puts each of them beside the
run of record, which is the first measurement of the laws as built.

- The record: `tests/perf/liquids/settling/logs/record/`, run 2026-12-20 on
  Godot 4.8 (47 jobs, 161 rows, 109 gate lines, all PASS; `gates.log`).
- The scratch: `tests/perf/liquids/settling/diagnosis/controller/arm_c3p/`
  (every set but `width` and `rows`), `width_c3q/` (the sixteen boxes as they
  were then laid, at half a cell a column) and `width_vessel_c3p/`, each run
  on Godot 4.6.2.
- How it was compared: by a script over the `ROW` line of every scene, not by
  eye. For each scene of the scratch the fields `stop`, `ticks_run`, `rest`,
  `first_sleep`, `sorted_from`, `hash`, `twin_hash`, `wakes`, `last_wake`,
  `arrived`, the count of H8's clauses, and of the measure `spread_q`,
  `moving`, `over`, `holes`, `short`, `unsorted_q` and `live` were set beside
  the record's. The script and its outputs are kept with the task's records
  (`rows_cmp.py`, `cmp_arm_c3p_vessel.txt`, `cmp_half_boxes.txt`,
  `cmp_width_c3q_same_names.txt`).

## The result

**No figure of the scratch differs from the record where the two ran the
same scene for the same number of ticks.** The three differences risk 29
named in advance (S21's sum taken in stage 2 where the scratch took it at
stage 8; S25's rounding as a third piece of code; the re-laid boxes) leave
no trace in any end hash but the last, which is a different scene.

| scratch directory | scenes | equal on every field, end hash included | not equal |
| --- | --- | --- | --- |
| `arm_c3p` | 121 | 119 | 2: the two game scenes whose run length C13 changed (below) |
| `width_vessel_c3p` | 1 | 1 | none |
| `width_c3q`, its four water boxes against the record's `width:half:*` | 4 | 4 | none |
| `width_c3q`, its other twelve boxes | 12 | not comparable | the record has no box of oil, acid or mercury at half a cell (C16 keeps the half boxes in water alone) |

### The two differences, each traced

| scene | scratch | record | traced to |
| --- | --- | --- | --- |
| `game:laid_scaled` | 100 ticks run, no rest tick read | 130 ticks run, at rest from tick 95 | C13: the scene's run is 130 ticks. The end hash is the same in both (4544914863940141912): the scene was already still at tick 100, and the scratch's run ended before the probe's 20 ticks of confirmation. The per-tick trace lines agree for all 99 ticks both ran. |
| `game:poured` | 90 ticks run, not at rest, H8 names two clauses | 160 ticks run, at rest from tick 117, H8 names none | C13 (the run is 160 ticks) and C12 (the layering clause re-worded). The end hashes are of different ticks and cannot be compared; the per-tick trace lines agree for all 89 ticks both ran. The amendment's own long run of this scene (its 3.1) read "last motion tick 72, asleep from 117"; the record reads the last tick with a moving particle 72 and the rest tick 117. |

### What has no scratch arm

- **The sixteen re-laid boxes** (three eighths of a cell a column, C16). No
  run of them under this package existed before the record. The diagnosis ran
  seven of them under the laws as built (`diagnosis/controller/width_relaid_*.log`,
  Godot 4.6.2; the 33-column boxes were laid there with four eighths more).
  Beside the record:

  | box | as built: first tick asleep, dry columns of the film's row at the end | the record: rest tick, dry columns |
  | --- | --- | --- |
  | 16, water | 21, 1 of 16 | 27, 0 of 16 |
  | 33, water | 42, 5 of 33 | 128, 1 of 33 |
  | 33, oil | 119, 3 of 33 | not at rest when its 400 ticks end (1 particle moving), 3 of 33 |
  | 64, water | 95, 13 of 64 | 363, 1 of 64 |
  | 90, water | 224, 20 of 90 | 580, 4 of 90 |
  | 90, mercury | 106, 21 of 90 | 157, 17 of 90 |
  | 90, oil | 388, 19 of 90 | not at rest when its 800 ticks end (none moving), 16 of 90 |

  So under amendment 1's laws the film runs further over the full row under
  it and sleeps later: water at 33 columns and wider two and a half to four
  times later (at 16 columns tick 27 against 21), with none to four dry
  columns where the laws as built left one to twenty. Of the sixteen boxes of
  the record twelve are at rest; `width:33:Oil`, `width:64:Oil`,
  `width:90:Oil` and `width:90:Acid` are not when their runs end. Twelve of
  the sixteen end with at least one dry column (all but `width:16:Water`,
  `width:16:Acid`, `width:16:Mercury` and `width:33:Mercury`), which is why
  their spread reads 437 000 to 614 000 q: the film's depth beside a column it
  did not reach.
  The set is a record (H1 to H5 only, all PASS); no gate reads these figures.
  They are the design's risk 2 and the amendment's risk 27 measured, and they
  are reported to the owner with the run.
- **The `rows` set** (19 scenes, C20). Its scratch figures are amendment 3.5's
  table of scenes laid by hand. The set was run on the built tree at task A5
  (`logs/traces/rows_built.log`) and compared with that table there: every
  scene rests one tick after the table's figure, by the probe's count of a
  tick. The record's 19 rows equal that run's, rest tick and end hash, 19 of 19.

## Amendment 3.1, its last column, figure by figure

| figure | the amendment (scratch) | the record |
| --- | --- | --- |
| gate lines that fail | 3 of 98: H8 (`game:poured`), H4 (`odd:sealed`), K8's sleep clause in `pour2:wm` | 0 of 109. H8 and H4 are read as C12 to C14 word them and pass; K8's sleep clause is reading (d) under C22, reported below |
| the eruption, particles at the cap | 0 | 0 (H7: 2 rows, none at the cap) |
| the slack probe, at rest (bound 60) | tick 15 | tick 15 |
| `lay:4:m` | at rest at 26, never unsorted | at rest at 26, sorted from 0 |
| `pour2:wm`: sorted, asleep after the stop | +24, +110 | +24, +110 |
| `pour2:mw` | +14, +42 | +14, +42 |
| `game:poured` | last motion tick 72, asleep from 117 | last motion tick 72, at rest from 117 |
| its interface at rest | at most 25 391 q of mercury a cell above the row | at most 25 391 q of mercury in row 68, the two rows under it full |
| `game:laid_scaled`'s interface at rest | one row to the quantum | mercury full in rows 69 and 70 and none above; water 816 760 q in row 68 and none under |
| the family, at rest within 50 ticks (floor 53) | 58 of 58 | 58 of 58 |
| K3, the surface under a sixteenth (floor 64 of 66) | 66 | 66 of 66 (35 within a 64th) |
| the plain pours, at rest after the stop (bound 50) | +25, +35 | +25 (mercury), +35 (water) |
| the sandbox vessel, at rest after its stop | +79 | +79 (stop 184, at rest 263; spread 90 395 q over 92 columns) |
| the deep column of water, run past the probe's 60 ticks | asleep from tick 127 | not run on: the set's runs end at 60 ticks, as they did in scratch (`deep:Water` 2257 particles moving at tick 60, hash equal to the scratch's) |
| K7, the first landing speed (needs 64 210) | 85 248 | 85 248, the bubble credited at tick 7 |
| K9, the sink scenes on their counts | all | all nine |
| the heap, the trap | hash for hash as built | hash for hash as arm M1 (the tree before amendment 1's laws): `heap` 4 of 4, `trap` 1 of 1 |
| a water film with a dry edge on a mercury pool | asleep from tick 1 to 18, the mercury still | `rows:film:*` at rest from ticks 19, 7, 2 and 10 with nothing above the row (K10) |
| a row of mixed leaders, mercury 3\|5 under water | asleep from tick 18 | `rows:mix:3:5:half` at rest from 19 (K10) |
| a lone quarter-cell drop on the floor under water | asleep from tick 1 | `rows:drop:floor` at rest from 2 (K10) |

The probe counts a rest tick one later than the amendment's table of hand-laid
scenes does (R240), which is the whole of the last three rows' difference.

## Amendment 3.5, its last row ("S25 as this document writes it")

| figure | the amendment | the record |
| --- | --- | --- |
| gate lines that fail | 3 | 0, as above |
| K8: `pour2:mw`; `pour2:wm` | +14, +42; +24, +110 | +14, +42; +24, +110 |
| K9 | met | met in all nine |
| rows of mixed leaders | rest | all eight `rows:mix:*` at rest by tick 72 with 0 q above (K10) |
| films with a dry edge | rest | all five `rows:film:*` at rest by tick 24 |
| a lone drop on the floor | sleeps from 1 at any size | `rows:drop:floor` and `rows:drop:eighth` at rest from 2; on a layer from 5, under oil from 9 |
