# The liquids plan: final review of the whole work

Head `c50c3cf` on `feature/liquids`, 2026-12-27. A review by reading, with headless runs and mutations in a scratch copy
(`git archive c50c3cf` under `/private/tmp/claude-501/s/920716249564/scratchpad/final-liq/tree`). Nothing in the checkout was
changed but this file. No window was opened: every statement about the device is by reading or by the record.

## 1. Verdict

**Close after the listed fixes.** No Critical was found: the bridge's books, the identity proof of the build, the seal on every
read, the hold, the rest of the apply and the lost solver's paths read right, the unit suite passes whole in a clean copy of the
head (1 074 of 1 074, no script error), and all nine one-line mutations I made of the bridge's and the twin's rules were caught.
Two findings are Important, both small and neither owing a stage's text: the state hash does not see the bridge's carried rows,
which are matter held in neither the world nor the solver at the hash point; and the sandbox with a stopped tick keeps queueing
the player's inputs without bound. With the three text items already queued (R471, R473), the stale header of
`liquid_solver.gd` and the tick's silence behind a refused apply (ruled to be built by R160, moved here by R167), that is one
fix dispatch of seven items, none of which owes a windowed run by the stage-text rule; one of them (the fold) wants the
windowed scenes run once, because only that run can show that no 96x72 pinned hash moves.

Counts: Critical 0, Important 2, Minor 9. The carried list: 149 items, 49 fixed, 32 gone, 64 stand, 4 not determined; of the 64
that stand, 7 rows (5 distinct fixes) before close, 2 rows with the owner, 55 left.

## 2. Findings

### Important

