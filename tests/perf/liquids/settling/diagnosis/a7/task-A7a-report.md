# Task A7a report (amendment 1, A7 part a): hand derivations, the partner-search test, the wording items

Status: DONE_WITH_CONCERNS (concerns at the end). Commits: none. Date: 2026-12-20.

Logs: `.superpowers/sdd/2026-11-23-liquid-settling/task-A7a-logs/` (the runner, run and classing scripts are kept there as
`focused.gd.txt`, `run.sh.txt`, `failing.sh.txt`, `wide.sh.txt`).

## Section A

| Item | Done | Where |
|---|---|---|
| A.1 | done | `tests/unit/test_liquid_apply_pack.gd`, `apply_states_run_on_the_twin` (`_test_states_run_on_the_twin`, line 174; the WHOLE bullets of its comment) |
| A.2 | done | `tests/unit/test_liquid_boundary.gd`, `apply_merge_wakes_solver` (line 2166) |
| A.3 | done | `tests/unit/test_liquid_particle_states.gd`, `particle_states_buoyancy_values` (line 183) |
| A.4 | done | `tests/integration/liquids/liquid_edge_states.gd` (consts `GAS_PUSH_DOWN`, `GAS_PUSH_UP` at 122-123, `_buoyancy_at_a_words_ends` at 454) read by `edge_states_stand_at_their_edges` (`tests/unit/test_liquid_edge_states.gd:42`) |
| A.5 | done | `tests/unit/test_liquid_edge_states.gd`, `edge_states_twin_values_particles` (`_test_twin_values_at_the_particle_edges`, line 201) |
| A.6 | done | `tests/unit/test_liquid_boundary.gd`, new `merge_skips_a_partner_past_the_spawn_amount` (line 1298), registered after the mend test |
| A.7 | done | `tests/unit/test_liquid_settle_scenes.gd`, `settle_eruption_rows_stay_under_the_cap` comment (lines 748-758): 43 = 6 * 8 - 6 + 1 |

### Derivation outlines (each in the test's comment)

- A.1: each WHOLE case re-derived through LiquidTwinSolver.apply and the sized walk (mend slivers under SIZE_MIN_Q to the
  lowest partner of the key within SIZE_MAX_Q; merge above MERGE_ABOVE within SPAWN_AMOUNT_Q; split above SIZE_MAX
  whatever the count, or above SPAWN while count + made < SPLIT_BELOW, at most 3 a cell, only into a free slot).
  apply_mixed: edits' shares 240_000/160_000, 224 then 6 entries 230, the mend of 30 (29 dead), splits in cells 3 (3),
  5 (1), 9 (2), 12 (2), 238, compaction 209. apply_nothing: 54 + 1 = 55, 37 joined out, 18. apply_full: 256 in use,
  mends to one a cell, no free slot, 20. apply_dense: three splits in each of six cells, 216, woken. Rows now
  `[209, 6, 1], [18, 0, 1], [20, 4, 1], [216, 0, 1], [256, 256, 1]`.
- A.2: re-laid on `_solver(3, 4, 1)` (an interior one cell wide, cell 4 over 7, `slot_index` 9 -> 7 on both reads) so
  the fixed point is derivable by hand stage by stage; the merge at the boundary is derived; the expected row stands
  unchanged `[1, 11, 1, 17, 2, 22, 2, 16, 510_000, 16, 24, 0, 16]`; the Break text corrected (drop the wake alone:
  1 run, 23 skipped, the readback still rebuilt, 2 at count 16; drop the mark too: readbacks 1, count 17).
- A.3: stage 13b pushes gas alone (Task 14). The steam term: 3276 * (629 - 1_048_576) over 1_048_576 by orientation,
  3276 * 1_047_947 = 3_433_074_372, 3274 * 1_048_576 = 3_433_037_824, 36_548 left: -3274. Expected
  `[100, 100, 100, 100, -3374, -3374, -100, -100, -100, -100, -100, 50, 655_000, -CAP, 100, 100, 100, -100]`; the
  liquids keep their words.
