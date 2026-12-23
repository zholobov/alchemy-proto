# Liquid Settling, Amendment 1: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The wired tree of the settling plan's Task 14 takes the laws S19, S20, S21, S22, S24 and S25 and the amended acceptance (C12 to C23, K10), is measured once as it will be committed (the run of record), and is pinned and committed once, so that Task 14 closes and the settling plan goes on from its Task 15.

**Architecture:** This plan amends `docs/superpowers/plans/2026-11-23-liquid-settling.md` ("the settling plan") at its Task 14, which is held at Step 5 with an uncommitted working tree. Its Steps 6 to 9 are replaced by the tasks A1 to A7 below, in C18's order: the two measuring switches come out and the tree without the new laws is held to arm M1; the probe takes the amended acceptance and sees K10 fail on the laws as built; the laws are built on the twin, each with its failing tests first; the run of record measures the built laws; the pins are taken once and the tree is committed once. The GPU is not touched here: the settling plan's Phase C takes the device's forms (the last section).

**Tech Stack:** Godot 4.6.2, GDScript; the headless unit runner `tests/unit/run_unit_tests.gd`, the integration runner `tests/integration/run_integration_tests.gd`, the settling probe `tests/perf/liquids/settling/settling_probe.gd` and its queue `run_arm.sh`.

**Spec:** `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md` ("the amendment"; revision 2, builder-checked, approved by the owner on 2026-12-15; cited by section, as amendment 5.5). It amends `2026-11-23-liquid-settling-design.md` ("the design") and through it `2026-11-02-liquids-design.md` ("liquids"). Where they differ the amendment stands. Its evidence is under `tests/perf/liquids/settling/diagnosis/` (`controller/notes.md` first; `controller/scratch_tree2_all.diff` and `controller/candidate3q_mass_tree3.diff` are the scratch code the figures were measured on). The scratch code is a record of how each law was tried and nothing more: it kept its fields in statics, formed the slabs in stage 3b and copied the support predicate; none of that is built. Every law here is built test first on the tree.

**Where this plan fits:** In place on `feature/liquids`, HEAD `58e9400`, on the working tree Task 14 left (21 tracked files modified, the arms' logs and the new suite untracked; a copy is the ledger's `controller/task-14-snapshot/`). The ledger is the settling plan's, `.superpowers/sdd/2026-11-23-liquid-settling/progress.md`; the briefs, reports and reviews of these tasks go beside it as `task-A<n>-*`, and rulings go on from R229. When A7 commits, the ledger takes `Task 14: complete`. The owner's pause after Task 14 (agreed 2026-11-23: stop and report the measured results) then stands: the controller reports the run of record and waits before Task 15.

## Global Constraints

Every constraint of the settling plan's "Global Constraints" holds here word for word (GDScript only, never `@warning_ignore`, integer laws with every bound asserted where its value is formed, emergent laws and no rule keyed to a situation, substances as data, hand-derived integer equalities in every unit test, never push, results persisted in the repo, a lost gate never mended in a task, every `-d` run through `tests/godot_safe.sh`, the probe lock checked before any Godot process). Added or changed by this plan:

- **Nothing of `src/` or `tests/` is committed before A7's one commit.** The tree is red on its replay pins from Task 14's wire-in until A7 re-takes them, and the amendment has every replay figure move once (its section 12, item 6). Each task's diff is read by its reviewer from the controller's snapshots of the working tree (commit objects made through a temporary index, parent to parent, with no ref: the branch and the index are not touched). No task runs `git stash`, `git checkout`, `git restore` or `git clean`, and none but A7, at its last step, runs `git add` or `git commit`.
- **The gate after each of A1 to A5**, in place of "both commands clean": `godot --headless --import --path .` clean; `tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd` with no script error and no warning, and its failing tests exactly the task's expected list (the list handed in by the brief, less and plus the names the task's steps say; a name that fails and is in neither is a defect to stop on, never a pin to re-take); the integration runner headless as at the base (11 run, 1 passed, 10 skipped, no script error). The task's report carries the failing names before and after and says of each changed name why. From A7's commit on, the settling plan's gate holds again.
- **No replay figure is typed or re-taken before A7.** A1 to A5 re-derive by hand, in the test's comment, every hand derivation their own law changes, and leave every replay pin as it stands (failing).
- **No law is changed in a task.** S19 to S25 are built as amendment 5 writes them, with its rounding (C19), its predicate (C21) and its split over the twin's stages (C23). A test that cannot be made to pass on the law as written stops the task and goes to the controller.
- **Derived fields.** `rest_liquid`, `p_air`, the condensed sums and the slab sums are derived each substep like `fill_all`: cleared with stage 1 or written whole by their stage, never stored between substeps, out of the hash and out of the save. No `static var` holds any of them (`guard_liquids_hold_no_static_state`).
- **Probe processes.** A measuring run may use eight probe processes at once (the owner, 2026-12-14) and no more; a run of record carries no `-d`. A unit or integration run is one process.
- **Other projects' Godot processes on this machine are never stopped.** A task stops only processes it started, by process id, and leaves no wait loop running at hand-back (ruling R202: a wait loop has a bound, prints "gave up" when it passes it, and never tests a pattern its own command line holds).
- **The diagnosis records are not the project.** `tests/perf/liquids/settling/diagnosis/` holds a `.gdignore` (its scripts and source copies would otherwise be loaded as classes); nothing under it is edited, run or read as code by a task.
- **Commit trailer** (A7's commit and the controller's documents commit):
  ```
  Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Mphjp6WuMjWByxDGmy43dV
  ```