**I1. The state hash does not cover the bridge's carried rows.**
`src/cells/liquid_bridge.gd:1007-1019` (`fold_waiting`), `src/cells/cell_tick.gd:311` (`state_hash`).
`CellTick.state_hash` is the world's hash folded with the solver's, then `fold_waiting`, which folds `waiting_first` and the
waiting entries and nothing else. The bridge's own header (`liquid_bridge.gd:342`, `:353-356`) calls `carried_over` state at the
hash point and says where its matter is: "in neither the world (the add was refused) nor the solver (the particle died at the
surface ...)". So at a hash point there can be matter and energy that no hash word holds. The liquids design's section 8 (P7 as
amended, line 315) says what is in no hash and why for one word only (the count of entries taken "follows from the state and
the entries handed"); the carried rows follow from nothing that is hashed. Ruling R108's precedent is the opposite choice: what
waits was folded for this reason (Task 21a's fix round 1, the review's M1).
*Shown by:* the fixture of `bridge_save_load_carried_over` (`tests/unit/test_liquid_bridge.gd:2418`): at tick 0's hash point the
carried rows are `[[50, 5, 1, 131072, 5000]]`; the hash with that row, with the row's amount changed, or with the list emptied
is one number. No test would fail if two replays differed there (the tests that read the rows themselves do hold the rows: my
mutant m1 below).
*Smallest fix:* fold the carried rows as the waiting entries are folded, only while the list is not empty (a function of five
lines and a clause in the manner of `pool_refusal_hashed_and_repeats`). My scratch run of a fold that fires whenever the list is
not empty moved no pinned hash in 206 unit tests, the unit goldens among them (section 6, run X1). Whether a 96x72 pinned hash
holds a carried row at a hash point is not determined: it needs `liquid_scenarios_gpu` windowed. If one moves, the choice is a
re-pin or a design sentence instead of the fold; a sentence alone has no "why that is safe" to give.

**I2. The sandbox with a stopped tick queues inputs without bound.**
`src/cells/cells_sandbox.gd:253-255` (`_run_tick` calls `tick.apply_inputs(_take_pending_events())` on every tick frame),
`src/cells/cell_tick.gd:239-240` (`run_tick` returns at "did not run" before `_apply_due`).
*Sequence:* the solver is lost (a wait the device failed) or refused its table; the log says "liquids stopped: press R to
reset"; the player keeps the spigot on or goes on painting. Every tick frame appends the frame's events to `CellTick.pending`
(a spigot event a tick while the spigot is on, a dictionary for every painted cell), all stamped with the one tick index that
no longer advances; nothing consumes them until `_reset` makes a new `CellTick` (`cells_sandbox.gd:164`). On the same road
`LiquidLayer.bytes_of(tick.bridge.readback)` is encoded again on every tick frame (`:267-268`), of a readback that cannot
change. The log itself is bounded (the filter says the line once) and the substeps are not asked (`:216`).
*Smallest fix:* in `_run_tick`, when `_filter.stopped`, take the pending events, drop them and return (three lines; held by
reading, as the sandbox's other four lines are). If a test is wanted, the same rule in `CellTick.run_tick`'s early return
(drop what is due, say how many in the message) is testable over the stub in `tests/unit/test_liquid_lost.gd`.

### Minor

**M1. An apply the GPU solver refuses on its arguments leaves the bridge's books ahead of the device.**
`src/liquids/liquid_gpu_solver.gd:798-801` (`_apply.fault(...)`, "nothing is applied", return). Nothing is written, so the
device's count word of entries taken stays the apply before's, while the bridge has already booked the spawns as handed and the
handoffs' removes as credited; at the next build `_hand_refused_again` reads a count that belongs to another list (silent when
the stale count is at least `_sure`). Not reachable from a tick that keeps the laws: the bridge forms only edits the layout
takes, and the twin stops on its assert on the same input. The line is an error in the log and nothing in the tick's messages.
It goes with the carried item on the tick's silence (triage Q1): the same line in `run_tick` that asks the solver behind
`bridge.apply` covers it if the solver marks itself unusable there. Leave, or one line with that fix.

**M2. Three doors write while a call of substeps is recorded and not submitted.**
`liquid_gpu_solver.gd:563` (`upload_state`), `:640` (`set_obstacles`), `:775` (`apply`) against `_layer_follows` (`:414`,
`:1286`). The header lists the doors that close an open list and these three are not among them; they are right by the device
ordering a buffer's update behind the dispatches recorded before it, which the carried list records as "was not tried"
(triage G2). No road of the tree reaches it: the sandbox's pacer prepares behind its substeps and the boundary comes first in a
tick frame. A sentence in the header, or the three doors closing the list. Leave.

**M3. `_refuses_stages` logs an error at every call for a range or a scalars fault.**
`liquid_gpu_solver.gd:1010`. Only the lost solver says its line once a method. No caller of the tree keeps asking (the tick
stops at `unusable()`, the sandbox at `_filter.stopped`), so the log is bounded today by its callers and not by the solver.
Leave.

**M4. A test's comment speaks of the density correction as in force.**
`tests/unit/test_liquid_boundary.gd:1531`: "Its relief is the density correction's, not the merge's". The correction left the
solver with the settling plan; every other mention I found in `src/liquids`, `src/shaders/liquids` and the liquid tests is in
the past tense. One comment line.

**M5. The windowed tests assert no time, but some assert counts that a slow wait moves** (Task 22c's part E; see section 5).
`tests/integration/liquids/test_liquid_lost_read.gd:1348`, `:1391`, `:1470-1471`, `:1528`, `:1551`, `:1604`, `:1637-1639`,
`:1664`. `LiquidGpuFrame._waited` (`src/liquids/liquid_gpu_frame.gd:1450`) takes any real wait of `DOUBT_USEC` 500 ms or more
as in doubt and the next gate then asks a proof, which adds to `proofs()`, `proof_reads()` and `device_reads()`. Those clauses
pin the three counts exactly. On a machine loaded enough to hold one wait half a second they fail with no defect. Smallest
fix when 22c is built: the clause reads `frame`'s doubt first and re-takes, or the test hands the frame its clock. Leave until
then; say it in the runner's header.

**M6. Three entry scripts carry no guard against a bare `-d` run.**
`tests/perf/liquids/settling_spikes/playtest-1/pour_probe.gd`, `tests/perf/liquids/settling/diagnosis/pump/pincheck/pin_check.gd`,
`.../pincheck/front_check.gd` (the settling plan's records; commits `18baa7f`, `1625393`, `657b965`). Each `extends SceneTree`.
`tests/unit/test_entry_guard.gd:59` skips a directory that holds a `.gdignore`, so its list is complete by its own rule, and
CLAUDE.md's sentence "The script entry points under `tests/` and `tools/` refuse a bare `-d` run" is not so of these three.
The guard's five lines in each, or the exemption said in the sentence. The other 82 entry scripts carry it.

**M7. `@warning_ignore` stands six times in `src/main.gd`** (`:410`, `:412`, `:432`, `:451`, `:471`, `:473`), from the
float game before the cell world (commits `c478506`, `b8cceb0`, `1b59e3a`). The plan's range (`a098718..c50c3cf`) does not
touch the file, and no line of `src/cells`, `src/liquids`, `src/shaders/liquids`, `tests` or `tools` holds one. It is the
project rule's letter broken outside the plan's work: I count it Minor here and name it so that the owner can rule on it; it
is not this plan's to fix.

**M8. One line of core 13.3 has no row in the matrix.** "fps under load as today" (core design, line 500) is read by no test
and named by no row of `tests/COVERAGE.md`; the perf gate beside it is deferred with the bodies (row at line 315) and the
liquids' own gate G6 is recorded unmet. A row saying "no test; the liquids' frame figures are REPORT.md's" would close it.

**M9. The stale header of the interface** (`src/liquids/liquid_solver.gd:13-16`: "the twin of this task leaves readback, save,
load, prepare_layer and layer_bytes to the plan's Tasks 10 and 23", "the GPU solver (plan Tasks 17 to 22)") is the first text
a newcomer to the solver reads and says what is not so. Carried (triage Y3); I list it because I would fix it before close.

### Known items, checked for "wrong or worse than stated"

None is worse than stated. `CellsSandbox.TICK_FRAMES` still stands at the liquids design's line 57; "which the twin asserts"
still stands in 7.3 (line 255). The jet figure I did not measure again. The thin item (sand poured on water) I ran deeper than
the unit scene: on a 32x24 vessel, a pool four rows deep (52 cells of water), six cells of sand poured one a tick; all of it is
settled powder with no sediment particle, nothing liquid-owned and nothing handed 8 ticks after the last pour (the line allows
50), the books closed at every tick (section 6, run P1). The line holds there too; a 96x72 scene of it is still not in the tree.

## 3. The carried list, item by item

Status: **fixed** (the tree does what the item asked, by my reading or a search), **gone** (the item was a work order, a
process note or a record whose holder closed it or took it elsewhere), **stands** (true of the head), **not determined** (I
did not check). "Leave" unless the row says otherwise. Sections are lettered in the list's order; items numbered in each
section's order.

| item | where in the list | status | a line |
|---|---|---|---|
| A1 | top: one buffer, one read | fixed | `LiquidReadbackLayout`, 2 184 320 bytes at 96x72, one sealed read |
| A2 | top: `p`, the scratch names | fixed | `non_state_rows` names `u_src`, `v_src`; a save walks the rows |
| A3 | top: the apply's order | fixed | `LiquidGpuApply` records the twin's order (read whole) |
| A4 | top: `LiqSpawn.expand` on the CPU | fixed | `expand(spawns, capacity)`; `LiquidApplyLayout.spawn_fault` |
| A5 | top: the remove's walk | fixed | `liq_apply.glsl` against `stage_apply.gd`, read: equal |
| A6 | top: a full pool | fixed | the pool's law, R108; `test_liquid_pool.gd` |
| A7 | top: three solute ids | fixed | `other_id` equals `_solute_places`; the state `three_solute_ids` exists (windowed) |
| A8 | top: merge and split one walk a cell | not determined | `liq_merge_split.glsl` not read; the record's boundary parity holds it |
| A9 | top: the live count | fixed | the cover, `live_is_cover` |
| A10 | top: the wake, the held merge | fixed | mutants m7, m8 caught |
| A11 | top: the device gate | fixed | `apply` and `readback` both gate |
| A12 | top: the golden scene on the device | fixed | `test_liquid_parity_boundary.gd:591`; windowed, not run by me |
| A13 | top: R65's item | gone | became the safety item, parts 1 to 3 |
| B1 | 21b: R110 | fixed | built |
| B2 | 21b: R108 on the device | fixed | `RB_SPAWNS_TAKEN`; `liq_spawn.glsl` itself not read |
| B3 | 21b: one function for the spigot's words | fixed | `event_fault`, `spigot_fault`; tests per word |
| B4 | 21b: tick, cover, wake, `_edited` | fixed | `apply_energy_edit_keeps_flag_clear`; m7 |
| B5 | 21b: I1's stale-slot shape | not determined | the tick parity's falling live count not looked for |
| B6 | 21b: R113, a serial walk one invocation | not determined | not checked |
| B7 | 21b: no `idle()` at a boundary stage; the fault | fixed | `halted()`; design 6.4's amendment says it |
| B8 | 21b: the push block is full | not determined | not checked |
| B9 | 21b: mutation families | gone | a process note of the task |
| B10 | 21b: `stand_at` through the apply | fixed | `liquid_parity.gd:233-247` |
| B11 | 21b: for Task 22 (collected) | gone | shelved by R132; the performance road is the owner's |
| B12 | 21b: for the redesign's plan | gone | the settling plan closed |
| B13 | 21b: R65's table checks | fixed | `LiquidTableRange` at setup on both solvers |
| C1 | 21a returned: Task 22 | gone | perf, shelved |
| C2 | 21a returned: the inspector's waiting figure | fixed | `cell_inspector.gd:75` |
| C3 | 21a returned: Task 24's texts | fixed | amendments at lines 236, 248 read |
| D1 | readback review: Task 22 | gone | perf |
| D2 | readback review: the overflow list's room with real solutes | stands | the chemistry design's; nothing queues a solute edit |
| D3 | readback review: harness methods; the overflow region's bytes | stands | `driver_words`, `device_reads` on the production class |
| D4 | readback review: `stage_buoyancy.gd` "one word" | fixed | now "the sum is formed in 64 bits" |
| E1 | law review: a waiting entry takes no room | stands | matter kept; no scene built; the settle stage relieves the cell |
| E2 | law review: a waiting tail wakes every apply | gone | perf |
| E3 | law review: the message's cadence | fixed | `TickMessageFilter`; the inspector shows what waits |
| E4 | law review: design 7.1, 7.4, 8, 7.2 | fixed | read at lines 236 and 315 |
| F1 | 21b returned: 22b's remedies, the burner's rule | stands | the rule is Task 22c's, held (R462); part D below |
| F2 | 21b returned: the cell-fill item | fixed | the safety item built it (table checks, the seal, the portion's bound) |
| F3 | 21b returned: questions for the owner | gone | the settling plan's |
| F4 | 21b returned: Task 24 | fixed | designs amended; CLAUDE.md names the windowed runner |
| F5 | 21b returned: harness methods; the MoltenVK finding | stands | `run_boundary_stage`, `run_stage`, `run_jacobi` on the production class |
| G1 | 21b's reviews: the safety item | fixed | the seal; no write-back; `apply` stops on an empty sync; the fault kept |
| G2 | 21b's reviews: an update between two dispatches "was not tried" | stands | finding M2; no road of the tree reaches it |
| G3 | 21b's reviews: the inspector's live | fixed | the readback's `live` |
| G4 | 21b's reviews: "whole or not at all" | fixed | the stages' half read (line 198); the CPU side's sentence not looked for |
| G5 | 21b's reviews: tests reach `_drv` by name | stands | five integration files and `stall_probe.gd` |
| H1 | 22a returned: 22b | gone | built (`_build_is_identity`); perf |
| H2 | 22a returned: 22c | stands | not built, held (R462); parts D and E below |
| H3 | 22a returned: shelved by R132 | gone | shelved |
| H4 | 22a returned: the safety item | fixed | the portion's bound; the probe's part not opened |
| H5 | 22a returned: the redesign's design | gone | the settling plan |
| H6 | 22a returned: Task 23 | gone | the playtest was held |
| H7 | 22a returned: Task 24 | fixed | G6 unmet at line 29; CLAUDE.md; the REPORT's word not found any more |
| I1 | 21b fix re-review 1: the figure `slow` | fixed | `readbacks_slow` |
| I2 | 21b fix re-review 2: `moved` | fixed | "stores nothing in `moved` past the survivors" |
| I3 | 21b fix re-review 3: four texts | fixed | three read; the merge stage's "on both drivers" reworded, not compared |
| I4 | 21b fix re-review 4: the fault's line | fixed | `halted_line`; `halted_line_figures` |
| I5 | 21b fix re-review 5: the rule's net | fixed | the seal covers a zero read; `rest_ends_at_a_failed_read` |
| I6 | 21b fix re-review 6: the text guard | gone | removed for the probes |
| I7 | 21b fix re-review: `_drv`, `_frame` by name | stands | constants `DRIVER_MEMBER`, `FRAME_MEMBER` |
| J1 | 22a fix 1: 22c (R142) | stands | held |
| J2 | 22a fix 1: Task 23's figures | gone | Task 23b's instruments, by its record; not opened |
| J3 | 22a fix 1: the owner, G6 | gone | the owner's; G6 recorded unmet |
| J4 | 22a fix 1: the seam guard's evasions; duplicated readers | stands | a NodePath literal still passes `SEAM_NAMED_PATTERNS` |
| J5 | 22a fix 1: the scratchpad | gone | process |
| K1 | 22a fix re-review: 22c (R144) | stands | held |
| K2 | 22a fix re-review: the display's rate | gone | Task 23b's, by its record |
| K3 | 22a fix re-review: `gpu_probe.gd`; `fresh` | stands | 1 741 lines now |
| L1 | part 1: its fix round | gone | closed |
| L2 | part 1: the lost policy | fixed | `test_liquid_lost.gd`; m2 |
| L3 | part 1: part 3's cases and texts | fixed | `edits_dense`; "a list longer than the pool"; `liq_density.glsl` is no more |
| L4 | part 1: the settling design | gone | the settling plan |
| L5 | part 1: Task 24 | fixed | the Run line (1 074); the headless integration line |
| L6 | part 1: the suite does not walk the refusals | stands | the stub's refusals are in the unit suite now; the device's are windowed |
| M1 | 22a fix 2: 22c's measuring | stands | held |
| M2 | 22a fix 2: Task 23 | gone | Task 23b's |
| M3 | 22a fix 2: R150's two Minors | stands | "within 7 percent" (`REPORT.md:4279`), "does not see" (`:4603`); a record's wording |
| M4 | 22a fix 2: Task 23 | gone | Task 23b's |
| N1 | part 1 re-review: the pocket's pressure | gone | the settling plan's record (risk 9, limit 46: 2 of 40) |
| N2 | part 1 re-review: for the owner | gone | told; the table's refusal built |
| N3 | part 1 re-review: two comments | fixed | `liq_gradient.glsl:43` a condition on the lightest weight |
| O1 | part 2: part 3's restating | fixed | 31 stage files today |
| O2 | part 2: the retry | stands | not built; the owner's; a lost device halts the liquid until a load or a reset |
| O3 | part 2: Task 23 | fixed | the line once; `tick_over_a_solver_with_no_device`; the stub |
| O4 | part 2: Task 24 | fixed | rows and texts |
| O5 | part 2: the stamp; the files' size; the old simulation | stands | 1 505 and 1 500 lines; `src/simulation` is not the plan's |
| O6 | part 2: the lock | gone | process |
| O7 | part 2: the settling design | gone | the settling plan's record |
| P1 | part 2 fix 1: a second upload; 500 ms; the ERROR lines | stands | finding M5 leans on the 500 ms |
| P2 | part 2 fix 1: the retry's ground | stands | not built |
| P3 | part 2 fix 1: an exported game logs nothing | stands | the owner's list |
| P4 | part 2 fix 1: Task 24 | fixed | rows |
| P5 | part 2 fix 1: 22c | gone | a figure of the record |
| Q1 | part 2 closed: a refused apply says nothing in the tick | stands | **fix before close** (R160 ruled it built; with M1): a line and a test |
| Q2 | part 2 closed: `proofs()`; the proof's ground | stands | a hand-written list of names |
| Q3 | part 2 closed: Task 24 | fixed | rows |
| R1 | Vulkan: every run is MoltenVK | stands | not a finding (the brief); CLAUDE.md names the checks for a PC |
| S1 | part 3: the translator, by reading | stands | nothing measured it |
| S2 | part 3: CLAUDE.md's commands | fixed | the forms probe and the rule are there |
| S3 | part 3: the 25 float stages; RA-WIDE-RCARRY | stands | the old simulation's; no device test |
| T1 | 22b: the owner | gone | the owner's |
| T2 | 22b: the bridge's size; two direct paths | stands | 1 782 lines |
| T3 | 22b: the sandbox without a solver | fixed | a new readback object denies clause 1 |
| U1 | Minors: a figure that cannot fail; R165's exemption | stands | `test_liquid_table_range.gd:222`; the guards' header still lacks it, `COVERAGE.md:1146` has it |
| U2 | Minors: N1 to N6 | stands | `liq_merge_split.glsl:395`, `:406`; `stage_merge_split.gd:72`, `:81`; `gpu_reread_forms.gd:213` |
| U3 | Minors: the tick's silence | stands | **fix before close**: the same fix as Q1 |
| V1 | playtest: Task 23b | fixed | built; 12 of 12 windowed by the record |
| V2 | playtest: Task 22c | stands | held (R462) |
| V3 | playtest: `_aged_like` | stands | `test_liquid_bridge_rest.gd:1816-1826`; 3 098 lines |
| V4 | playtest: 23a's review | stands | the waiting figure and the per-tick layer fixed; the hidden second line and checklist item 16 stand |
| W1 | settling: the include's sentence | stands | `liquid_math.glslinc:196-198` (and `:21`); with the include's next real change |
| W2 | settling: never-taken branches | stands | the settle law's; not mine |
| W3 | settling: the twin asserts, the device has no guard | stands | states the bridge cannot make |
| W4 | settling: `test_liquid_state.gd` | stands | 2 364 lines |
| W5 | settling: the tracer measure | stands | the probe's |
| W6 | settling: N2 and the texts | stands | wording |
| W7 | settling: the 73 parked rows | stands | by its table; not opened |
| W8 | settling: the energy drift | gone | carried to the heat coupling |
| W9 | settling: what was not run | gone | a record; my run of the suite is in section 6 |
| W10 | settling: open with the owner | stands | the owner's: four liquids, the sliver set |
| W11 | settling: 23b and 22c re-read | fixed | 23b built on the tree as it is; 22c held |
| X1 | 23b: M2, M5, M6, M7, M8 | stands | all five as written; M7 owes both drivers if touched |
| X2 | 23b: the long line | stands | `liquid_gpu_solver.gd:371` |
| X3 | 23b: not held by a test | stands | `cleanup()`'s close; the clamp |
| X4 | 23b: not known | stands | no road reaches it |
| X5 | 23b: not built | stands | the owner's |
| X6 | 23b: the lesson | fixed | the tree's two `.csv` files stand under a `.gdignore` |
| Y1 | 24a: M5, core 6.5.6's wording | stands | **fix before close**: in the queued dispatch (with Z1) |
| Y2 | 24a: N1, N2 | stands | wording |
| Y3 | 24a: `liquid_solver.gd:13-16` | stands | **fix before close**: four comment lines (finding M9) |
| Y4 | 24a: not compared | gone | Task 24b went through them |
| Y5 | 24a: the controller's error | gone | a record |
| Z1 | 24b known: four design sentences | stands | **fix before close**: queued (R471, R473) |
| Z2 | 24b known: `CellsSandbox.TICK_FRAMES` | stands | **fix before close**: queued; line 57 |
| Z3 | 24b known: "which the twin asserts" | stands | **fix before close**: queued; line 255 |
| Z4 | 24b known: the jet's figure | stands | with the owner |
| Z5 | 24b read: four sandbox lines | stands | read; the windowed record `89fff7e` |
| Z6 | 24b read: the sandbox asks no hash | stands | read: no call of `state_hash` in the sandbox's frame |
| Z7 | 24b read: three assert lines | stands | a guard on the text |
| Z8 | 24b thin: sand poured on water | stands | my run on 32x24 holds the line (section 6, P1) |
| Z9 | 24b thin: 152 rows not opened | stands | I opened ten more for their names and three for content |
| Z10 | 24b: the controller's errors | gone | a record |
| Z11 | 24b fix 2: the guards scan files, not subdirectories | stands | complete at the head: `src/cells` and `src/shaders/liquids` hold none, `src/liquids` only `twin` |
| Z12 | 24b fix 2: a guard of names | stands | `liquid_frame_cadence` runs code |
| Z13 | 24b fix 2: no solute edit queued | stands | the chemistry design's |
| Z14 | 24b fix 2: the jet's measure | stands | with the owner |
| Z15 | 24b fix 3: M5 | stands | a text guard's reach |
| Z16 | 24b fix 3: M6 | stands | true as worded |

## 4. To fix before the plan closes, in order

1. **The carried rows in the hash** (I1). A function and a test clause, `src/cells/liquid_bridge.gd` and
   `tests/unit/test_liquid_pool.gd` or `test_liquid_bridge.gd`. No stage text changes, so the rule owes no windowed run; run
   `liquid_scenarios_gpu` windowed once all the same, since a pinned 96x72 hash that held a carried row would move.
2. **The stopped sandbox drops its inputs** (I2). Three lines in `src/cells/cells_sandbox.gd` (or the tested form in
   `CellTick`). No windowed run.
3. **The tick says when its apply was refused** (Q1, U3, with M1). A line in `CellTick.run_tick` behind `bridge.apply` and a
   test over the stub. No windowed run.
4. **The four design sentences, line 57's name, 7.3's sentence** (Z1, Y1, Z2, Z3). Sentences. No run.
5. **`liquid_solver.gd:13-16`** (Y3, M9) and **`test_liquid_boundary.gd:1531`** (M4). Comment lines in `.gd` files. No
   windowed run.

Not before close: M2, M3, M5, M6, M7, M8, and everything the table leaves.

## 5. What I checked and found right, and what I did not

**Point 1, the triage.** Section 3. Items were checked by phrase, since the list's line numbers have moved.

**Point 2, the bridge's books.** Read whole as code: `src/cells/liquid_bridge.gd` (1 782 lines, the header and the identity
proof included), `cell_tick.gd`, `handoff_pass.gd`, `bridge_ledger.gd`. Found right: the build's drop of the liquid share, the
displacement, the merge's entry and the sky's booking; the identity skip's six clauses; the spawns booked as handed and the
refused tail handed again by the count the readback brings; a tick the solver cannot serve returning before `begin_tick`; the
save's four keys and the load. The hash: folded are the world, the solver's particles, `p` and the spigot's words, and what
waits; in no hash are the count taken and `sure` (both follow from hashed state and the entries handed) and the carried rows
(finding I1, which do not).

**Point 3, the frame and the failure paths.** Read whole as code: `liquid_gpu_solver.gd` (1 505), `liquid_gpu_apply.gd`,
`liquid_apply_layout.gd`, `liquid_substep_driver.gd`, `liquid_readback_hold.gd`, `liquid_apply_rest.gd`,
`liquid_dispatch_plan.gd`, the twin solver. `liquid_gpu_frame.gd` (1 500): the code from line 318 on; **its header, lines 1 to
317, not read**. Found right: every read believed only by its seal; nothing written back from a read that failed; the proof
behind a wait in doubt; one error line a method for a lost solver; the apply stopping on an empty sync; the fault kept when the
scalars' read failed.

**Point 4, stages outside the settle stage.** Read in full, device against twin: `liq_p2g.glsl`, `liq_normalise.glsl`,
`liq_jacobi.glsl`, `liq_advect.glsl`, `liq_merge_scatter.glsl` with the readback include's entry routines, `liq_apply.glsl`
from line 180, `liq_turn.glsl`, `liq_seal.glsl`, and `idle()`, `sleeps()`, `flag_word()` of the grid include. All equal within
the documented ranges. **Not read at all:** `liq_g2p`, `liq_gradient`, `liq_divergence`, `liq_viscosity`, `liq_extrapolate`,
`liq_wall_zero`, `liq_gravity`, `liq_save_vel`, `liq_clear`, `liq_cell_lists`, `liq_cell_sort`, `liq_surface`, `liq_spigot`,
`liq_merge_compact`, `liq_velocity_field`, `liq_merge_escaped`, `liq_compact_scan`, `liq_compact_scatter`, `liq_spawn`,
`liq_merge_split`, the body of `liq_layer`, and the bodies of `liquid_math.glslinc`, `liquid_grid.glslinc` and
`liquid_apply.glslinc`. The settle files were not mine.

**Point 5, the seams.** One stale statement (M4). The design's amendments of the density correction read as amendments.

**Point 6, the tests.** Twenty tests sampled; for each the line whose break it catches and where its integers come from.
The first nine are shown by a mutation I ran (section 6), the rest by reading the test's derivation.

| test | catches | integers |
|---|---|---|
| `bridge_build_overflow_logged_nothing_dropped` | `liquid_bridge.gd:1655` (the refused row kept) | by hand |
| `bridge_save_load_carried_over` | the same line | by hand |
| `lost_tick_without_a_readback_changes_nothing` | `liquid_bridge.gd:599` (the tick asks `unusable()`) | by hand |
| `pool_refusal_hashed_and_repeats` | `liquid_bridge.gd:1012` (the fold) | hashes compared with each other, none pinned |
| `rest_resting_pool_is_not_built` | `liquid_bridge.gd:824` (clause 5) | three runs compared; the clause counts by hand |
| `bridge_build_sky_slot_leaves_the_world` | `liquid_bridge.gd:1609` (the sky's energy booked) | by hand |
| `rest_burner_under_a_resting_pool` | `liquid_bridge.gd:922` (`_stirred`) | three runs compared |
| `apply_energy_edit_keeps_flag_clear` | `liquid_twin_solver.gd:281` (a remove wakes) | by hand |
| `bridge_apply_sleeping_pool_no_edits` | `liquid_twin_solver.gd:311` (`_edited` ends the hold) | by hand |
| `gpu_seal_tells_a_failed_read` | `LiquidGpuFrame.seal_fault` | by hand, from the stall probe's record |
| `driver_skips_call_only_when_known_asleep` | `LiquidSubstepDriver.skips_call` | all 32 cases by hand |
| `apply_rest_by_event` | `LiquidApplyRest`'s read of the words | by hand |
| `driver_halted_line_figures` | `LiquidSubstepDriver.halted_line` | by hand |
| `viscosity_laplacian_quanta` | stage 11's quotient | by hand, the two words written out |
| `apply_set_energy_partition` | `LiqApply`'s share and remainder | by hand (375, 625, the remainder 1) |
| `merge_order_free` | the scatter as a sum, the compaction in id order | by hand |
| `golden_scene_shape` | the spigot's schedule and R74's cut | by hand (830 122, 524 288) |
| `scenario_1_spigot_fill_rests` | the pool's rest | the amounts by hand; the tick of rest pinned by replay |
| `scenario_5_stream_washes_sand` | the erosion's rate | the offer by hand (17 177); the speed pinned by replay |
| `sand_poured_on_water_settles` | the rest walk and its remove | the amounts by hand; the tick pinned by replay |

The five rules, each with the test that fails when it breaks: conservation across the bridge (`bridge_build_sky_*`,
`bridge_build_overflow_logged_nothing_dropped`, the books of every scenario: m1 and m5 failed 3 and 7 tests); the sleep's
exactness (`rest_*` three ways, `apply_energy_edit_keeps_flag_clear`, `bridge_apply_sleeping_pool_no_edits`: m4, m6, m7, m8
failed 17, 8, 1 and 1); the lost solver (`lost_tick_without_a_readback_changes_nothing`: m2 failed 2); the merge's
order-freedom (`merge_order_free`, by reading; on the device the windowed readback parity, not run by me); the replay hash
(`pool_refusal_hashed_and_repeats` and the goldens: m3 failed 1, m9 failed 13). No rule of the five is without a test. Thin:
m7 and m8 are each caught by one test alone among the files I ran them against.

**Point 7, the project's rules.** No `@warning_ignore` in the plan's directories (M7 for `src/main.gd`). The float guards and
the shader walk pass in the suite and their directory lists are complete at the head (Z11). The entry guard: 85 entry scripts
under `tests` and `tools`, 82 guarded, 3 in `.gdignore` directories without (M6). One class a file in `src/cells` and
`src/liquids`: no file with two. Importable records: the two `.csv` files stand under a `.gdignore`; the tracked `.png` files
under `doc/spikes/img` are of 2026-10-12, before the plan.

**Point 8, the documents.** Ten of Task 24a's amendments opened (liquids design lines 29, 198, 222, 228, 236, 300, 315 read
whole; 70, 128, 264 by their opening): the constants and names they cite stand in the code (`REST_SPEED_Q` 655,
`JACOBI_ITERATIONS` 40, `SPIGOT_SPREAD_Q` 104 858, `DRAW_FROM_Q`, `SandboxSpigot`'s two, `halted()`, `fold_waiting`,
`RB_SPAWNS_TAKEN`). Ten rows of Part D (lines 866 to 1122): every test named exists; the figures of three checked against the
code (110 592, 2 184 320, 5240). CLAUDE.md's liquid commands read as a newcomer: every script and record they name exists.

**Task 22c, part D (the burner's rule), by reading.** An apply whose edits are all `SET_ENERGY` writes no wake
(`LiquidApplyLayout.wakes`), so the device's verdict stays asleep and every stage of every substep returns at once: the states
stay equal and the pool does rest. What is lost is the CPU's knowledge. The apply is dispatched (`LiquidApplyRest.skips` wants
no edits), `apply_recorded()` clears `asleep_known`, and all six calls of the tick are then recorded and slept through on the
device: 6 x (1 + 2 x 93) = 1 122 dispatches, with the apply's 27 or so and the readback's 8, about 1 157 a tick where the
record of Task 22a, before the settle stage, had 821. The hold is marked edited, so the readback is built and read every tick
(2.18 MB), and it must be, since the cells' energies changed; its object is new, so the bridge's build is made too. The rule
would save the slept-through calls and nothing else. Not measured: no window.

**Task 22c, part E (wall-clock clauses), by reading.** `Time.get_ticks_*` is read in `test_liquid_parity_apply.gd`,
`test_liquid_parity_stages.gd`, `test_liquid_parity_readback.gd` and `test_liquid_parity_tick.gd`; in each the time goes into
a printed line or into the "slowest" bookkeeping, and **no pass condition compares a time**. The exposure is indirect (M5):
the lost-read test's exact counts of proofs and reads move when a real wait takes half a second.

**Not checked, plainly.** No windowed run of any kind, on either driver: every device result is the record's. The header of
`liquid_gpu_frame.gd`. The twenty stages and three include bodies listed under point 4. `liq_merge_split.glsl` against
`stage_merge_split.gd`. The gas, powder and heat passes beyond the bridge's calls. The settle law. The 73 parked rows of the
settling triage and 139 of Part D's rows. The liquids design read sentence by sentence (I read section 8, section 9 and the
amendments named). The jet's figure. The integration runner headless. `tests/perf/liquids/REPORT.md` beyond three phrases.
The ledger was searched for R462 only.

## 6. Runs I made

All in the scratch copy, one Godot process at a time, each `-d` run through `tests/godot_safe.sh` with a time limit and stdin
from `/dev/null`. No hook refused a command; no run aborted the engine; the wrapper called no run invalid.

| run | command (from the scratch tree) | result |
|---|---|---|
| import | `timeout 1800 godot --headless --import --path . < /dev/null` | exit 0 |
| the suite | `GODOT_SAFE_TIMEOUT=3000 tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null` | Total 1074, Passed 1074, Failed 0; no script error; exit 0 |
| subset baseline | the same with my scratch runner `tests/unit/run_some.gd -- <six bridge and scenario files>` | 132 tests, 0 failed |
| m1 | `liquid_bridge.gd:1655` `carried_over.append(entry)` to `pass` | 3 of 48 fail |
| m2 | `:599` `var why := solver.unusable()` to `""` | 2 of 11 fail |
| m3 | `:1012` `if waiting.is_empty():` to `if true:` | 1 of 20 fails |
| m4 | `:824` `if not _liquid_sleeps(sleep):` to `if false:` | 17 of 42 fail |
| m5 | `:1609` `book_sky(sub, amount, energy)` to `(sub, amount, 0)` | 7 of 63 fail |
| m6 | `:922` `_stirred = uploaded or edits.size() > 0` to `uploaded` | 8 of 42 fail |
| m7 | `liquid_twin_solver.gd:281` the remove dropped from the wake | 1 of 82 fails |
| m8 | `:311` `not _edited` dropped from the hold | 1 of 42 fails |
| m9 | `:387` the hash's fold to `pass` | 13 of 102 fail |
| X1 | `liquid_bridge.gd:1012` to `if waiting.is_empty() and carried_over.is_empty():` (a fold whenever a row is carried) | 0 of 206 fail: no pinned unit hash holds a carried row |
| P1 | my scratch probe `tests/unit/probe_sand_pour.gd -- 32 24 4 6 70` (sand poured on a pool four rows deep, on the twin) | all sand settled powder from tick 53, the last pour at tick 45; books ok; no script error |

After each mutant the file was restored from `c50c3cf` and compared equal. The scripts and logs are under
`/private/tmp/claude-501/s/920716249564/scratchpad/final-liq/` (`mutate.sh`, `mutants-all.sh`, `mutants-all.log`,
`unit-baseline.log`, `some-baseline.log`, `probe-sand-32.log`).
