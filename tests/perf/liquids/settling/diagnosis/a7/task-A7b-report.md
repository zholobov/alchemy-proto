# Task A7, part b: the floors, the replay pins, the gate

Implementer's report.
Logs: `task-A7b-logs/`. Scratch (outside the repo, removed at the end):
`/private/tmp/claude-501/s/920716249564/scratchpad/a7b/`.

## 1. The floors (Step 1)

The counted floors of `tests/perf/liquids/settling/settling_gates.gd`
are now the run of record's counts (A6, 2026-12-20,
`tests/perf/liquids/settling/logs/record/gates.log`) where they are at or
above the design's (10.3, spike 4's arm AX); the design's floor stands
beside each in its comment.

| Constant | Old | New | Design's floor | Record's count |
|---|---|---|---|---|
| K1_FAMILY_AT_REST | 58 | 58 | 58 | 58 of 58 |
| K1_FAMILY_WITHIN_50 | 53 | 58 | 53 | 58 of 58 |
| K1_OUTSIDE_AT_REST | 8 | 8 | 8 | 8 of 8 |
| K3_UNDER_SIXTEENTH | 64 | 66 | 64 | 66 of 66 |
| K4_FAMILY_SORTED | 58 | 58 | 58 | 58 of 58 |
| K4_OUTSIDE_SORTED | 8 | 8 | 8 | 8 of 8 |

The bounds that are not counts (K1_SLACK_TICKS 60, K1_POUR_TICKS 50, K8,
K10) are as they were. `tests/unit/test_settling_gates.gd`'s
`_test_k1_asleep` and `_test_k3_flat_every_scene` follow the new floors
(their PASS rows now have every scene at rest within the window and every
scene flat; their FAIL rows one scene short).

Checks: the focused gates suite (`task-A7b-logs/s1_gates.log`) 29 run, 0
failed, no script error; the gate pass over the record,
`timeout 600 godot --path . --headless --script tests/perf/liquids/settling/settling_probe.gd -- --gates=tests/perf/liquids/settling/logs/record < /dev/null`,
into `tests/perf/liquids/settling/logs/record/gates_floors.log`: exit 0,
109 GATE lines, 109 PASS; K1 "at rest 58 of 58, within 50 ticks of the
stop 58", K3 "under a sixteenth 66 of 66 (floor 66 of 66)"; every other
line identical to gates.log.

## 2. The replay pins (Step 3)

### How each pin was taken

Every pin below was read from the printed figure of the replay, never
typed from a report, a log or the notes:

- **r1_asfound** (`task-A7b-logs/r1_asfound.log`): the ten failing suites
  on the tree as found, skip on. 207 run, 57 failed. Each "got" figure is
  a candidate pin.
- **r1_skipoff_asfound**: the same suites on a scratch copy with
  `skip_enabled := false` (line 151 of the twin solver), the only
  difference from the tree. Every hash and every figure that does not
  read the skip is equal to r1. Only these differ: the skip-dependent
  counts (substeps run and skipped, `asleep_from`, the bound tests'
  substeps-run column, the bridge-rest builds).
- **p1 to p5** (the scratch printer, `printer.gd`): the C17 scenes, the
  onto scenes, the skip rows, the tracer, A1's water and the 13 reduced
  scenes, each printed twice with the skip on and once with it off. The
  two skip-on runs were equal figure for figure. The skip-off run gave the
  same hashes and facts, with asleep -1 and more substeps run. One printer
  run, p4, was INVALID: a script error in the scratch printer itself
  (`t.gas.net`, fixed to `t.gas.ledger.net`). The wrapper handled it and
  there was no crash. It was not a test run.
- **r2_edited** (`r2_edited.log`): the ten suites after the edits, skip
  on. 207 run, 10 failed. The 10 are exactly the claim changes of
  section 7. No warning, no script error.
