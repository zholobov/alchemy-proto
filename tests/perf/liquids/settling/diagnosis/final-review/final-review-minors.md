# Minors carried to the settling plan's final review

## Task 1 (f489c98): see task-1-review.md, Minors 1-6 (comment wraps in liquid_state.gd:156, liquid_test_helpers.gd:244, test_static_guards.gd:292,1576; the guard's fixture sum 4 -> 2 and 2; allowed exactly _nonce -> at most; the environment pattern might add OS.get_cmdline_args/get_cmdline_user_args).

## Task 2 (b5f6868): see task-2-review.md, Minors 3, 4, 6, 7, 8 (RHO_MIN literal 2 could read LiquidTableRange.DENSITY_MIN_Q >> SETTLE_RHO_SHIFT; the N5 row's "one past" call hands 3_922_451 where the comment means f_hi 2_873_875; optimum takes w_a/w_b without the >= 0 assert comp_change has; settle_potential.gd:291 message says "positive" where 0 is admitted; the N3 equivalence sweep not kept in task-2-logs). Minors 1, 2, 5 went to carry-forward.md (Tasks 3, 18).

## Task 3 (2cdc974): see task-3-review.md. Minors 1, 2, 3, 5, 6 went to carry-forward.md (Tasks 4, 6, 7, 18); Minor 4 ruled (R181). Also: pair_out_particles_count names a break (read flight after crossing) its body does not exercise (caught only by pair_mirror_at_the_face_quantum's round trip).

## Task 4 (17bb8ad): see task-4-review.md. Minors 1 (settle_pass_cap names a break it does not catch; a case of exactly 32 particles of 16_384 q pins pairs_capped's meaning), 2 (settle_guard_closed_pass holds the per-pass guard read by the tally alone; the reviewer's scene: mercury FRAC_ONE, FRAC_ONE, 838_861 q over an empty b, pass 1 closed dcomp -2_858_730_651_648, pass 2 open dgrav -389_111_100_576_104_448), 7 (out_ten/out_one hold takes_part, the opposite of their names). Minors 3-6 to carry-forward.md.

## Task 5 (97fd237): see task-5-review.md. Minors 1-4 to carry-forward.md (Tasks 6-9) and R182; Minor 5 (test_liquid_settle.gd at 2533 lines; its Task 5 block 1440-2440 lifts out whole if a split is wanted) no action. The report's claim that cell_change's assert stops a closed-pass exchange is wrong (mutant 105 died by test equality).

## Task 6 (ca4f60a): see task-6-review.md. Minor 3 (classes_live reads the running sums; the other failure held by share_whole_amount_ties_and_classes_stand) no change; Minor 5's header phrase settle_share.gd:40-41 (the loud reading is not 'past any optimum the limits leave': the rule reads t* before the clamp) to reword. test_liquid_settle_share.gd at 1511 lines (split is the final review's). Behaviour noted before the wire-in: an excess of one particle beside a full cell is now split by a share, and under (40, 100) 30 848 q pass toward the higher pressure (e*e outweighs the pressure term): S6 and S13 as written.

## Task 7 (1947cbd): see task-7-review.md. Minor 6: settle_share.gd ends in a stray blank line; no exchange-share scene carries a solute amount (one on a giver in xshare_vertical_sorts would close it). test_liquid_settle_share.gd at 2688 lines (Task 22 may split the xshare_* tests out).

## Task 8 (31d059b): see task-8-review.md. Minor 2 (mutant 77 died on a parser error: 84 killed, 1 equivalent, 1 not run; same end state, no test owed); Minor 6 (ragged wraps stage_settle.gd:11, settle_whole.gd:49, test_liquid_settle.gd:1061, 1619; file sizes test_liquid_settle_change.gd 1473, test_liquid_settle_share.gd 2785, test_liquid_settle.gd 2767, settle_whole.gd 484 with a 190-line header); Minor 7 (sweep_runner exempts a named dgrav of 0 from its value check; the reviewer's replay found nothing behind it).

