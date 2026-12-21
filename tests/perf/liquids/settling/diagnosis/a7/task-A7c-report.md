# Task A7c: the report of the run of record (2026-12-20)

Status: DONE_WITH_CONCERNS. Commits: none. Processes stopped: none (no Godot run; only my own Python scripts, each under `timeout`).

## What was written

- `tests/perf/liquids/settling/REPORT.md`:
  - one line at the head of the arms' section (line 370), saying that arms M1 to M3 measured the tree before amendment 1's laws and pointing to the new section;
  - the new section "Run of record: amendment 1's laws as built (2026-12-20)", appended at the end (lines 2446 to 3341, **896 lines**, 161 scenes tabled).
- `tests/perf/liquids/REPORT.md`:
  - a dated update at the end of the eruption's entry ("Update, 2026-12-20: cured by S19"), with a table from the record's two eruption ROW lines and H7's gate line; the old account is left untouched;
  - a short section at the end pointing to the run of record.
  - Fact 44 (the eruption among "Facts established") was left as written; the update sits in the eruption's own entry only.
- `tests/perf/liquids/settling/logs/engine48/`: a copy of the workspace's `engine48/` (`cp -R`, `diff -r` identical).

The section is made by `task-A7c-logs/build_section.py` from `section_template.md` (the prose) and the logs (every table and the gate block), then put in place by `apply_section.py`. The liquids report's edit is made by `apply_liquids.py`.

## Checks (`task-A7c-logs/check.py`, output `check.txt`)

- 896 lines.
- 111 GATE lines quoted, each word for word a line of `gates.log` or `gates_floors.log`. All 109 lines of `gates.log` are in the section; the other two are K3's floors line and K8's line, quoted again under K8.
- 161 (set, scene) rows tabled in "The tables, set by set", exactly the logs' 161, none unknown. No first-column scene name anywhere in the section is missing from the logs.
- The never-asleep table names exactly the 10 rows with `first_sleep` -1: none missing, none added.
- Two `CONTROLLER TO COMPLETE` marks.
- `git status --porcelain`: besides the files already modified before this task, it shows my two REPORT.md files and `logs/engine48/`, plus the controller's `diagnosis/a7/`. No `git` command that changes anything was run.

## The never-asleep rows (10)

| class | count | rows |
| --- | --- | --- |
| (a) the pressure solve's cycle | 4 | the four mercury `sink` rows |
| (b) the pump | 2 | `width:33:Oil`, `width:90:Oil` |
| (c) cut by the set's cap | 3 | `width:64:Oil`, `width:90:Acid`, `sink:oil_in_water` |
| (d) a set not run to its rest | 1 | `deep:Water` |
| (e) cannot class | 0 | |

## Where every figure comes from

`R` below is `tests/perf/liquids/settling/logs/record/`, `A7` is `tests/perf/liquids/settling/diagnosis/a7/`, and `L` is `.superpowers/sdd/2026-11-23-liquid-settling/task-A7c-logs/`.

### Tables (script, then logs)

| table in the section | script | logs |
| --- | --- | --- |
| the four mercury sink rows (finding 1) | `L/build_section.py` `mercury()` | `R/sink__*.log` (ROW and TICK lines), `A7/task-A7-remedy-logs/probe_compare.txt` |
| finding 1, since which law | read by me; not a script | `A7/task-A7-diag1-logs/d1b_t_*.log`, `d1b_wti.log`; the diag1 report's table (lines 140 to 147) agrees |
| finding 2, the 33 box by tree | read by me; not a script | `A7/task-A7-diag3-logs/plain_65_33oil.log`, `plain_43_33oil.log`, `plain_f2_33oil.log`, `d3_33oil.log`, `plain_nos22_33oil.log` |
| the never-asleep rows | `L/build_section.py` `awake()`; also `L/awake_rows.py` → `awake_rows.txt` | `R/*.log` ROW lines; the "past the record" column from `A7/task-A7-diag3-logs/d3_*.log` and `probe_compare.txt`; `deep:Water`'s 127 from the amendment's risk 34 |
| the gate block, 109 lines | `L/build_section.py` `gates()` | `R/gates.log` |
| the floors line | `L/build_section.py` `floors()` | `R/gates_floors.log` |
| K8's four readings | `L/build_section.py` `k8()` | `R/pours2__*.log` ROW lines |
| the sixteen re-laid boxes | `L/build_section.py` `width()` | `R/width__*.log` ROW lines; `diagnosis/controller/width_relaid_*.log` (4.6.2); past the cap from `A7/task-A7-diag3-logs/d3_*.log` |
| the jobs table and every set's tables | `L/tables.py` → `tables.md`, `tables.txt` | `R/*.log` TABLE, TALLY TABLE and ROWS TABLE lines; job seconds from the probe's own lines |

