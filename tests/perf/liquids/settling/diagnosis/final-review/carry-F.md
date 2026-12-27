# Amendment 3's plan: what later briefs must carry (the controller's list; each item names the task that takes it)

## F4
- A phase leaves the whole of `settle_orders` zero: a test (`phase_leaves_no_order`) over a state of several pairs with shares, crossings and holders, read after `LiqSettlePhase.run` (R406: the guard on the state's arrays lets `STAGE_WORK` through because of this).
- The shuffled walk is the ascending order shuffled, pairs (seed `7919 + phase`) and particles (seed `104729 + phase`) both; `REVERSED` alone reverses the pairs' list and the particles' walk (the spike's `run_phase`, lines 165 to 174; global-constraints-F.md's corrected note). The scratch check runs the spike with `REVERSED` and the switch `shuf` against the tree with `SHUFFLED`.

- The flags' decoding (which of `REVERSED` and `SHUFFLED` gives which walk) is held by no unit test in F2, because the apply's walk leaves no trace by law. The pairs' walk does leave one: F4 pins the pair order a phase uses for each flag by value (a function that returns the walk for a count, a phase and the flags, which the phase iterates), and the scratch check's shuffled run holds the whole.
- F3's observation on the spike (built as coded): `liqfall`'s class count (`classes_no_gas`) walks both lists again without raising `steps`, though the spike's comment says no walk is added. `phase_steps_under_n16` counts walks as the code makes them and says where N16's count and the code's differ, if they do.

## F5
- `tests/perf/liquids/settling/settling_measure.gd:428` (`_copy`) copies every script variable of the state by reflection, so `settle_orders` too (6 words a slot of the capacity, a copy): harmless while the array is zero outside a phase; leave it out of the copy by `LiquidState.STAGE_WORK` if the copy's time shows.

## F6
- `LiqSettlePhase.run_phase` asserts on any flag but `REVERSED` and `SHUFFLED`: the solver's `settle_flags` are masked where the substep calls it (the spike ignored `PLAIN`, which leaves with the old candidates). `seats` counts where the plan writes the order (the spike's `seat_orders`).
- The scratch copy `a3dev` holds F2 to F4's sources and the check's patch (`law_check/a3dev_check.patch`); its state before F4 is saved in `scratchpad/a3dev_before_F4.diff` and `.status`.
- The twin's apply clears six order words for every live slot in each of the four phases (F2's law as briefed; the spike returned at an op of 0 and filled its op array natively). It bears on the length of H9's probe runs. If the runs are much longer than the spike's, the remedy keeps the law: return at an op word of 0 once it is held (an assert in `set_gain`, `set_share`, `add`) that no word 1 to 5 is written without an op bit; report the run lengths beside the spike's before changing anything.
- `LiqSettleApply.run` asserts that no flag but `REVERSED` and `SHUFFLED` is set (F2): `PLAIN` leaves with the old candidates, and no caller may still pass it.