- **Tiers** (the owner's rule of 2026-11-22): a law task's implementer and its one reviewer at Fable high; a normal task's at Opus high; a scoped re-check or a tracing of figures at Sonnet; never the max effort; one agent at a time.

## Review Focus

- **A side that is not a cell.** The sandbox's world has no wall ring: a `FLUID` cell in row 0 or in an edge column has a side outside the grid, and a pressing `AIR` cell in the last row is borne by the grid's floor. A side outside the grid reads a pressure of 0 and indexes no field. Pinned by `air_pressure_open_grid_edges` (A4).
- **Speeds below zero at both thresholds.** S20 and S21 compare magnitudes: a sample of -654 is at rest and -655 is not; a particle at -16 383 is counted and at -16 384 is not, on each axis. Pinned inside `g2p_still_field_edges` (A3) and `p2g_rest_liquid_quiet_edge` (A4).
- **A cell whose liquid is all dead particles, or one quantum.** A dead particle (amount 0, waiting for the boundary's compaction) lays no slab and joins no sum; a cell with one quantum of liquid under a cell of gas has a slab total of 1 and divides by it. Pinned by `density_dead_particles_lay_no_slab` and `density_one_quantum_slab` (A5).
- **A table that is not the registry's.** Unused ids (density 0) and two liquids of one `density_q` (a modded table): the order of slabs is the table's, density falling and the id rising on a tie, with an unused id never walked into a division. Pinned by `slab_order_density_falling_id_rising` (A5).
- **A state loaded from a save, or edited between substeps.** The derived fields are not saved and may hold anything when a substep begins: every one is written before it is read in the substep, and the hash does not see them. Pinned by `derived_fields_rewritten_and_unhashed` (A5, over the four derived fields).

## What the amendment left to the plan, decided here

1. **The order and the commits (amendment 9, C18).** A1 to A7 as above; one commit of `src/` and `tests/` at A7. The approved amendment, this plan and the diagnosis records are inert and are committed alone by the controller before A1 (`docs(liquids): settling amendment 1, its plan and the diagnosis records`), as the settling plan's lost-gate rule allows of record files.
2. **Names on the twin.** `LiquidState` gains `cell_sub_condensed: PackedInt32Array` (`cell_count * sub_cap`; stage 2's per-substance sums over liquid and sediment particles; beside `cell_sub_amount`, which does not change), `rest_liquid: PackedInt32Array` (`cell_count`; S21), `cell_slab_amount: PackedInt32Array` (`cell_count * sub_cap`; C23's slab bank), `p_air: PackedInt32Array` (`cell_count`; S22's `p_a`, 0 for a cell that does not press) and `slab_order: PackedInt32Array` (`sub_cap` ids, `density_q` falling and the id rising on a tie; formed by `set_substance_table`). `LiqClear.run` zeroes the first three with stage 1's sums.
3. **Where `p_a` is formed on the twin.** At the end of `LiqDensity.run`, a second walk over the cells after every type is written: `s.p_air[c] = LiqDensity.air_pressure(s, c)`. Stages 8 and 9 read the field. (The device's choice between 3c's dispatch, one of its own and the sweeps stays Task 16b's; the twin's values are the reference.)
4. **The `rows` set's scene names** are A2's table. The boxes at half a cell are `width:half:<w>` for the four widths, in water.
5. **The leftover check's sets** (C18's "sets that take minutes"): `eruption`, `trap`, `motion`, `heap`, `sliver`, `sink@sink:1`, `outside`, `slack`, `flips`, `order`, `pours` and `game`: about an hour of one process under arm M1, and between them every scene form, two liquids (R24's switch) and the tick boundary's walk (the size rule's).
6. **The reduced scenes of amendment 8.9** go into `tests/unit/test_liquid_settle_scenes.gd` beside Task 14's seven, their pins unset until A7, each at the smallest size that still shows its fact (the six together add at most 15 s to the suite: a scene is reduced before a fact is dropped, the settling plan's risk 13), each written in the task of the law that turns it and seen to fail before that law where it fails as built: `settle_eruption_rows_stay_under_the_cap` and `settle_deep_column_creep_sleeps` (A3), `settle_half_cell_row_sleeps` (A4), `settle_mixed_row_sleeps_level`, `settle_quarter_drop_sleeps_where_it_lies` and `settle_dry_edge_film_sleeps` (A5). The last two pass as built and are there as guards: the round's candidate 3 failed the first and the first draft's S23 the second.
7. **The run of record is the controller's** (machine time, no agent waiting on it); the tracing of its figures against the scratch figures (risk 29) is a Sonnet seat's; the floors, the report and the pins are A7's.
8. **The documents and the coverage rows are not written here.** Amendment 10's amendments to the design and to liquids are the settling plan's Task 21; the rows of `tests/COVERAGE.md` for amendment 8.9's tests are its Task 22 (as for S1 to S18). The last section says so task by task.

## File map

- `src/liquids/liquid_state.gd`: the five fields (A3 to A5). `src/liquids/twin/stage_clear.gd`: their zeroing.
- `src/liquids/twin/stage_p2g.gd`: the condensed sums (A3), `rest_liquid` (A4). `stage_normalise.gd`: S19 (A3). `stage_g2p.gd`: S20 (A3). `stage_density.gd`: `air_pressure` and `p_air` (A4), the slabs' density and the header (A5). `stage_jacobi.gd`, `stage_gradient.gd`: S22 and S24 (A4). `stage_mass.gd`: the switch out (A1), S25's stage 3b (A5). `liquid_twin_solver.gd`, `stage_merge_split.gd`: the switch out and the walks folded (A1).
- `tests/unit/`: `test_liquid_state.gd` (stages 2, 3, 3b, 3c), `test_liquid_velocity.gd` (stage 13), `test_liquid_pressure.gd` (stages 8, 9), `test_liquid_buoyancy.gd`, `test_liquid_state_range.gd` (the range rows), `test_liquid_settle_scenes.gd` (the reduced scenes), `test_settling_gates.gd`, `test_settling_measure.gd`, `test_liquid_settle_scenes.gd`'s neighbours named by each task; at A7 every suite the settling plan's Step 8 and amendment 8.10 name.
- `tests/perf/liquids/settling/`: `settling_scenes.gd` (the `rows` set, the re-laid boxes, the two game runs), `settling_gates.gd` (K10, K8, H4), `settling_probe.gd` (the rows' readings, the switches' arguments out), `settling_measure.gd`, `run_arm.sh` (the default list), `REPORT.md`, `logs/record/`, `logs/traces/`. `tests/integration/liquids/liquid_scenarios_96.gd`: C12 and C13's clauses. `tests/perf/liquids/probe_twin_solver.gd`: S20 in its restated blend.

---

## Phase B, resumed: the switches out, the acceptance, the laws, the record

### Task A1 (normal): The measuring switches come out; the tree without the new laws is held to arm M1

The settling plan's Task 14, Step 6, and the first half of C18. Read first: the settling plan's Task 14 (its Interfaces block and Steps 3 and 6), the ledger's rulings R188 and R175, `task-14-report.md` (Step 3, what is wired).

**Files:**
- Modify: `src/liquids/twin/stage_mass.gd`, `src/liquids/twin/liquid_twin_solver.gd`, `src/liquids/twin/stage_merge_split.gd`, `tests/integration/liquids/liquid_apply_pack.gd`, `tests/integration/liquids/liquid_apply_states.gd`, `tests/perf/liquids/settling/settling_probe.gd`, `tests/perf/liquids/settling/run_arm.sh` (its header's words on an arm's switches)
- Test: `tests/unit/test_liquid_size_rule.gd`, `test_liquid_boundary.gd`, `test_liquid_pool.gd`, `test_liquid_apply_pack.gd`

**Interfaces:**
- Produces: `LiqMass.run` reads no switch (R24 in force, the line as it stood before Step 3); `LiqMergeSplit.run(s, tick, seed)` is the sized walk and `run_sized` is gone with the old walk's body; `LiquidApplyPack.merge_split` is the sized form and `merge_split_sized` is gone; `LiquidTwinSolver.apply` calls `LiqMergeSplit.run`; the probe takes no `--r24` and no `--size` and its first line prints neither.

- [ ] **Step 1: The base's list.** Run the gate's three commands on the tree as it stands. The unit suite's failing names must equal `tests/perf/liquids/settling/logs/traces/unit_suite_failing_on_the_wired_tree.txt` (64 names, `guard_liquids_hold_no_static_state` among them). A difference is reported before anything is edited.
- [ ] **Step 2: Fold, tests first.** By R188: the two tests of `test_liquid_size_rule.gd` that compare the two walks (`size_walk_in_force_departs` and its neighbour) become plain pins of the one walk, on the figures `size_walk_in_force_departs` derives for the sized walk; `merge_mends_up_to_spawn_amount`, `pool_dead_slot_is_in_use` and `pool_split_once_each` take those figures where they are hand derivations, re-derived in their comments (one that is a replay figure is left failing for A7 and named in the report); the tests that call `run_sized` or `merge_split_sized` call the one name. Then the edits of the Interfaces block. `git diff HEAD -- src tests | grep -n '^+.*static var'` prints nothing.
- [ ] **Step 3: The sweep (R175).** `grep -rn 'run_sized\|merge_split_sized\|size_rule\|LiqMass.r24\|--r24\|--size=' src tests --include='*.gd' --include='*.sh' --include='*.md'` outside `tests/perf/liquids/settling/diagnosis/`, `settling_spikes/` and the arms' logs prints only words of record in `REPORT.md` (what the arms were); every other mention is re-worded or removed, the two TEMPORARY paragraphs (the header of `stage_mass.gd`, the probe's usage) among them.
- [ ] **Step 4: The gate.** Expected failing list: Step 1's less `guard_liquids_hold_no_static_state`, and less or plus only the names Step 2 re-derived (each named in the report with its figure's derivation).
- [ ] **Step 5: The leftover check.** `SETTLING_JOBS=8 SETTLING_DIR=<the task's log directory> tests/perf/liquids/settling/run_arm.sh nolaws eruption trap motion heap sliver sink@sink:1 outside slack flips order pours game`, then for each job `diff <(grep -a '^ROW\|^GATE' <dir>/nolaws/<job>.log) <(grep -a '^ROW\|^GATE' tests/perf/liquids/settling/logs/m1/<job>.log)`. Expected: no difference in any of the twelve (a field of a `ROW` line that is wall time, if there is one, is named in the report and left out of the comparison by its key, not by eye). A difference is a switch's leftover: it is found and mended before the task ends, and the check is run again whole. No log of this check goes under `logs/` (it is not a record of the tree as committed).

### Task A2 (normal): The probe takes the amended acceptance: the `rows` set and K10, K8's four readings, H4's two verdicts, the layering clause and its window, the boxes re-laid

Amendment 8.1 to 8.5, 8.7, 8.8 (read them whole first, with risks 27 and 32). Nothing under `src/` changes. The scenes are laid as `tests/perf/liquids/settling/diagnosis/controller/mix_trace.gd` and `film_trace.gd` lay them (read, never run or loaded: their knobs are the scratch copy's).

**Files:**
- Modify: `tests/perf/liquids/settling/settling_scenes.gd`, `settling_gates.gd`, `settling_probe.gd`, `settling_measure.gd` (only if a reading is formed there), `run_arm.sh` (the default list gains `rows` and the half boxes), `tests/integration/liquids/liquid_scenarios_96.gd`
- Test: `tests/unit/test_settling_gates.gd`, `test_settling_measure.gd`, and the suite that holds `scenes_sets_are_whole`

**Interfaces:**
- Produces in `SettlingScenes`: the set `rows` (appended to `SETS`), `const ROWS_TICKS := 150`, `const ROWS: Dictionary` (the table below), `names("rows")` in the table's order, `form` `FORM_TWIN` for every `rows:` scene, `ticks` 150, `stop_tick` 0, `build_twin` for each; `rows_interface_row(scene) -> int` and `rows_lower(scene) -> int` (the substance id K10 reads); `width:half:<w>` for `WIDTHS` (run 400 ticks to 33 columns and 800 above, as the other boxes), and `_width_box` re-laid; `const GAME_TICKS := {"laid_scaled": 130, "poured": 160}` read by `ticks` before the shared table.
- Produces in `SettlingGates`: `k10(rows: Array) -> String`, `const K10_ASLEEP_BY := 100`, `const K8_STILL_TICKS := 50`; `gates_of("rows", ...)` appends `k10`; `k8`, `_h4` as below.
- Produces in a probe row: for a `rows` scene `"asleep_from"` (the first tick of the last unbroken run of wholly skipped ticks that reaches the run's end; -1 for none), `"above_q"` (the lower substance's amount in rows above the interface row at the run's end), `"record": true` on the two records with their end rows printed; for a `pours2` scene `"last_nonzero"` (the last tick at whose end any live particle has a velocity word not 0; -1 for none); for `odd:sealed` `"sealed_spreads"` (a row's largest less its least fill, per interior row) and `"sealed_least_q"`; for `trap` `"corridor_most_q"`.

The `rows` table (name: what is laid; a 16-wide interior in a wall ring, seven interior rows for a mix or a drop and six for a film, the rows over what is laid left empty; "lower" full rows under the interface row and "caps" full rows of the upper liquid over it; eighths of the lower substance in the interface row, the rest of each cell the upper liquid; `half` is columns 1 to 8 against 9 to 16, `alt` odd against even columns):

| scene | lower, upper | interface row | base, caps |
| --- | --- | --- | --- |
| `rows:mix:3:5:half`, `rows:mix:3:5:alt`, `rows:mix:1:7:half`, `rows:mix:0:8:half` | Mercury, Water | as named | 2, 2 |
| `rows:mix:3:5:floor` | Mercury, Water | 3\|5 `half` | 0, 2 |
| `rows:mix:3:5:surface` | Mercury, Water | 3\|5 `half` | 2, 0 |
| `rows:mix:3:5:oil` | Mercury, Oil | 3\|5 `half` | 2, 2 |
| `rows:mix:3:5:iron` | Iron Filings laid as sediment, Water | 3\|5 `half` | 2, 2 |
| `rows:film:1:3`, `rows:film:0:3`, `rows:film:0:1`, `rows:film:0:4` | Mercury, Water | two full rows of the lower liquid; the film's eighths over the two halves in the row above; nothing over it | |
| `rows:film:0:4:oil` | Mercury, Oil | the same | |
| `rows:drop:floor` | Mercury, Water | column 8 holds one particle of 262 144 q of mercury low in the cell and six eighths of water; every other column eight eighths of water | 0, 2 |
| `rows:drop:layer` | Mercury, Water | the same | 2, 2 |
| `rows:drop:oil` | Mercury, Oil | the same | 2, 2 |
| `rows:drop:eighth` | Mercury, Water | column 8 holds one eighth of mercury under seven of water; every other column eight of water | 0, 2 |
| `rows:rec:acid_water` | Acid, Water | 0\|8 `half` | 2, 2 |
| `rows:rec:water_oil` | Water, Oil | 0\|8 `half` | 2, 2 |

The interface row K10 reads is the highest row laid with any of the lower substance: the mixed row; for a film the pool's top row; for a drop the drop's row.

- [ ] **Step 1: Write the failing tests** (each on rows or facts laid by hand, in the manner of `test_settling_gates.gd`):
  - `gates_k10_reads_sleep_and_the_row`: a set's nineteen rows all `asleep_from` 100 and `above_q` 0 pass; one at 101 fails; one at -1 (it woke) fails; one with `above_q` 1 fails; a record with `asleep_from` -1 and `above_q` 5 changes nothing; a scene missing reads FAIL, incomplete.
  - `gates_k8_four_readings`: with the stop at 120: sorted at 150 passes and 151 fails; `last_nonzero` 169 passes and 170 fails; `rest` -1 fails; `rest` 230 (110 after the stop) passes, and the line's detail says `asleep +110 (the design's 100: over)`.
  - `gates_h4_sealed_reads_its_rows`: at rest, `sealed_least_q` `FRAC_ONE` and spreads `[7985, 8011, 958, 0]` over six columns pass (the bound is `5 * (2 * SHARE_MIN_Q - 1)` = 10 235); a spread of 10 236 fails; a least of `FRAC_ONE - 1` fails; not at rest fails; the row's `over` is not read.
  - `gates_h4_trap_reads_a_cell`: `corridor_most_q` 1 048 576 passes, 1 048 577 fails.
  - `rest_clauses_layering_reads_the_grain` (C12), on `laid_scaled` and `poured`: no unsorted column above a 64th and a row r with every cell above it at or under the largest live particle of the denser liquid and every cell below it at or under the lighter's: met; a cell above every such r holding one quantum more: unmet; an unsorted column of `FRAC_ONE / 64 + 1`: unmet.
  - `rest_clauses_window_is_scenario_2s` (C13): at rest from the last input + 100 hash points is met and + 101 unmet (the last input: `LAID_TICK` for `laid_scaled`, the spigot's last tick for `poured`).
  - `scenes_rows_are_laid_as_named`: the nineteen names in order; for `rows:mix:3:5:half` the lower substance's amount in the interface row is 8 cells and every cell of the row holds exactly a cell; `rows:mix:3:5:floor`'s interface row is the last interior row; `rows:drop:floor` holds exactly one mercury particle, of 262 144 q; `rows:film:0:4` holds no water in columns 1 to 8 and half a cell in each of 9 to 16.
  - `scenes_width_boxes_relaid`: a `width:<w>:<liquid>` box holds its floor row full and `3 * w` eighths in the row above, as whole cells from the left and the remainder in the next cell (16: 6 cells; 33: 12 and 3 eighths; 64: 24; 90: 33 and 6 eighths), and no other particle; `width:half:<w>` is the box as it was laid before (R194), in water.
- [ ] **Step 2: Run them through the wrapper; each fails for the missing name or the old verdict.**
- [ ] **Step 3: Build.** K10 and K8 as amendment 8.7 and 8.8 word them (K8's `ok` no longer reads `K8_ASLEEP_TICKS`; that constant stays for the detail's line). `_h4` reads `sealed_spreads` and `corridor_most_q` where a row has them. The layering and rest clauses of `rest_clauses` for `laid_scaled` and `poured` in C12's and C13's words (`rest_readings` gains what the clause needs: each row's largest cell amount of each of the two liquids, and each liquid's largest live particle). A `rows` scene is run 150 ticks whole, twelve substeps a tick, and does not stop at a held rest.
- [ ] **Step 4: Run the tests; they pass. The gate**, the failing list the brief's plus nothing.
- [ ] **Step 5: K10 fails first.** On the tree as it stands (no law of the amendment built): `timeout 1800 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=rows < /dev/null > tests/perf/liquids/settling/logs/traces/rows_as_built.log`. Expected: no script error; `GATE K10 rows: FAIL`; of the eight `rows:mix` scenes seven with `asleep_from` -1 and `rows:mix:3:5:floor` asleep (amendment 3.5's table: 18); H1 to H5 PASS. A scene that departs from that table by more than its sleep tick is reported, not mended.
- [ ] **Step 6: C15's mutant.** In a copy of the tree outside the repository (never in the working tree), with C11's gas-alone clause taken out of the settle stage as ruling R201a did, `--set=trap` reads `GATE H4 trap: FAIL` on `corridor_most_q`; on the tree itself it reads PASS at 1 048 576. Both logs under `logs/traces/`.

### Task A3 (law): S19 the leading substance, and S20 a field at rest

Amendment 5.1, 5.2, 5.7 (the still column, the eruption's cell), 8.9 (the rows of S19 and S20), risks 25 and 28.

**Files:**
- Modify: `src/liquids/liquid_state.gd`, `src/liquids/twin/stage_clear.gd`, `stage_p2g.gd`, `stage_normalise.gd`, `stage_g2p.gd`, `tests/perf/liquids/probe_twin_solver.gd`
- Test: `tests/unit/test_liquid_state.gd`, `test_liquid_velocity.gd`, `test_liquid_buoyancy.gd`, `test_liquid_settle_scenes.gd`

**Interfaces:**
- Produces: `LiquidState.cell_sub_condensed` (decision 2), summed by `LiqP2g.run` for every live particle that is not `KIND_GAS` and zeroed by `LiqClear.run`; `LiqNormalise.run` ranks over it where `cell_amount_liquid[c] > 0` and over `cell_sub_amount` elsewhere (the lower id on a tie, 0 for an empty cell, as in force); `static func LiqG2p.field_at_rest(pic_x: int, old_x: int, pic_y: int, old_y: int) -> bool` (all four under `REST_SPEED_Q` in magnitude), read by `LiqG2p.run` (where it holds, the blend's saved sample is the new sample in both axes, which is the FLIP term at 0) and by the probe's restated blend.

- [ ] **Step 1: Write the failing tests of S19** in `test_liquid_state.gd`, each cell laid by hand and run through stages 1 to 3:
  - `normalise_gas_tying_liquid_names_the_liquid`: 262 144 q of air as gas and 262 144 q of water: `dominant` is water (as built air, the lower id). With stages 3b and 3c: `rho` 524 916 and `inv_rho` 130 915 (the air unsupported: (262 144 * 1 048 576 + 262 144 * 1 258) >> 20 = 262 458, times 2^20 over 524 288); the same cell with mercury 7 078 516 and 9 708. As built the water cell reads 1 258 and 54 625 975.
  - `normalise_gas_passing_each_liquid`: 400 000 q of air, 200 000 q of water, 100 000 q of oil: water.
  - `normalise_liquids_tie_under_gas_takes_lower_id`: two liquids of 150 000 q each under 300 000 q of gas: the lower id of the two.
  - `normalise_sediment_with_gas`: 1 q of sand as sediment under a cell of air: sand (risk 25's quantum).
  - `normalise_gas_alone_as_in_force` and `normalise_empty_cell`: two gases, the larger, the lower id on their tie; 0.
  - `normalise_condensed_sums_leave_sub_amount`: `cell_sub_amount` of each cell above equals what stage 2 wrote before this task (the gas in it).
  - In `test_liquid_buoyancy.gd`, `buoyancy_gas_in_gas_led_cell_with_liquid_is_pushed`: a steam particle in a `FLUID` cell of 600 000 q of steam and 100 000 q of water, nothing holding it, takes stage 13b's push toward the top (as built its medium is steam and it takes none), the quantum derived by hand from `_quantum`.
- [ ] **Step 2: Write the failing tests of S20** in `test_liquid_velocity.gd`:
  - `g2p_still_field_drops_the_flip_term`: velocity 1 000, new sample 100, saved 40 on one axis, the other axis's samples 0: 955 (as built 1 012: 1 000 + 60 * 19 / 20 - 900 / 20).
  - `g2p_still_field_edges`: each of the four samples in turn at 654, 655, -654 and -655 with the other three at 0: the term is dropped at 654 and -654 and kept at 655 and -655, the stored velocity derived by hand in each of the sixteen cases.
  - `g2p_rest_rule_follows_the_still_field`: velocity 680, new sample 0, saved sample -600 on one axis, everything of the other axis 0: the blend is 646 (680 - 34), under `REST_SPEED_Q`, and 0 is stored (as built 680 + 570 - 34 = 1 216 is stored).
  - `g2p_still_field_in_fluid_and_carried`: the same blend for a particle in a `FLUID` cell and for a carried one in an `AIR` cell (`LiqG2p.blends`).
- [ ] **Step 3: Write the two reduced scenes**, pins unset (`-1`), conditions asserted: `settle_eruption_rows_stay_under_the_cap` (the two rows of `tests/perf/liquids/eruption_scene.gd`: no particle at `VEL_CAP_Q` over its run) and `settle_deep_column_creep_sleeps` (a still column of water in the slack probe's layout, `SettlingScenes._slack`, at the least height and width at which, as built, a particle creeps and the column is awake at tick 60: about fourteen rows by amendment 5.7's arithmetic; asleep within 60 ticks).
- [ ] **Step 4: Run them through the wrapper.** Each new test fails on the law in force with the as-built value its comment names; `normalise_gas_alone_as_in_force`, `normalise_empty_cell` and `normalise_condensed_sums_leave_sub_amount`'s first half pass (they hold what must not move).
- [ ] **Step 5: Build S19, then S20.** The probe's restated blend calls `LiqG2p.field_at_rest`.
- [ ] **Step 6: The gate.** Every test of Steps 1 to 3 passes. Hand derivations this law moves are re-derived in their comments (`normalise_dominant_substance` and whichever of `test_liquid_buoyancy.gd`'s read a gas as a medium over liquid); the report lists every name whose state changed against the brief's list and classes it: re-derived here, or a replay pin left for A7.
- [ ] **Step 7: Mutants** (each through the wrapper, on a copy outside the repository): the ranking reading `cell_sub_amount` everywhere; the condensed sum counting gas; `field_at_rest` on three samples; `<=` for `<` at the rest speed. Each is killed by a named test.

### Task A4 (law): S21 and S22 resting liquid under half a cell presses, and S24 the vertical face weighs by the lower cell

Amendment 5.3, 5.4, 5.7 (continuity, the head, the two columns, mercury under the film), 6.2 (N10, N11, N13, N14), 8.9 (the rows of S21, S22, S24, the pair across the threshold, the bounds), risks 21, 24 and 34.

**Files:**
- Modify: `src/liquids/liquid_state.gd`, `src/liquids/twin/stage_clear.gd`, `stage_p2g.gd`, `stage_density.gd`, `stage_jacobi.gd`, `stage_gradient.gd`
- Test: `tests/unit/test_liquid_state.gd`, `test_liquid_pressure.gd`, `test_liquid_state_range.gd`, `test_liquid_settle_scenes.gd`

**Interfaces:**
- Consumes: A3's `dominant` (S19).
- Produces: `LiquidState.rest_liquid` (zeroed by `LiqClear.run`; `LiqP2g.run` adds a live particle's amount where it is not `KIND_GAS` and both velocity words are under `QUIET_SPEED_Q` in magnitude); `LiquidState.p_air`; `static func LiqDensity.air_pressure(s: LiquidState, c: int) -> int` (0 unless `type[c]` is `TYPE_AIR`, `rest_liquid[c] > 0`, `inv_rho[c] > 0` and the cell below is an obstacle, outside the grid or `TYPE_FLUID`; else `((rest_liquid[c] * GRAVITY_SUBSTEP_Q) << INV_RHO_SHIFT) / FLUID_FILL_Q / inv_rho[c]`, N11 asserted where it is formed), stored for every cell by a second walk at the end of `LiqDensity.run`; `LiqJacobi.terms` adds, for an `AIR` side inside the grid, `inv_c` to the weight sum and `inv_c * s.p_air[n]` to the weighted sum, and for a `FLUID` side in another row weighs the lower cell's `inv_rho` (`s.inv_rho[n]` where `ny > y`, `inv_c` where `ny < y`); `LiqGradient._loss` reads `s.p_air` for an `AIR` side and the lower cell's `inv_rho` for two `FLUID` sides in one column. A side outside the grid reads 0.

- [ ] **Step 1: Write the failing tests of S21** in `test_liquid_state.gd`: `p2g_rest_liquid_quiet_edge` (one particle a cell at 16 383, 16 384, -16 383 and -16 384 on each axis in turn: counted, not, counted, not) and `p2g_rest_liquid_kinds` (a gas particle at rest not counted, a sediment particle counted, a dead particle not, and `rest_liquid` at most `cell_amount_liquid` in each cell).
- [ ] **Step 2: Write the failing tests of S22** in `test_liquid_pressure.gd`:
  - `air_pressure_quanta`: water at 262 144 q at rest over a floor: 1 638; at 524 287 q: 3 275; no resting liquid (the same amount moving at 16 384): 0; over an `AIR` cell: 0; borne by an obstacle, by the grid's last row and by a `FLUID` cell: 1 638 each; `inv_rho` 0: 0; a `FLUID` cell and a wall cell: 0.
  - `air_pressure_two_roads_equal` (N11): `((r * 3 276) << 16) / 524 288` equals `(r * 3 276) >> 3` at r = 1, 262 144, 524 287, and the bound 214 695 526 at the last.
  - `air_pressure_open_grid_edges` (Review Focus): a grid with no wall ring; a pressing cell in the last row and in the last column; a `FLUID` cell in row 0 whose upper side is outside the grid: the sweep and the loss read 0 there and no field is indexed outside its size.
  - `jacobi_pressing_air_side` and `gradient_pressing_air_side`: a `FLUID` cell of water under a quarter cell of water at rest: the face to it weighs the `FLUID` cell's 65 536 in both stages, and the solve's fixed point for the `FLUID` cell is 4 914 (3 276 + 1 638), the divergence laid by hand as the builder derives it.
  - `threshold_pair_drives_face_under_rest_speed`: two columns on a full row, their top cells at `FLUID_FILL_Q - 1` and `FLUID_FILL_Q` of water at rest: after stages 8 and 9 from a hydrostatic start the face between the two top cells is under `REST_SPEED_Q` (as built it is not: 3 276 between their bottom cells).
  - `air_pressure_with_gas_in_the_cell` (risk 24): a top cell of 200 000 q of water at rest and 400 000 q of steam is `FLUID` by its fill and presses nothing by S22; with 200 000 q of steam it is `AIR` and presses by its 200 000 q of water alone; both values by hand.
- [ ] **Step 3: Write the failing tests of S24** in `test_liquid_pressure.gd`:
  - `vertical_face_weighs_the_lower_cell`: a `FLUID` cell of water over one of mercury: the face's weight in `LiqJacobi.terms` of each cell and in `LiqGradient._loss` is 4 854; mercury over water: 65 536 (as built 35 195 both ways).
  - `horizontal_face_keeps_the_mean`: water beside mercury: 35 195 in both stages.
  - `water_on_mercury_is_a_fixed_point`: a column of one `FLUID` water cell on one `FLUID` mercury cell under an empty `AIR` cell, at rest, the pressures laid at 3 276 and 47 506: one sweep changes neither (the test's builder derives the pair it asserts with the divergence it lays; a solve from 0 stops inside the stopping band under it, at 3 274 and 47 504 in the builder check's own solve).
  - `mercury_under_a_quarter_film`: a `FLUID` mercury cell under an `AIR` cell holding 262 144 q of water at rest: fixed point 45 868 (44 230 + 1 638).
  - `gas_cell_over_and_under_water`: a `FLUID` cell of steam over a `FLUID` cell of water weighs the water's `inv_rho` at their face, and the other way up the steam cell's.
  - Re-derive `gradient_variable_density` in its comment.
- [ ] **Step 4: The bounds** in `test_liquid_state_range.gd`, each a range row at its edge and one past, in the manner of the design's bounds (a named static predicate asserted where the value is formed): N10 (`rest_liquid` a word, under `FLUID_FILL_Q` in an `AIR` cell), N11 (`p_a` at most 209 663 at `inv_rho` 1 024), N13 (stage 8's product with a pressing side inside the chain's 2^62; stage 9's difference fits), N14 (four vertical weights of 532 709 121 sum to 2 130 836 484, a positive signed word).
- [ ] **Step 5: Write the reduced scene** `settle_half_cell_row_sleeps` (pins unset): a box in a wall ring, the floor row full of water and half a cell a column in the row above laid as whole cells from the left, at the least width at which it never sleeps as built in 60 ticks (start at 8 columns; the 16-wide box is amendment 5.7's, asleep at tick 27 in scratch): asleep within 60 ticks.
- [ ] **Step 6: Run them through the wrapper; each fails on the laws in force with the value its comment names** (the fixed points, the weights, the missing field).
- [ ] **Step 7: Build S21, S22, S24.**
- [ ] **Step 8: The gate**, with the report's classing of every changed name (re-derived here: the tests of `test_liquid_pressure.gd` and `test_liquid_stages_grid.gd` where an `AIR` neighbour holds liquid at rest or two densities are stacked; left for A7: replay pins).
- [ ] **Step 9: Mutants** (a copy outside the repository): the quiet test on one axis; `<=` at the quiet speed; the borne clause dropped; `p_air` read for a `FLUID` side; the upper cell's `inv_rho` at a vertical face; the mean kept in stage 9 alone (the two stages must not differ: a named test reads both). Each killed by a named test.

### Task A5 (law): S25 a cell presses with the thrust of its liquid taken as stratified

Amendment 5.5 (with C19, C21, C23), 5.7 (the mixed row, the lone drop), 6.2 (N15), 8.9 (the rows of S25, N15's edge, the last four reduced scenes), risks 33 and 35. The scratch's `_run_q` (`candidate3q_mass_tree3.diff`, the branch `mass_law() == "p"`) shows the arithmetic and is not the build: it forms everything in stage 3b, keeps its own copy of the predicate and uses a Dictionary.

**Files:**
- Modify: `src/liquids/liquid_state.gd`, `src/liquids/twin/stage_clear.gd`, `stage_mass.gd`, `stage_density.gd` (its header restated: the premise "rho_used is a particle's own density or the cell's dominant substance's" becomes the slabs' statement; its bounds stand by N15)
- Test: `tests/unit/test_liquid_state.gd`, `test_liquid_buoyancy.gd`, `test_liquid_state_range.gd`, `test_liquid_settle_scenes.gd`

**Interfaces:**
- Consumes: A3's `dominant`; `LiqBuoyancy.rests_in_medium(s, i)` as it stands (not changed, not copied).
- Produces: `LiquidState.cell_slab_amount` (zeroed by `LiqClear.run`) and `LiquidState.slab_order` (formed by `set_substance_table`). `LiqMass.run` (stage 3b): a live gas particle adds `amount * density_q[dominant[c] if rests_in_medium else own]` to the cell's two mass words, as in force; a live liquid or sediment particle adds its amount to `cell_slab_amount[c * sub_cap + key]`, `key` its own substance where `rests_in_medium(s, i)` holds and `dominant[c]` where it does not. `static func LiqDensity.rho_liquid(amounts: PackedInt32Array, densities: PackedInt32Array) -> int` (the slabs lowest first, amounts above 0; amendment 5.5's step 3 with the difference of the floored squares; N15 asserted where each value is formed). `LiqDensity.run` (stage 3c), before it shifts the mass sum: for a cell with `fill_liquid[c] > 0` it gathers the cell's slabs in `slab_order`, and adds `fill_liquid[c] * rho_liquid` to the two mass words.

- [ ] **Step 1: Write the failing tests** in `test_liquid_state.gd` (stages 1 to 3c on cells laid by hand, but for the two that drive `rho_liquid` directly):
  - `density_one_substance_reads_its_density`: a cell of water, of mercury, and a cell over full (9 eighths): `rho` equals `density_q` exactly, as in force.
  - `density_mercury_under_water_by_eighths`: 1 to 7 eighths of mercury held on a floor under water: `rho` 1 253 376, 1 867 776, 2 891 776, 4 325 376, 6 168 576, 8 421 376, 11 083 776; the cell above is an empty `AIR` cell, so that the water is afloat where mercury leads (as built 1 048 576 to 4 eighths, the tie being water's by the lower id, and 14 155 776 from 5).
  - `density_three_slabs`: 2 eighths of mercury, 3 of water, 3 of oil (the oil afloat under an `AIR` cell, the mercury on a floor): 1 739 980.
  - `rho_liquid_equal_slabs_either_order` (direct): two slabs of one density, amounts 300 000 and 700 000, read the same value in either order, the density itself.
  - `rho_liquid_weights_sum_to_one_at_three_quanta` (direct): one quantum each of mercury, water and oil: 2 388 416 (the floor of the difference would give 2 388 415).
  - `density_light_edge_two_slabs` (N15's edge, direct and through the stages with a table of its own): 1 q of a substance of density 132 under 524 288 q of one of 131 reads 131, and stage 3c's `inv_rho` is at most 532 709 121.
  - `mass_held_minority_lies_in_its_own_slab` and `mass_unheld_minority_joins_the_leader` (cell E of `normalise_two_fills_bubble`: 131 072 q of sand that nothing holds in 393 216 q of water reads 1 048 576; the same sand on a floor reads the two slabs' value, derived by hand).
  - `mass_rising_minority_afloat`: oil under an `AIR` cell in a cell led by water lies in its own slab.
  - `mass_gas_beside_two_slabs`: a steam particle in a cell of water over mercury, once held under an obstacle and once free: the gas's product at the leader's density and at its own, beside `fill_liquid * rho_liquid`.
  - `mass_slab_bank_then_mass_words` (C23): after `LiqMass.run` the bank's entries and the mass words (the gas's product alone) by hand; after `LiqDensity.run` the mass words by hand.
  - `density_dead_particles_lay_no_slab`, `density_one_quantum_slab`, `slab_order_density_falling_id_rising` (a table with an unused id and two liquids of one density), `derived_fields_rewritten_and_unhashed` (Review Focus: each of the four derived fields filled with 7 before a substep; the substep's results and the state's hash equal an untouched twin's; a save and load between two substeps changes nothing).
  - N15's range rows in `test_liquid_state_range.gd`: `ht * ht` at 2^40, `density_q * w` at the table's densest, the sum's two words.
- [ ] **Step 2: Write the three reduced scenes**, pins unset, in the layouts of A2's table at the least width that still shows the fact (start at 8 columns): `settle_mixed_row_sleeps_level` (`rows:mix:3:5:half`'s layout: asleep within 100 ticks, no quantum of mercury above the interface row; as built it never sleeps), `settle_quarter_drop_sleeps_where_it_lies` (`rows:drop:floor`'s: asleep within 10 ticks, the drop's cell unchanged), `settle_dry_edge_film_sleeps` (`rows:film:0:4`'s: asleep within 30 ticks, no mercury particle moved from its start). The last two pass as built: they are guards, and their comments say which tried law failed each.
- [ ] **Step 3: Run them through the wrapper; each fails on the law in force with the value its comment names, but for the two guards and the one-substance test.**
- [ ] **Step 4: Build stage 3b's bank, then stage 3c's density; restate the header.**
- [ ] **Step 5: The gate**, with the report's classing (re-derived here: `mass_supported_loads_medium`, `mass_afloat_loads_medium`, `normalise_two_fills_bubble`, `buoyancy_range_bound`, and the others of amendment 8.10's nine that are hand derivations; left for A7: every replay pin).
- [ ] **Step 6: The rows turn.** `timeout 1800 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --set=rows < /dev/null > tests/perf/liquids/settling/logs/traces/rows_built.log`: `GATE K10 rows: PASS`, H1 to H5 PASS, no script error; each scene's `asleep_from` beside amendment 3.5's table in the report. K10 lost, or a scene awake that the table has asleep: the task stops and reports (the lost-gate rule); nothing is tuned.
- [ ] **Step 7: Mutants** (a copy outside the repository): the floor of the difference in place of the difference of floors; the slabs lightest lowest; an unheld minority in its own slab; a held one in the leader's; the gas added to the slabs; the bank not cleared. Each killed by a named test.

### Task A6 (the controller's): The run of record

Amendment 9 (C18), 8.8, 11 (the risks read from the sets). No file under `src/` or `tests/unit/` changes in this task.

- [ ] **Step 1: Before the run.** The gate's three commands on the tree as A5 left it: the failing names are replay pins and the two tests of C17, each classed, and nothing else. `ls ~/Library/Logs/DiagnosticReports/ | grep -c '^Godot-'` noted. No probe process of this session running.
- [ ] **Step 2: Run.** `SETTLING_JOBS=8 tests/perf/liquids/settling/run_arm.sh record` in the background (every set, `width` with the re-laid boxes, the four half boxes and the vessel, and `rows`), then `godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=tests/perf/liquids/settling/logs/record < /dev/null > tests/perf/liquids/settling/logs/record/gates.log`. No `.cut.txt`, no `.part`, no script error line in any log.
- [ ] **Step 3: The verdict.** Every gate line PASS: go on. A hard gate lost, or a counted gate under its floor: stop; the logs stay; the controller reports the gate, the scene and its trace to the owner, and nothing is pinned (the design's 10.3, amendment 8.8). K8's reading (d), a pour asleep more than 100 ticks after its stop with (a), (b) and (c) met, is reported and is not a stop (C22).
- [ ] **Step 4: The scratch figures beside the record (risk 29).** A Sonnet seat, reading only: each figure of amendment 3.1's last column and 3.5's last row, and each scene's rest tick and end hash in `diagnosis/controller/arm_c3p/`, `width_c3q/` and `width_vessel_c3p/`, beside `logs/record/`; every difference listed with what it is traced to (a known one: A2 re-lays the boxes; S21's sum in stage 2; the built rounding). Its table is saved as `logs/record/scratch_against_record.md`. A difference traced to nothing goes to the controller before A7.
- [ ] **Step 5: The risks read from the sets** (amendment 11: 21's type flips from `flips` and the half boxes, 23 and 31 from `game:poured`, 28 from K1's count, 32 from both pours' four readings, 33 from K3 and K4, 34 from K7 and the vessel, 35 from K8 and K9, 36 from `heap` and the rows' sediment scene, 27 from the two records' end rows): each as one line with its figure, handed to A7 for the report.

### Task A7 (normal): The floors, the record's report, the pins, and Task 14's one commit

The settling plan's Task 14, Steps 7 (its last two sentences), 8 and 9, with amendment 8.6 (C17) and 8.10. Read first: those steps, `task-14-report.md` whole, the ledger's R188 and R204, the reports of A1 to A5 (each lists the replay pins it left).

**Files:**
- Modify: `tests/perf/liquids/settling/settling_gates.gd` (the floors), `REPORT.md`, `tests/perf/liquids/REPORT.md`, `tests/perf/liquids/eruption_probe.gd` (its recorded integers), every unit suite with a moved pin
- Test: `tests/unit/test_settling_gates.gd` and the suites below

- [ ] **Step 1: The floors.** `SettlingGates`' counted floors take the record's counts where they are at or above the design's (K1's 53 and 8, K3's 64 among them), each with the design's floor beside it in its comment; their tests follow.
- [ ] **Step 2: The report.** `REPORT.md` gains "Run of record" (the tables per set, the gate lines, A6's risk lines, the scratch-against-record table's summary and K8's four readings per pour) and a line saying that arms M1 to M3 above it measured the tree before amendment 1's laws; `tests/perf/liquids/REPORT.md` a section that points to it and the eruption's entry (cured by S19, with H7's printed integers).
- [ ] **Step 3: The pins**, as the settling plan's Step 8 words it and on the tree as it is: every failing unit test is a replay pin (re-taken from the replay's own printed figure, the replay run twice and with the skip on and off; none typed by hand), a hand derivation whose law changed (re-derived in its comment: by now only what A1 to A5 missed, each reported), or a test of a removed law; any other failure is a defect to stop on. The reduced scenes of Task 14 and of A3 to A5 take their pins. The two tests of C17 take amendment 8.6's words: `tick_light_bed_under_pool_comes_to_rest` reads "every floor cell holds a cell to the dead band" (at least `FRAC_ONE - SHARE_MIN_Q + 1`), and `tick_light_pile_under_water_rises` the end the amendment describes (the water in the well, ash on the dry ledges at rest as powder, what stays over water afloat), its figures by replay. Scenario 2's unit scene reads C12's clause.
- [ ] **Step 4: Both gates of the settling plan, clean**: the unit suite all passing with no warning, the integration runner headless as at the base. The suite's count and wall time beside Task 14's Step 1 (955 tests; 184 and 199 s): more than 30 s added goes to the controller before the commit.
- [ ] **Step 5: Commit once.** Everything under `src/` and `tests/` but the diagnosis records (already committed): `git add src tests && git commit`, the message `feat(liquids): stage 14b settles the pool under amendment 1's laws: the correction and the push on liquids are gone, measured and re-pinned`, its body naming which rule moved each group of pins (exact T4), R24's outcome (replaced for liquid and sediment by S25, kept for gas), the size rule's (on), and the six laws.

---

## What this plan changes in the settling plan's later tasks

The controller carries each line into that task's dispatch.

- **Task 15** (the risk probes): Step 1 reads the re-laid boxes and, apart, the four boxes at half a cell (C16); the amendment's risks 21, 23 and 27 to 36 were read at A6 and are cited from the record, not run again; Step 5 (R152's fixtures) is risk 25's probe as well.
- **Task 16** (the device's changed stages) is followed by **Task 16b (normal, with the windowed gate on both drivers): the device takes amendment 1's laws**, by amendment 7: `liq_p2g.glsl` (`rest_liquid`, the condensed sums), `liq_normalise.glsl` (S19), `liq_mass.glsl` and `liq_density.glsl` (the slab bank, the walk in `slab_order`, `rho_liquid` through `liquid_math.glslinc`, `p_air`), `liq_jacobi.glsl` and `liq_gradient.glsl` (S22, S24), `liq_g2p.glsl` (S20), the new buffers in `liquid_gpu_frame.gd` and the dispatch plan, and in `test_liquid_parity_stages.gd` the scenes amendment 7 lists (a pressing cell above, beside and under a `FLUID` cell; a cell not borne; a gas tie; a particle moving in a field at rest; a vertical face between two densities, both ways up; a cell of two and of three slabs with a held and an unheld minority particle and a gas particle). The twin's five fields are the reference, stage for stage (C23). Its text is written out as a task when Phase C begins, from the twin as A7 commits it.
  - *Dated 2026-12-22 (Phase C begins):* Task 16b is written out, as two tasks (16b: the cell sums and the density; 16c: the pressure and the flag over the whole solve), with Task 16 as it is run against the twin as it now is, in `docs/superpowers/plans/2026-12-22-liquid-settling-phase-c-tasks.md` (the controller's rulings R286 to R288). The files this line calls `liq_mass.glsl` and `liq_density.glsl` are part 1 of `liq_p2g.glsl` and of `liq_normalise.glsl`; `liq_clear.glsl` changes too; `liq_g2p.glsl`'s S20 is taken in Task 16; the buffer rows were added to the frame by A3 to A5.
- **Task 20** (the device's substep and the windowed pins): the two game scenes' run lengths (130 and 160) and C12's and C13's clauses move from the probe's own table into the shared table of `test_liquid_scenarios_gpu.gd` and the windowed judges, with the device's pins.
- **Task 21** (the documents): amendment 10, item by item, in the design and in liquids, each as a dated amendment citing the amendment; `stage_mass.gd`'s header (R24 for gas, S25's slabs) is checked against it.
- **Task 22** (the coverage audit): a row of `tests/COVERAGE.md` for each test of amendment 8.9 and of this plan's Review Focus, and the `rows` set among the probe's sets.

## Self-review notes (kept for the executor)

- Coverage of the amendment: 5.1 and 5.2 are A3; 5.3 and 5.4 are A4; 5.5 is A5; 6.2's bounds are A4 (N10, N11, N13, N14) and A5 (N15); 7 is Task 16b; 8.1 to 8.5, 8.7 and 8.8 are A2; 8.6 and 8.10 are A7; 8.9's tests are A3 to A5 and its reduced scenes decision 6; 9 (C18) is A1 and A6; 10 is Task 21; 11's probes are A6 and Task 15.
- The one place this plan departs from the amendment's letter: 8.9 asks each law a row in `tests/COVERAGE.md` and this plan leaves every row to Task 22, as the settling plan does for S1 to S18.
- Not built here and said so: the device (Task 16b); a law for the share tail (risk 2) or for a share that founds its receiver (risk 27).
