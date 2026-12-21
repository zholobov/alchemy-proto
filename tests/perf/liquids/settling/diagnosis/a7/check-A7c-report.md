# Check of the "Run of record" section (A7c): figures traced to their logs

Checker's report, 2026-12-20. Nothing in the repository was changed; no Godot run; no process stopped. Scripts in `check-A7c-logs/` (`lib.py` reads the ROW lines; `c1.py` gates and never-asleep rows; `c3.py` every set-table row against the logs; `c3b.py` per-set seconds). Line numbers are those of `tests/perf/liquids/settling/REPORT.md` unless said.

## Counts

| part | figures traced | mismatches |
| --- | --- | --- |
| 1. At a glance, Open findings, never-asleep rows, unit scenes | about 330 | 2 (lines 2500, 2795) + 1 note (2536/2551) |
| 2. Gate lines | 109 lines + K8 line + floors K3 line | 0 |
| 3. Tables per set | 339 table rows (every row of every set table, not 40 cells) = about 6 500 cells; 161 rows; 10 never-asleep rows | 0 (one note on "distinct") |
| 4. K8 four readings, risk lines, B4 block, tracer, pairs | about 120 | 1 (line 2730) |
| 5. `tests/perf/liquids/REPORT.md` additions | 28 | 0 |
| 6. Reading | n/a | 3 sentences stating as measured what the source infers; shorthand listed below |

## Part 2: gates

`c1.py`: the section holds 111 lines starting `GATE `: the block of 109 (lines 2558 to 2666), the K3 floors line (2672) and K8's line (2689). All 109 of the block are in `logs/record/gates.log` word for word and are exactly its 109 lines (none missing, none extra). K8's line is in `gates.log`. The K3 line at 2672 is in `gates_floors.log` (the one line that differs). `gates_floors.log` has 109 lines. Count 109: confirmed.

## Part 3: tables

- `c3.py`: every table row of "The tables, set by set" (339 rows, both tables of each of the 18 sets) is a line of some job log's `TABLE` / `TALLY TABLE` / `ROWS TABLE`, character for character: 0 rows not found. (The 24 log rows not in the report are sliver-set extra tables, not claimed.) That covers well over forty cells in all 18 sets, ends of tables and unusual rows (deep, sliver, eruption, vessel) included.
- Scene counts per set and the "wall seconds" column: counts equal the ROW counts per set; the seconds are the floors of each row's `ms`/1000 summed (pours 809, ..., all 31 070 = sum of the column). Fine.
- 161: the logs hold 161 ROW lines = 161 (set, scene) pairs. Distinct scene NAMES are 157: `fill:7/16`, `gen:2:6:8:2`, `gen:2:6:11:2`, `gen:2:6:11:4` are in both `family` and `flips`. The report says "161 rows" (correct); only the brief's "distinct scenes" would read 157. Note, not a mismatch.
- Never-asleep table (2538 to 2549): by script the rows with `first_sleep` -1 are exactly the 10 named (4 sink mercury, `sink:oil_in_water`, `width:33:Oil`, `width:64:Oil`, `width:90:Oil`, `width:90:Acid`, `deep:Water`); every cell (ticks run, moving, nonzero, top speed) matches. NOTE (2536, 2551): 14 rows have no `first_sleep` field in their ROW (2 eruption, 12 sliver); the set tables print -1 for the 12 sliver rows ("first sleep" column of the stage-counts table, line about `sliver:8:1` etc.). Line 2551 explains the two eruption rows but not the twelve sliver rows, and 2536 says "No row is left unclassed". A reader of the sliver table sees 12 more first-sleep -1 rows than the ten.

## Mismatches

