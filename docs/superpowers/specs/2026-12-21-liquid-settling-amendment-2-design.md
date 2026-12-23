# Liquid settling, amendment 2: the film-front pump belongs to the bare measuring form; the width boxes are measured as the game runs a tick

Date: 2026-12-21. Status: **approved by the owner on 2026-12-21** (the answer "yes", read at 20:00). A small change, so a short design with no builder check. It changes no law and no file under `src/`.

It amends the settling design (`2026-11-23-liquid-settling-design.md`, "the design") and its amendment 1 (`2026-12-14-liquid-settling-amendment-1-design.md`) in how one set is measured and in one statement of where rest is promised. It continues their numbers: the calls C24 to C29, the risks 39 to 43. Its records are in `tests/perf/liquids/settling/diagnosis/pump/` (its `README.md` says what each file is); every figure below names its record there.

## 1. Intent

The record of 2026-12-20 left finding 2 open (`tests/perf/liquids/settling/REPORT.md`, "Open findings", 2): in two of the sixteen width boxes a film's front pumps a floor particle over a cell face and back. `width:33:Oil` sleeps only at tick 1 260, `width:90:Oil` never. On 2026-12-21 the owner had the tree committed with the finding open and asked for a design round on it before the device tasks, since those tasks port to the GPU whatever laws stand.

The round found that the pump needs a state the game never holds. So no law changes. The boxes are measured in the form the game runs, the finding is closed with its cause, and two unit tests hold the cause.

## 2. What was measured

Every run was made on a scratch copy of the tree: the spike's and the controller's sweep on a copy whose source equals the commit `4aee27a` but for comments, the rehearsal on a copy of the commit `34bcd7e` itself. A "bare" run is a twin stepped a substep at a time with no tick boundary, which is how the probe runs the width boxes (`FORM_TWIN`); a run "with the boundary" calls the twin's `apply` with no edit, no spawn and the spigot off after every twelfth substep, as the probe's `--boundary=on` does for the sink set.

