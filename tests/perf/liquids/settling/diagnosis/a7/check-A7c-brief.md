# Check of the report section "Run of record" (figures traced to their logs)

You check; you change no file but your own report. You run no Godot.

## What is checked

`tests/perf/liquids/settling/REPORT.md`, the section that begins at the
heading "## Run of record: amendment 1's laws as built (2026-12-20)" and
runs to the file's end, and in `tests/perf/liquids/REPORT.md` the dated
update at the end of the eruption's entry and the last section ("The
settling redesign's run of record"). They were written today by one seat
from logs; two passages of "Open findings" were completed by the
controller afterwards. The owner of the project reads this before
deciding on two open findings, so a wrong figure or a sentence that says
more than its source costs a wrong decision.

Sources, all in the repository:

- the run's logs: `tests/perf/liquids/settling/logs/record/` (47 job logs,
  `gates.log`, `gates_floors.log`, `scratch_against_record.md`,
  `queue.txt`). The kinds of line are described at the head of
  `tests/perf/liquids/settling/REPORT.md` ("What it prints").
- the diagnosis records: `tests/perf/liquids/settling/diagnosis/a7/`
  (`README.md` says what each file is). Paths inside those reports are
  the workspace's; the files are the ones in that directory.
- the writer's scripts and its own check:
  `.superpowers/sdd/2026-11-23-liquid-settling/task-A7c-logs/` and
  `task-A7c-report.md` beside it (which figure came from which log).

## What to do

1. **Every figure** of these subsections, one by one, against the source
   the sentence names (or, where it names none, the source the writer's
   report gives): "At a glance", "Open findings" (both findings, every
   table cell and every number in the prose), "The rows that end never
   asleep", and "Seen in the unit scenes". Open the log and find the
   line. A figure you cannot find is a finding, not a pass.
2. **The gate lines**: by a script of yours, every line of the section
   that begins `GATE ` is in `logs/record/gates.log` word for word, and
   their count is 109.
3. **The tables per set**: forty cells chosen by you across at least ten
   different sets, each against the `ROW` or `TABLE` line of its scene.
   Choose some from the ends of tables and some from rows with unusual
   values. Also: the count of distinct scenes tabled is 161, and the
   table of never-asleep rows names exactly the rows of the record whose
   `first_sleep` is -1 (by a script of yours over the `ROW` lines).
4. **K8's four readings and the risk lines**: every figure against its
   log.
5. **The two additions to `tests/perf/liquids/REPORT.md`**: every figure.
6. **Reading**: mark any sentence that states as measured something its
   source gives as inferred or as not established; any sentence that
   softens or overstates one of the two open findings against its source;
   any shorthand a reader outside the work cannot follow (a task number of
   the plan, a snapshot hash, a ruling number with no words on what it
   ruled). Do not rewrite for taste.

One bullet under finding 1's "What was tried" (the unit suite on the
remedy's copies) may gain a clause while you work: a run is going. Check
it as it stands.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/check-A7c-report.md`: for
each of the six parts what you checked (how many figures, which
scripts) and each mismatch with the report's line number, the sentence or
cell, the source line, and what the source says. Then reply with ONLY, in
under 15 lines: the count of figures traced and of mismatches per part;
each mismatch in one line with its line number; the report path;
"Processes stopped: none".