1. Line 2500: "the same 38 jobs, every one ended with status 0 ... All 161 rows came back." The record has 47 jobs. `diagnosis/a7/task-A7-remedy-logs/record_a/queue.txt` lists 38 jobs; the other nine job logs in `record_a/` are the earlier probe copy's (`probe_remedy_a/`, nine jobs: the five sink rows not asleep... `sink` x5 and `width` x4). The source (`task-A7-sleep-defect.md` line 107) says "38 jobs, 47 logs". "The same" jobs is wrong: 38 of the record's 47, the other nine from the earlier run.
2. Line 2730 (risk 35): "K9 on its count in all nine sink scenes (`sink:water_in_mercury` 267 substeps against its 266 ...; the others equal)". `gates.log` K9 line: eight scenes read "N of N" counts, but `sink:oil_in_water` reads "first move 61 risen 39 whole true", not a count. So "all nine ... the others equal" is eight.
3. Line 2795: "After the run nothing under `src/` changed but comments and the wording of two assert messages." Source not found (no log in the repository, none named in the writer's report).

## Part 4: figures that passed (selection)

K8 (2683, 2684, 2689): stops 181/147, sorted from 195/171, last nonzero 198/177, first asleep 223/257, moving 0, all as ROW lines; +14,+17,+42; +24,+30,+110; quoted C22 wording matches the amendment's C22 word for word; "+110 forecast" is in the amendment (3.1 table and risk 32). Re-laid widths table (2698 to 2713): all 16 rows' ticks, first sleep, reached, dry, spread, moving match; "as built" cells match `diagnosis/controller/width_relaid_*.log` (FIRST SLEEP 21, 42, 95, 224, 119, 388, 106; dry columns by the last fills line 1, 5, 13, 20, 3, 19, 21); run-on cells match `d3_*.log`. Half boxes 28/99/318/537 and spreads and the bound (n-1)*2047: match. M1 boxes never asleep: match. Risks (2723 to 2732): flips 42/38/48/29 with stops 15/15/27/10 giving 27/23/21/19; game:poured 72/117/69/29; K1, K3, K4, K7; rows:mix 19, 9, 24, 32, 19, 19, 49, 72 with above 0 q; iron 72 against the amendment's 71; heap 5/13/17/32; rows:rec 32 and 37; deep and vessel; K9 267 of 266. B4 block (2748 to 2757): falls 54, 51, 22, 22; cell fall 11 (27 to 16); fullest cells 2 927 554/48, 1 403 383/33, 1 134 782; momentum 3.2, 2.7, 1.3, 1.08; ticks over 25/18/17/5/3/1/1; candidates SHARE 6 970 199, MOVE_AB 283 756, MOVE_BA 204 689, XSHARE 149 995, CHANGE 32 433, SWAP 11 723, EXCHANGE 1 681; watch figures; pairs at the cap 1 312 / 1 295 and the per-scene list; wakes 0, passes closed 0, books 0. Scratch summary (2738 to 2742): 119/121, 5/5, 124, rows 19/19 (recomputed against `logs/traces/rows_built.log`), heap 4/4 and trap 1/1 against M1. Engine (2761 to 2766): 47 ROW equal but ms, 33 hashes, 73 GATE lines, unit 967 run / 64 failing, same names as `task-A1-logs/step1_unit.log`, integration 11/1/10.

## Part 1: figures that passed (selection)

At a glance: 109, 161 rows, 47 logs, 16:49 to 19:00, all four K8/width figures. Finding 1: table of four scenes (arrived 532/532/733/1221, ticks 50/50/67/107, 12 substeps in the last six ticks, 0/0/0, first sleep -1; remedy 46/46/63/103, equal hash); trees 138, 81, 81, 124, never, never (`d1b_t_*.log`, `d1b_wti.log`); 77 last store; 1 200 flips, 11 quanta, 65 536 to 54 827 (diag1 report); whole cell 1 680 flips on 84ef44e and 65e9fc6, rests at 28 and 29; eighteen pools (8 never, 10 rest, remedy substeps 1 to 23); unit runs 1 027/1 017/10, hash 3189890036079805101, rest 138 old pin, 80 new; 157/4 rows, three fields; nine of ten jobs. Finding 2: the five-tree table 68/67/1 260/1 260/67; 250, -20 to -43, 655, 15 102, 880 q, 30 of 33, 74 of 90, 925, 1 575, 18 947 to 28 800, 9 854 repeats, 45 substeps, 656 to 720, 62 of 64, 86 of 90, 273, S22-off 90 box asleep from 375 with film over 73 and 245 to 526 nonzero, column 27 against 30, 0.38, 4 577, 150 to 340; end hashes of both diagnosis runs equal the record's. Rows that end never asleep: all ten rows and the ten "first sleep with rest -1" rows (68, 2, 13, 40, 40, 27, 8, 70, 70, 26; deep:Mercury 57). Unit scenes: 52 427, 69 903, tick 20, 43 691, 173 644, 187 845, 2.6 cells, 64 512, 136/132 and ticks 33/32, 31 whole + 6 half, energy edit: all in the diagnosis reports (A7d report for the last).

## Part 5: `tests/perf/liquids/REPORT.md`

Eruption update (line 3770 on): both table rows (fill 524 288, water 524 916 / 130 915, mercury 7 078 516 / 9 708, fastest 3 272 and 3 275, 0 of 43 at the cap, type FLUID) match the two ROW lines of `logs/record/eruption.log`; the H7 line is word for word; the counterfactual row's 524_916 and 130_915 is in the old table. Last section (5587): 109 gate lines, two findings. No mismatch.

## Part 6: reading

Sentences that state as measured what the source gives as inferred:
- 2479, "The cause is older than the amendment": the evidence is the whole-cell runs on the two older trees; the diagnosis (`task-A7-diag1-report.md` line 490) says those are INFERRED to be the same two-cycle (constant flip count; `p` not printed). The report hedges this later in the same paragraph (2490, "the diagnosis's inference"), but the first sentence is flat.
- 2526, "So the same law gives the pump in two boxes of sixteen, by where one or two particles happen to sit, and whether the pumped particle still moves vertically decides between a creep that ends (33) and a cycle that does not (90)": `task-A7-diag3-report.md` (lines 530 to 540) heads this "Inferred from the traces"; the report gives it unmarked under "How wide".
- 2716, "The dry columns are the amendment's risk 27 measured at a film's front: the front ends in a lone particle ... so the step stays": measured only in `width:33:Oil` (tick-400 save, `dcells_33oil_400.log`); the diagnosis marks why nothing divides that particle as inferred (no tick boundary in a FORM_TWIN box). Risk 27 itself is about steps between two liquids; the report extends it to the twelve boxes' dry columns without saying that is the report's reading.
- 2506, "it is the only test of the suite that does": rests on the workspace's `task-A7d-logs/r2_gate_unit.log` (1 027 run, 1 failing), which is not in the repository; the unit runs on the copies (2496) rest on the sleep-defect note's claim that the ten names equal the tree's then.

Overstating or softening of the two open findings: none found beyond the above; "Not established" lists match the diagnoses' own lists (finding 2 also drops "why the pump began at tick 925" only for the 33 box, correctly).

Shorthand a reader outside the work cannot follow (law and stage names with no words): S19, S20, S21, S24 (2485 to 2487 table, 2490, 2521, 2523, 2525, 2727, 2730, 2749); S6 and S9 (2511, 2531); "stage 13" and "stage 14" (2511, 2531) never described; C16 (2695) and C13 (2739) with no words on what they ruled; S22 and S25 are explained once (2479, 2510) after first use at 2486. Risk numbers (21 to 37) are the amendment's and are introduced as such at 2721. No plan task numbers, snapshot hashes or ruling numbers (R...) occur in the section's prose; hashes appear only in log file names and as one state hash (3189890036079805101, explained).