### Prose figures

- Run times, 47 jobs, every status 0, the command: `R/queue.txt` (`L/figures.py` → `figures.txt`). The engine string is the first line of every `R/*.log`. There are no SCRIPT ERROR, ERROR:, WARNING or Assertion lines, and no .part or .cut file (`figures.txt`).
- Finding 1:
  - The mechanism (1 200 flips, 30 cells, rows 6 to 10, at most 11, inv_rho 65 536 to 54 827, the decay of 1.3 percent): `A7/task-A7-diag1-report.md`, item 1 and its table at lines 198 to 209, with `d1c_first_*.log`.
  - The whole cell (1 680 flips, no store; rests at 28 with S24 and at 29 on the working tree): `A7/task-A7-diag1-logs/d1c_tree_t_84ef44e_full.log`, `d1c_tree_t_65e9fc6_full.log`, and the report's table at lines 238 to 245.
  - The eighteen pools: `A7/task-A7-remedy-logs/w1_compare_three.txt`.
  - The remedies: `remedy_a.diff` and `remedy_b.diff` (read).
  - The unit runs on the copies: `unit_remedy_a.log` and `unit_remedy_b.log` (1 027 run, 1 017 passed, 10 failed). Their names were checked against `task-A7b-logs/gate_unit_1.log` and `gate_unit_2.log`.
  - The current suite (only `twin_lone_tracer_pool_rests` fails): `task-A7d-logs/r2_gate_unit.log`.
  - What adopting a remedy would take: `A7/task-A7-sleep-defect.md`, lines 136 to 141.
- Finding 2:
  - The mechanism, the p235, p587 and p589 figures, 656 to 720, tick 925, about 1 140, about 250, column 27 against 30, and the box laid at half a cell (273): `A7/task-A7-diag3-report.md`. The figures were checked in `d3_box33oil4.log` (END first_sleep 273), `d3_90oil.log` (reps 9 854) and `d3_90oil_cycle.log`.
  - The "not established" list follows the report's own list at lines 546 to 560.
- The width bullets (12 of 16 asleep, 12 with a dry column, spreads from 436 984 to 614 455, water 27, 128, 363 and 580, the dry columns 0, 1, 1 and 4): the width table above.
  - As built, 21, 42, 95 and 224 and 1, 5, 13 and 20: `diagnosis/controller/width_relaid_*.log`, and the amendment's 8.5.
  - The half boxes, 28, 99, 318 and 537 and their spreads: `R/width__width_half_*.log`.
  - Arm M1's same boxes never asleep: `tests/perf/liquids/settling/logs/m1/width__*.log` (`L/m1_half.py` → `m1_half.txt`).
- The risk lines:
  - flips: `R/flips.log`.
  - `game:poured` (72, 40, 69, 117): `R/game.log`, via `figures.txt`.
  - K1, K3 and K4: `R/gates.log`.
  - `rows:mix:*` and `rows:rec:*` (the column figures): `R/rows.log`, via `figures.txt`.
  - K7: `R/gates.log`.
  - The vessel: `R/width__width_vessel.log`.
  - deep: `R/deep.log` SCENE lines.
  - K9: `R/gates.log`.
  - heap and trap against M1: `L/scratch_check.py` → `scratch_check.txt`.
  - iron 72 against the amendment's 71: `R/rows.log` and the amendment's risk 36.