## Task 9 (874742b + fix): see task-9-review.md Minors 6-11 (sink_gain_table names an equivalent break at v == SHARE_PACE_Q; change_ceiling_refuses_a_receiver's over row pins flag 1, use _upper_reset; the holder stated twice, held by pay's asserts; _init reads no credit so an out-of-range credit on an upper non-holder is stored 0 with no stop (equivalent, say so in the Review Focus record); ragged wraps settle_pair.gd:6, settle_share.gd:6, settle_whole.gd:306; file sizes test_liquid_settle.gd 2999, test_liquid_settle_share.gd 2951, test_liquid_settle_change.gd 1516, test_liquid_settle_sink.gd 1451, settle_whole.gd 550 with a 226-line header).
- Task 10: stage_merge_split.gd is 402 lines, 169 of them header (the builder did not split it).
- Task 10 review Minor 5: N9 says the merge products are "under 2^36" and merge_product_fits is strict; POS_ONE by FRAC_ONE is exactly 2^36 but no join reaches it (an amount at a join is at most 262_143): a wording note for the design.
- Task 11: tests/integration/liquids/liquid_apply_pack.gd grew 515 to 811 lines (two forms of the walk until Task 14 folds them); re-read its size after the fold.
- Task 13 (review, re-reviews): the sink's rest phase before the tracer is made is outside H1's bare-twin identity (the start is taken at the tracer; the header says so); one comment line in `_test_gates_incomplete` runs past the file's width; REPORT.md's "Beside V0" rests 15 of the 18 `short` differences on the superset argument, 3 traced one by one; K2's n is read from the state (Task 14 confirms it at rest).

## From Task B1's review (2026-12-22)

