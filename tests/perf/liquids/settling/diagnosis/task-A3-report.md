# Task A3 report: S19 the leading substance, and S20 a field at rest

Status: DONE_WITH_CONCERNS. Commits: none (the tree is uncommitted on purpose).

Run in two sittings: 2026-12-16 (cut off at 18:52 by the usage limit) and 2026-12-20 (resumed). Base of the diff: snapshot `6205bb3289c0a66058d6c7b633b4716549ef149a`. Logs: `/Users/zholobov/src/gd-alchemy-proto/.superpowers/sdd/2026-11-23-liquid-settling/task-A3-logs/` (named below without the directory).

## 1. Result

- Both laws are built on the twin. S19: `LiquidState.cell_sub_condensed`, summed by stage 2 for every particle that is not gas, zeroed by stage 1, ranked by stage 3 where `cell_amount_liquid[c] > 0`. S20: `LiqG2p.field_at_rest(pic_x, old_x, pic_y, old_y)`, read by `LiqG2p.run` and by the probe's restated blend.
- Final gate (`gate_import.log`, `gate_unit.log`, `gate_integration.log`): import exit 0 with no error or warning; unit suite 988 run, 924 passed, 64 failed, `godot_safe: no script error`, 0 warnings; integration 11 run, 1 passed, 0 failed, 10 skipped, no script error.
- Against the 61 names handed in (`task-A2-logs/fix1_failing.txt`): 4 newly failing, all replay pins moved by S20 and left for A7; 1 newly passing, by S20. No defect found. Classes in section 5.
- All 13 new tests pass; each was seen to fail first with the as-built value its comment names (11 of them; 2 hold what must not move and passed from the start, as the brief says).
- 4 mutants (7 variants) each killed by a named test. Scratch copies removed.

## 2. Steps

### Steps 1 to 3: the tests (written before any law)

`tests/unit/test_liquid_state.gd` (S19, each cell laid by hand, stages 1 to 3, the first also 3b and 3c):
`normalise_gas_tying_liquid_names_the_liquid`, `normalise_gas_passing_each_liquid`, `normalise_liquids_tie_under_gas_takes_lower_id`, `normalise_sediment_with_gas`, `normalise_gas_alone_as_in_force`, `normalise_empty_cell`, `normalise_condensed_sums_leave_sub_amount`. `state_layout_sizes` counts the new array.

`tests/unit/test_liquid_buoyancy.gd`: `buoyancy_gas_in_gas_led_cell_with_liquid_is_pushed`.

`tests/unit/test_liquid_velocity.gd` (S20): `g2p_still_field_drops_the_flip_term`, `g2p_still_field_edges` (16 cases), `g2p_rest_rule_follows_the_still_field`, `g2p_still_field_in_fluid_and_carried`.

`tests/unit/test_liquid_settle_scenes.gd`: `settle_eruption_rows_stay_under_the_cap`, `settle_deep_column_creep_sleeps`; pins `ERUPTION_FASTEST`, `CREEP_ASLEEP_FROM`, `CREEP_RUN` unset (-1).

Every expected value is derived in its test's comment (the arithmetic was also checked with a calculator script, not taken from a run).

To let the RED run compile, the field was declared first as a stub (`cell_sub_condensed` allocated, nothing summing or clearing it), with its row in `buffer_rows` (section 6).

### Step 4: RED on the law in force

`step4_red.log` (focused runner through `tests/godot_safe.sh`, `-d`; no script error, no warning), `step4_red_scenes.log`, `creep_red.log`:

| Test | As built (got) | Expected |
|---|---|---|
| normalise_gas_tying_liquid_names_the_liquid | dominant 1 (air), rho 1258, inv_rho 54625975, both cells | water 4, 524916, 130915; mercury 8, 7078516, 9708 |
| normalise_gas_passing_each_liquid | [1, 1] | [4, 9] |
| normalise_liquids_tie_under_gas_takes_lower_id | 5 (steam) | 4 |
| normalise_sediment_with_gas | dominant 1 | 2 |
| normalise_condensed_sums_leave_sub_amount | `cell_sub_amount` as expected (first half holds); the stub's `cell_sub_condensed` not summed, not zeroed | both |
| normalise_gas_alone_as_in_force, normalise_empty_cell | pass | pass |
| buoyancy_gas_in_gas_led_cell_with_liquid_is_pushed | dominant 5, steam vel_y 0, 0 stores | dominant 4, -3274, 1 store |
| g2p_still_field_drops_the_flip_term | 1012, -1012, 1012 | 955, -955, 955 |
| g2p_still_field_edges | the 8 cases at 654 and -654 keep the term (2554, 1247, 1279, 2521, 3504, 2197, 2229, 3471) | 1933, 1868, 1900, 1900, 2883, 2818, 1900, 1900 |
| g2p_rest_rule_follows_the_still_field | 1216, -1216, 1216, 1225 | 0, 0, 0, 655 |
| g2p_still_field_in_fluid_and_carried | 1012 x3, 1000 | 955 x3, 1000 |
| settle_eruption_rows_stay_under_the_cap | dominant 1 in both rows, 17 mercury particles at the cap, fastest [264721, 655360] | 0 at the cap, dominant 4 and 8 |
| settle_deep_column_creep_sleeps | 2 particles moving at the end of tick 60, fastest 914, still from -1, asleep from -1, 720 substeps | none moving, asleep within 60 ticks |