- **r2_skipoff** (`r2_skipoff.log`): the edited suites on the skip-off
  copy. 207 run, 36 failed. Every one of the 36 reads the skip:
  - the 10 of section 7;
  - 19 that failed the same way on the skip-off copy as found (the
    bridge-rest builds, `bridge_apply_sleeping_pool_no_edits`,
    `bridge_apply_mask_from_settled_powder`,
    `pool_held_readback_reports_the_last_apply`,
    `scenario_3_sealed_pool_repeats`);
  - 7 re-pinned tests whose skip clause fails while every hash they
    pin holds (`twin_pool_rests`, `twin_layered_pool_rests`,
    `twin_thin_light_layer_rests`, `liquids_skip_on_off`,
    `scenario_1_spigot_fill_rests`, `scenario_2_water_laid_on_mercury`,
    `layered_pool_at_rest_stays_at_rest`). Their got figures with the
    skip off are: rest substep, hash and displaced count equal; counts
    [27, 0], [22, 0] and [30, 0]; asleep -1; run 588 against 317 plus
    271 skipped.
- **The gate's two whole-suite runs** (section 6) are the second and
  third skip-on replays of every pin.

No two skip-on runs disagreed. The skip moved no figure it should not.

### Which rule moved each pin

The column reads each test's first failing list:

- **Task 14's wire-in**: the test is in snapshot S0's 64 names
  (`task-A1-logs/step1_failing.txt`; also
  `tests/perf/liquids/settling/logs/traces/unit_suite_failing_on_the_wired_tree.txt`).
- **S20**: first failing at A3 (`task-A3-logs/gate_failing.txt`). The A3
  report names these four as the pins S20 moves.
- **S21+S22+S24**: first failing at A4.
- **new (A5)**: Task 14's reduced scenes and amendment 8.9's scenes,
  whose pins were unset.

A pin that already failed under the wire-in was then carried by every
later law. Its value was not bisected law by law (the tree has no
switches), so its column names the first rule that moved it, not every
rule.