- `tests/perf/liquids/settling/settling_probe.gd` (the options' parser, near lines 178 to 180): an argument `--boundary` with no `=` is silently ignored (the parser keeps only `--k=v`) and the run takes each set's own form; the switch is three-way since B1, so a one-line refusal of a `--boundary` argument without `=` would close it (`--boundary=` and `--boundary=maybe` are refused with status 2). The parser's behaviour predates B1 and holds for every option.

## From Task 15's review (2026-12-22, review-15-report.md), parked by R285

- Minor 4: `settling_probe.gd:414`, the PUSH line's "particles at rest read" counts before the FLUID filter (5 113 841 against the row's 5 082 754 in deep:Water). REPORT's table reads the row and is right. A change would part the probe's print from its committed logs.
- Minor 7: `settling_probe.gd` grew from 924 to 1 167 lines; the trace (512 to 590, the `traced` dictionary) and the pockets' code are a second responsibility; a `SettlingTrace` class beside `SettlingMeasure` would be better.
- Minor 8: `settling_measure.gd:674` calls the private `LiqG2p._blend` (it cannot do otherwise without touching src/): a later src task may make the blend a public static.
- Minor 9: `--trace` on a form it does not act on is a silent no-op (beside B1's bare `--boundary`).
- From Task 15's re-check (review-15-fix1-report.md), a nit: REPORT.md near line 3583, "five cells over a cell and their own largest particle" reads a little ambiguously; the definition near 3566 is right.

## From Task 16's review (2026-12-22, review-16-report.md; ruling R292)

- Minor 3: the fit test forms `FRAC_ONE - amount` in a signed word (`src/shaders/liquids/liquid_grid.glslinc:235,264`); it wraps only for an amount under -2^31 + 2^20 + 1, outside R75's range, but nothing asserts the range: the twin forms the difference in 64 bits (`src/liquids/twin/stage_buoyancy.gd:258,292`) and `LiquidStateRange` does not check amounts. Proposed remedy: an assert of R75's range where the twin's `carried_below` and `supported` read the amount; or leave the include's comment (lines 226 to 229) as the record.
- Minor 4 (there before Task 16): two branches of `LiqBuoyancy` have no name in `LiquidParticleStates.MUST_SEE`: `run`'s `term == 0` continue, and `supported`'s `rho_self == rho_amb`. Proposed: one gas minority in a medium of equal density, or one whose quotient rounds to 0. Also on Task 22's audit list.
- Minor 2 (if still there at the final review): the short comment line `// the twin's switch of` at `liquid_grid.glslinc:51`, to be re-wrapped at the include's next real change.

## From Task 16b's and 16c's reviews (2026-12-23; rulings R297, R300)

- Task 16b's M1 and M2 were fixed in Task 16c (the lower gas id in `_gas_lead`; the re-wrapped docstring line): confirmed by Task 16c's review, risk 10.
- Task 16c's M1, M2, M3 ride with Task 20 (carry-forward.md); if Task 20 does not take them they come here.
- Task 16c's ⚠️: "by nothing else" for the six other failing windowed tests rests on eight printed lines each; the apply's parity gains a tally by case in Task 17 (R294, call 5); the tick, readback, boundary and lost-read tests have none.

## From Task 17's review (2026-12-23; ruling R303)

- I1 and the three Minors are fixed in Task 17's fix round 1 (see the ledger); if a Minor is left there it comes here.
- ⚠️ A bound for a join's energy and solute sums under the size rule (amounts now up to SIZE_MAX_Q a particle, a mend joining a sliver to any partner of its key): the twin asserts each sum a word through set_particle (stage_merge_split.gd header :33 to :35, "B1, asserted by set_particle"; `_join` :316 to :318), so the twin stops loudly where the device would wrap (the reviewer wrote "wrap alike": the twin does not wrap under `-d`). No derivation of the bound from the size rule's amounts is written. Task 22 (coverage) or the final review: derive it (energy of SIZE_MAX_Q of the densest, hottest substance against 2^31) or name the state that passes it. Same class as B4's gas pocket.
- ⚠️ Which parity case fails on each mutation of the stage (the mend, the two-clause division, the credit's mean, the cap of three) is given by case names, no mutant run was made (a window would be needed). The headless pack-against-twin tests hold the law; the stage is held to the pack by the 491 cases.
- ⚠️ Whether a global (not a function) of one of Metal's function-object names is refused by the Metal driver is not measured; the guard reads function definitions.
- R301's guard reads definitions of one-word return types on one line; other forms are named in its docstring (fix round 1) and not read.

## From Task 18's review (2026-12-23; ruling R307)

- The five Minors of the review ride with Task 18's fix round 1 (the asserts, the text guard and GLSL_TAKEN, the order test's one count and the dropped descending run of one-pair phases, the record's two sentences, "share: the giver left dead" in NEVER_MET).
- A trim left available, not taken: `edge_fill_at_the_words_end` in `settle_pack_order_free` runs the stage on a scratch of zeros and of -1 beside the fresh one (about 14 s of the suite). What it holds there is the scratch's independence at the largest state (2 049 particles); the same code path is held by every other state. The controller kept it (R307).
- ⚠️ The suite's wall time is about 5 min 20 s since Task 18 (4 min 30 s before): the settle pack's four tests are about 50 s of it.
- From Task 18's fix round 1: the pack does not carry the twin's asserts of `pass_amount`, `cross` and `swap` that guard their callers (a particle passing to itself, an out particle, two keys, the mirror in the pair). The text guard of the pack cannot refuse a two-word join built from two allowed shifts. `GLSL_TAKEN` (469 names) is from the implementer's memory of GLSL 4.50, not checked against the specification's text.
- From Task 18's re-check (R308): the tally's `_tries_tie` (liquid_settle_states.gd :472-490) does not apply the pace: a vertical pair whose reaching try waits would still count the name "exchange: the two tries at one value, the count one short taken". No state does today.
- (Task 20, R318) No closed bound is derived for how far a particle's energy can drift from the ambient energy of its amount under the settle stage's shares (each share's floor moves under one quantum and keeps the total). Seen: -6 to +7 quanta in 4.8 million after the bubble's passage (1.5 parts in a million). The windowed bubble clause pins the band by replay. A question for the review: is a bound owed, or a rule for where a share's remainder goes?

## From Task 20's review and its re-check (2026-12-23; rulings R315, R318, R321, R322)

- The review's I1 and M1 to M9 are fixed in Task 20's fix round 1 (6281bd1), but for `TestLiquidProbes._fresh()`, still called across classes (it has no public name).
- (re-check, Minor) tests/integration/liquids/test_liquid_scenarios_gpu.gd :223: a comment line of 123 columns left by M5's rewrite, the lines around it ragged; re-wrap at the file's next change.
- (re-check, Minor) tests/perf/liquids/scenarios_96_twin.gd: the device-only filter matches the phrase "the readbacks that took the slow road" and not the value; exact today (one clause holds the phrase, all twelve lines read "got -1"); make it ask for "got -1" too.
- (re-check, out of scope) `SettlingScenes._registry()` is called from other classes at liquid_apply_states.gd :689, test_liquid_settle_scenes.gd :1010 and test_settling_measure.gd :522, :658, :794, :891; `LiquidSettleStates.registry_props()` has the same body and is public.
- (re-check, out of scope) test_liquid_parity_tick.gd's PASSAGE_CREDIT text does not spell out its 13 (the substeps for 65_536 at 5056 a substep, rounded up).
- (R315a, said before, kept here in one place) The device has no guard where the twin asserts on a key outside the substance table, and LiquidStateRange does not refuse such a state at upload; the readback parity's crowded fixture carries such an id (every 97th sliver, id 9 against ids 0 to 8). The way out: a refusal at upload, and the fixture's third id inside the table.
- (the review, ⚠️) The record's sentence "the judges read only that state, the world and the counts of substeps" is not exact: one clause reads the device's slow-road count, which the twin cannot give; the committed runner sets it apart by name.

## From Task 20b's review (2026-12-23; ruling R326)

- The review's Minors 1 to 3 (records: REPORT.md's "as before" on wash, the run that gives the Vulkan counts before, the `slopes` row of STAGES_REREAD.md naming `apply_best`'s callees alone) are mended in Task 20b's records commit.
- (Minor 4) tests/unit/test_liquid_settle_pack.gd :430: one blank line between two functions where the file uses two; mend at the file's next change.
- (the controller's, for the perf plan and not the review) The walks the memo does not serve are as they were: `read_key`, `first_of_key`, `is_paced`, `gain_of`, the walks that enumerate the candidates, `exchange_with`, `change_receiver`. `edge_fill_at_the_words_end` (clause 12's slowest state, 645 ms for one dispatch) does not gain from the memo, and which walks it pays in was not counted.

## Task F1 (spike 8), review of 2026-12-26: carried to F8's brief, not to the final review

- `spike-8/tools/lone_parity.gd:106` totals a missing device download as 0 differing words and prints no MISSING line. F8's boundary parity fails on a missing state.
- The header comments of `liq_flat_plan.glsl` (lines 6 to 9, 33 to 36) and `liq_flat_apply.glsl` (4 to 6) in the scratch copy describe the arm before the cures and the op word before the eighth bit. F8 writes its own headers from the law, not from these.
- `liqfall` is discriminated only by the two pour2 states (140, 150) in spike 8's set; `loudway`'s exclusion from the amounts has a count and no mutant of its own. F8's states and mutants cover both.
- A parity run that compared nothing printed "runs 0, differing words 0" (the states passed as one shell word). F8's and F9's device tests fail when the count of states or stage runs compared is 0 or below the fixture's own count.

## Task F2 (the order words and the apply), review of 2026-12-26

- The implementer's report says one mutant's run was INVALID; its summary log shows two (`m17_share_words_swapped`, `m18_seat_after_share`), both by N18's assert, both also caught by a test failing as a test. A correction of the record.
- `LiqSettleOrders.set_share` (`src/liquids/twin/settle_orders.gd:108`) takes any bits: it does not hold that the bits carry exactly one of `GIVE` and `RECV`.
- The flags' decoding in `LiqSettleApply.run` (`settle_apply.gd:148`) is held by no test, since the apply's walk leaves no trace by law (carried to F4's scratch check).
- `tests/COVERAGE.md`: the settling rows sit under "6 Reproducibility" of the exact-arithmetic part, and line 50 still says 306 tests (F10's).

## Task F3 (the delivery and the single transfers), review of 2026-12-26

- `LiqSettleDeliver.write` (`src/liquids/twin/settle_deliver.gd:206-219`) does not assert a plain share's own bound (`passes <= held`, the receiver's room), though the change's amount is asserted (212) and the tree's `LiqSettlePair.pass_amount` asserts the same quotient.
- `LiqSettleDeliver.plan` is called with seven bare literals (`settle_plan.gd:180`: `false, 0, 0, true, false, 0, false`), which no reader can check by eye; the brief's `limit` is not a parameter (dead under LZ).
- F3's mutation log holds the first pass with its survivor and no line of the survivor's kill after the test was strengthened.
- Helpers repeated between `test_liquid_settle_deliver.gd` (110-162) and `test_liquid_settle_plan.gd` (96-155).

## Task F4 (the exchange, the pace, the loud pairs, the phase), reviews of 2026-12-26

- A second exchange in one pair that is a share or a crossing with change has its amount pinned by no unit test (the hand-derived test `exchange_two_made_in_one_pair` passes whole particles in both); it was held by the scratch comparison of 600 generated pairs (`law_check/four/`), which leaves with the scratch copy.
- `phase_threads_in_any_order` fails under no mutant; the reversed and shuffled calls of the call-by-call check are no evidence of the flags' decoding (the walk is pinned by value in `phase_pair_walk_by_flags`).
- The call-by-call check has no counters for six paths (an exchange capped; a due holder that gave the share paying against a whole crosser; a holder with an order; a moving-against particle that receives or takes change; sediment counted in a loud pair; a pair of three classes); each has a hand-derived unit test.
- `settle_plan.gd:371`: `mini(v, cap)` and its `maxi(1, ...)` cannot bind (built as the spike's code has them).
- No generated pair of the sweep reaches the fourth round; the scenes `b:rise:Oil` and `w:four` do (32 and 1 times).

## Task F5 (the probe's tools and the comparer), reviews of 2026-12-26

- `run_arm.sh`: a runner job with an empty count (`w:bowl:32:72@`) or a zero count (`@0`) is not refused and runs with the default length (lines 154-160).
- The "ends still" test's FORM_TWIN case is tried at 10 and 9 ticks before the last tick, not at 11.
- H9 on the twelve `sliver` scenes and the two `eruption` scenes compares `stop` and `rest` alone (their rows carry no hash; the design's own list of fields): the controller's whole-row comparison at the record covers them (R416).

## Task F6 (the flat law wired in), reviews, fix round 1 and its re-check of 2026-12-26

Closed in fix round 1 (`3ef76bf`): review B's I1, I2, Minors 1 to 6; review A's M1 to M6, M8. Left open:

- (re-check N1) `tests/integration/liquids/liquid_apply_states.gd:172`: "The last case alone is laid here (laid_ceiling)" is stale: two more cases are laid since the fix round (`laid_lone_over`), and they are last.
- (re-check N2) `tests/COVERAGE.md:503`, the row of `width_box_with_boundary_levels_to_wall`: still "a mutant not run again under the flat law"; the fix round ran it (tick 70, 15 of 16 columns, 414 627 q, 4 above, 165 live) and the test's comment says so.
- (re-check, out of scope) first-law words left in three headers outside the lines review A named: `src/liquids/twin/settle_sink.gd:26` and `:169` ("a candidate's two classes"); `settle_pair.gd`'s header on the quiet gate ("run as a loud pair (only what lowers compression is taken)"); `settle_potential.gd`'s header ("one potential of two terms, compared in this order").
- (fix round, concern 6) no red run was made for two asserts added in the round: the tracer pool's rise of 131 072 (`twin_lone_tracer_pool_rests`) and the reversed walk's witness that four counts are above 0; the re-check names a break that would fail each, by reading.
- (review A, M7; carried to F8 and F9) comments naming removed classes in `liquid_gpu_frame.gd:312`, `liquid_readback.glslinc:237`, `liquid_settle.glslinc:4`, `liq_settle.glsl`; `liquid_settle_states.gd`'s unread `MUST_MEET`, `NEVER_MET`.
- (R427; carried to F10) three tests keep a first-law name their assertion contradicts: `settle_quarter_drop_sleeps_where_it_lies`, `width_box_bare_keeps_lump_at_front`, `twin_tracer_pool_solve_alternates_at_rest`.
- (for Task 22's audit) settle tests with no row of their own in `tests/COVERAGE.md`: `settle_sliver_row_of_eight`, `share_pace_fractions`, `sink_gain_table`, `sink_waiting_pool_is_awake`, the ten `potential_*` tests; no whole scene exercises the pressure solve's alternation (R429).
- (process) the fix round's mutant runner used the checkout's `tests/godot_safe.sh` with `--path` to the scratch copy, not the copy's own wrapper (the same file; no result affected); the seat corrected four sentences of its report by a shell script.

## Task F7 (the measuring's record), review, fix round 1 and its re-check of 2026-12-27

Closed in fix round 1 (`43fdd67`) and the controller's two sentences (`08c4ad7`): the review's I-1, I-2, M-1 to M-5; the re-check's two Minors. Left open:

- The tree's probe rows do not carry S33's two counts (`lone_splits`, `lone_flight`); they were read in a scratch copy whose probe adds them (`logs/amendment3/s33/`, its diff kept). Ruling R435: not added in F7 (the rows of record would differ in keys from `h9/`'s).
- Nothing tests the `--shuffled` switch's hand-over from `_init` to the second walk (the two static functions are tested; the hand-over is read). No runner scene but `w:four` has a unit test, and `w:four`'s `LAYER` print and its 600 ticks have none (a record scene whose truth is its hash).
- `pockets100/pockets.log`'s own H5 line reads FAIL (the bubbles at 100 ticks; the set's gates are for its 20 ticks): a record, said so in the report.
- **With the owner, not a Minor**: `pour2:wm`'s fullest cell under the flat law (1 580 945 q, 50.8 % over a cell, at tick 128; three ticks above C33's bound; the first law 15.4 %), in a set C33's gate does not read (`logs/amendment3/first_law_fullest/`).

## Task F8 (the two stages and S33 on the device, standalone), review of 2026-12-27

No fix round (R441). Open, each handed to F9 in its context unless said otherwise:

- Two comments name removed classes: `src/shaders/liquids/liquid_settle.glslinc:73` ("LiqSettleChoice's"), `tests/integration/liquids/liquid_settle_states.gd:916` ("LiquidSettlePack.CLASS_MEMO = 8, UNDER_MEMO = 9").
- `tests/perf/exact_arith/STAGES_REREAD.md`, the `liq_settle_plan.glsl` table, row `exchanges`: "no value formed from an order word is used behind them" is wider than the text (d2 was formed by a walk that tested op words); safe by the law (`op_or` sets the low eight bits alone, d1's receiver is of class down and d2 walks class up, the change's taker stands in cell a): the row should give that reason.
- `liq_settle_plan.glsl:300-308` `is_crosser` finds the crossers by `i < stopper`, which is "before the stopper in the walk" only because `liq_cell_sort` leaves every run ascending: one line naming the premise.
- The re-read record's rows that outlive F9 (`liq_merge_split`, the grid include) carry old line numbers with stated shifts: renumber.
- Nothing exercises a device plan over order words that are not 0 (the twin's `phase_stale_orders_change_nothing` has no device form): F9's requirement.
- `liquid_scenarios_gpu`'s failure line lists 8 of 22 clauses (`LISTED = 8`).
- The pure exchange's cap (`liq_settle_plan.glsl:612`, the twin's `v = maxi(1, mini(v, cap))`) cannot be reached under the law (0 of 225 cases change with it removed): the measured code's line, kept; no mutant can see it.
- No count of "an exchange capped" in the device parity's count line (the context's item 3): shown instead by the reviewer's twin run (the delivery's cap decides 10 of 225 cases) and the controller's device mutant (see the ledger).

## Task F9 (review of 2026-12-27, task-F9-review.md)

- Minor 1: tests/integration/liquids/test_liquid_parity_tick.gd, compare_fourth_round (clause 12, about line 859) runs SUBSTEP_STAGES one by one against twin_stages(); it never calls run_substeps(0, 1) on both. Optional: also run the state through run_substeps so that the recorded substep meets a fourth round.
- Minor 2: call_timing.gd was smoke-run on calm alone before the timing takes (covered by the controller's takes under load on poured, wash, fill, if they ran clean: see the ledger).
- Fix round 1's re-check (task-F9-recheck1.md), Minor 1: tests/integration/liquids/test_liquid_parity_stages.gd, clear_paths states the pairing again inline; its comment says "the pairing is LiqSettle.pairs_of's" (equivalent today; a later change of pairs_of would not move it). A cross-check against pairs_of's output would hold them together.
- Re-check Minor 2: the three clear-path counts are required only above 0; the figures 384, 11 178, 6 are printed and not pinned (the brief did not ask for it).
- Re-check Minor 3: in the wash judge, (56, 69)'s end amount and its falls at ticks without a landing request are not asserted, and "falls" are net powder differences (a gain and a loss at one hash point could mask each other); tests/perf/liquids/settling/logs/device/taskF9.md line 45's table row still reads "WASH_EDGE_POWDER derived 907_989, pinned 948_696" (history beside the corrected line 52; the constant no longer exists).
- Re-check, not checked: whether the deadclear mutant was applied in the before-state run (the scratch copy is gone); the task review's own count (0 slots on that path before the states) settles the claim independently.

## Task F10 (re-check of fix round 1, 2026-12-27)

- **N-3 (Minor, a note)**: tests/perf/liquids/settling/logs/amendment3/readings/unit_taskF10_fix1_red.log: the red run of gates_h4_tick_end_rows_read_by_set fails on the missing reader, not on each row's verdict; the green run and the code reading hold the verdicts.

## Task 21 (re-check of fix round 1, 2026-12-27)

- **N1 (Minor)**: src/cells/liquid_bridge.gd about line 174: "All are under the bound" is ambiguous now that the comment above it also speaks of C33's "the bound" (it means PORTION_MAX_Q).
- **N3 (Minor)**: the settling design's G2 (line 20) states "a cell and a particle" with no pointer to 7.4's exceptions (a closed region; C14).
- **N4 (Minor, optional)**: the settling design's line 624 (Task F10's paragraph) names the accepted limits 44 to 51 and does not mention the two told to the owner and not yet decided.
- **N5 (Minor, the report)**: task-21-report.md's fix-round part counts "four files" and leaves out the copied A3 record.
- From the task review, not taken in the round with reasons the re-check accepted: the old test names in docs/superpowers/plans/2026-12-15-*.md (a plan's record); the design's line 626 (ticks from the scene's start).
- The controller's own note: the comment above CellWorld.PORTION_MAX_Q is now about 50 lines; the final review may ask for it to be cut to the bound's statement with a pointer to liquids section 4.

## Task 22 (review of 2026-12-27, task-22-review.md)

- **M9 (Minor; left by R454)**: the probe's tracer measure has no unit test (tests/COVERAGE.md, Part C, section C10's row says so). Its per-row reading is settling_probe.gd's _tracer_rows(s, sub, kind), 15 lines of state reading; made static in SettlingMeasure it would take a unit test without touching the run loop. It moves the probe's code after the record of h9 was taken: a rerun of the sink set against the record would be owed with it.

## Task 22, the re-check of fix round 1 (2026-12-27, task-22-recheck1.md)

- N1 (the count "88 scenes" was 88 runs of 84 scenes): fixed by the controller in 40f0710 (R456).
- **N2 (Minor)**: tests/COVERAGE.md row 554 names six tick-form scenes "with no held rest in their runs" as not scanned; four of the six do fall asleep (the re-check's figures, not checked by the controller: order:fill:11/16 from tick 26 of 40, game:fill from 69 of 80, game:calm from 2 of 11, game:level from 13 of 24) and their runs end before the 20-tick hold; deep:Water and deep:Mercury never sleep in 60 ticks. The row's words are true; a longer run of the four would let the scan reach them.
- Not reconciled by the re-check: the task review's "214 compared scenes" against 202 ROW lines it counted outside run96 (it touches no figure of the round).