- A.4: the six liquids at the words' ends stay as laid (13b no longer touches them); added cell 17 = (2, 3) FLUID of
  steam (fill ONE) and gases at the ends: three air particles (6-8) at I32_MAX - 100, I32_MAX - 1638 + 1,
  I32_MAX - 1638 (air in steam: 3276 * (1258 - 629) = 2_060_604, over 1258: 1638, the sum toward +2^31), three
  steam particles (9-11) in cell 18 at I32_MIN + 100, I32_MIN + 3275 - 1, I32_MIN + 3275 (steam in mercury:
  46_372_261_572 / 14_155_776 = 3275, remainder 12_095_172). `holds` checks the terms, the sums at the edges and that
  6 and 9 are not held (rests_in_medium false).
- A.5: liquids keep their six words; air sums 2^31 + 1537, 2^31, 2^31 - 1 -> cap, cap, cap; steam sums
  -2^31 - 3175, -2^31 - 1, -2^31 -> -cap. The loop reads 12 particles; inserted
  `2_147_483_547, 2_147_480_615, 2_147_480_614, -2_147_483_548, -2_147_480_616, -2_147_480_615` before the six caps.
- A.6: laid_crowd([125_000, 62_500, 75_000, 68_572] + 13 * 70_000, 1), lists, one walk: 0 + 1 = 187_500 > SPAWN, passed
  over; 0 + 2 = 200_000 passed; 0 + 3 = 193_572 passed; 0 + 4 = 195_000 ... none fits 0; 1 (62_500) + 2 (75_000)
  = 137_500 > SPAWN passed, 1 + 3 = 131_072 = SPAWN fits: 1 takes 3. Expected
  `[125_000, SPAWN, 6, POS_ONE + HALF, POS_ONE + HALF, 75_000, 0, 0, 16, 17]`, the thirteen 70_000 unchanged,
  returns true.

## Section C (wording, names, messages)

