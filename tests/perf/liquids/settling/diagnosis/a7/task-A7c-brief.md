# Task A7, part c: the report of the run of record

Task A7 of the amendment plan is done in three parts, one seat after another
(ruling R257). Parts a and b (done before you) brought the unit tests in
line with the laws and set the gates' floors. You are part c: you write the
record's report. You run no Godot process and change no file under `src/`
or `tests/unit/`. Nothing is committed by any part.

Your requirements are three files, in this order:

1. `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-brief.md`, **Step 2
   only**.
2. `.superpowers/sdd/2026-11-23-liquid-settling/task-A7-carried.md`,
   **section D, every line**.
3. `.superpowers/sdd/2026-11-23-liquid-settling/task-A6-handover.md`, whole:
   the controller's reading of the run of record. It is your outline and your
   list of what must be in the report; it is not your source of figures.

## The rule of this part

**Every figure in the report is read from a log, by you, at the time you
write it.** The handover, the amendment and these notes say what to look
for; none of them is quoted as a source. Where a figure of the handover and
the log disagree, the log stands and your report to the controller says so.
Tables are made by a script over the logs' own `TABLE`, `TALLY TABLE`,
`ROW` and `GATE` lines (kept under your log directory and named in the
report), not typed.

## Scope, exactly

Yours:

- `tests/perf/liquids/settling/REPORT.md`: a new section **"Run of record"**
  after the arms' section ("The stage wired in: the arms of the settling
  plan's Task 14"), in the file's own style (read "Run base" and the arms'
  section first for how tables, gate lines and findings are set out). It
  holds, as Step 2 and section D ask:
  - what was run, when, on which engine and tree, and where the logs are;
  - the gate lines (all of `logs/record/gates.log`, and, if part b made it,
    a line on `logs/record/gates_floors.log`: the same record read against
    the floors as they now stand);
  - the tables per set, from the 47 logs;
  - K8's four readings per pour, with C22's sentence on reading (d);
  - A6's risk lines, each with its figure read from the log;
  - the summary of `logs/record/scratch_against_record.md` and a pointer to
    it;
  - the finding on the re-laid width boxes, as measured, with the as-built
    figures beside it and their source, and what it is and is not (a record
    no gate reads; the design's risk 2 and the amendment's risk 27);
  - B4's margin line, the size rule in motion, the tracer's counts, the
    engine line;
  - what the record does not show: `deep` is not run to its rest; three
    liquids in one row were not run (amendment risk 37); the device is not
    measured; the re-laid boxes of oil and one of acid are not at rest when
    their runs end.
  And one line at the head of the arms' section saying that arms M1 to M3
  measured the tree before amendment 1's laws.
- `tests/perf/liquids/REPORT.md`: a short section that points to the run of
  record, and the eruption's entry brought up to date: cured by S19
  (amendment 5.1), with H7's printed integers from the record
  (`logs/record/eruption.log` and the H7 line of `gates.log`). The older
  account of the eruption stays as history; do not rewrite it.
- `tests/perf/liquids/settling/logs/engine48/`: a copy of the workspace's
  `engine48/` (`.superpowers/sdd/2026-11-23-liquid-settling/engine48/`), cited
  by that path in the engine line. Read `engine48/` first and say in the
  report what it compared (which jobs, which suite) in its own figures.

Not yours: everything else. In particular no gate's floor, no test, no
probe code, no log of the record is edited; `tests/COVERAGE.md`,
`project.godot` and `docs/` are not touched.

## What the brief cannot know

- **Names.** The amendment is
  `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`:
  section 5 the laws (S19, S20, S21, S22, S24, S25), 8 the acceptance (C12 to
  C17, C20, C22; K10), 11 the risks by number. "The design" is
  `docs/superpowers/specs/2026-11-23-liquid-settling-design.md` (its section
  10 the gates H1 to H8 and K1 to K9). Read only the sections you cite.