- **From F4's re-check (N1), for F6:** the sweep's rewrite dropped the check that the every-kind scene run by hand, phase by phase (`run_phase` four times with the lists rebuilt), equals `run` by value; no unit test now compares `run` by value on a state with horizontal pairs. F6 moves the phase's tests to `LiqSettle` and restores that check there (three lines), red under a `run` that skips a phase.
- **S33's counts (for F6's context):** the tree's `LiqMergeSplit.run(s, tick, run_seed) -> bool` takes no tally and the tree has no static state. The counts of S33's divisions and of its refusals by the flight test (the spike's `lone_splits`, `lone_flight`) go into `LiqSettleTally` as two fields, fed through an optional fourth parameter `tally: LiqSettleTally = null` of `LiqMergeSplit.run` (the solver hands its `settle_tally`); existing callers stand. The spike's clause: `chk10/src/liquids/twin/stage_merge_split.gd:340-362` (`lone` on, `loneair` off), `_alone_of_key`.
- **Four liquids (for F7's context and the owner; R413, R415):** `law_check/four/README.md` and `law_check/four/controller/README.md` (committed 734c96a): `w:four` at the end shows the same drawn picture under both laws; the flat law sleeps 111 ticks later (379 for 268) and leaves 8 911 q of mercury a row high in one column (not drawn, under the sorted allowance). F7: the scene `w:four` (and `w:four:15`) joins the tree's runner as a record scene and is run on the wired tree (expected: the scratch run's end hash 9031443206576751185 and first sleep 379 for `w:four`; -7425521557895614244 and 352 for `w:four:15`); `REPORT.md`'s known limits gain it with both laws' figures.
- **R412 (decided for F6's context):** `PLAIN` leaves, and the probe's sliver set walked once more with `LiqSettle.PLAIN` on a copy (`settling_measure.gd` `settle_alone`, the row's `plain` figures and `equal`, H1's words "the PLAIN walk's too", the table at `settling_probe.gd:1049`). The spike's law ignored `PLAIN`, so in the reference the second walk was the same walk. In the tree the second walk on the copy runs with `LiqSettle.REVERSED | LiqSettle.SHUFFLED` (the law's own claim that takes PLAIN's place: thread order changes no state and no count); the row's keys keep their names (`plain`, `equal`), with a comment saying what the second walk now is; H9 expects the sliver rows equal to `ctl15/WLZ`. If a sliver row differs, run the scene once with the second walk at flags 0 before anything else: equal then means thread order changed a state, a finding about the law for the controller. Unit tests that name `PLAIN`: `test_liquid_settle.gd`, `test_liquid_settle_change.gd`, `test_liquid_settle_share.gd`, `test_liquid_settle_apply.gd`, `test_settling_gates.gd`, `test_settling_measure.gd`.

## F8 (and F9 where it runs device tests)
- From F4's review: the reversed and shuffled calls of F4's check (1 186 each) and `phase_threads_in_any_order` are **no evidence that the flags are decoded right** (thread order cannot change a state by law); the walk is pinned by value in `phase_pair_walk_by_flags`. On the device the dispatch order is not the twin's walk anyway: say in the stage's header what the flags mean there. Gate H6's shuffled run is read the same way.
- From F4's review: **pairs of four classes** (two exchanges made in one pair) were unmeasured anywhere before F4's fix round; the device parity's states must include pairs of three and four classes with two exchanges made (take the sweep's generator from `test_liquid_settle_phase.gd`), and its counts must show them above 0.
- From F4's review (Minor 7): F4's check has no counters for: an exchange capped; a due holder that gave the share and pays against a whole crosser; a holder with an order; a moving-against particle that receives or takes change; sediment counted in a loud pair; a pair of three classes. Each has a hand-derived unit test. The device parity's count line should carry them if they come cheap.
- `liqfall`'s class count is a second walk of both lists on the twin (F3's observation); spike 8's device form takes it as a count in the gather's walk. The port keeps the device's form and N16's count says so.
- N18 on the device: the magnitude of the velocity word is formed unsigned (the word -2^31 has no positive `int`), as `LiquidMath.div_oriented`'s comment says of its own.
- The guard `gpu_buffer_rows_cover_state` gains its clause: every name of `LiquidState.STAGE_WORK` is a row of `LiquidGpuFrame.non_state_rows` of the same words (R406).
- The twin's apply clears a slot's six order words; spike 8's device apply clears the op word alone. Either the device clears six, or the port shows that no word 1 to 5 is read without its op bit written in the same phase. Say which in the stage's header.
- A shader function named `divides` does not compile on Metal (`metal::divides`), and `godot_safe.sh` says "no script error" when a shader fails to compile: every device log is searched for `ERROR` lines, and a device test fails on a missing device state (spike 8: `FLAT MISSING`; `lone_parity.gd:106` has no such guard).
- A parity that compared nothing must not read green (spike 8's first fix-round try passed the states as one shell word: "runs 0, differing words 0"): the test fails when the count of states or stage runs compared is 0 or under the fixture's own count.
- The re-read rule: spike 8's apply clears the op word behind the last use of the value read from it (3e20560); the port keeps that order. `tests/perf/exact_arith/STAGES_REREAD.md` gains the rows of every function the task adds or changes.
- The scratch texts' header comments are stale (the arm before the cures; the op word before its eighth bit): the port writes its headers from the law.
- `liqfall` is discriminated only by the two pour2 states (ticks 140 and 150) in spike 8's set, and `loudway`'s exclusion from the amounts has a count and no mutant of its own: F8's states and mutants cover both.
- S33 on the device is a variant compile (`MS_LONE`) in the scratch copy only; the tree's `liq_merge_split.glsl` has no variant.

## F10 (documents)
- **R417**: C31's "ends still" at a run's end: the picture half is ten ticks without a drawn change before the run's last tick (the design's letter made it always true); write it into the design's 8.1 as a dated note. **R418**: K8's "asleep by the end" a record; K6's order clause with a scene that never sleeps.
- **R412**: the probe's second walk on the sliver scenes is the reversed and shuffled walk (PLAIN left).
- **Four liquids** among the known limits (section 11), with both laws' figures (`law_check/four/controller/README.md`).

## Added 2026-12-26 evening (from Task F6's parts and the record)

### For F7 (the record, REPORT.md)
- **The sliver set (ruling R425).** The spike never ran the flat law on it (its stage-alone walk called the first law directly), so the design's 8.4 sentence on the set was unfounded; the reference's twelve sliver rows are replaced by the spike's flat law's, made on the scratch spike copy under the call-by-call check (11 008 calls, 0 differing). What the law does: 8 of 12 scenes reach no fixed point within 600 substeps (the sand sliver of 1, 7 or 50 q goes round the row by the crossing with change, the mercury's staircase hardly levelled), the three 313 q slivers and `sliver:8:50` rest; gates H1 to H5 of the set PASS reading "4 at rest". The records are in `tests/perf/liquids/settling/logs/amendment3/sliver_check/` (README). REPORT.md names it among the known limits ("the law's, not cured in this plan"), with the long run's answer on whether the stage ever stops.
- **The lone film (F6 Parts 1 and 2a).** A resting film of one spawned particle a cell is divided by S33 at its next boundary, wakes the pool once, spreads along the open floor and sleeps again within a few ticks; a light pile beside it stays dry. Tests: `bridge_lone_film_spreads_and_sleeps`, `tick_lone_film_beside_pile_spreads_and_sleeps` and their two companions. REPORT.md names it under S33's divisions (risk 47, C40).
- At a run's first apply the fields are unbuilt, so a lone particle over a full cell reads "in flight" and is refused once (pinned as built): a line under risk 56.

### For F8 (the device's stages)
- S33 is already in the apply pack (`tests/integration/liquids/liquid_apply_pack.gd`, ruling R421) in the form of spike 8's shader text; F8 ports that text into `liq_merge_split.glsl` and the windowed apply parity closes on it. The window's README (`logs/amendment3/window/README.md`) lists the seven unequal lines to close by F8 and F9.

### For F10 (the documents)
- **The dated correction of the design's 8.4** on the sliver set is written at the finding (ruling R425); F10 checks that no other document repeats the sentence (the plan's decision 8, REPORT.md, the spikes' README).
- R420's wording on the gas-alone move was wrong and the seat's is right: a single transfer on the compression point alone (S27, C11), a crossing with change (S28), unpaced.

### More for F7 (added at F6's Part 2b)
- REPORT.md's part names what the unit pins showed (F6's report 2b.2, eleven items): the three seen on screen in small scenes (the held-on spigot hands nothing once the 8 by 8 cauldron is full to its nozzle's row, where the first law kept a trickle; trapped air rises through the pool as a bubble; water coming down closes a pocket of air), cells over a cell while a scene moves (up to 3.7 % in the wash, C33), full cells resting up to the dead band over, the film's slope.

### More for F10
- **Rename three tests** whose names are the first law's and whose assertions now say otherwise (ruling R427): `settle_quarter_drop_sleeps_where_it_lies`, `width_box_bare_keeps_lump_at_front`, `twin_tracer_pool_solve_alternates_at_rest`, with every live citation (`tests/COVERAGE.md`, the liquids design's line on remedy A, amendment 2's design); dated records keep the old names, and REPORT.md's new part gives the old name beside the new.

### For the settling plan's Task 22 (the coverage audit)
- No whole scene exercises remedy A's alternating pressure solve under the flat law (ruling R429): find one or state there is none.
- `tests/COVERAGE.md` row 285 still says the scenario as poured is unmet (untrue since Task 14).

## Added 2026-12-26 night, from Task F6's reviews (R432)

- **F8, F9 (review A, M7)**: comments that name removed classes: `src/liquids/liquid_gpu_frame.gd:312` (`LiquidSettlePack.WORK_WORDS`), `src/shaders/liquids/liquid_readback.glslinc:237` (`LiquidSettlePack.same_key`), `src/shaders/liquids/liquid_settle.glslinc:4` and about ninety comment lines of `src/shaders/liquids/liq_settle.glsl` (lines 7 to 12 cite `liquid_settle_pack.gd` and `test_liquid_settle_pack.gd`, files that no longer exist). They go when the old stage leaves the device.
- **F8, F9 (review A's note)**: `tests/integration/liquids/liquid_settle_states.gd` keeps `MUST_MEET`, `NEVER_MET` and each case's "meets" and "leaves", which nothing reads since the fixture's tally left: they go or are re-derived.
- **F8 (review A, M5, M6)**: the apply fixture gains two laid states in F6's fix round (a lone liquid in an AIR cell over a lighter majority: in flight; over a denser majority: divided), so the shader's `carried_below` density line is held by the windowed apply parity; the pack reads `dominant[below]` and the shader `dominant_of(below)` (the include's clamp): correct neither side.
- **Task 22 (F6's fix round, concern 5)**: standing settle tests with no row of their own in `tests/COVERAGE.md`: `share_pace_fractions` and `sink_gain_table` (each named only in a replaced row), `sink_waiting_pool_is_awake`, the ten `potential_*` tests.
- **F8 (F6's fix round)**: the windowed apply test's `CASES` is 508; until S33 is in `liq_merge_split.glsl` the case `sized_lone_over_a_denser_majority` is expected unequal and `sized_lone_over_a_lighter_majority` equal; after F8 both equal, and the lighter one is the state that holds the shader's density test.

## Added 2026-12-27 after Task F8's hand-back

- For F9: `liquid_scenarios_gpu` fails on both drivers since F8 (S33 at the device's boundary; R438): F9 re-pins its twelve scenes from the twin with the 96 by 72 pins, and the window README's "After Task F8" part names it.
- For F9: `tests/perf/exact_arith/STAGES_REREAD.md` keeps older rows' line numbers with stated shifts (`liq_merge_split`'s untouched rows +28 / +59, the grid's DRIVER/STORE rows +19, the first law's table): renumber when `liq_settle.glsl` leaves.
- For F9: `liq_settle.glsl`'s four functions renamed `pass_*` and its thirteen helpers now in include sections (`LIQUID_GRID_FLIGHT`, `LIQUID_SETTLE_WORDS`, `LIQUID_SETTLE_CLASSES`, `LIQUID_SETTLE_LAW`): when the first law's stage leaves, check which include sections still have a reader.
- Not taken in F8: a count of "an exchange capped" in the device parity's count line (the context's item 3); see F8's review.