| Item | Done | Where |
|---|---|---|
| R238 rename | done | `merge_mends_up_to_spawn_amount` -> `mend_takes_slivers_before_the_merge` (boundary suite func, run_tests, H.result, `laid_merge_mends` comment, the size rule suite's two mentions, `tests/COVERAGE.md:423`, no row added); the new test cites the old name; the cross-ref in `merge_above_merges_lowest_pair` points to `merge_no_pair_within_spawn_amount_changes_nothing` and the new test |
| Task 11: cover Break list | done | `tests/unit/test_liquid_apply_pack.gd` ~1290: "cells 1 and 12 read 0, and cell 9, which holds three, 1"; "cell 12's five dead slots" |
| Task 11: layout comment | done | `src/liquids/liquid_apply_layout.gd:142`: the bound of three is met under the size rule; two was the most before it |
| A3: still_column | done | `tests/unit/test_liquid_settle_scenes.gd:780`: `skip` parameter removed (tick_run's default true), the comment says it lays as SettlingScenes._slack does with the width CREEP_WIDTH in place of _slack's 16 |
| A3: liquid_state.gd ~173 wrap | found done | no comment line of `src/liquids/liquid_state.gd` passes 76 (the A5 fix round wrapped it) |
| A3: three wide lines in test_liquid_state.gd | done | layout test (~120-131), dominant test (~741), its Break (~759) |
| A4: stage_jacobi N13 message | done | "an AIR side's weight ... (N13, asserted at every AIR side, pressing or not)" |
| A4: stage_jacobi N14 message | done | "the weight sum is not a signed word of 0 or more (N14)" |
| A4: stale "AIR side stands at p = 0" | done | `liquid_edge_states.gd` header (28-30) and `_air_side_word` (393-399): stands at its p_air, 0 there; `test_liquid_pressure.gd` (~158-162 and ~284-286): its p_air, 0 in the hand-typed scene; also the FLUID-below weight (S24) named in the stage 8 rule sentence |
| A4: p_air comment | done | `src/liquids/liquid_state.gd:180-182`: presses on the FLUID cells beside, under and above it |
| A4: second trailing newline | done | `stage_gradient.gd`, `stage_jacobi.gd` end in one newline |
| A5: mass renames | done | `mass_supported_loads_medium` -> `mass_support_rule_picks_the_slab`, `mass_afloat_loads_medium` -> `mass_afloat_lies_in_its_own_slab` (run_tests, funcs, H.result, the two cross-refs); "(the test keeps its name from R24)" replaced by "named ... until then"; neither name is in COVERAGE.md |
| A5: re-wraps | done | `test_liquid_settle_scenes.gd` (now ~963, 1004, 1076, 1153) and `test_liquid_particle_states.gd` (~577) |
| A5: liquid_bridge.gd | done | `src/cells/liquid_bridge.gd:135-145`: R24's loading stands for gas alone since S25; stage 3c weighs liquid and sediment at its slabs' density |
| Other wording | done | `liquid_apply_states.gd:136` "a merge, splits" -> "a mend, splits"; `stage_merge_split.gd:106` "a merge of this walk" -> "a join of this walk"; re-wraps in `liquid_apply_pack.gd` (~168), `liquid_apply_states.gd` (~160), size rule suite (32, ~342) |

Names: the carried list gives no new names; I chose them. The held test was not named `mass_held_lies_in_own_slab`
because `mass_held_minority_lies_in_its_own_slab` already exists beside it; the new name says what the test pins (the
one predicate deciding the slab).

## Shared state packs changed

- `tests/integration/liquids/liquid_edge_states.gd`, `_buoyancy_at_a_words_ends`: added cell 17 (steam) and six gas
  particles 6-11 after the six liquids (indices 0-5, words and cells unchanged); two consts added. Readers:
  `edge_states_stand_at_their_edges`, `edge_states_twin_values_particles` and the rest
  of `tests/unit/test_liquid_edge_states.gd` that walk `cases()`, and the windowed clause 9 of
  `tests/integration/liquids/test_liquid_parity_stages.gd` (not runnable headless; device 13b still pushes liquids
  until settling Task 16, so that clause may differ on the device for the new gas rows as for the old ones).
  Comment edits only elsewhere in the pack (header 28-30, `_air_side_word` 393-399).
- `tests/integration/liquids/liquid_particle_states.gd`, `buoyancy_state`: comment only (the list is the pre-Task-14
  stage the device keeps until Task 16; the twin pushes gas alone). No particle or word moved.
- `tests/integration/liquids/liquid_apply_pack.gd`, `liquid_apply_states.gd`: comment re-wraps/wording only.

## Gate

Commands (from the repo root; the probe lock absent at each run):

```
godot --headless --import --path .                                         # exit 0, no error or warning
tests/godot_safe.sh --path . --headless -d --script tests/unit/run_unit_tests.gd
tests/godot_safe.sh --path . --headless -d --script tests/integration/run_integration_tests.gd
```

- Unit (`task-A7a-logs/gate_unit.log`): `Total: 1027  Passed: 970  Failed: 57`; last line
  `godot_safe: no script error`; no WARNING line. 1027 = A6's 1026 + the one new test (each rename one out, one in,
  both passing).
- Failing names: `task-A7a-logs/gate_failing.txt` (57), classed by `failing.sh` against
  `task-A6-logs/step1_failing.txt` (62): no longer failing exactly apply_merge_wakes_solver,
  apply_states_run_on_the_twin, edge_states_stand_at_their_edges, edge_states_twin_values_particles,
  particle_states_buoyancy_values; newly failing: none.
- Integration (`task-A7a-logs/gate_integration.log`): `Total: 11  Passed: 1  Failed: 0  Skipped: 10`,
  `godot_safe: no script error`.

Focused runs (all through the wrapper, `task-A7a-logs/`): red0_as_found (the four A.1-A.5 suites, 57 run, exactly the
five fail), green1 (after A.1-A.5, 57 run, 0 failed), green2_c_edits (boundary, size rule, apply pack, state,
pressure, particle states, edge states, static guards: 0 failed), green3_settle_scenes (13 run, 7 failed, all seven in
A6's list; settle_deep_column_creep_sleeps and settle_eruption_rows_stay_under_the_cap pass).

## Mutants (on a copy outside the repo, removed at the end; diffs and logs in task-A7a-logs)

| Mutant | Killed | By name and value |
|---|---|---|
| mutant_a6_search_ends_at_misfit (the search ends at the first same-key misfit) | A.6 (RED evidence; 37 run, 1 failed) | merge_skips_a_partner_past_the_spawn_amount got `[125000, 62500, 2, 98304, 98304, 75000, 68572, 4, 17, 17]`, returned false |
| mutant_a6b_first_of_key_whatever_amount | A.6 | got `[187500, 0, 0, ..., 68572, 4, 16, 17]`, true (also merge_no_pair_within_spawn_amount_changes_nothing, merge_cell_of_a_cell_ends_with_sixteen) |
| mutant_a1_no_size_clause (split without the size clause) | A.1 | apply_states_run_on_the_twin: apply_mixed `[205, 6, 1]`, apply_dense `[198, 0, 0]` (as the derivation predicts) |
| mutant_a2_no_wake_on_reshape | A.2 | apply_merge_wakes_solver got `[1, 11, 1, 17, 1, 23, 2, 16, 510000, 16, 24, 0, 16]` |
| mutant_a3_liquid_pushed (13b pushes every kind) | A.3, A.5 | particle_states_buoyancy_values got the pre-Task-14 row (3133, ..., 655360, ...); edge_states_twin_values_particles liquids at the caps |
| mutant_a4_gas_not_pushed (13b skips every kind) | A.4, A.5 | edge_states_stand_at_their_edges `["buoyancy_at_a_words_ends"]` not standing; particle_states_buoyancy_values gas at -100 / -655000; edge_states_twin_values_particles gas words unmoved |

## Src check

`task-A7a-logs/src_check_full.diff`: every src change of A7a against the pre-A7a src (a copy taken at A7a's start).
`task-A7a-logs/src_check_stripped.diff`: the same with comment and blank lines stripped: only the two assert messages
of `src/liquids/twin/stage_jacobi.gd` (lines 151 and 155). No arithmetic under src moved.

## Self-review

- Every A.1-A.5 figure derived from the source's laws as written; the mutants confirm two predicted figures
  (A.1's 205 and 198) that no run had shown before the derivation.
- Comment width: no line I wrote or re-wrapped passes 76 columns (checked against the pre-A7a copy and HEAD); older
  wide lines in the sized tests (apply pack 818-992, boundary 2265) and some src files stay, not mine.
- No @warning_ignore, no float, no .tres, no shader, no docs/ edit, no git write.
- No new DiagnosticReports (the newest is 2026-12-16).

## Concerns

1. The new test names are mine (the carried list names none): `mend_takes_slivers_before_the_merge`,
   `mass_support_rule_picks_the_slab`, `mass_afloat_lies_in_its_own_slab`. The A7 part b brief (and docs/, the plan,
   and historical logs and probe notes under tests/perf/liquids) still name `merge_mends_up_to_spawn_amount` and the
   two `*_loads_medium` names; I left the records and docs alone (out of scope).
2. A.1: the case figures appeared in the red0 failure log before I derived them; the derivations were done from the
   laws independently and agree, and the size-clause mutant's figures (205, 198) were predicted before that run.
3. The edge pack's new gas rows will be read by the windowed parity clause 9, which could not run here; until the
   device's 13b pushes gas alone (settling Task 16) the device and twin differ on liquids in that state anyway.
4. In the A.2 test the scene was re-laid (3x4 instead of the former width) so a hand derivation is possible; the
   expected row did not change.

Processes stopped: none.