- **The reader.** The report is read by the project's owner, who knows the
  design but was not in the work, and later by whoever tunes these laws.
  Write whole sentences; define a term or a set's name where it first
  appears in the section; say what a figure means before giving it; put
  what was found before how it was found. Do not use the workspace's
  shorthand (task numbers of this plan, snapshot hashes, ruling numbers
  without what they ruled) where a plain phrase does; where a ruling or a
  clause is cited, say in a few words what it says.
- **Two things are reported as measured, not argued.** K8's reading (d) in
  the water-onto-mercury pour (asleep 110 ticks after its stop against the
  design's 100), and the re-laid width boxes. Neither is a gate lost.
  Neither is softened: give the figures, what the amendment said in advance
  (it forecast the first; it gave no forecast for the second under its own
  laws), and that both go to the owner.
- **Part b's hand-back** (`task-A7b-report.md`) has the floors as they now
  stand and the suite's count; cite the floors from
  `tests/perf/liquids/settling/settling_gates.gd` itself.
- **The logs' line kinds** are described at the head of `REPORT.md` ("What
  it prints") and of `tests/perf/liquids/settling/settling_probe.gd`. A job
  log's own `GATE` lines read "FAIL (incomplete: ...)" for a set split over
  several jobs: they are not the set's verdict; `gates.log` is.
- **Size.** The arms' section gave every scene of three arms (about 1 400
  lines). For the record give every scene once (the per-set tables), and
  keep the prose short: the section's first screen should let the owner see
  the verdict, the two reported figures and where to look next.

## Your gate

- Every figure traced: your report to the controller lists, for each table
  and each prose figure of the section, the log (and for a table the script)
  it came from.
- A check of your own, by script: every `GATE` line quoted in the section is
  in `gates.log` word for word; every scene named in a table is in the logs;
  the count of scenes in the tables is 161.
- `git status --porcelain` shows, of your doing, only the two `REPORT.md`
  files and the new `logs/engine48/` directory.

## Report

`.superpowers/sdd/2026-11-23-liquid-settling/task-A7c-report.md`; logs and
scripts under `task-A7c-logs/`. Then reply with ONLY, in under 15 lines:
Status; "Commits: none"; the section's length in lines and the count of
scenes tabled; any figure where a log and the handover disagreed; your
concerns; the report path; "Processes stopped: none" (you run no process
but your own scripts).

---

# Addendum (2026-12-20, late): what was found after this brief was written

Read this before you start. Where it and the text above disagree, this
stands. The engine is Godot 4.8 (the common rules file says 4.6.2).

## What happened

After the run of record, ten unit tests contradicted the tree. Three
diagnosis seats traced them and five scenes of the record that end never
asleep. Nine tests were hand derivations that the laws moved and were
re-derived. One, `twin_lone_tracer_pool_rests`, shows a defect and stays
failing until the owner decides. Two findings came out of it that the
owner has not seen, and the report must put both in front of them.

The records are in the repository, beside the earlier diagnosis records:
`tests/perf/liquids/settling/diagnosis/a7/` (its `README.md` says what
each file is). Cite them by that path. They are sources: quote a figure
from a log under them, read by you, as the rule of this part says.

## What changes in the section "Run of record"

**1. A subsection "Open findings", directly after the verdict, on the
section's first screen.** Two findings, each in this order: what happens,
in one or two sentences a reader with no context follows; where the record
shows it; since which law; how wide; what was tried; what is not
established.