1. **The pump is reproduced.** Bare, `width:33:Oil` is first asleep at tick 1 260 on hash 2112695692109813350 and `width:90:Oil` is awake at tick 2 600 in the exact cycle of 45 substeps. In the 33 box the settle stage's relief returns a particle over the front's face 11 453 times from tick 174 (`spike-pump-report.md`).
2. **The pump's front is a lump the boundary would have divided.** In the bare 33 box the film's front ends in a lone particle of 0.38 of a cell (diagnosis 3, `diagnosis/a7/task-A7-diag3-logs/dcells_33oil_400.log`). The bare box of 16 columns of oil ends with a particle of 410 258 q (0.39 of a cell), two particles above `SIZE_MAX_Q`, and the film over 15 of its 16 columns (`logs/record/width__width_16_Oil.log`).
3. **The game runs the boundary every tick; the width boxes run none.** `src/cells/cell_tick.gd` calls `LiquidBridge.apply` every tick, which calls `LiquidTwinSolver.apply`, whose walk (`LiqMergeSplit`) divides any particle above a quarter of a cell, and one above an eighth in a cell that holds fewer than four (the design's 6.11). Thirteen of the probe's sets and scenes are run as the sandbox runs a tick, with the boundary (`pours`, `pours2`, `family`, `outside`, `heap`, `slack`, `game`, `motion`, `order`, `deep`, `flips`, the vessel, `odd:three`); the width boxes are bare twins, kept so by ruling R193 so that their figures could be held to the spikes'.
4. **With the boundary, on the laws as committed, every box sleeps and every film reaches the wall.** First tick asleep, bare (the record) against with the boundary (`controller/summary_ctl.md`, `controller/summary_half.md`; the spike's runner, each run stopped two ticks after its first sleep):

   | columns | Water | Oil | Acid | Mercury | Water at half a cell |
   | --- | --- | --- | --- | --- | --- |
   | 16 | 27, 28 | 63, 67 | 48, 37 | 13, 12 | 28, 27 |
   | 33 | 128, 93 | 1 260 (the pump), 246 | 153, 131 | 37, 36 | 99, 94 |
   | 64 | 363, 275 | 968, 750 | 502, 393 | 123, 99 | 318, 279 |
   | 90 | 580, 473 | never (the pump), 1 291 | 851, 678 | 157, 164 | 537, 479 |

   In all twenty the film's row is reached in every column (bare, twelve of the sixteen end with a dry column), the totals are kept, and no particle is above `SIZE_MAX_Q` at the end.
5. **With the boundary the settle stage's relief never acts in the two oil boxes.** On instrumented copies, both boxes run whole: 0 reliefs taken and 0 offered against a flowing face (bare, the 33 box offers 104 227). No cell ever stands over a cell, so nothing is there to be put back (`controller/logs_ctl/c_v1_t_w33_Oil_e3_b1_trace.log`, `c_v1_t_w90_Oil_e3_b1_trace.log`).
6. **Thinner films.** Oil at one and two eighths a column, 33 and 90 columns, with the boundary: asleep at ticks 192, 233, 696 and 1 221. The films of one eighth end short of the wall (28 of 33, 62 of 90) as a lone particle just under an eighth, and sleep there.
7. **The real probe, the boundary on, rest held** (the rehearsal: the committed tree with the change of C25 and C26 made on a copy; `rehearsal/`): all twenty boxes are at rest from the ticks of the table above, the sweep's own, and on the sweep's end hashes. Each rest is held 20 ticks with the boundary still run every tick; no box wakes after its first sleep; the fixed point holds in each (24 substeps with the skip off set no flag and move no hash); the books are kept; every column of the film's row is reached; no particle is above `SIZE_MAX_Q`; no log holds an error line. The walk's division acted at 7 to 140 boundaries a box and no boundary lowered a live count. The spread at the end is 22 039 to 178 533 q, in each box under (w - 1) * 2 047 q, the share's dead band a column. The width set's five gate lines pass over the twenty rows and the vessel's, 21 at rest where the record has 17 (`rehearsal/rows.md`, `rehearsal/gates.log`). The 90 box of oil took 1 642 s and the twenty together 27 minutes, seven at once.
8. **It is the boundary's division, and the division above a quarter of a cell is enough.** Two mutants of the walk's split on copies of the rehearsal's copy, the real probe with the boundary, the oil boxes of 16 and 33 columns, and of 90 under the first (`rehearsal/mutant_a/`, `mutant_b/`). With no division at all (the walk's mend, merge and compaction still run) the box of 16 ends on the bare run's own hash, 1915649483234027728, with its particle of 410 258 q and 15 of 16 columns, and the box of 33 is awake at its cap of 400 ticks with the film over 30 of 33 columns. With only the size rule's division (a particle above `SIZE_MAX_Q`; the clause that divides above an eighth in a cell under four switched off) the three boxes level to the wall and sleep, at ticks 72, 269 and 1 510 (as committed: 67, 246 and 1 291), each held 20 ticks, the largest particle 195 179, 197 659 and 205 247 q. So what the bare boxes lack is the design's own size rule (6.11), which runs only at a boundary.
9. **Two candidate laws**, measured bare beside the above (`spike-pump-report.md`): section 3.

**What is read, not traced.** Why a divided front runs on: a lone lump's move to the side at one level is worth nothing to the potential and a share cannot found its receiver (amendment 1's risk 27); of two halves, one's move into the empty cell lowers the gravity term. This is the controller's reading of the laws. The tests of C27 pin the outcome and not the reading.

## 3. The approaches

1. **No new law; the boxes are measured as the game runs a tick.** Nothing under `src/` changes, no pin moves, the gates stand. It leaves the pump where it was found: in a bare twin, which is a measuring form. **Chosen by the owner on 2026-12-21.**
2. **The vertical pairs first** (the settle stage's phases in the order 2, 3, 0, 1, so an excess leaves upward before a horizontal relief returns it). It stops the pump bare (first asleep at 286 and 1 517) and with the boundary gives the two oil boxes the same end hashes as the laws as committed. It fails 24 unit tests, four of them hand derivations (among them `rest_stream_washes_sand_three_ways`, with 6 407 q still afloat at its end), and the whole record would be run again; its 109 gates were not run. Its diff is kept (`diff_v1.diff`) as the first candidate should a pump ever be seen in the game's form.
3. **No relief against the flow** (a relief whose net crosses against a face word at or over the rest speed is not offered). It stops the pump bare (272 and 1 474) and leaves a cell over a cell at a tick's end (`scenario_1_fill_eleven_sixteenths_rests` fails on it; the scene's largest fill is 1 135 957 q). Dropped.

