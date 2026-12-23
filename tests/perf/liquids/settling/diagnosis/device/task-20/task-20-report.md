# Task 20 report

## Part 1 (of record): handed back at step 1, before the wiring (NEEDS_CONTEXT)

Status: **NEEDS_CONTEXT**. The controller's first measurement (the order of work, step 1; ruling R310) met its stop condition. One settle dispatch takes 502.9 ms on Vulkan and 506.2 ms on Metal: phase 1 alone, `liq_settle_1`, on the state `edge_fill_at_the_words_end`. The context's first stop reads: "Hand back before wiring if a single settle dispatch on any state is at or over 500 ms." **Nothing is wired and nothing is committed.** The tree holds the step-1 instrument and four comment-only riders. Both headless gates are green on it. The record is `tests/perf/liquids/settling/logs/device/task20.md`.

## 1. The order of work as run

1. **Before any wiring, the twin's `game` set, headless** (for Step 4's four hashes; it needs no wiring, so it ran first and alone). 09:07:16 to 09:11:32, six jobs at once, no window beside it, under the lock variable. The six hashes equal Task 14's record bit for bit, and every scene's clauses are `[]` (section 4).
2. **Step 1, the stage's time by run.** Clause 12 of `test_liquid_parity_stages.gd` now prints each run's time, by stage and form, for the two named states (`TIMED_STATES`). I ran the clause alone through Task 19's scratch runner `settle_only.gd`, copied to `t20/` with only its comment changed: Vulkan 09:11:58 to 09:12:51, then Metal 09:13:03 to 09:13:56. Load was read before and after each run: 1.5 to 1.7 on Vulkan and 1.4 to 1.6 on Metal, so the machine was quiet. Both runs found 0 failures over 1020 cases plain and 1020 over stale slots.
3. **The stop.** Phase 1 alone on `edge_fill_at_the_words_end`: 502.9 ms on Vulkan and 506.2 ms on Metal. Step 2 onward were not run. The tests I had written for Step 1 were never run.
4. **Leaving the tree green.** I saved the whole working diff as `task-20-handback-full.patch` in this workspace. I then took out of the tree what is red before the wiring, and the one fixture rider no device run has held (section 6). The headless gates passed on the tree as left.

## 2. The stage's time by run (step 1), and what one wait covers

Each run is one submission: `run_stage` records, submits and waits once. A phase alone is one dispatch; `liq_settle` whole is 24. The timer covers `run_stage` alone (the upload and the download fall outside it).

| state | run | Vulkan ms | Metal ms |
| --- | --- | --- | --- |
| edge_fill_at_the_words_end | liq_settle_0 / over stale slots | 1.5 / 0.3 | 4.3 / 0.2 |
| | **liq_settle_1** / over stale slots | **502.9** / 495.6 | **506.2** / 495.7 |
| | liq_settle_2 / stale | 0.2 / 0.3 | 0.2 / 0.2 |
| | liq_settle_3 / stale | 123.7 / 115.4 | 124.5 / 115.6 |
| | liq_settle whole / stale | 632.8 / 623.7 | 634.5 / 624.3 |
| | the ten | 2496.3 | 2505.7 |
| guard_closed_by_an_out_particle | phase 1 / stale (the others under 1 ms) | 42.7 / 42.3 | 42.7 / 42.2 |
| | whole / stale | 43.0 / 42.5 | 43.1 / 42.5 |
| | the ten | 172.6 | 173.5 |

- **The slowest single dispatch:** `liq_settle_1` on `edge_fill_at_the_words_end`, 502.9 ms on Vulkan and 506.2 ms on Metal. Its run over stale slots took 495.6 and 495.7 ms. The margin over the mark is 0.6 and 1.2 percent, on a quiet machine.
- **The longest submission:** the whole stage on that state, 632.8 and 634.5 ms, which matches Task 19's 635.1 and 633.6.
- **The state** (`LiquidSettleStates._edge_cases`, N1) is a 13x10 ring. Cell 105 holds 2048 water particles: 2047 whole cells and one a quantum short, a fill of 2^31 - 1 q. A single quantum sits beside it in cell 106. The pair relieves by whole moves to the pass cap of 32. Its cells are at x = 1 and 2, so it is a pair of phase 1, which is why phase 1 alone carries the cost. Phase 3's 124 ms is the same cells' vertical pair; that is my reading, not shown by a run.
- **What one wait covers** (from the code):
  - `LiquidGpuFrame.submit` submits all that was recorded since the last submit. `LiquidGpuFrame.settle` is one `sync` for it, and the gate takes it before the next record, write or read. So one wait is one submission, whatever it holds.
  - `LiquidGpuSolver.run_substeps(first, count)` records the opening check and `count` times the substep's rows, then submits once. A tick's call of 12 is one submission: 1 + 12 * 65 = 781 dispatches today, and with the stage wired 1 + 12 * 89 = 1069, which holds twelve whole settle stages.
  - `DOUBT_USEC` is 500 ms. A wait that long puts what was staged in doubt, and the next write asks for a proof. The stage alone on this state already reaches that mark in one dispatch.
  - Metal's wait gave up at about 1002 ms (`timeout waiting for fence`). That figure is the REPORT's record, taken on **Godot 4.6.2** (2026-11-12 and 2026-11-15) and not re-taken on 4.8.