- **A still pool whose pressure solve cycles never sleeps.** Sources:
  `diagnosis/a7/task-A7-sleep-defect.md` (the controller's note: read it
  whole, it is your outline for this finding),
  `task-A7-diag1-report.md` item 1 and its logs, and
  `task-A7-remedy-logs/` (`unit_remedy_a.log`, `unit_remedy_b.log`,
  `w1_compare_three.txt`, `probe_compare.txt`, `remedy_a.diff`,
  `remedy_b.diff`). In the record: the four mercury scenes of the sink set;
  give their rows from the record's logs (never asleep, nothing moving, no
  velocity other than 0) and say why no gate caught it (no gate reads sleep
  in that set). Say plainly that the cause is older than the amendment and
  that the amendment's density law (S25) is what leads a small drop of
  mercury into it. The remedy: say what it is in two sentences, that it was
  tried on scratch copies and is NOT in the tree, what the runs on the
  copies gave (the unit suite; the eighteen hand-laid pools; the nine
  record jobs re-run, from `probe_compare.txt`), and that the choice is the
  owner's. The whole record was also run on the remedy copy; that run was
  not finished when this was written: do not quote a figure from it; leave
  one sentence that says the comparison is in
  `diagnosis/a7/task-A7-remedy-logs/` and mark the place with the words
  `CONTROLLER TO COMPLETE` so that it is found.
- **A film's front can pump a floor particle back and forth for a long
  time, in one box for ever.** Source:
  `diagnosis/a7/task-A7-diag3-report.md` and its logs. In the record:
  `width:33:Oil` and `width:90:Oil`. Give the 33 box's table of first tick
  asleep by tree (68, 67, 1260, 1260, and 67 with S22's pressure off), each
  from its `plain_*.log`; the 90 box's cycle of 45 substeps from tick 1575,
  from `d3_90oil_cycle.log`; what the report says is not established. No
  remedy was tried: say so, and that the composition is of clauses each
  followed as written. One run more is being made by the controller (the
  90 box with S22's pressure off): leave a second `CONTROLLER TO COMPLETE`
  mark where its result belongs.

**2. The rows that end never asleep.** In place of the bullet "the finding
on the re-laid width boxes" and of the last clause of "what the record
does not show": by a script over the record's `ROW` lines, list every row
whose first sleep is -1, and class each one, in a table: (a) the pressure
solve's cycle (finding 1); (b) the pump (finding 2); (c) cut by its set's
cap while converging or still travelling, with the tick at which
diagnosis 3 measured it asleep beside it (`width:64:Oil` 968,
`width:90:Acid` 851, `sink:oil_in_water` arrives 207 and sleeps 208; read
each from its log); (d) a set whose runs are not made to reach sleep (say
which and why, from the handover and the probe's own header); (e) any row
you cannot class: say so, do not guess. The as-built figures of the
re-laid boxes stay beside the width table as the brief above asks; the
sentence on what the finding "is and is not" now says what diagnosis 3
measured.

**3. A short subsection "Seen in the unit scenes".** Behaviour under these
laws that the unit tests showed and the record's sets do not hold; the
owner has seen none of it. One or two sentences each, with the report and
item it is traced in. The list is the line beginning "For the owner at the
pause (observed behaviour" in
`.superpowers/sdd/2026-11-23-liquid-settling/carry-forward.md` (section
"From A7's diagnoses and A7d"): take each item of that line, check it
against the diagnosis report it names (`task-A7-diag1-report.md`,
`task-A7-diag2-report.md`, and for the bubble's energy
`.superpowers/sdd/2026-11-23-liquid-settling/task-A7d-report.md`, section
"Fix round 2"), and write only what the report shows. Add the line
"Not established by the diagnoses" of the same section as its own short
list.

**4. One sentence on the test.** `twin_lone_tracer_pool_rests` is the unit
test that holds finding 1's pool; it fails while the finding is open, and
it is the only test of the suite that does. No count of the suite.

## What does not change

Everything else the brief asks for: the gate lines, the per-set tables,
K8's four readings, the risk lines, the scratch comparison, the engine
line, the eruption's entry, the copy of `engine48/`. Your gate is as
written, with two additions: your script's table of never-asleep rows
names every row of the record with first sleep -1, none missing and none
added; and `git status --porcelain` may also show
`tests/perf/liquids/settling/diagnosis/a7/` (the controller's, not to be
edited by you).

The first screen of the section now holds: the verdict on the gates (all
109 lines pass), the two open findings in two sentences each with where
to read on, and the two reported figures (K8's reading (d), the re-laid
boxes). The gates passing and the findings being open are both true; the
report says both and softens neither.