A tie of constants (the rest speed up, or the size limit down) was not run: it moves every pin of the suite to treat a form the game does not run.

## 4. The design

**C24 No law changes.** No file under `src/` changes. The design's laws, amendment 1's laws and the pressure solve's flag rule stand as committed.

**C25 The width boxes run with the tick's boundary.** In the settling probe a width box (`width:<w>:<liquid>`, `width:half:<w>`) is a twin stepped twelve substeps and then given the boundary: the twin's `apply` with no edit, no spawn request and the spigot as the state holds it (off), at the tick's index. This is the form `--boundary=on` gives the sink set today, and it amends ruling R193 for these boxes alone. `SettlingScenes` says in one place which scenes take the boundary; the probe reads it. The switch becomes three-way: left off, each set runs its own form (the boxes with the boundary, the sink set bare); `--boundary=on` gives it to the sink set as well; `--boundary=off` runs the boxes bare, which is the form of the record of 2026-12-20 and the way to see the pump again. A row of a run with the boundary carries `"boundary": 1`, `live_falls` as today, and `live_rises`, the count of boundaries at which the live count rose (the division at work). `width:vessel` is a `FORM_TICK` scene and has its boundary already; nothing of it changes.

**C26 The boxes of 90 columns run to 1 600 ticks.** The caps become 400 ticks at 16 and 33 columns, 800 at 64, 1 600 at 90. With the boundary the 90 box of oil is first asleep at tick 1 291 and a rest is a sleep held 20 ticks; at 800 it would be cut as the record's cap cut `width:64:Oil` and `width:90:Acid`. Every box is then run to its rest, and a box not at rest at its cap is a finding and not a cut.

**C27 Two unit tests hold the cause**, a pair on one box, `SettlingScenes.build_twin("width:16:Oil")` (16 columns: a full floor row and six cells of film, 23 068 672 q), in `tests/unit/test_liquid_settle_scenes.gd`:

- `width_box_bare_keeps_lump_at_front`: run bare to its first tick asleep. Tick 63; hash 1915649483234027728; the film's row reached in 15 of 16 columns; the largest particle 410 258 q; 2 particles above `SIZE_MAX_Q`; 176 live; the total 23 068 672 q.
- `width_box_with_boundary_levels_to_wall`: the same box with the boundary after every twelfth substep, to its first tick asleep. Tick 67; hash 1433972325552695852; the film's row reached in 16 of 16 columns; the largest particle 131 072 q; none above `SIZE_MAX_Q`; 199 live; the total 23 068 672 q.

The figures are replay pins, taken from the probe's rows (the record's and the rehearsal's) and said to be so in the tests' comments (the tests' own form, twelve substeps and then the boundary to the first tick asleep, gives the same figures on the copy of the committed tree: `pincheck/`, 13 and 15 s a test); the total and the two reach counts are checked by hand from the layout. The walk's division is held already by the size rule's own tests (`tests/unit/test_liquid_size_rule.gd`) and by `split_below_halves`. Two mutants, each on a scratch copy, must fail the second test on every pin, the reach among them: the test's boundary call removed, and the walk's division switched off whole (section 2, item 8). A third, the clause in force alone switched off, still reaches the wall with no particle above `SIZE_MAX_Q`: it moves the tick and the hash (72 and 2516813942784037778), the largest particle (195 179 q) and the live count (187), and leaves the two pins that say what the boundary is for; it is named here so that no one takes it for a miss. (Corrected on 2026-12-21 after the approval, from the tests' own form run on the three copies, `pincheck/`: the sentence first read "moves only the tick and the hash". No call changes.)