The creep scene's RED was run on a scratch copy of the base (`creep_red.log`, 45.2 s), since the scene was laid after the laws were in the working tree. The same run repeats the eruption's RED.

### Step 5: the laws

- S19 applied; `step5_s19.log`: the S19 tests and the eruption scene pass, the four S20 tests still fail with the values above.
- S20 applied; `step5_s20.log`: all pass. `creep_green.log` (built tree): `settle_deep_column_creep_sleeps` PASS in 10 199 ms, `settle_eruption_rows_stay_under_the_cap` PASS in 28 ms.
- The probe: `tests/perf/liquids/probe_twin_solver.gd`'s `_g2p` calls `LiqG2p.field_at_rest`. No unit test holds the probe's blend against the solver (the twin probe's first GATE does, outside the suite), so I ran that GATE's comparison alone from a scratch script (`probe_check.gd.txt`, `probe_check.log`): `TwinProbeSolver` and `LiquidTwinSolver` over the tracer pool are equal in hash, particles, pressure, flags and counters after 20 and after 120 substeps; no script error.

### Step 6: the gate and the re-derivations

Hand derivations S19 moves, re-derived in their comments:

- `normalise_dominant_substance` (`test_liquid_state.gd`): cell D (3 sand grains of 393 216 in all, 5 steam bubbles of 655 360) reads SAND where R23's ranking over every kind read STEAM. The sums are unchanged. Break text rewritten.
- `buoyancy_range_bound` (`test_liquid_buoyancy.gd`): cell 9 (8 steam and 1 q of mercury) has dominant MERCURY, so each steam particle takes -3275 where it took 0. The product of the other sign (46 372 261 572) is now formed beside the stage from the two densities, since no particle takes it. The file's header line on the dominant substance is restated.

Both were edited before the first run under S19, so no log shows the old expectations failing on the new law; the mirror is shown by mutant m1 (S19 off), under which both fail.

No other test of `test_liquid_buoyancy.gd` read a gas as the medium over a liquid: the rest of the suite passes unchanged.

### Step 7: mutants

Made on a copy of the tree outside the repository (`git archive` of the base plus my files), each imported, run with the main checkout's wrapper by absolute path. Diffs `m*.diff`, logs `m*.log`.

| Mutant | Killed by |
|---|---|
| m1 ranking reads `cell_sub_amount` everywhere | normalise_gas_tying_liquid_names_the_liquid, normalise_gas_passing_each_liquid, normalise_liquids_tie_under_gas_takes_lower_id, normalise_sediment_with_gas, normalise_dominant_substance, buoyancy_range_bound, buoyancy_gas_in_gas_led_cell_with_liquid_is_pushed |
| m2 condensed sum counts gas | normalise_condensed_sums_leave_sub_amount, and the six S19 names above with normalise_dominant_substance |
| m3 `field_at_rest` on three samples, without pic_x | g2p_still_field_edges (also g2p_cap) |
| m3 without old_x | g2p_still_field_edges |
| m3 without pic_y | g2p_still_field_edges (also g2p_cap) |
| m3 without old_y | g2p_still_field_edges |
| m4 `<=` for `<` at the rest speed | g2p_still_field_edges, g2p_still_field_drops_the_flip_term |

## 3. The creep scene: the search and the budget

The search ran the tree as received (a scratch copy of the base, no `-d`, under `timeout`), with `creep_search.gd.txt`: the slack probe's layout (`SettlingScenes._slack`: a cauldron, every open cell from row 8 down full of water at rest, pressure from 0) at a given width and height. Logs `creep_search_1.log` to `creep_search_6.log`.

| Log | Tried | Result |
|---|---|---|
| 1 | w 5 to 8, h 20 to 25, 60 ticks | all asleep; last particle moving at tick 2 at the latest |
| 2 | w 6 to 11, h 26 to 40, 14 ticks | all asleep by tick 13 (last moving at tick 6 at the latest), except 11x36, awake at 14 with 4 moving at 901 |
| 3 | w 12 to 16, h 21 to 31, 13 ticks | all asleep by tick 8, except 16x30, awake at 13 with 3 moving at 736 |
| 4 | 11x36 and 16x30 at 60 ticks; w 17 to 24, h 18 to 23 | 11x36: last moving tick 50, asleep by 53. 16x30: last moving tick 49, asleep by 52. The wide ones all asleep by tick 4 |
| 5 | w 12 to 16, h 32 to 40 (26 shapes), 60 ticks | all asleep by tick 14, except 13x34: last moving tick 44 |
| 6 | w 6 to 11, h 41 to 66 (30 shapes), 60 ticks | awake at tick 60: 8x44 (2 moving, 914), 8x48 (1, 1199), 8x56 (4, 1656), 9x50 (3, 873), 9x52 (1, 1840). Creeping then asleep: 9x42 (33), 10x43 (25), 10x44 (28), 10x46 (40), 7x60 (25), 6x66 (25), 8x60 (45). The rest asleep by tick 20 |

What it shows: the amendment's "about fourteen rows" is not what the tree does. At 14 rows no column creeps. The creep is sporadic in size, not monotone in depth or width: most columns sleep within 14 ticks whatever their depth, a few creep for 25 to 50 ticks and then sleep, and five of those tried are awake at tick 60. The scene is the one of the fewest cells: 8 wide by 44 high, 35 rows, 116 cells (the count is derived by hand from `Vessel.build` in the test's comment).