- The scratch summary (119 of 121, the two named differences, 5 of 5, 124 scenes, rows 19 of 19): `R/scratch_against_record.md`, checked by `L/scratch_check.py` → `scratch_check.txt`, and `logs/traces/rows_built.log`.
- B4 and the size rule:
  - Passes closed, books and books_bad, wakes, live_moves_asleep, the largest falls, after_mend, ticks over, and taken by kind: every ROW line, via `L/figures.py` → `figures.txt`.
  - The momentum percentages: `L/momentum.py` → `momentum.txt`.
  - The watch figures and the pairs at the pass cap: ROW lines, via `figures.txt`. The pairs total 1 312, 1 295 of them in `sliver`.
  - B4's narrower margin under S24: `review-A4-report.md`, line 58.
- The engine (47 ROW lines, 33 hashes, 73 GATE lines, unit 967 run and 64 failed, the integration run 11, 1, 10): `logs/engine48/` against `logs/m1/` and `task-A1-logs/step1_unit.log`, via `L/engine_cmp.py` → `engine_cmp.txt`.
- "Seen in the unit scenes":
  - The bubble, 52 427 and 69 903: `A7/task-A7-diag1-report.md`, item 4, lines 359 to 461.
  - The sealed boxes (136 from tick 33, 132 from tick 32): the same report, lines 300 to 320.
  - The stream particle (43 691, 173 644, 187 845, first on the S25 tree): `A7/task-A7-diag2-report.md`, note 7, lines 466 to 499.
  - The ash (64 512, since the settle stage): the same report, note 8, lines 546 to 602.
  - `_set_energy`: `task-A7d-report.md`, lines 500 to 512 and 540.
- The eruption update in the liquids report: `R/eruption.log` ROW lines and H7 (`L/apply_liquids.py`). The old table's counterfactual row 524_916 and 130_915 was read from the same report.

## Where a log and the handover or a diagnosis report disagreed

1. **The longest jobs.** The handover lists them as the vessel 7 065 s, `odd` 1 495, `deep` 1 411, `width_half_90` 1 183 and `rows` 560. `queue.txt` shows four longer jobs that the list leaves out: `width_90_Oil` 1 698, `width_90_Acid` 1 660, `pours2_wm` 1 623 and `family` 1 522. The section gives the log's list.
2. **The 33 box's first sleep on the record's tree.** The addendum asks for each of the 33 box's figures "from its plain_*.log". The record tree's 1 260 is not from a plain log:
   - it comes from `d3_33oil.log`, the instrumented driver, which reproduces the record's hash at tick 400;
   - `plain_t_33oil.log` ran that tree to tick 300 only and ends at -1;
   - `plain_f2_33oil.log` (S21, S22 and S24) gives 1 260.
   The section's table says so in its log column.
3. **The sleep defect's two copies.** The workspace's `task-A7-sleep-defect.md` is newer than the copy in the repository: it adds a summary of diagnosis 3 and a "Draft of the amended wording". The section cites the repository's path, as the brief asks, and its figures are the same in both copies.
4. **`deep:Mercury`.** It reads "at rest -1" but its first sleep is 57: it is asleep and not held 20 ticks before its 60 ticks end. This is not a disagreement, but a reader of the tables alone could take it for one, so the section says it.
5. **The amendment's iron row.** Risk 36 gives 71 for `rows:mix:3:5:iron`; the record has 72. The section gives both and does not explain the difference.

## Concerns

- **Finding 1 cannot be seen in the gates.** The four mercury sink rows never sleep while all 109 lines pass, because no gate reads sleep in `sink`. The section says this outright.
- **Width boxes not asleep at the cap.** Two of the four width boxes that are not asleep at their cap are cut by the set's cap, not by a defect (asleep at 968 and 851 when run on). The cap of 800 is shorter than these boxes' tail. Whether the set's cap should grow is not mine to say; it is reported.
- **The two marks.** The two `CONTROLLER TO COMPLETE` marks remain: the whole record on remedy A's copy, and `width:90:Oil` with S22's pressure off.
- **The remedy's unit runs.** These were made before the last re-derivations of the suite (A7d). The section dates them as "as it stood before the last re-derivations"; they were not run again on the present suite.
- **Fact 44.** In `tests/perf/liquids/REPORT.md`, Fact 44 still states the eruption as a fact of the old laws, with no pointer to the update. I left the "Facts established" list as written. A one-line pointer there is the controller's call.