| Suite | Test | Constant / figure | Old | New | Rule |
|---|---|---|---|---|---|
| scenarios | liquids_golden_hash (and its five readers) | GOLDEN_LIQUIDS | 8216473600851710630 | 7086510944476677214 | wire-in |
| scenarios | golden_scene_shape | GOLDEN_LIVE / GOLDEN_FLUID | 72 / 3 | 78 / 1 | wire-in |
| scenarios | liquids_skip_on_off | SKIP_TICKS / SKIP_FIRST | 32 / 3 | 25 / 11 | wire-in |
| scenarios | liquids_save_load_mid_run | SAVE_LIVE | 66 | 68 | wire-in |
| scenarios | scenario_1_spigot_fill_rests | WALL_CROSSERS; FILL_STILL_TICK, FILL_RUN, FILL_HASH | 18; 24, 288, 1612605531406931816 | 22; 27, 317, 4137653548876179716 | wire-in |
| scenarios | layered_pool_at_rest_stays_at_rest | LAID_HASH | 2997063565856346946 | -7436676623539720102 | S21+S22+S24 |
| scenarios | scenario_2_water_laid_on_mercury | UNEVEN_ASLEEP_FROM, _MOVING_TICKS, _MOVING_PEAK, _HASH | 38, 26, 58, 3089199335661082252 | 24, 3, 4, -1271157183540752830 | wire-in |
| scenarios | scenario_4_bubble_to_atmosphere | BUBBLE_HASH | 5590028004013507922 | 3920360113456724985 | wire-in (the test stays failing: section 7) |
| scenarios | scenario_5_stream_washes_sand | WASH_REQUESTS | six rows from [6, 153, 16_573] | [[6,153,17_177],[8,153,5362],[8,168,17_177],[11,152,1045],[11,153,5438],[17,168,6407],[19,168,6407]] | wire-in |
| scenarios | scenario_5_stream_washes_sand | WASH_FIRST_SPEED, _SEDIMENT_PEAK, _DOWNSTREAM, _BACK_TICK, _HASH | 84_508, 4, 19, 17, -7788543490623829174 | 85_248, 2, 14, 21, 4628153437665416649 | wire-in |
| scenarios | scenario_5_stream_washes_sand | GUARD_ROWS | [[1,0],[3,4],[4,4],[8,4]] | [[1,0],[3,4],[8,4]] | wire-in |
| scenarios | scenario_figures | SCENE_FIGURES_FILL / _UNEVEN / _BUBBLE / _WASH | [1_223_338,1_223_338,22,16,107] / [1_572_864,1_572_864,8,8,84] / [1_179_648,1_048_576,9,9,65] / [1_485_482,1_485_482,21,16,115] | [1_047_893,1_047_893,21,16,108] / [1_048_576,1_048_576,4,4,76] / [1_048_576,1_048_576,9,9,65] / [1_048_575,1_048_575,23,16,112] | wire-in |
| probes | twin_pool_rests | REST_SUBSTEP, REST_HASH | 18, -4445775811156771489 | 15, -1424708191060807465 | S20 |
| probes | twin_bubble_rises | BUBBLE_FIRST_MOVE, BUBBLE_HASH | 9, 2861234556567770872 | 8, 324747755755054853 | wire-in |
| probes | twin_mercury_sinks | MERCURY_FIRST_MOVE, MERCURY_ROW, MERCURY_HASH; new MERCURY_FLOOR_AT (limit 120) | 22, 7, -8701386112011760305 | 13, 8, 6733494583844947563; 78 | wire-in (S18's pace) |
| probes | twin_layered_pool_rests | LAYERED_REST, LAYERED_HASH | 8, 5598777137693291749 | 10, -441030482987167451 | S20 |
| probes | twin_thin_light_layer_rests | THIN_REST, THIN_HASH | 23, -1827080941813237687 | 18, -5542910354562661443 | S20 |
| probes | twin_splash_rests | SPLASH_REST, _HASH, _ABOVE, _LIVE | 120, -1213590580724433601, 1, 337 | 115, 6631583936808064058, 5, 336 | wire-in |
| probes | twin_pour_rests | POUR_REST, _HASH, _ABOVE, _LIVE | 198, 5744052708193251045, 6, 347 | 112, 2837771342463244589, 11, 349 | wire-in |
| cell_tick | tick_order_with_solver | steamed [cell 28 in order, by hand, inputs first, energy total more] | [6_110_105, 6_110_105, 6_110_505, 548] | [1_527_963, 1_527_963, 1_528_315, 394] | wire-in |
| cell_tick | tick_ash_onto_pool_lies_as_powder | ONTO_REST_TICKS | [4, 6] | [4, 7] | S20 |
| cell_tick | the C17 tests | RISE_REST_TICKS, BED_REST_TICKS; new RISE_END, RISE_RESTS | 30, 112 | 13, 11 | wire-in (section 4) |
| edit_queue | queue_removes_ask_what_the_particles_hold | the removes | three rows of tick 0 | those three plus four of tick 1: [1,50,SAND,SED,150_000], [1,52,SAND,SED,60_721], [1,53,SAND,SED,89_279], [1,54,ASH,SED,50_000]; keys 6, shared 1 | wire-in |
| edit_queue | queue_holds_no_solute_edit / queue_set_energy_finds_live_particles | kinds; SET_ENERGY cells; landed; emptied | {0: 5, 1: 4}; [[0,50],[0,51],[0,52],[1,51]] | {0: 7, 1: 10}; ten rows to [2,52]; landed ten rows; emptied [[0,3],[1,50],[1,53],[1,54]] | wire-in |
| inputs | inputs_liquid_paint_into_sky_cell_leaves | stood; the removes | [2, ONE, E_WATER]; one remove of ONE | [2, half, E_WATER/2] (halves at x 18_878 and 120_385, y 56_259); two removes of half, cells sky-1 and sky | wire-in (the walk's split) |
| inputs | inputs_spigot_full_cell_hands_nothing | the second row | [ONE/4, 786_432, ONE/4, ONE/4] | [786_432, ONE/4, 786_432, 786_432] | wire-in |
| inputs | inputs_spigot_held_on_in_the_cauldron | the hand formula's reach; handed; total; first_none; peak; HELD_ON_HASH | 17 ticks, handed[17] 616_809, 16_247_138, 25, [1_594_852, 22, 28], -7_134_295_103_843_159_477 | 12 ticks, handed[12] 678_500, 16_813_865, -1, [1_077_475, 70, 35], -5_164_651_507_199_751_245 | wire-in |
| bridge | bridge_apply_requests_become_particles | the spawn; first and second live | [.., ONE, 1382, ..]; 9 | [.., ONE/2, 691, ..]; 10 and 12 | wire-in (the walk's split) |
| bridge | bridge_apply_request_above_cell_enters_as_parts | the parts; expected_first live | two parts each; 10 | four parts each (SPLIT_OFFSET_Q); 12 | wire-in |
| bridge | bridge_save_load_carried_over | cell 50's liquid portion | ONE/4 | ONE/8 | wire-in |
| pool | pool_spigot_cut_to_the_pools_room | live after the substeps | 44, 32, 44, 32 | 16, 4, 16, 4 | wire-in (the walk's mend, re-derived by hand) |
| pool | pool_refused_spawns_wait_and_return, pool_refusal_saved_and_loaded | live per tick | 32, 32, 32 | 3, 5, 7 | wire-in (tick 0 by hand; ticks 1 and 2 by replay) |
| pool | pool_request_above_a_cell_waits_in_parts | live | 255 | 17 | wire-in (by hand) |
| pool | pool_request_past_the_pool_waits_unformed | the second apply's rows; waiting_first; live; steam held; the second build's count and message | 256 rows, 1, 255, 2_090_185, 1, "299 spawn(s)" | 18 rows, 239, 256, 250_822_179, 239, "61 spawn(s)" (re-derived by hand: 239 sure, 16 + 1 + 44 behind); the sand's live 255 to 17 | wire-in |
| pool | pool_room_floor_at_zero | tick 0's live; tick 1's readback and room; the most-in-use floor | 34; 34, 174; > 34 | 5; 5, 203; > 5 | wire-in (by hand) |

Count: 35 rows above in 34 tests (the C17 row aside). The scenarios, probes and cell_tick
suites have 52 `const` lines changed or added (WASH_REQUESTS's rows
besides). The edit_queue, inputs, bridge, pool and tick-order figures
are inline. Section 3 adds the 13 reduced scenes and section 4 the two
C17 tests.

Tests that pass through a re-taken constant with no edit of their own:
- `liquids_golden_mirror_every_tick`, `liquids_determinism_twice`,
  `liquids_save_load_leaves_out`, `liquids_sleep_vacuity` and
  `rest_golden_scene_three_ways` read GOLDEN_LIQUIDS or its setup.

### The claims of the settling plan's Step 8

- `twin_mercury_sinks`:
  - first move at substep 13, row 8 at substep 60, the floor row at
    substep 78;
  - its comment re-read to S18's pace: a credit of 5056 a substep, a row
    swapped at 65_536;
  - it now checks the floor substep, MERCURY_FLOOR_AT, within
    MERCURY_FLOOR_LIMIT = 120.
- Scenario 1's flat clause is in 10.1's words (`SettlingMeasure.measure`):
  - the spread is at most the top rows' largest particle;
  - with the top layer reaching every column, the spread is at most
    (n - 1) * (2 * SHARE_MIN_Q - 1);
  - got spread 6712, the largest 91_590, 7 of 7 columns.
- Scenario 2 is now met as poured in `TestLiquidSettleScenes` (section
  3). The laid scene's neighbours line is kept as history.
- Scenarios 4 and 5 keep their conditions:
  - K7: the bubble is credited at tick 7, [7, 136, steam, 131_072, 179];
  - the first landing speed is 85_248, above 64_210.
  - Scenario 4 still fails on its SET_ENERGY clause (section 7).

## 3. The reduced scenes' pins (`tests/unit/test_liquid_settle_scenes.gd`)

All 13 scenes were unset (-1) as A5 left them. Their figures come from
`p5_scenes.log`: each scene run twice with the skip on, both runs equal,
and once with the skip off, giving the same hashes and facts (asleep -1,
more substeps run). The still column was run twice: asleep 14, run 149,
hash 6187624558759794307. `_pinned`, which read -1 as unset, is removed.
The tests now compare `figures == pins` and
`fastest == ERUPTION_FASTEST`.

| Scene (test) | Pins |
|---|---|
| fill 11/16 (scenario_1_fill_eleven_sixteenths_rests) | FILL11_ASLEEP_FROM 27, FILL11_RUN 311, FILL11_HASH -4589759090389596094 |
| A1, water poured on mercury (scenario_2_water_poured_on_mercury) | A1_WATER 5_199_189, A1_SORTED_FROM 30, A1_ASLEEP_FROM 40, A1_RUN 429, A1_HASH -1201038857319483936; A1_INTERFACE removed (C12's clause reads the rows) |
| pit (settle_pit_holds_a_cell) | PIT_ASLEEP_FROM 30, PIT_FILL 1_048_571, PIT_ABOVE 570_193, PIT_HASH 1393093259898162908 |
| sliver film (settle_sliver_film_rests) | FILM_RUN 2, FILM_HASH 7251207481644513119 |
| size walk (settle_size_walk_wakes_and_sleeps) | WAKE_FIRST_RUN 2, WAKE_RUN 1, WAKE_HASH 8022734127307133283 |
| trapped gas (settle_trapped_gas_spreads) | TRAP_REST 2, TRAP_CELLS [524_288, 524_288, 524_288, 1_048_576, 1_048_576, 524_288, 524_288], TRAP_HASH -1324769623597788747 |
| save mid passage (settle_save_load_mid_passage) | SAVE_HASH 2638287199084361692 |
| eruption's rows | ERUPTION_FASTEST [3272, 3275] (no particle at the cap; equal to the probe's rows, section 5) |
| creep column | CREEP_ASLEEP_FROM 14, CREEP_RUN 149 |
| half row | HALF_ASLEEP_FROM 4, HALF_RUN 37 |
| mix 3|5 | MIX_ASLEEP_FROM 2, MIX_RUN 22 |
| drop | DROP_ASLEEP_FROM 1, DROP_RUN 4 |
| film edge 0|4 | EDGE_ASLEEP_FROM 8, EDGE_RUN 88 |

### Scenario 2's unit scene reads C12's clause

`_test_scenario_2_water_poured_on_mercury` checks:

- [water + the sky's water, mercury, gas, over, holes] ==
  [5_242_880, 8_388_608, 0, 0, 0];
- sorted at most 30 ticks after the stop;
- asleep within 100 ticks after the stop;
- unsorted_q at most a sixty-fourth (`LiquidScenarios96.rest_readings`);
- `layered[1] <= layered[0]`;
- the pins listed above.

**A concern to note:** as poured, one stream particle of 43_691 q leaves
through the sky at tick 17 (sky_out {water: 43_691}). So the twin and
the world hold 5_199_189 and not 5_242_880. The test asserts
water + sky = poured and pins A1_WATER. The books hold. The spigot hands
524_288 at ticks 4 to 13 (`p3`/`p4` printer runs).

## 4. The two tests of C17 (amendment 8.6)

Both are re-worded to 8.6's end. Their figures come from the replay:
`p1_printer.log` with the skip on, the skip-off copy (r2_skipoff passes
both), r2_edited, and the gate's two whole runs.

### `tick_light_bed_under_pool_comes_to_rest`

- tick 0 lifts the three piles whole, as before.
- **No gas request at all.** The nine pockets of the old pin are gone:
  the settle stage brings the water down level and closes no pocket.
- BED_REST_TICKS 112 becomes 11 (the state last changes in tick 10).
- 100 quiet ticks follow.
- The ash is [powder, liquid-owned] [0, 3 * ONE]: all of it afloat.
- "Every floor cell holds exactly a cell of water" now reads "every floor
  cell holds a cell to the dead band": at least
  FRAC_ONE - SHARE_MIN_Q + 1 = 1_047_553 each.
  - The replay's floor cells (6..11, 9) hold 1_047_999, 1_048_143,
    1_047_944, 1_048_061, 1_048_004 and 1_047_872.
  - (12..18, 9) hold 1_048_576 each.
  - No floor cell holds ash.
- The tree's end is 8.6's end.

### `tick_light_pile_under_water_rises`

- RISE_REST_TICKS 30 becomes 13 (the state last changes in tick 12).
- The one request is tick 0's lift.
- The rests (new pin RISE_RESTS) are four REMOVEs of ash sediment:
  - [1, 43, 524_288];
  - [4, 43, 149_917];
  - [4, 45, 152_751];
  - [5, 45, 86_835].
- The end (new pin RISE_END, as [x, y, ash powder, ash liquid-owned,
  water]):
  - (3, 4) [0, 0, 26_668];
  - (3, 5) [609_693, 0, 0], the left ledge;
  - (4, 5) [0, 93_372, 0];
  - (5, 5) [239_586, 0, 14_745], the right ledge;
  - (4, 6) [64_512, 41_413, 1_007_163], the well.
- Totals are [ash powder, ash afloat, water] = [913_791, 134_785, ONE].
  These equal 8.6's scratch figures (913 791 q powder, 134 785 q
  afloat).
- No ash particle lies outside the well's column.
- The tree's end is 8.6's end.
- The old particle-order clause (the largest ash y under the smallest
  water y) is dropped. On the tree an afloat ash particle in the well's
  cell sits at y 394_853, below a water particle at 393_265, because
  within a cell the particles are not ordered. 8.6's words ("what stays
  over water is afloat") are met by ownership and column instead.

**A note:** 64_512 q of the powder lies in the well's cell, under its
water, not on a ledge. The left ledge rested 674_205 (524_288 +
149_917) and holds 609_693, so the difference, 64_512, came off the left
ledge into the well as powder after its rests. The totals equal 8.6's
scratch exactly, so this is the end 8.6 measured. Its words ("ash level
with dry ledges ... rests there as powder") do not mention it. The test
pins it and says so in its comment.

`_watch` now also returns `sent_removes`, the rows of the REMOVE edits.
The other callers ignore the new key.

## 5. The eruption probe

Run twice (`eruption_probe_1.log`, `eruption_probe_2.log`, identical,
exit 0, `timeout 120 ... < /dev/null`, no -d). No code line changed. The
header's "What it shows" now states today's rows and says S19 (5.1)
cured the eruption. The old rows are kept, marked as before S19. The
chain and its controls are kept as history: "what the laws before S19
did".

| Row | Before (header) | Now |
|---|---|---|
| water, an eighth of air | AIR, largest 3180 | AIR (fill 393_216), dominant 4, rho 699_469, inv_rho 98_245, largest 2649, 0 at the cap |
| water, a quarter of air | FLUID, dominant air (1), rho 1258, inv_rho 54_625_975, largest 264_397 | FLUID (524_288), dominant 4, rho 524_916, inv_rho 130_915, largest 3272, 0 at the cap |
| mercury, an eighth | AIR, largest 3246 | AIR, dominant 8, rho 9_437_602, inv_rho 7281, largest 2705, 0 at the cap |
| mercury, a quarter | FLUID, dominant air, the cap 655_360, 17 of 43 at the cap | FLUID, dominant 8, rho 7_078_516, inv_rho 9708, largest 3275, 0 of 43 at the cap |

The pool sleeps through 477 of its 480 rest substeps. The eighth's rows
moved too (3180 to 2649, 3246 to 2705). S19 does not explain that move:
there the liquid already led the cell. The stacked laws since Task 22a
do, and the header says so.

## 6. The gate (Step 4)

Logs: `gate_import.log`, `gate_unit_1.log`, `gate_unit_2.log`,
`gate_integration.log`.

- **Import:** exit 0, no error or warning line.
- **Unit suite, run 1:** 1027 run, 1017 passed, 10 failed. 201 s wall.
  The wrapper says "no script error". No analyzer warning (the two lines
  that match "warning" are test names).
- **Unit suite, run 2:** 1027 run, 1017 passed, 10 failed. 201 s wall.
  - The failing names are the same in both runs and the same as
    r2_edited's.
  - The two logs are equal line for line, except the timings of
    `inputs_timings_leave_the_inputs_out`, `tick_runs` and
    `tick_timings_keys`.
- **Integration:** 11 run, 1 passed, 10 skipped, 0 failed. No script
  error.
- **`gates_floors.log`:** 109 GATE lines, all PASS (section 1).
- **DiagnosticReports:** 3 Godot files before and after, the newest of
  2026-12-16. No new crash.

The gate is **not** clean: the unit suite has 10 failures. They are the
claims of section 7, and none of them is a replay pin.

| Tree | Tests | Wall (two runs) |
|---|---|---|
| Task 14 Step 1 | 955 | 184 s, 199 s |
| before part b (A6 Step 1) | 1026 (part a added 1) | about 238 s. The log carries no time line; this is the span from `step1_import.log`'s mtime 16:44:56 to `step1_unit.log`'s 16:48:54. |
| this tree | 1027 | 201 s, 201 s |

Against Task 14 Step 1 the suite adds 2 to 17 s, under the 30 s that
would go to the controller. Part b adds no test: 1027 = 1026 + part a's
one. The heaviest suites in the focused run (`r2_edited.log`):

| Suite | Time |
|---|---|
| test_cell_tick | 32.8 s |
| test_liquid_probes | 30.1 s |
| test_liquid_bridge_rest | 29.4 s |
| test_liquid_settle_scenes | 28.3 s |
| test_liquid_scenarios | 26.6 s |

## 7. Found outside the three classes: 10 tests whose claim changes

These fail on the tree. Their figures are not pins. Each test asserts a
behaviour by its words, and the replay shows another one. Re-wording
them is not this seat's (the brief: "a test that would need its claim
changed ... is not yours to re-word"). The controller classed them as
replay pins (`a6-step1-classes.md`); the replay says otherwise. Each
entry is the claim, then what the replay shows (`r2_edited.log`; the
same in both gate runs).

1. **`rest_water_laid_on_mercury_three_ways`** (bridge_rest)
   - Claim: no build from tick 4 to tick 10 and one at every other tick;
     builds from tick 38 on denied by clause 5 alone (16); at most 3
     cells holding two liquids at one hash point.
   - Replay: 0 cells with two liquids. The clauses denied, tick by tick:
     [1, 9, 25, 16, 0 x 7, 1, 25 x 15, 16 x 9, 0 x 6]. So there is no
     build in ticks 4 to 10, as claimed, and none in ticks 36 to 41,
     against the claim of a build at every other tick and clause 5 alone
     from tick 38. Builds run 29, not made 13.
2. **`rest_trapped_gas_under_a_pool`**
   - Claim: no gas left in the well.
   - Replay: the well's gas is 52_427 in both runs. There is no build
     from tick 13 on (expected from tick 14): 13 run, 5 not made.
3. **`rest_refused_portion_is_built_at_every_tick`**
   - Claim: denied by clause 3 alone (4) from tick 2, with water handed
     262_144.
   - Replay: denied 29 from tick 2. Handed 131_072: the walk split the
     portion.
4. **`rest_carried_portion_is_built_until_it_enters`**
   - Claim: denied by clauses 2 and 3 alone (6) from tick 2 to tick 6,
     and neither clause denies tick 7.
   - Replay: denied 31 for ticks 2 to 6, then 25. The rows [steam,
     water, carried] are [131_072, 262_144, 0] as claimed.
5. **`rest_fifth_substance_three_ways`**
   - Claim: five keys stay in one cell (portions 2, 3, 4, 7 and 8 at
     65_536 each); the fifth key's message appears.
   - Replay: only mercury's portion [8, 65_536] stays in the cell. The
     settle stage disperses the other four. No message. Clauses denied
     [1, 29, 25, 25, 16, 0].
6. **`pool_tail_waits_tick_after_tick`** (pool)
   - Claim: the tail waits tick after tick, one entry a tick, through
     tick 6.
   - Replay: it waits one tick only. The walk's mend frees enough slots
     at tick 1 that every entry is taken (rows in the log; the books hold
     and 539_010 is in the particles at the end).
   - Proposal: lay the particles at SIZE_MIN_Q or above so the mend does
     not free the pool. That is a change to the scene and the claim, for
     the controller.
7. **`bound_sealed_cell_over_the_bound_keeps_the_books`** (portion_bound)
   - Claim: ticks 2 and 3 are still (no substep, one hash).
   - Replay: the size rule splits the 33 particles of ONE again at every
     apply, so a substep runs and the hash changes every tick:
     2891375174846638845, -1870113315962028453, -172782857133725462,
     1455989007488535239. The energies list also differs. The books
     hold.
8. **`bound_dense_cell_shares_past_63_bits`**
   - Claim: the same stillness.
   - Replay: the hashes are -6227362414573587459, -9059637935524049095
     and 6333307026858193449, with a substep run at ticks 1 and 2. The
     energies are split too ([4_800_514, 4_800_507, ...] against
     19_202_056 and thirty-two of 19_202_028).
9. **`twin_lone_tracer_pool_rests`** (probes)
   - Claim: the pool rests at substep 138.
   - Replay: it never rests within 6000 substeps. `changed` is 1 at
     every substep while no particle word, no `p` and no spigot changes.
     From substep 600 to 606 the state hash stays 3189890036079805101,
     the tracer stays in row 10, and its credit stays 1152.
   - This is a question for the law or the twin. The changed verdict is
     set every substep with no hashed change: possibly a store that
     changes and restores within a substep, or Jacobi's `out != cur`
     comparison on a buffer that is not the hashed one. **A possible twin
     defect, not looked into further** (no file under `src/` is this
     seat's).
10. **`scenario_4_bubble_to_atmosphere`** (scenarios)
    - Claim: no SET_ENERGY in ticks 3 to 7, a hand-derived none.
    - Replay: 23 SET_ENERGY edits.
    - Everything else holds and is pinned: the bubble at [5, 131_072,
      179] in cells [168, 168, 168, 152], credited at tick 7, the books,
      the hash 3920360113456724985.

### Notes on tests that were re-pinned

- `inputs_spigot_held_on_in_the_cauldron`: `first_none` was 25 and is
  now -1. Within the run the spigot is never cut to nothing. The test
  asserts the replay's figure as before (`first_none == -1`). Its claim
  that the setting is held on still reads true. The controller may want
  to look at it.
- `pool_refused_spawns_wait_and_return`: tick 0's live count, 3, is
  derived by hand. Ticks 1 and 2 (5, 7) are by replay; the comment says
  so.

## 8. Status, scratch and processes

- **Commits:** none. No git command that writes was run.
- **Files changed by part b:**
  - `tests/perf/liquids/settling/settling_gates.gd`;
  - the new `tests/perf/liquids/settling/logs/record/gates_floors.log`;
  - under `tests/unit/`: `test_settling_gates.gd`,
    `test_liquid_scenarios.gd`, `test_liquid_probes.gd`,
    `test_liquid_settle_scenes.gd`, `test_liquid_edit_queue.gd`,
    `test_liquid_inputs.gd`, `test_liquid_bridge.gd`,
    `test_liquid_pool.gd`, `test_cell_tick.gd`;
  - the header of `tests/perf/liquids/eruption_probe.gd`;
  - this report and `task-A7b-logs/`.
  - Not touched: `src/`, the `.tres` files, `project.godot`, `docs/`,
    the REPORT.md files, `tests/COVERAGE.md` (no rename), the diagnosis
    files.
- **No `@warning_ignore`.**
- **Scratch:** the skip-off copy and the printer were removed at the end
  (section 9).
- **Processes stopped:** none. Every run ended by itself within its
  `timeout` or the wrapper's limit. The probe lock was checked before
  each Godot run and never existed.

## 9. Scratch removed

The scratch directory
`/private/tmp/claude-501/s/920716249564/scratchpad/a7b/` is removed,
including the skip-off copy, which was the only mutant. Its scripts
(`printer.gd`, `focused.gd`, `run.sh`, `prun.sh`, `gate.sh`,
`suites.txt`) are kept as `.txt` beside the logs in `task-A7b-logs/`.