## 3. Red evidence

None was taken. The stop came before Step 2. The Step-1 tests were written but never run, and they are kept in the patch (section 6).

## 4. The twin's `game` set on this tree (for Step 4)

| scene | ticks | CellTick hash (the device's pin to meet) | twin hash | clauses |
| --- | --- | --- | --- | --- |
| fill | 80 | -607841409693636938 | 6506968856538285947 | [] |
| fill_10 | 75 | -3352230652952975550 | -4204966443411407862 | [] |
| laid_scaled | 130 | 4544914863940141912 | 2888560320998282461 | [] |
| poured | 160 | -4206206308385234683 | 4382220413277916255 | [] |
| calm | 11 | -3305144201358942931 (`GOLDEN_96_CALM` as it stands) | -5961366963960923047 | not read |
| level | 24 | 1545591180102074579 (`GOLDEN_96_LEVEL` is -4124378582690384116) | -5877429945990932859 | not read |

All six equal Task 14's record (`logs/record/game.log`), so the twin's laws have not moved since then. For Step 4, note that the probe runs laid_scaled for 130 ticks and poured for 160 (`SettlingScenes.GAME_TICKS`), while `TestLiquidScenariosGpu.SCENES` runs them for 100 and 90. The game set's hashes can be held at the device only once `SCENES` takes 130 and 160; `settling_scenes.gd`'s header says the shared table takes them in Task 20. Under 90 ticks poured cannot meet its rest clause, because the twin rests at hash point 117.

## 5. What was wired

Nothing.

## 6. What the tree holds, and what is in the patch

In the working tree, uncommitted, green by the runs below:
- `tests/integration/liquids/test_liquid_parity_stages.gd`: clause 12 prints each run of the `TIMED_STATES` states by stage and form (the step-1 instrument), with its docstring. The clause's verdict is unchanged, and the clause alone passed on both drivers.
- Riders 1, 2, 4 and 5, comment lines only (checked: every changed line of the three `.gd` files is a `##` line):
  - `liquid_edge_states.gd`: `_air_side_word`'s last sentence, as the context words it.
  - `test_liquid_dispatch_plan.gd`: `_test_jacobi_rows` says the pin `JACOBI_ITERATIONS == 40` holds the hand derivation of 40 and 41 sweeps.
  - `test_liquid_parity_apply.gd`: `dead_slot_pool`'s docstring re-wrapped.
  - `src/shaders/liquids/liq_settle.glsl`: the header's list of the GLSL's own forms gains a first clause, that the functions stand callee first, unlike the pack's order, and the statements inside a function keep the pack's order. Its comment-stripped text equals the text before (blank lines aside). No include changed, so no hash line moves. The line numbers that `STAGES_REREAD.md` gives for this stage are "the tree's at that task's commit" and stand as written.

In `.superpowers/sdd/2026-11-23-liquid-settling/task-20-handback-full.patch` (the whole diff before the take-out; it also holds the pieces above), and taken out of the tree:
- `tests/unit/test_liquid_dispatch_plan.gd`:
  - `plan_dispatches_and_groups` with `liq_settle` among the stages.
  - `plan_substep_rows` re-derived: 60 for stages 1 to 12, 3 for 13, 13b and 14, the stage's 24, and 1 for stage 15 makes 88; 89 with the turn and 90 with the spigot; the last 29 rows written out.
  - `plan_settle_dispatches` holding the stage once, between `liq_advect` and `liq_surface`.
- The windowed derived counts:
  - `test_liquid_gpu_driver.gd`, `test_liquid_parity_boundary.gd`, `test_liquid_scenarios_gpu.gd`: 65 and 66 become 89 and 90.
  - The boundary's and the scenarios' rest costs: 781, 810 and 789 become 1069, 1098 and 1077.
  - `test_liquid_parity_apply.gd`: 789 becomes 1077, with the derivation written.
- Rider 3: a full cell of water at (12, 8) of `edge_16`, over the AIR cell the obstacle bears. It was taken out because only clause 12 has met it on a device (the scene after stage 14). Clause 1's stage-by-stage form never ran with it, and no headless count showed that (12, 9) still presses beneath it.

Not yet written: the new windowed clauses. These are the waiting passage and the finished one, planned on `sink:1`, which first sleeps at tick 8 with arrival at substep 78 by its record; the width box tick by tick against the twin; and the save and load mid-passage on the device. Not written either: `SCENES`' 130 and 160, and the judges reading `rest_clauses`.

## 7. Every command that ran Godot

| start to end | command | wrapper's last line |
| --- | --- | --- |
| 09:07:16 to 09:11:32 | `SETTLING_JOBS=6 SETTLING_TIMEOUT=1800 SETTLING_LOCK=<probe lock> timeout 2400 tests/perf/liquids/settling/run_arm.sh task20 game@game:fill game@game:fill_10 game@game:laid_scaled game@game:poured game@game:calm game@game:level` (no `-d`, six headless probe processes, no window beside them) | (no wrapper) `arm task20: queue empty, 0 job(s) cut` |
| 09:11:58 to 09:12:51 | `GODOT_SAFE_TIMEOUT=300 timeout 360 tests/godot_safe.sh --path . --rendering-driver vulkan -d --script <scratch>/t20/settle_only.gd` | `godot_safe: no script error (Godot's exit status 0).` |
| 09:13:03 to 09:13:56 | the same without the driver flag (Metal) | `godot_safe: no script error (Godot's exit status 0).` |
| 09:15:14 to 09:15:15 | `timeout 300 godot --headless --import --path .` | (no wrapper) exit 0 |
| 09:15:15 to 09:19:44 | `GODOT_SAFE_TIMEOUT=600 timeout 660 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` | `godot_safe: no script error (Godot's exit status 0).`: 1049 run, 1049 passed, no warning |
| 09:20:11 to 09:20:12 | `GODOT_SAFE_TIMEOUT=600 timeout 660 tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd` | `godot_safe: no script error (Godot's exit status 0).`: 11 run, 1 passed, 0 failed, 10 skipped |

- The probe lock was absent before each run.
- Crash reports: 2 Godot reports before and 2 after (the newest is of 2026-12-16).
- The Metal run logged the engine's one `WARNING: Never signaled fence.`, as Task 19's Metal runs did.
- Logs, all untracked, under `tests/perf/liquids/settling/logs/`: `task20/game__game_*.log`, `task20/queue.txt`, `device/clause12_alone_vulkan_task20.log`, `device/clause12_alone_metal_task20.log`, `device/unit_task20_handback.log`, `device/integration_task20_handback.log`, and the record `device/task20.md`.

## 8. Self-review

- **The order of work:** the context's step 1 came first among the device runs, and nothing was wired. The `game` set ran before it because it touches no wiring and runs headless. It ran alone, with no window beside it.
- **The stop is read as written.** The mark is "a single settle dispatch on any state at or over 500 ms". `edge_fill_at_the_words_end` is a state of the stage's parity set, and its plain phase-1 run is a single dispatch at 502.9 and 506.2 ms. I did not treat the stale runs (495.6 and 495.7) or the state's being an edge state as a reason to go on. That call is the controller's.
- **What the timer covers.** It includes the record, the submit and the wait, and the staged upload's copy goes up in the same submission. Phase 0's run on the same state, with the same upload, took 1.5 ms (4.3 on Metal), so the upload's share is at most a few milliseconds.
- **The tree is left green headless** (unit 1049 of 1049 with no warning; integration 11 run, 1 passed, 10 skipped). The one code change left in the tree is the windowed instrument: clause 12 alone passed with it on both drivers, but the whole windowed runner was not run on it.
- **Rules:** no `@warning_ignore`, no `.tres`, no line of `src/liquids/twin/`, no statement of any stage. `project.godot` untouched. Nothing staged or committed. No subagent.

## 9. Concerns

1. The mark is crossed by a small margin (0.6 and 1.2 percent) on an edge state of N1 (2048 particles in one cell, pass cap reached). That state is in the stage's parity set but is not a game scene. What a tick's submission takes at the game's size is step 5's measurement, which was not reached. Whether the mark binds on this state is a ruling to make, and I made none.
2. Behind the wiring, a tick's call of 12 is one submission holding twelve settle stages. On a state like this one that would be of the order of 12 * 633 ms. That is an inference: no run has measured it, and a tick's twelve inputs differ. It would far outlast Metal's wait of about 1 s, which was recorded on 4.6.2 and not re-taken on 4.8.
3. Step 4 needs `SCENES`' laid_scaled and poured at 130 and 160 ticks, or the game set's hashes cannot be held at the device (section 4).
4. Rider 3 is unproven on a device (section 6) and sits in the patch, not the tree.

### Processes stopped (part 1)

None. Every Godot process ended by itself: the six probe jobs, the two clause runs, the import and the two headless runners. No wait loop is running.

# Part 2: on under rulings R311 and R312, handed back at step 5 (NEEDS_CONTEXT)

Status: **NEEDS_CONTEXT**.
- The wiring is in and the parity at the substep is closed. Every kind of Task 17's tally is gone except one pin of the old law in the lost read.
- Step 5's mark (R311) is crossed: poured's tick submissions reach 1085.6 ms on Vulkan and 1088.2 ms on Metal, 22 of its 159 calls at or over 500 ms, repeated on a second run.
- Separately, the readback parity's clause 7 never ends on the wired tree.
- **No pin was re-taken and nothing is committed.** The whole working diff is saved as `task-20-handback-2.patch` in this workspace. The record is `tests/perf/liquids/settling/logs/device/task20.md` (its second part).

## 1. The order of work, steps 2 to 5

1. **The patch back.** I restored the files that held the riders and applied `task-20-handback-full.patch`; rider 3 came with it.
2. **Step 2, the failing tests.** Written first, then seen to fail.
   - Headless, on the plan's tests: `unit_red_task20.log`, 1046 of 1049 (the three plan tests).
   - Windowed, Vulkan: `windowed_red_vulkan_task20.log`, 3 of 11 passed and 8 failed (the seven of the baseline and the apply parity's 1077). The new clauses failed on the device as expected:
     - the passage: no equality;
     - the width box: the device's hash -8282001926929301054, 176 live, 0 rises;
     - the save mid-passage: credit 0 at the save, against 60_672.
   The new windowed clauses:
   - **tick parity clause 10**, the passage (sink:1): the device beside the twin for 8 ticks by calls of one substep, then the same by calls of twelve with nothing read between them. It requires waiting substeps (only the tracer's credit stored, the twin awake), each followed by a substep that runs; a sleep with the tracer in the floor row and its credit left over (1152); substeps skipped by both drives.
   - **tick parity clause 11**, the width box: width:16:Oil tick by tick with the boundary's apply on both sides, held to `TestLiquidSettleScenes.FRONT_BOUNDARY`.
   - **driver clause 16**, the sink credit through the device's own save and load: [4, 60_672] at the save; [5, 55_808] after twelve more on the device and on a second solver that loaded the save; both hashes `SAVE_HASH` 2638287199084361692.
   - The boundary's 20 ticks of the golden scene were already a clause (`GOLDEN_LIQUIDS`).
   - The twin's figures for the width box on this tree are B1's: [67, 1433972325552695852, 199] and 12 rises, held headless by `apply_box_boundaries_replayed` and `width_box_with_boundary_levels_to_wall`, both passing.
3. **Step 3, the wiring.**
   - `SUBSTEP_STAGES` gains `liq_settle` between `liq_advect` and `liq_surface` (`src/liquids/liquid_dispatch_plan.gd`, with its two comments). `liquid_gpu_solver.gd`'s header names the stage among the substep's.
   - `LiquidParityScenes.twin_stages()` gains `LiqSettle.run`.
   - The comments of the stage and tick parities say twenty stages.
   - The derived counts: 89 and 90, 1069, 1098 and 1077, 1077 in the apply parity. These were in the patch, and now in `test_liquid_shaders.gd` too: 31 lists, 28 names; this one I had missed in step 2, and it was seen failing on the wired tree before its re-derivation.
4. **Step 4, every line printed, Vulkan.**
   - The runner did not finish: the wrapper stopped it at 1100 s, during the readback parity.
   - I ran each test alone with every difference printed (scratch `one_test.gd`). Stages, tick, driver, apply and boundary: PASS, 0 differences each.
   - Readback: 0 differences on clauses 1 to 6, but clause 7 does not end (section 3).
   - Lost read: 1 difference (section 2).
5. **Step 5, the tick's submissions, both drivers.** Section 4. The mark is crossed, so I stopped there, before any pin.

## 2. The every-line run against Task 17's tally

| test | Task 17 | now |
| --- | --- | --- |
| stage parity | 2 (cell_start 1, particles 1: the two whole-substep forms) | 0; `driver []`; both whole-substep forms equal (the stale pool: [37, 0] of its 60 kept, the twin's [run, skipped] [2, 0] then [1, 1]) |
| tick parity | 177 (cell_start 91, particles 86) | 0 |
| driver | 4 (particles) | 0 |
| readback | 34 | 0 on clauses 1 to 6; clause 7 unfinished |
| boundary | 372 (hash 67, save's particles 67, counts bracket 59, readback live 55, state live 50, slot_count 20, driver words 20, particles 17, slot_substance 9, changed 5, slot_amount 2, golden hash 1) | 0, the golden hash included |
| lost read | 3 | 1 left: clause 20's pin `[1, 42, 6, ...]`. The device reads `[1, 44, 4, 0, 0, 0, 3]` and the clause's own comparison with the twin beside it passes, so it is a pin of the old law (a figure the twin gives; to be re-taken as 44 and 4 in Step 4, with its header) |
| scenarios | 35 clauses | not run whole; the four hashes are held by step 5's runs (section 4) |

Every kind of Task 17's tally turned equal on the parities. The two left are the lost read's pin of the old law and the scenarios' pins, which Step 4 re-takes.

## 3. Clause 7 of the readback parity: the crowded cell

- **The fixture.** `LiquidReadbackStates.a_crowded_cell()` is 16x16 with no wall: 4096 particles in cell (8, 8), five keys, slivers of 1000 to 1006 q, and a third solute id, 9, on every 97th particle against a table of ids 0 to 8. `costs()` times 13 readbacks of it, each behind a frame of two substeps that is waited for.
- **The twin refuses it.** On the twin the settle stage asserts on it (`LiqSettlePair: a key word is outside the table or the kinds`). The device has no such guard, and `LiquidStateRange` does not refuse the state at upload.
- **With the id dropped** (a scratch state):
  - The twin's substep takes 11.3 s, its four phases after stages 1 to 14 taking 1.6, 0.7, 6.1 and 2.6 s, each pair at the pass cap of 32.
  - On the device, phase 0 alone did not finish in 900 s.
  - At 1200 particles phase 0 took the twin 511 ms and the device 399.8 s, with the words equal.
  - Under a cell's fill (512 particles or fewer) both stay at a few milliseconds.
- **Why, by my reading** (not measured further): the device's form walks a pair's members inside walks of them (`swaps`, `exchange_shares`, and helpers such as `first_of_key` and `read_key` inside those walks). The twin keys by maps, so the device's cost grows far faster in a loud cell of hundreds of particles.
- On Metal such a submission would also outlast any wait. Metal was not run on it.
- **What it needs**, which is not mine to choose: a ruling on the fixture (in range, or not run through substeps), on the stage's form (a cost the device can carry at a crowded cell), or on a range check at upload. Changing either the fixture or the stage is outside the brief, and a bound would be a law.

## 4. Step 5: the longest submission of a tick, the twelve scenes (the record has the full table)

- **Under 100 ms** (the longest call of 12, Vulkan / Metal): fill 88.8 / 88.3, fill_10 53.4 / 53.0, laid 44.8 / 44.6, laid_scaled 45.9 / 45.3, level 28.1 / 27.9, calm 26.9 / 29.2, calm_fixed 26.3 / 26.5, bubble 47.3 / 46.7, drop 42.0 / 41.8, ledge 43.9 / 44.5.
- **wash:** 106.9 / 106.9, 2 calls on Vulkan and 1 on Metal over 100 ms.
- **poured:** 1085.6 / 1088.2 at tick 58, a mean of 243.5 / 244.0 ms; 89 calls at or over 100 ms and 22 at or over 500 ms, in ticks 44 to 69 (the water falling through the mercury after the spigot stops at 40). A second Vulkan run: 1091.4, the same 22.
- **What a call is made of:** recording takes 3 to 8 ms, the rest is the wait.
- **The loads:** 0.6 to 1.9 (1 min) on both drivers.
- **Against the three marks:**
  - poured is over the tick's 100 ms in 89 calls and over the doubt's 500 ms in 22 (ticks 44 to 69), and over Metal's old wait of 1 002 ms in 4 (ticks 57, 58, 63 and 64: 1058 to 1088 ms on Metal).
  - On Godot 4.8 Metal waited 1083.6 ms without giving up and logged nothing. The stall probe (Step 6) is still to re-take the wait as a record.
- **The four scenes' hashes** on both drivers (the CellTick hash at the last hash point, the scenes run as `unread` runs them, laid_scaled at 130 and poured at 160 ticks, R312) equal the twin's game set on this tree:

| scene | hash |
| --- | --- |
| fill | -607841409693636938 |
| fill_10 | -3352230652952975550 |
| laid_scaled | 4544914863940141912 |
| poured | -4206206308385234683 |

  - calm equals the twin's and today's `GOLDEN_96_CALM`, -3305144201358942931.
  - level gives the twin's 1545591180102074579 (today's pin is -4124378582690384116).
  - The rest clauses were not read, since that is Step 4's judge. The twin meets every clause on those four hashes.

## 5. Riders

1, 2, 4 and 5 are in the tree, comment lines only.

Rider 3 is in the tree too: a full cell of water at (12, 8) of edge_16.
- The twin shows it headless (`rider3_task20.log`): after stage 3c, (12, 8) is FLUID over (12, 9), an AIR cell pressing at p_air 1638. This is the second such case, beside (15, 12) over (15, 13) at 624.
- The stage parity and the tick parity pass with it on Vulkan. Metal was not run.

No statement of a stage changed, so `STAGES_REREAD.md` owes no row.

## 6. Every command that ran Godot (part 2)

- **The record holds the full table, with start and end times and the wrapper's last lines.** Every `-d` run went through `tests/godot_safe.sh`, with stdin from `/dev/null`, a `GODOT_SAFE_TIMEOUT` and a shell `timeout`. One Godot process ran at a time, and the probe lock was absent before each run.
- **Four runs were stopped by the wrapper's own time limit.** The every-line runner (1100 s), the readback alone (1500 s), the crowd phase on the device (900 s) and the 1200-particle scale run (600 s). Each says `RUN STOPPED`; that is no green run and no red run.
- **The gates as the tree is left.** Unit 1049 of 1049 with no warning (`unit_wired2_task20.log`); integration headless 11 run, 1 passed, 10 skipped (`integration_wired_task20.log`); both `godot_safe: no script error (Godot's exit status 0).`
- **Crash reports:** 2 before and 2 after.

## 7. Self-review

- The wiring was put in only after the red runs. I changed no figure to make a line equal. The only figure change is a derived count in `test_liquid_shaders.gd` (31 lists), which the wiring itself moves.
- The every-line run's limits (`LISTED` and the two literal 8s) were raised and restored. The files compare equal to the copies taken before the raise.
- The scratch runners stayed out of the tree. They are kept as `.gd.txt` in `task-20-scratch/` in this workspace; for a moment they were copied under `tests/perf/.../device/`, and moved out again before any Godot run.
- In R311's words, the mark binds at step 5 and the poured scene crosses it on both drivers, repeatably and on a quiet machine. I took no pin and changed no scene.
- No `@warning_ignore`, no `.tres`, no line of `src/liquids/twin/`, no stage statement. `project.godot` untouched. Nothing staged.

## 8. Concerns

1. **poured's tick submissions:** 22 calls in ticks 44 to 69 at 516 to 1091 ms on both drivers. That is game-size cost, and the first ruling to make.
2. **The readback parity's crowded cell** (section 3): the windowed runner cannot finish while clause 7 runs two substeps on it, and the fixture is outside the settle stage's key range on the twin.
3. **The lost read's clause 20** pins [1, 42, 6], the old law's. The twin gives [1, 44, 4], so it is a pin for Step 4.
4. **Metal on Godot 4.8 waited 1.08 s without giving up.** The 1 002 ms of 4.6.2 may no longer hold; the stall probe is to say.

### Processes stopped (part 2)

None by signal. The wrapper ended four of its own runs at their time limits (above). Every other Godot process ended by itself. No background task or wait loop is running.

# Part 3 (2026-12-23, under R313 to R315): NEEDS_CONTEXT at the order's step 2

- **Step 1 (R314) is done.**
  - `readback_time` has a third mode, a waited upload of `laid` before each readback. Only the crowd's line passes it.
  - A readback that is not held and not counted as built is now a failure line.
  - The readback parity alone on Vulkan: PASS, 0 differences on all seven clauses.
  - Crowd: 927 / 984 us (mean / max). The last recorded figure was 539 / 588 us behind two substeps; the record says what changed.
- **Step 2 ended**, in 562 s, at 9 of 11.
  - lost read: clause 20's pin only, `[1, 44, 4, ...]`.
  - scenarios: 38 clauses failed. All 12 device hashes equal the twin's. The twin, judged by the same `judge`, fails the same clauses with the same figures. The four rest scenes' `rest_clauses` are `[]` on the twin.
- **Beyond the pins, three failures:**
  - laid does not end asleep at its 60 ticks. It sleeps from tick 61.
  - bubble's derived "no SET_ENERGY while the bubble lives" gives 23 edits.
  - ledge's derived "[0, 3] in the cell above at tick 13" gives [0, 1]: one particle of 115_200 above, two of 81_920 above-right.
  - All three are on the twin as on the device. The order calls them a hand-back.
- **Not begun:** the pins, the stall probe, the gates, the profile and the commit.
- **Records:** `tests/perf/liquids/settling/logs/device/task20.md` part 3; logs `readback_r314_vulkan_task20`, `all_lines_vulkan_task20_whole`, `scenes_twin_task20` and `derived_twin_task20`; the diff is in `task-20-handback-3.patch`; the scratch is in `task-20-scratch/`.
- **Processes stopped (part 3):** none.

# Part 4 (2026-12-23, under R316 and R317): NEEDS_CONTEXT at the bubble's edits

- **Checked on the twin, headless:** the 23 SET_ENERGY edits of ticks 3 to 6.
- **Holds exactly for all 23:** each figure is `liquid_energy_share` of a cell that holds liquid beside gas (the headless model's relation). The cell's world energy is the merge plus the gas's energy.
- **Not exact:** the figure against the ambient energy of the cell's water, -6 to +7 quanta. The decomposition is δ_L (the particles' carried deviation, -5.1 to +6.0, from the partition's remainder that the settle stage carries between cells), plus γ (air under water's ambient per fine mass, at most 4.22 + 1, derived), plus the floor. I derive no bound for δ_L, so under R317 this is a hand-back.
- **Not begun:** R316 and the ledge's part of R317. No file in the tree changed.
- **Records:** the table is in `tests/perf/liquids/settling/logs/device/task20.md` part 4; the log is `bubble_edits_twin_task20.log`.
- **Processes stopped:** none.

# Part 5 (2026-12-23, under R316 to R318): DONE

## What changed

- **R316:** laid runs 70 ticks, and the comment in `SCENES` says why.
- **R318, the bubble:**
  - Derived: every SET_ENERGY of ticks 3 to 6 is on a cell holding liquid and gas, at its `liquid_energy_share`.
  - Pinned by replay: `BUBBLE_SET_ENERGIES` [0, 17, 3, 3] and `BUBBLE_AMBIENT_BAND` [-6, 7], with the three-part split in the docstring.
  - "No heat moved" is held by `judge_common`'s energy books.
- **R317, the ledge:**
  - Still derived: [3, 0], [3, 0], and 0 in the painted cell at tick 13.
  - Pinned by replay: `LEDGE_ABOVE` 1 and `LEDGE_ASLEEP` 21.
  - The docstring's sentence is corrected.
- **The brief's Step 4:** the four rest scenes' judges read `rest_clauses`. No label is left, and `stale_unmet` and `open_width` are gone. Every figure comes from the twin, headless.
- **Lost read clause 20:** [1, 44, 4, ...], from the twin.

## What I decided myself (the rulings allow these)

- **fill_10's guard.** "Not a rest in the middle of a tick" would fire: fill_10 now rests at a tick's edge. The guard became "the pins say the pool does not come to rest". Drop's guard still shows a rest in the middle of a tick.
- **The rest pins' form.** laid_scaled's and poured's "every substep from tick 11 on was run" pin became [asleep from, moving, speed].
- **laid_scaled's mercury** is expected whole.
- **laid's request count** is the named pin `LAID_REQUEST_TICKS` = 2.
- **The bubble's band** is measured against `ambient_energy_of` summed over the cell's liquid-owned portions, so the bubble's own steam is counted where it stands.
- **REPORT.md** gains two dated subsections: the stall probe on 4.8, and the twelve scenes under the settle stage.

## The runs

- **Twin, judged headless:** clean. One INVALID run along the way, from my own first form of the band, fixed in the test before any device run.
- **Windowed, Vulkan, every line:** 11 of 11.
- **Stall probe:**
  - Vulkan: no wait given up; the longest was 6805 ms.
  - Metal on 4.8: gives a wait up at 2002 to 2003 ms (4.6.2: 1002 ms); the longest wait it sat through was 1480 ms.
  - A first Vulkan run went without the lock (its directory was absent) and was repeated under the lock.
  - Crash reports: 2 before, 2 after.
- **Gates:**
  - unit: 1049 of 1049;
  - integration headless: 11 run, 1 passed, 10 skipped;
  - windowed Vulkan: 11 of 11;
  - windowed Metal: 11 of 11, no fence timeout.
- **Profile** (Vulkan, poured at its tick-57 hash point):
  - Settle phases: 46.8, 36.8, 29.0 and 0.9 ms. The rest of the substep: 3.8 ms.
  - Twin: the largest pair has 32 members. Most valuations in a pair by phase: 492, 525, 479 and 52. No pair at the pass cap.

## Condition a

Poured's pinned figures are state, world and verdict figures, which the twin gives with no wait. They are therefore the same with and without the doubt's proof. No pin counts reads.

Record: `tests/perf/liquids/settling/logs/device/task20.md`, part 5.

Processes stopped (part 5): none; every run ended by itself.

# Part 6 (fix round 1): rulings R319 to R321 and the review

One commit on top of 4928deb (4928deb not amended). The record is `tests/perf/liquids/settling/logs/device/task20.md`, part 6.

## Each review item

- **I1 (R319): the twin's judging, from a valid run.** Done.
  - The committed runner is `tests/perf/liquids/scenarios_96_twin.gd` (M9), run on the final tree headless under the wrapper over all twelve scenes: `scenes_twin_committed_task20.log`, 13:58:46 to 14:15:27, `godot_safe: no script error (Godot's exit status 0).`
  - It reports 0 failing clauses but the device-only one, the slow road, which is -1 on the twin and set apart by name. That is what **clean** means here, and every scene is clean.
  - Every committed pin equals that run: each hash is its pin, and no judge's clause failed.
  - `scenes_twin2_task20.log` stays in place, named in the record as INVALID and no source.
- **M9:** the runner is committed. Its guard is the first statement of `_process`, and the entry-guard test counts it (18 entry points, 0 bare). The scenario test's header names it as the way the figures are taken.
- **R320: the mislabelled log.** Renamed by `git mv` to `gate_windowed_metal_unflagged_task20.log`.
  - Part 5's table line is corrected, with a dated note on which log is which; the controller's `gate_windowed_vulkan_task20_controller.log` is the Vulkan gate of 4928deb and is staged with this commit.
  - REPORT.md's "11 of 11 on each" sentence now carries the same correction.
  - Part 5's "windowed Vulkan: 11 of 11" above was that Metal run. The Vulkan gate of 4928deb is the controller's run.
  - Every windowed log of the directory was checked against its driver line: 52 logs, all named rightly now.
- **M1, M2:** REPORT.md now says "at most 107.2 ms (wash)", words the 4.6.2 sentence as an inference ("would have given such a wait up"), and adds one clause that the submission runs had laid at 60 ticks.
- **M3:** `SEEN_AT_LEAST` = {"a FLUID cell with a pressing AIR cell under it": 2}, read beside `MUST_SEE` in the stages test.
  - The twin's tally gives exactly 2 (`seen_under_fix1_task20.log`).
  - With rider 3's instance removed, the stages test alone ran windowed on Vulkan and **FAILED** on that line alone: "(1 of at least 2)" (`m3_mutation_vulkan_fix1_task20.log`, `godot_safe: no script error (Godot's exit status 1).`).
  - The file was restored and is equal to HEAD by `cmp`.
- **M4:** the five paragraphs are re-wrapped, the words unchanged (checked by a word diff). The change to `liquid_gpu_solver.gd` is a comment only.
- **M5:** the ledge's text now says all twelve substeps run, none slept through. `LAID_SCALED_BURST` is kept, and its texts now say it holds 0, no burst at tick 88.
- **M6:** `LAID_REQUEST_TICKS` is retired. laid passes `2 + LAID_TRAPS.size()`, with the derivation in the text. level's literal 2 stays, with a comment saying why.
- **M7:** `LiquidParity.sink_tracer` is the one helper. It reads `SettlingScenes.tracer` and gives a failure line when the tracer is missing (or doubled).
  - `SettlingScenes._registry()` is replaced by the public `LiquidSettleStates.registry_props()`, which has the same body.
  - `TestLiquidProbes._fresh()` stays: it has no public name, and no wider fixture change was made.
- **M8:** clause 10 is now one equality, `passage == passage_wanted()`.
  - Derived: row 10 (`BOTTOM_ROW`) and credit 1152 (`PASSAGE_CREDIT` = 960 + 13 * 5056 - 65_536), as sink:1's record derives them.
  - Pinned by replay and named so: 61 (`PASSAGE_WAITING`) and 81 (`PASSAGE_SLEPT`).
  - The rest follow: 61, 14, and [82, 14].

## Every command that ran Godot (all under the wrapper with stdin `/dev/null` and a time limit, except import; one at a time)

- **Scratch `seen_under.gd`**, headless, 13:39:52 to 13:40:12 (`seen_under_fix1_task20.log`): no script error, exit 0. The tally is 2.
- **Import**, 13:43:00 (`import_fix1_task20.log`, later overwritten by the final import): exit 0.
- **Unit**, 13:43:05 to 13:48:20: 1049 of 1049 and no script error, but one shadowing warning. That warning was fixed. The log was overwritten by the final unit run, and its lines are kept in the record's note.
- **M3 mutation**, the stages test alone, windowed `--rendering-driver vulkan`, 13:48:54 to 13:49:58 (`m3_mutation_vulkan_fix1_task20.log`, driver line `Vulkan 1.2.357 - Forward+`): `godot_safe: no script error (Godot's exit status 1).` and FAIL as intended.
- **Import**, 13:51:59 to 13:52:01: exit 0.
- **Unit**, 13:52:01 to 13:57:10 (`gate_unit_fix1_task20.log`): `godot_safe: no script error (Godot's exit status 0).` **1049 of 1049**, no warning.
- **Integration, headless**, 13:58:40 to 13:58:42 (`gate_integration_fix1_task20.log`): `godot_safe: no script error (Godot's exit status 0).` 11 run, 1 passed, 0 failed, 10 skipped.
- **The twin runner**, twelve scenes, 13:58:46 to 14:15:27 (`scenes_twin_committed_task20.log`): `godot_safe: no script error (Godot's exit status 0).` Clean, every pin equal.
- **Windowed Vulkan**, 14:15:44 to 14:25:42 (`gate_windowed_vulkan_fix1_task20.log`, driver line `Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max`): `godot_safe: no script error (Godot's exit status 0).` **11 of 11**.
- **Windowed Metal**, no driver flag, 14:27:31 to 14:38:29 (`gate_windowed_metal_fix1_task20.log`, driver line `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`): `godot_safe: no script error (Godot's exit status 0).`, **11 of 11**. No `timeout waiting for fence`, so no wait was given up. The engine's one `Never signaled fence` warning appeared at `test_rb_obstacle_mask`'s start, as in earlier Metal gates.

Crash reports: 2 before the round, and 2 after every run.

Processes stopped: none; every run ended by itself.

Left undone: nothing. The one item done only in part is M7's `TestLiquidProbes._fresh()`, left as is because the fixture has no public name for it, as the brief allows.