**C28 The record.** The twenty box jobs are run on the tree by `run_arm.sh` into an arm of their own under `logs/`, and the width set's five gate lines (H1 to H5) are read over them and the vessel's row. The vessel is not run again (two hours; it has its boundary, and no law changed since its run): its log of the record of the laws as committed (`diagnosis/a7/task-A7-remedy-logs/record_a/`) is copied beside the twenty, and the report says so. The bare logs of 2026-12-20 stay in `logs/record/` as the dated record. The other 141 rows are not run again: no file under `src/` changed. `REPORT.md` gains a dated section with the table of section 2 as the probe measures it, the five gate lines, and finding 2 closed with its cause; "At a glance", "The rows that end never asleep" and "What the record does not show" each gain a dated note. The count of gate lines stays 109.

**C29 Where rest is promised.** The design's 6.11 gains a dated paragraph: the design's claims of rest are claims about the solver as the game runs it, twelve substeps and then the boundary, whose walk holds particle sizes; a bare twin is a measuring form that keeps what the boundary would have divided, and what it shows of rest is the form's as well as the laws'; a set whose reading is rest after a long levelling by shares runs with the boundary. The design's 10.2 (the width set and the probe's forms), its risk 2's probe and amendment 1's 8.5 each gain a dated sentence that points here. The probe's header and `SettlingScenes`' header say the same of the forms.

## 5. Acceptance

1. `git diff --stat HEAD -- src` is empty at the task's end.
2. The twenty rows on the tree: each at rest (a sleep held 20 ticks), `fixed` 1, `wakes` 0, `books` 0, no particle above `SIZE_MAX_Q`, every column of the film's row reached, and the first sleep and end hash of the rehearsal's row for that box (`rehearsal/rows.md`; section 2, item 7). A row that differs goes to the controller with its log; it is not re-pinned in the task.
3. The gates: H1 to H5 of the width set pass over 21 rows, 21 at rest.
4. `--boundary=off` gives `width:16:Oil` the record's bare row: first sleep 63, hash 1915649483234027728.
5. The unit suite through `tests/godot_safe.sh`: 1 033 run, 1 033 passed, no script error, no warning; the integration suite as before (11 run, 1 passed, 10 skipped). Each new test is seen to fail first, and the two mutants of C27 fail the second test.

## 6. Goals, non-goals, anti-goals

- **Goal:** finding 2 is closed by a cause that is measured and held by tests, before the device tasks port the laws.
- **Non-goals:** a law against the pump in a bare twin; a change to any gate's threshold; the other bare scenes (`sink`, `rows`, `trap`, `odd:pocket`, `odd:sealed`, `odd:pile`), which keep their form, since their gates' figures are derived or pinned in it and none of their rows shows the pump; the device, which this change does not touch; the time a wide film takes to sleep, which is the performance plan's.
- **Anti-goals:** a clamp or a special case at a film's front; a gate loosened; the bare boxes' record rewritten (it stays, dated).

## 7. Risks

39. **Twenty-four boxes are not a proof.** With the boundary any particle above a quarter of a cell is divided whatever its cell holds, which alone levelled the three boxes it was tried on (section 2, item 8), and a lone particle above an eighth is divided as well; what was measured agrees: the films of one eighth end as a lone particle just under an eighth and sleep there. Not measured: a film's front at a ledge, on sediment, or meeting a second liquid. Probe: the width set at every run of record; the `game` set and the vessel, which run with the boundary and rest in the record; the owner's playtest after the sandbox is on the new laws. If a pump is seen in the game's form, approach 2's diff is the first candidate, with its 24 tests listed.
40. **A division needs a free slot in the pool** (R108). The pool holds 16 slots for every cell of the grid; no scene measured comes near it. In a pool that full a lump would stand as in the bare form.
41. **The device's boundary now carries the film's rest.** The closure rests on the boundary's walk, so on the device the walk must divide as the twin's does. The device tasks' parity runs take a width box with its boundaries (carried forward to them).
42. **A wide film is long awake.** With the boundary the 90 box of oil is awake 1 291 ticks and the 64 box 750. Nothing visible moves in the tail (the design's risk 2); the cost is frame time while awake, the performance plan's.
43. **The other bare scenes can still meet the pump.** A new scene run as a bare twin, with a film's front and a long share tail, may pump as the boxes did. The probe's header says so, and says which switch shows it.

## 8. Left to the builder

The layout of the three-way switch and of the one place that says which scenes take the boundary; the arm's name; the wording of the report's section. The size: one task for one implementer and one reviewer, and about an hour of the machine for the twenty boxes.
