# Task 15 of the settling plan: the risk probes (2026-12-22)

The records of the task that ran the settling design's risk probes on the committed tree
(risks 2, 4, 7, 8 and 9, with amendment 1's risk 25). Its result is read in
`tests/perf/liquids/settling/REPORT.md`, section "The risk probes (2026-12-22)"; the logs of
the probes themselves are under `tests/perf/liquids/settling/logs/risks/`. Commits: `1db86a1`
(the probes, the set `pockets`, the traces, the section) and `6cddc25` (fix round 1 after the
review). Nothing under `src/` changed.

| file | what it is |
| --- | --- |
| `task-15-brief.md` | the task as the plan of 2026-11-23 words it |
| `task-15-context.md` | the controller's context: what was built after the plan was written, and what each step reads or measures (ruling R282) |
| `task-15-report.md` | the implementer's report, with its section "Fix round 1" |
| `review-15-report.md` | the task's one review (three Important findings, ten Minor; the fixtures checked against R152's originals, about 430 figures against their logs) |
| `review-15-fix1-report.md` | the scoped re-check of fix round 1: nine findings, all addressed |
| `logs/unit_red.log` | the failing-first unit run: 1 036 run, 1 032 passed, the four new or changed tests failing |
| `logs/unit_green1.log`, `logs/unit_green2.log`, `logs/integration.log`, `logs/import*.log` | the first commit's gate |
| `logs/mutant_edits.diff`, `logs/mutant_unit.log`, `logs/mutant_import.log` | fix round 1's mutant run on a scratch copy: three wrong edits, three tests failing, each by its own |
| `logs/fix1_unit.log`, `logs/fix1_integration.log`, `logs/fix1_import.log` | fix round 1's gate: 1 036 of 1 036; 11 run, 1 passed, 0 failed, 10 skipped |
| `logs/run_risks.out` | the risk runs' driver's two lines (began, ended) |
| `review-scripts/` | the reviewer's checks of the section's figures against the logs (`rowcmp.py`, `width_check.py`, `push_check.py`, `pockets_check.py`), its own run of `pockets:rest:10:2:1` (`rest_10_2_1.log`: the stop at substep 5 seen again), and the re-check's arithmetic (`recheck_a.py`) |

The controller's rulings on this task are R282 to R285 in the ledger of the plan's execution:
the task reads the record that already exists and measures only what no row carries (R282);
the set `pockets` is run by name and is not in `run_arm.sh`'s default list (R283); the two
pocket fixtures that now stop the twin are a record under B4, which the design keeps open
(R284); which of the review's Minors rode with the fix round and which wait for the final
review (R285).