On the built tree the scene reads: every velocity 0 from tick 9, asleep from tick 14, 150 substeps run (the replay figures A7 pins; not pinned here).

Budget: the scene adds 10.2 s to the suite and the eruption scene 0.03 s, so 10.2 s of the 15 s the plan's decision 6 gives the six reduced scenes together. See concern 1.

## 4. Files changed (`a3_own.diff`)

- `src/liquids/liquid_state.gd`: `cell_sub_condensed` declared, allocated, documented; comments of `cell_sub_amount`, `dominant` and the scratch list.
- `src/liquids/twin/stage_clear.gd`: zeroes it; header.
- `src/liquids/twin/stage_p2g.gd`: sums it inside `if kind != KIND_GAS`, through `LiquidState.store`; header.
- `src/liquids/twin/stage_normalise.gd`: ranks it where `cell_amount_liquid[c] > 0`; header with the reason.
- `src/liquids/twin/stage_g2p.gd`: `field_at_rest`; `run` samples the four, reads the new sample for the saved one where it holds; `_blend` unchanged; header.
- `tests/perf/liquids/probe_twin_solver.gd`: `_g2p` takes the same predicate.
- `src/liquids/liquid_gpu_frame.gd`: one row in `buffer_rows` (not in the brief's list; section 6).
- `src/liquids/twin/stage_buoyancy.gd`: header words only (not in the brief's list; section 6).
- Tests: `tests/unit/test_liquid_state.gd`, `test_liquid_buoyancy.gd`, `test_liquid_velocity.gd`, `test_liquid_settle_scenes.gd`.

`project.godot` is as the owner's editor left it; untouched.

## 5. Names whose state changed against the 61

Unit suite before (handed in): 61 failing. After: 64 failing (`gate_failing.txt`; the same list as the first whole run, `step6_failing_1.txt`).

New, passing (13): the names of section 2.

Re-derived here, passing (2): `normalise_dominant_substance`, `buoyancy_range_bound`.

Newly failing, replay pins left for A7 (4). Each is named by amendment 8.10 among the tests the package moves, and each still finds its pool at rest; only the replayed substep, tick or hash differs. Which law: all four pass with S20 switched off and S19 on (`attrib_s20_off.log`) and fail with S19 off and S20 on (`m1_rank_sub_amount.log`), so S20 alone moves them.

| Name | Pin | Now |
|---|---|---|
| twin_pool_rests | cold start rests at substep 18, hash -4445775811156771489 | rests at 15, hash -1424708191060807465; the hand-set pool's verdict and counts as expected |
| twin_layered_pool_rests | rests at substep 8, hash 5598777137693291749 | rests at 9, sorted true, 336 particles |
| twin_thin_light_layer_rests | rests at substep 23, hash -1827080941813237687 | rests at 20, no water strayed, none moving, the same hash 100 ticks later |
| tick_ash_onto_pool_lies_as_powder | `ONTO_REST_TICKS` [4, 6] (replay: the state last changes in ticks 3 and 5) | the pool with room last changes one tick later: 1 hash change in the quiet ticks, everything else as expected. Checked on a scratch copy: with [4, 7] the test passes (`check_no_row_and_ash_pin.log`) |

Newly passing (1): `rest_gas_painted_into_a_resting_cell`. S20 made it pass: with S20 off it fails with exactly the handed-in figures (`attrib_s20_off.log`: the last build before the rest at tick 18, 14 builds), with S19 off it passes. Under S20 the pool the bubble disturbed rests three ticks sooner (clause 16 at ticks 15 and 16, no build from tick 17, 12 builds), which is the tick the test pinned before the settling laws. A disturbed pool coming to rest sooner is what S20 is for; I did not trace the particle that was creeping there. Its figures are replay ticks, so A7 should still confirm it rather than take the pass as a derivation.

Already failing, still failing (60): 34 with the same message; 26 with the same expectation and moved replay figures (hashes, rest ticks, substep counts). I read all 26: in each the books hold, nothing escaped, and the paired runs (three ways, twice, skip on and off, save and load) stay equal. No name of the 61 changed class.

## 6. The two files outside the brief's list

`src/liquids/liquid_gpu_frame.gd`, the row `["cell_sub_condensed", keyed]`:

- Required by `gpu_buffer_rows_cover_state` (`tests/unit/test_liquid_gpu_frame.gd`): it reads `LiquidState` by reflection and fails for any `PackedInt32Array` without a row. Checked on a scratch copy with the row taken out: FAIL, "uncovered [cell_sub_condensed] ... 49 rows and 49 names for 50 arrays" (`check_no_row_and_ash_pin.log`). So the plan's decision 2 (the state gains the array in A3) and Task 16b (the device's new buffers) meet in this test; the row is the least that keeps it green, and I kept it.
- What it changes for the device: one more storage buffer, 49 to 50 state buffers, of `cell_count * sub_cap` words plus the seal word, 4 bytes a word. `write_state` uploads it, `read_state` reads it back and `LiquidParity.compare` compares it.
- No stage binds or writes it yet, so in a windowed run the device holds what was uploaded while the twin holds the substep's sums: the parity will name `cell_sub_condensed` (and `dominant` where S19 moves it) until Task 16b.
- No pin moves: no test pins the count or bytes of the state's rows (the test says so), the push constants and the scalars buffer are unchanged, no shader or include hash is touched, and the headless shader and frame tests pass.
- `LiquidParityScenes.SCRATCH` (`tests/integration/liquids/liquid_parity_scenes.gd`), the list of scratch arrays given stale words, was not extended: windowed only, for Task 16b.

`src/liquids/twin/stage_buoyancy.gd`: comment only. Its header said the medium is "the largest entry of cell_sub_amount", which S19 makes false. No code line changed.

## 7. Self-review

- Bound: `cell_sub_condensed` is stored through `LiquidState.store`, which asserts the word, where the sum is formed. An entry is at most `cell_sub_amount`'s.
- No float, no `static var`, no `@warning_ignore` in the diff.
- The new field is zeroed in stage 1 (held by `normalise_condensed_sums_leave_sub_amount`'s second half), and is in neither the hash nor the save: `LiquidTwinSolver.state_hash` and `save` name particles, `p` and the spigot only.
- `field_at_rest` compares magnitudes in 64 bits. A device must compare with both ends, since the magnitude of -2^31 is no signed word; the note is in `stage_g2p.gd`'s header for Task 16b.
- Nothing of S21, S22, S24 or S25 was built.

## 8. Concerns

1. Budget. `settle_deep_column_creep_sleeps` costs 10.2 s of the 15 s shared by the six reduced scenes, leaving 4.8 s for the four of A4 and A5. A smaller column does not show the fact: the next sizes down sleep as built. The alternatives are the owner's or the plan's: accept the figure, raise the budget, or assert a weaker as-built fact on a cheaper column.
2. The two reduced scenes pass while their pins are unset (`_pinned` holds nothing at -1), where Task 14's seven fail until pinned. A7 must take `ERUPTION_FASTEST` (read 3272 and 3275), `CREEP_ASLEEP_FROM` (read 14) and `CREEP_RUN` (read 150) or they stay unpinned silently.
3. The buffer row and its windowed consequence (section 6).
4. `rest_gas_painted_into_a_resting_cell` passes on a pin that predates the settling laws (section 5).
5. The probe's restated blend has no unit test; I checked it once by a scratch script (section 2, Step 5).
6. Amendment 5.7's "about fourteen rows" for the still column is not borne out (section 3); the amendment's text may want correcting.

## 9. Processes

Processes stopped: none. Every run ended on its own or by its `timeout`; none hit the limit. The guard refused no command. One `sleep 240` was moved to the background by the harness on Dec 16 and ended on its own. No wait loop or Godot process of mine is running.

`~/Library/Logs/DiagnosticReports` holds Godot reports of 2026-12-13 09:55 and 2026-12-16 14:45; both predate this task's first Godot run (2026-12-16 18:06). None since.

The scratch copies (`a3_mutants/`, `a3_work/` under the session scratchpad) are removed; their scripts are saved in the log directory as `*.txt`.
