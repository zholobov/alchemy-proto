# The settling plan: final whole-branch review

Range `1d1a797` .. `bd4393d` (119 commits), branch `feature/liquids`, read at the head.
Reviewer: the final reviewer (one seat, no subagents). Date: 2026-12-27.
Method: reading only. No Godot run was made and no scratch copy was built (part 6).

## 1. Verdict

**The plan may be closed after the fixes listed in part 4.** They are seven text fixes
(five comments, two of them a clause of a test's comment, and one clause of the
design), about half an hour together and one headless unit run; none changes a line of
executed code. I found no Critical and no Important finding. The flat settle law at the
head is amendment 3's S26 to S33 clause for clause, on the twin and on the device, with
the same branches on both sides; I found no division by zero, no shift of a negative
value, no product past its stated bound, no place where an amount, an energy or a
solute part is made or lost, and no read of a word another thread of the same dispatch
writes. The replaced law left no dead constant, function, file, buffer row or dispatch
entry in the tree; what it left is a handful of comments that still speak in its words.
The four helper files asked about (`settle_share.gd`, `settle_sink.gd`,
`settle_tally.gd`, `settle_delivery.gd`) are all live under the flat law.

## 2. Findings

No Critical. No Important. Six Minor.

### M1 (Minor). A comment names the removed law's use as the routine's use

- `src/liquids/liquid_math.gd:222-223` ("The settle stage orders its candidates' values
  through this (liquid settling design, S7)") and
  `src/shaders/liquids/liquid_math.glslinc:197-198` (the same sentence).
- What is wrong: S7 (the choice among valued candidates) left with the first law. At the
  head `less64` is read by the guard N5 (`liquid_settle.glslinc:170`), by the optimum's
  clamp (`:189`, `:194`) and by the exchange share's cap (`:244`); nothing compares
  candidates' values.
- How I know: `grep less64` over `src/shaders/liquids`; the twin has no caller of
  `LiquidMath.less64` (it is the reference of the GLSL routine for the exactness probe
  and `test_liquid_math.gd`).
- Fix: reword the sentence in `liquid_math.gd` now ("the settle stage's guard, its
  optimum's clamp and its exchange's cap compare through this"). The include's copy
  with the include's next real change (a change of its text moves every stage that
  includes it; a comment is not worth that).

### M2 (Minor). The settle states' comments describe what the first law did, in the present tense

- `tests/integration/liquids/liquid_settle_states.gd:455` (the state's name
  `pass_cap_forty`), `:466-480` ("it is at every pass ... every pass is closed ... the
  twenty waters, then twelve mercuries, when the pass cap of 32 ends the pair"),
  `:884-885` ("it relieves by whole moves until the pass cap").
- What is wrong: there is no pass and no pass cap in the tree (`SETTLE_PASS_CAP` is
  gone). The header (lines 11 to 23) says the states were laid for the first law and
  that what each met "left with that law", but it does not say that the comments at the
  states still give the first law's course.
- How I know: read the header and the two passages; `grep SETTLE_PASS_CAP src` is empty.
- Fix: one sentence in the header ("the comment at a state gives what the first law did
  on it, kept as the reason the state was laid; the flat law's course on it is the
  parity's count"), or re-word the two passages. The names may stay.

### M3 (Minor). The design says the order words are in no parity compare; the stage parity compares them

- `docs/superpowers/specs/2026-11-23-liquid-settling-design.md:427` (9.1's amendment of
  2026-12-26): "`LiquidState.settle_orders` ... in no hash, save, upload, download or
  parity compare".
- What is wrong: hash, save, upload and download are right (`LiquidState.STAGE_WORK`,
  `LiquidGpuFrame.non_state_rows`, `buffer_rows` leaves it out). But clause 12 of
  `tests/integration/liquids/test_liquid_parity_stages.gd` reads the device's order
  words after each plan and compares them with the twin's (`:1366-1375`, `:1614`,
  `:1649`), and writes stale ones to the device (`:1399`, `:1670`).
  `liquid_gpu_frame.gd:125-126` has it right ("the CPU writes and reads it only in the
  parity harness").
- Fix: "in no hash, save, upload or download, and in no compare of the state's rows (the
  stage parity reads the device's order words by its own reader, clause 12)".

### M4 (Minor). Branches of the flat law that nothing can reach (asked for by the brief)

By reading, not by a coverage run. None changes a result; each is a line of the measured
code kept as built (the precedent is the ruling on the pure exchange's cap).

| where | the branch | why it is never taken |
|---|---|---|
| `src/liquids/twin/settle_deliver.gd:171`, `src/shaders/liquids/liq_settle_plan.glsl:417` | `cap < 0` leaves no share | the callers pass 0 or `LiqSettleSink.share_cap` = `FRAC_ONE * g / POS_ONE` = 16 g with g at least 1 (`gain << CAP_SHIFT` on the device) |
| `src/liquids/twin/settle_deliver.gd:109`, `:173` | the parameter `change` at false | all three product calls pass true (`settle_plan.gd:276`, `:344`, `:348`); the device has no such parameter. `deliver_crossing_with_change` exercises false: a test of a switch state the product never takes |
| `src/liquids/twin/settle_plan.gd:370`, the device's same line in `exchanges()` | `maxi(1, mini(v, cap))` in a pure exchange cannot bind | parked already (F4, F8); 0 of 225 cases change with it removed |
| `src/shaders/liquids/liq_settle_plan.glsl:591` | `held_class[down] == 0` at false | a paced class is marked `used` (`:606-607`) whether or not its exchange is made, and `:542` skips a used class, so `down` is held at most once. Device only: the twin's `_hold` (`settle_plan.gd:422`) has no such test |
| `src/shaders/liquids/liq_settle_plan.glsl:716` | `n_cls >= SETTLE_CLASSES` | N17 refuses such a table at setup (`LiquidTableRange.class_fault`, both solvers) |
| `src/shaders/liquids/liquid_settle.glslinc:211` | `t == 0` in `paced_amount` | no caller hands 0 (the dead band and `v < max(2, SHARE_MIN_Q)` are before it) |
| `src/shaders/liquids/liquid_settle.glslinc:234` | `g_hi >= 0` in `xshare_amount` | the caller hands minus the magnitude of a g that is not 0 |

Fix: none owed. If the law is touched again, drop `change` on the twin and the `cap < 0`
arm on both sides, or name each as never taken in the header.

### M5 (Minor). Where the twin stops and the device does not

Not new in kind (R315a is parked); listed in one place because the brief asks for the
two sides branch for branch. Each is outside the stated ranges, on a state the bridge
cannot make:

- a key word (substance, kind, solute id) outside the table: the twin asserts
  (`LiqSettlePair.key_fits`), the device reads on; `LiquidStateRange` refuses no such
  state at upload and checks no amount, solute id or credit;
- a negative energy or solute word of a giver (N6: `settle_deliver.gd:218`);
- a fill past a signed word (N1: `LiqSettlePotential.fill_fits`);
- a stored credit outside -POS_ONE to POS_ONE at a join (`stage_merge_split.gd`,
  `_join`'s assert).

Fix: none before the plan closes. The one remedy for all four is the parked one: a
refusal at upload (`LiquidStateRange`), as its own small task.

### M6 (Minor). Two test comments name a break the test cannot catch; two comments state a fact that is no longer so

Four parked items that stand and meet the strict rule (a wrong statement); they are in
part 4 and in the table (rows 7, 17, 69, 95):

- `tests/unit/test_liquid_settle_pair.gd:378`: "or read a particle's flight after it
  crossed". Under the flat law a plan moves nothing, so no particle has crossed when
  flight is read; the test that used to catch it (`pair_mirror_at_the_face_quantum`) is
  gone.
- `tests/unit/test_liquid_settle_sink.gd:201`: "pace at >= (mercury would lose a
  quantum)". At a viscosity equal to `SHARE_PACE_Q` the paced gain is g * K / K = g: the
  break is equivalent and mercury loses nothing.
- `tests/integration/liquids/liquid_apply_states.gd:172`: "The last case alone is laid
  here (laid_ceiling)". `laid_lone_over` (`:547`) lays two more (`:542-543`), and they
  are last.
- `src/cells/liquid_bridge.gd:174`: "All are under the bound", eight lines after "the
  bound read at every tick's end is C33's". Under C33's bound (1 310 976 q) the
  sentence is false (1 580 945, 1 696 102 and 3 315 788 are above it); it means
  `PORTION_MAX_Q`.

### Notes that are not findings

- **S33 and a save.** `LiquidTwinSolver.load` does not restore `type`, `fill_all` and
  `dominant`, which S33's flight test reads at the boundary (risk 56). P6 holds all the
  same: a save is at the hash point (the bridge asserts it), the loaded solver is awake
  and runs a substep, which rebuilds stage 3's fields, before the next apply; in the run
  that was not saved and is asleep, the last substep that ran mapped the state to
  itself, so its fields are the ones a rebuild gives. The one apply that reads unbuilt
  fields is a run's first, which the record names ("refused once, pinned as built").
- **`phase_threads_in_any_order`** (parked: fails under no mutant). It is not a test
  that cannot fail: it fails on state kept between two plans, on a plan that reads
  another pair's order words, and on an apply that reads another slot's particle (a
  receiver's part formed from the giver's amount as it stands). No single-line mutant of
  the present code is of those kinds, which is the law's doing. Leave.
- **The energy drift question (R318).** No bound is owed in this plan. A share moves
  `floor(E * share / held)`, the same figure off the giver and onto the receiver, so the
  total is exact (G3) and a particle's energy per amount moves by under one quantum a
  share. A closed bound over time would need a rule for the remainder; it matters only
  if a later law reads a particle's temperature at an exact threshold. Carry it to the
  heat coupling.
- **The 214 against 202** (Task 22's re-check, not reconciled): 202 rows outside the
  96 by 72 runner and the runner's 12 scenes are 214.

## 3. Triage of the parked items

State at the head: **gone** (what it was about left the tree), **fixed**, **stands**.
"not re-read" means I took the item's own description and did not open the line.
Rows from `final-review-minors.md` unless marked `cf` (`carry-forward.md`) or `cF`
(`carry-F.md`).

| # | source | state | action | one line |
|---|---|---|---|---|
| 1 | Task 1, Minors 1 to 6 | stands (not re-read) | leave | comment wraps and a guard's wording |
| 2 | Task 2, M3 | stands | leave | `RHO_MIN := 2` typed (`settle_potential.gd:114`) |
| 3 | Task 2, M4 | fixed | | the N5 row hands 2 873 874 now |
| 4 | Task 2, M6 | stands | leave | `optimum` does not assert its weights; `weight` forms them at 0 or more |
| 5 | Task 2, M7 | stands | leave | "positive signed word" is the file's term for 0 to 2^31 - 1 (`:246`) |
| 6 | Task 2, M8 | stands | leave | a sweep's log not kept |
| 7 | Task 3 | stands | **fix** | `pair_out_particles_count` names a break it cannot catch (M6) |
| 8 | Task 4, M1 | gone | | `settle_pass_cap` |
| 9 | Task 4, M2 | gone | | `settle_guard_closed_pass` |
| 10 | Task 4, M7 | gone | | `out_ten`, `out_one` |
| 11 | Task 5, M5 and the report's claim | gone | | `test_liquid_settle.gd` is 525 lines; `cell_change` left |
| 12 | Task 6, M3 | stands | leave | `classes_live` asserts at the pair's start; no sum runs now |
| 13 | Task 6, M5 and the size | gone | | `settle_share.gd` is 42 lines, its test 181 |
| 14 | Task 7, M6 (blank line) | gone | | |
| 15 | Task 7 (no exchange share with a solute) | gone | | every share goes through `LiqSettleDeliver.write`, pinned by `write_energy_and_solutes_in_proportion` |
| 16 | Task 8, M2, M6, M7 | gone | | the first law's mutant, `settle_whole.gd`, `sweep_runner` |
| 17 | Task 9, M6 | stands | **fix** | `sink_gain_table` names an equivalent break (M6) |
| 18 | Task 9, M7 to M11 | gone | | the first law's holders, tests and files |
| 19 | Task 10 (size) | stands | leave | `stage_merge_split.gd` 436 lines, 263 of comment |
| 20 | Task 10, M5 | stands | leave | N9's "under 2^36" is true: a join's product is at most 2^34 |
| 21 | Task 11 (size) | stands | leave | `liquid_apply_pack.gd` 862 lines |
| 22 | Task 13 (four notes) | stands | leave | records |
| 23 | Task B1 | stands | leave | `--boundary` with no `=` is ignored (the parser keeps `--k=v`) |
| 24 | Task 15, M4 | stands | leave | a change would part the print from its logs |
| 25 | Task 15, M7 | stands | leave | `settling_probe.gd` 1 247 lines: a tool |
| 26 | Task 15, M8; cf :139 | stands | leave | `LiqG2p._blend` called from `settling_measure.gd:682`; with the next src task |
| 27 | Task 15, M9 | stands | leave | `--trace` a silent no-op on some forms |
| 28 | Task 15's re-check nit | stands | leave | a record's wording |
| 29 | Task 16, M3 | stands | leave | the fit test's range is asserted nowhere; with row 48's refusal at upload |
| 30 | Task 16, M4 | fixed | | stated at `liquid_particle_states.gd:96-104` (unreachable with distinct densities) |
| 31 | Task 16, M2 | gone | | the short line is not in the include |
| 32 | Task 16b, M1, M2 | fixed | | |
| 33 | Task 16c, M1 to M3 | fixed (M3 not determined) | | the two phrases are gone; the hand-laid cell not looked for |
| 34 | Task 16c, the six failing tests | gone | | 11 of 11 since Task 20 |
| 35 | Task 17, I1 and Minors | fixed | | |
| 36 | Task 17, a join's energy bound | stands | leave | the twin stops, the device would wrap; a joined particle is at most a quarter cell, so the sum is inside a cell's energy; no derivation written |
| 37 | Task 17, mutants by parity case | stands | leave | device mutants exist for the seat, the cap and the rounds (`logs/device/mutants_taskF8`, `F9`); none for the mend or the credit's mean |
| 38 | Task 17, Metal's global names | stands | leave | not measured |
| 39 | Task 17, R301's guard | stands | leave | reads one-line definitions |
| 40 | Task 18, five Minors | fixed | | |
| 41 | Task 18 (trim, wall time, the pack's asserts, `GLSL_TAKEN`, `_tries_tie`) | gone | | the pack and the fixture's tally left |
| 42 | Task 20, R318 (energy drift) | stands | leave | answered in part 2's notes |
| 43 | Task 20 (`TestLiquidProbes._fresh`) | stands | leave | called across classes (2 places) |
| 44 | Task 20 (123 columns) | stands | leave | `test_liquid_scenarios_gpu.gd:231` |
| 45 | Task 20 (the device-only filter) | stands | leave | matches the phrase, exact today |
| 46 | Task 20 (`SettlingScenes._registry`) | stands | leave | called across classes |
| 47 | Task 20 (`PASSAGE_CREDIT`'s 13) | stands | leave | |
| 48 | R315a; cf :213 | stands | leave | no refusal at upload of a key outside the table; its own task (M5) |
| 49 | Task 20, the record's sentence | stands | leave | a record |
| 50 | Task 20b, M1 to M3 | fixed | | |
| 51 | Task 20b, M4 and the memo's note | gone | | the pack's test left |
| 52 | Task F1 (four items) | fixed | | F8's parity fails on a missing state and on a count at 0 |
| 53 | Task F2, the record's count | stands | leave | a record |
| 54 | Task F2, `set_share` | stands | leave | asserts "neither GIVE nor RECV yet" only; its two calls are in `LiqSettleDeliver.write` |
| 55 | Task F2, the flags' decoding | fixed | | `phase_pair_walk_by_flags` |
| 56 | Task F2, `COVERAGE.md` | fixed | | "306 tests" is gone; the settling rows are Part C |
| 57 | Task F3, `write`'s plain share | stands | leave | asserts at `:207`, `:214`, `:218` only; the bound is `plan`'s construction |
| 58 | Task F3, bare literals | stands | leave | `settle_plan.gd:276`, `:344`, `:348` |
| 59 | Task F3, the mutation log | stands | leave | a record |
| 60 | Task F3, repeated helpers | stands | leave | |
| 61 | Task F4, a second exchange that is a share | stands | leave | no hand pin; held device against twin on the sweep's pairs and by H9 |
| 62 | Task F4, `phase_threads_in_any_order` | stands | leave | part 2's notes |
| 63 | Task F4, six paths without a counter | stands | leave | each has a unit test |
| 64 | Task F4 and F8, the pure exchange's cap | stands | leave | M4 |
| 65 | Task F4, the fourth round | fixed | | `SWEEP_SEEDS` reach it; clause 12 requires `round4` above 0 |
| 66 | Task F5, `run_arm.sh` | stands (not re-read) | leave | a tool |
| 67 | Task F5, "ends still" at 11 | stands (not re-read) | leave | |
| 68 | Task F5, H9 on sliver and eruption | stands | leave | R416 covers |
| 69 | Task F6, re-check N1 | stands | **fix** | `liquid_apply_states.gd:172` (M6) |
| 70 | Task F6, re-check N2 | fixed | | the row gives the run (`COVERAGE.md:678`) |
| 71 | Task F6, three headers | stands | leave | "a candidate's two classes" is a word; the other two sentences are true of the flat law |
| 72 | Task F6, no red run for two asserts | stands | leave | a record |
| 73 | Task F6, M7 and `MUST_MEET` | fixed | | no `LiquidSettlePack` or `LiqSettleChoice` under `src`; the constants are gone |
| 74 | Task F6, R427 | fixed | | the three tests are renamed |
| 75 | Task F6, for Task 22's audit | fixed | | each named test has its row; the alternation scan is in |
| 76 | Task F6, process | stands | leave | a record |
| 77 | Task F7, S33's counts | stands | leave | R435 |
| 78 | Task F7, `--shuffled`'s hand-over | stands | leave | |
| 79 | Task F7, `pockets100` | stands | leave | a record |
| 80 | Task F7, `pour2:wm` | fixed | | decided by the owner; the gate is `H4_POUR2_WM_MOST_Q` |
| 81 | Task F8, two comments | fixed | | |
| 82 | Task F8, the re-read row `exchanges` | not determined | | a record |
| 83 | Task F8, `is_crosser`'s premise | fixed | | `liq_settle_plan.glsl:328-332` |
| 84 | Task F8, the re-read's line numbers | not determined | | a record |
| 85 | Task F8, stale order words on the device | fixed | | clause 12's stale runs |
| 86 | Task F8, `LISTED = 8` | stands | leave | |
| 87 | Task F8, "an exchange capped" | fixed | | the device mutant `nocap` fails clause 12 |
| 88 | Task F9, M1 | stands | leave | `compare_fourth_round` runs the stages one by one |
| 89 | Task F9, M2 | stands | leave | a record |
| 90 | Task F9 re-check, M1 | stands | leave | `clear_paths` restates the pairing |
| 91 | Task F9 re-check, M2 | stands | leave | three counts printed, not pinned |
| 92 | Task F9 re-check, M3 | stands | leave | the wash judge; `taskF9.md:45` |
| 93 | Task F9 re-check, not checked | stands | leave | a record |
| 94 | Task F10, N-3 | stands | leave | a record |
| 95 | Task 21, N1 | stands | **fix** | `liquid_bridge.gd:174` (M6) |
| 96 | Task 21, N3 | stands | leave | G2 has no pointer to 7.4; the exception is stated where the law is |
| 97 | Task 21, N4 | stands | leave | line 624 is true as written; section 11 and C39 name the two undecided |
| 98 | Task 21, N5 and the two not taken | stands | leave | records |
| 99 | Task 21, `PORTION_MAX_Q`'s comment | stands | leave | long, not wrong |
| 100 | Task 22, M9 | stands | leave | R454: moving the code owes a rerun of the sink set |
| 101 | Task 22 re-check, N1 | fixed | | `40f0710` |
| 102 | Task 22 re-check, N2 | stands | leave | the row's words are true |
| 103 | Task 22 re-check, 214 and 202 | stands | leave | part 2's notes |
| 104 | cf :73 | stands | leave | the probe's restated blend |
| 105 | cf :77 (a) | stands | leave | `stage_jacobi.gd` reads `p_air[n]` for a FLUID side too: a read |
| 106 | cf :77 (b) | stands (not re-read) | leave | `_press` restates a loop |
| 107 | cf :77 (c) | stands | leave | `INV_RHO_MIN := 1024` typed (`stage_density.gd:162`) |
| 108 | cf :86 | stands | leave | `slab_density_fits` takes 0 |
| 109 | cf :91 | stands | leave | `test_liquid_state.gd` 2 364 lines: a split is owed by size, not before the close |
| 110 | cf :105 | stands (not re-read) | leave | three test notes |
| 111 | cf :109 | stands | leave | `test_liquid_probes.gd:475` is a pin's provenance; the second phrase is gone |
| 112 | cf :112 | stands | leave | a record |
| 113 | cf :120 | stands | leave | the file has lines of 99 to 121 columns |
| 114 | cf :188-192 | gone | | the pack left |
| 115 | cF (whole file) | fixed | | it names no item for the final review; those it hands to F8, F9, F10 and Task 22 that I looked for are done (the comments, `MUST_MEET`, each include section has a reader, the renames, the apply clears six words, row 285) |

Counts over 115 rows: **gone 14, fixed 22, stands 77, not determined 2. Of the 77 that
stand, 4 to fix before the plan closes** (rows 7, 17, 69, 95).

## 4. The list to fix before the plan closes

In order. All are text; one headless unit run after them (through `tests/godot_safe.sh`).
Items 1, 5, 6 and 7 are the four parked ones; 2, 3 and 4 are this review's M1, M3, M2.

1. `src/cells/liquid_bridge.gd:174`: "All are under the bound" to "All are under
   `PORTION_MAX_Q`". Three words.
2. `src/liquids/liquid_math.gd:222-223`: `less64`'s last sentence (M1). One sentence.
3. `docs/superpowers/specs/2026-11-23-liquid-settling-design.md:427`: "or parity
   compare" (M3). One clause.
4. `tests/integration/liquids/liquid_settle_states.gd`, the header: one sentence saying
   that the comment at a state gives the first law's course (M2). One sentence.
5. `tests/integration/liquids/liquid_apply_states.gd:172`: "The last case alone" to
   "Three cases are laid here (laid_ceiling and laid_lone_over's two)". One sentence.
6. `tests/unit/test_liquid_settle_pair.gd:378`: drop "or read a particle's flight after
   it crossed". One clause.
7. `tests/unit/test_liquid_settle_sink.gd:201`: drop "pace at >= (mercury would lose a
   quantum)", or say it is equivalent. One clause.

Not on the list, and why: the never-taken branches of M4 (measured code, kept by an
earlier ruling; dropping the device's needs a window); the refusal at upload of M5 (its
own task); the include's copy of M1's sentence (with the include's next change).

## 5. What I checked and found right, by the seven points

**1. The settle stage against amendment 3.** Read whole: the amendment (sections 1 to
14); the twin's `stage_settle.gd`, `settle_plan.gd`, `settle_deliver.gd`,
`settle_delivery.gd`, `settle_orders.gd`, `settle_apply.gd`, `settle_pair.gd`,
`settle_potential.gd`, `settle_share.gd`, `settle_sink.gd`, `settle_tally.gd`; the
device's `liq_settle_plan.glsl` (878 lines), `liq_settle_apply.glsl`,
`liquid_settle.glslinc`, `liquid_math.glslinc`; S33 in `stage_merge_split.gd` and
`liq_merge_split.glsl:600-785`.
- Law: S26 (four phases, plan then apply, the order words, the clears), S27, S28 (the
  prefix, the stopper, the receiver the smallest of the key under the ceiling, the
  crossing with change and its floor), S29 (the closed form, four rounds, the pure
  exchange's dead band, pace and cap), S30 (upper, holder, due, PAY's three cases, the
  cap of 16 g), S31's three clauses, S32, S33 and N17: each found on both sides with the
  same conditions in the same order. Where the two sides are written differently I
  checked that they are equal: the device's `pure` against the twin's empty crosser
  lists; the device's one walk for the free amounts against `_free_amounts`; `gain_of`
  on running sums against the sums at the pair's start; `is_crosser`'s re-walk against
  the twin's list; the device's clears by owning invocation against `fill(0)`; S33's
  count in two parts against the twin's serial walk.
- Integer safety: the guard (under 2^40), the slope (under 2^53), the optimum's clamp
  before its division by 4, the gravity quotient's divisor (at least 8), the exchange
  share, the sink gain (under 2^34), the pace (under 2^38), the share's parts
  (`mul_div_u` with held above 0 and share at most held), the seat's divisor (above 0).
  No division by zero; no shift of a signed negative; `share_cap` is never 0.
- Conservation: a share's three parts are written once and read by giver and receiver;
  a giver that gives its whole amount gives its whole energy and solutes; in a crossing
  with change the stopper gives `held - rest` and crosses with `rest`.
- Order-freedom: a plan reads its two cells' particles, stage 3's fields, `p` and the
  table, and writes its two cells' order words; an apply reads and writes its own slot
  and particle. The pairs of a phase share no cell.

**2. What the replaced law left.** Constants of `liquid_constants.gd`: none left from
the first law (`SETTLE_PASS_CAP` and `DENSITY_STIFFNESS_Q` are gone). Functions: every
static and member function of the eleven settle twin files has a caller under `src`
(listed by a scan; the first law's valuation, `comp_change`, `cell_change`, `transfer`,
left). `LiquidMath.less64`, `sub64` and `mul64_32` have no twin caller and are live as
the references of the GLSL routines the flat plan uses. Files: `liq_settle.glsl`,
`settle_whole.gd`, `liquid_settle_pack.gd` and their tests are gone. Buffer rows: no
`settle_work`; `settle_orders` is the one row. Dispatch entries: `liq_settle_plan_<n>`,
`liq_settle_apply_<n>`, `liq_settle_flat_<n>`, `liq_settle_flat` and nothing of the old
stage. Include sections: each of `LIQUID_SETTLE_WORDS`, `_CLASSES`, `_LAW` and
`LIQUID_GRID_FLIGHT` has a reader. The four files asked about are live:
`settle_share.gd` (`paces`, `paced_amount`: the plan), `settle_sink.gd` (`gain_of`,
`share_cap`: the plan; `credit_fits`, `merge_product_fits`: the join),
`settle_tally.gd` (the solver, the stage, the plan, `LiqMergeSplit.run`),
`settle_delivery.gd` (the delivery's record, the plan and `write`). Comments: M1, M2.

**3. The other stages and the seams.** Read and compared, twin against device, whole:
stage 7 (`stage_divergence.gd`, `liq_divergence.glsl`: the divergence alone); stage 13b
(`stage_buoyancy.gd`, `liq_g2p.glsl` part 1: gas alone, the fit test, the clamp);
`stage_mass.gd` (S25's slab bank); `stage_density.gd` against `liq_normalise.glsl`
part 1 (the slabs' density, the mass, `rho`, `inv_rho`, the type, `p_air`);
`stage_gradient.gd` against `liq_gradient.glsl`; the join, the mend and S33 of
`liq_merge_split.glsl` against the twin (the device's two scans equal the twin's
repeated search: a partner once refused stays refused, since amounts only grow and
particles only die); the flag's rule of `stage_jacobi.gd` against
`liq_jacobi.glsl:150-227` (remedy A). The credit word: 0 at spawn and spigot, copied by
a split, the amount-weighted mean at a join, in `MOTION_WORD_MASK` (0x707F), saved and
hashed with the particle buffer. The order words: 6 a slot, 0 at setup, in
`STAGE_WORK`, a non-state row on the device, outside hash, save, upload and download;
0 behind every phase on both sides, so nothing stale survives a compaction or a grown
`live`. `src/cells` (`liquid_bridge.gd`, `cell_tick.gd`): the range changes comments
only.

**4. Triage.** Part 3.

**5. Tests sampled.** Fourteen rows, each test read in its body; all compare a whole
expected row (`got == expected`). The single-line break each would catch:

| test | a break it catches |
|---|---|
| `deliver_prefix_on_both_sides_of_target` | `<` for `<=` in the prefix; a walk past the stopper |
| `deliver_receiver_is_smallest_of_the_key` | the key test dropped; the last on a tie; a receiver at the ceiling |
| `deliver_crossing_with_change` | no change formed; the taker of another key or past the ceiling |
| `write_energy_and_solutes_in_proportion` | a part formed over the receiver's amount; a solute part dropped |
| `plan_worked_change` | the share not paced; the sums left as they were |
| `plan_dead_band_at_1023_and_1024` | the band tested with `<=`, or after the pace |
| `plan_loud_fall_asks_gravity` | `liqfall` dropped; asked in a horizontal pair or under a closed guard |
| `exchange_equal_in_four_rounds` | `SETTLE_ROUNDS` at 3 |
| `exchange_two_shares_capped` | the cap left out of a paced share |
| `pace_giver_pays_only_against_a_whole_crosser` | every due giver pays; the stopper counted as a crosser |
| `pace_who_pays_even_and_odd_row` | the gain taken from every payer, or from none |
| `apply_steps_in_order` | the share added before the seat reads the amount; the payment of a crossing giver dropped |
| `apply_cross_mirrors_by_cell_parity_and_phase` | the face at c + 1 whatever the phase; the mirror one quantum off |
| `lone_refused_under_two_slivers`, `lone_refused_at_merge_above`, `lone_inside_the_cap_of_three` (S33) | the bound at one sliver or strict; the count reaching `MERGE_ABOVE`; S33 outside the cap's count |

On the device, clause 12 of `test_liquid_parity_stages.gd` fails under the mutants
`noseat`, `nocap` and `rounds3` (`tests/perf/liquids/settling/logs/device/mutants_taskF8/`,
each log's `[FAIL] liquid_parity_stages` line). No sampled test passes with its law
broken. Two others name a break they cannot catch (M6).

**6. The project's rules.** `@warning_ignore`: only in `src/main.gd` (untouched by the
range) and in the guard's own text. Float: none in the settle twin files or the settle
shaders; `test_static_guards.gd` walks `src/liquids/` and `src/liquids/twin/` whole, so
the settle stage is inside it, and the SPIR-V float guard walks the liquids shader
directory. One class a file: every file under `src/liquids` and its `twin` has one
`class_name`. Entry guard: `test_entry_guard.gd` walks `tests/` and `tools/` by
directory, so the plan's probes are inside it with no list to miss. Records: no `.gd`,
`.glsl`, `.tscn` or `.import` under `tests/perf/liquids/settling/logs`; `.gdignore` at
`settling/diagnosis/` and `settling_spikes/`. The three largest product files the plan
made or grew: `src/shaders/liquids/liq_settle_plan.glsl` (878 lines, new, about 690 of
code), `src/shaders/liquids/liq_merge_split.glsl` (785, grew by about 280 net; 496 of
comment), `src/liquids/twin/settle_plan.gd` (451, new; 208 of comment). A split can
wait for all three: each has one responsibility (a pair's plan; the boundary's size
walk; a pair's plan on the twin, already parted from the delivery and the pair), and a
shader's parts cannot be shared with another reader. The larger files the plan only
touched (`liquid_bridge.gd` 1 782, `liquid_gpu_frame.gd` 1 410, `liquid_gpu_solver.gd`
1 385) grew by comments. Among tests `test_liquid_state.gd` (2 364) is the one whose
split is owed (row 109).

**7. Designs against code.** Twelve statements of the dated "as built" paragraphs:

| statement | check | |
|---|---|---|
| 9.1: 7 dispatches a phase, 28 a substep | `liquid_dispatch_plan.gd`: 5 of the cell lists, the plan, the apply; `liq_settle_flat` | right |
| 9.1: `liq_settle.glsl` and its working buffer left the tree | no file; `settle_work` only in a dated note | right |
| 9.1: `settle_orders`, six words a slot, zero at setup, a row of `non_state_rows`, named in `STAGE_WORK` | `liquid_gpu_frame.gd:549`, `liquid_state.gd` | right |
| 9.1: in no hash, save, upload, download or parity compare | clause 12 compares them | **not exact (M3)** |
| 9.1: no variant compile; `liq_merge_split` takes S33 | no `MS_LONE` under `src`; `lone_divides` in the one text | right |
| amendment 3, 6.1: `SETTLE_ROUNDS` 4, `SETTLE_CLASSES` 24 | `liquid_constants.gd`, `liquid_settle.glslinc` | right |
| amendment 3, 7: the plan keeps marks in the op word's upper bits, the apply masks them | class index from bit 8, `OP_OUT` 65 536; `OP_FLAGS` 255 | right |
| amendment 3, 8.1 (R417): `still_from <= ticks_run - 1 - 10` | `settling_gates.gd:259`, `C31_QUIET` 10, `last_tick` | right |
| amendment 3, 8.3 (R444): a gate on two-liquid pours at 1 580 945 q | `H4_POUR2_WM_MOST_Q`, `H4_TICK_END_SETS` | right |
| N17: a table of more classes is refused at setup | `LiquidTableRange.class_fault`, both solvers' setup | right |
| 9.1 (2026-12-27): the flag judged over the whole solve | `stage_jacobi.gd`'s `_sweep`, `liq_jacobi.glsl`'s `compared`; 40 sweeps | right |
| 9.1, 9.3: word 14 the credit, 0 at spawn and spigot, a store that differs sets the flag | `W_SINK_CREDIT` 14; bit 14 in `MOTION_WORD_MASK` | right |

### What I did not check

- **Nothing was run.** The suite's state at the head (1 062 tests by
  `tests/COVERAGE.md:56`) and the windowed runner's 11 of 11 are the ledger's and the
  controller's gate, not mine. No mutation was run by me; which branches no fixture
  reaches is by reading, not by a coverage run.
- Windowed parity (not allowed to me).
- Of the stages amendment 1 changed, not compared side by side: `stage_p2g.gd` against
  `liq_p2g.glsl` (the condensed sums, the resting amount), `liq_jacobi.glsl:1-150` (the
  pressing cell's terms; I read the flag's rule), `liq_clear.glsl`, the merge of a
  crowded cell (`merge_run` against `_merge`), the compaction.
- `liquid_gpu_solver.gd` and `liquid_gpu_frame.gd` beyond the settle rows, the bindings'
  names and the setup refusal.
- Amendment 1's design (S19 to S25) as text: I took its laws from the code's headers.
- The parked items marked "not re-read" or "not determined" in part 3 (8 rows).
- Not mine and not read: the records as text, performance, the known limits, the
  liquids plan's remaining tasks.

## 6. Runs made

None. No scratch copy was made, no Godot process was started, no process was signalled,
and the hook refused no command. The checkout is as it was but for this file
(`git status`: ` M project.godot`, the owner's line, untouched).

## 7. Second pass (the stages amendment 1 changed)

Asked by the controller after the first report: the stages of the range that parts 1 to
6 did not compare side by side, and amendment 1's design as text. Same rules, same
method (reading; no run). Parts 1 to 6 stand as written but for the verdict's count and
the list, restated at the end of this part.

How the scope was fixed: I listed every file under `src` in which the range changes a
line that is not a comment (`git diff 1d1a797 bd4393d`, comment and blank lines taken
out). There are 44. With this pass every one of them has been read at the head on both
sides. The 27 files the range touches by comments alone (among them the three
compaction shaders, `liq_merge_scatter`, `liq_merge_escaped`, `liq_spawn`,
`liq_spigot`, `liq_apply`, `liq_advect`, `liq_viscosity`, `liquid_gpu_solver.gd`, and
`src/cells`) have no code of the plan's to compare; their changed lines are the
include-hash lines and comments.

### 7.1 Verdict

**Unchanged: the plan may be closed after the fixes of the list.** The second pass
found no Critical and no Important finding, and two Minor ones. The list grows from
seven items to eight (one dated sentence in amendment 1's design).

### 7.2 Findings

No Critical. No Important. Two Minor (M7, M8).

#### M7 (Minor). One guard the device has and the twin does not, in the slabs' density

- `src/shaders/liquids/liq_normalise.glsl:192`: `if (total <= 0) { return 0u; }` in
  `slabs_density`. The twin has no such return: it asserts that the slabs sum to the
  cell's liquid fill (`src/liquids/twin/stage_density.gd:227`, N15: "was the bank
  cleared by stage 1 and laid by this substep's stage 3b?").
- What it is: the function is called only for `liquid > 0`, and stage 3b of the same
  substep lays every liquid and sediment particle's amount into one entry of the bank,
  so the total is the fill and above 0. The branch is never taken in the substep; it is
  the device's form of a division's guard. Of M5's kind (the twin stops, the device goes
  on), on a state no substep makes.
- How I know: `p2g` part 1 (`mass_of`) adds each amount to exactly one entry;
  `liq_clear` zeroes the bank; nothing else writes it.
- Fix: none owed. It belongs in M4's table as an eighth row.

#### M8 (Minor). Amendment 1's design does not say that it is built

- `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md:271` ("The
  plan's GPU phase has not begun. Its Task 16 ... takes these laws with them"), `:272`
  ("Every replay figure moves; Task 14 has not pinned any yet"), section 9's first
  paragraph ("Task 14's working tree is wired and measured but not pinned or
  committed"), and the status line (`:3`), which ends at the approval.
- What is wrong: each was true on 2026-12-14 and none is true at the head: S19 to S25
  are the twin's and the device's (Tasks 16, 16b, 16c; the windowed runner 11 of 11).
  The document has three dated paragraphs (`:240`, `:259`, `:343`) and none of them
  says so. The settling design's 9.1 does (its paragraph of 2026-12-27), and amendment
  3's status line carries "Built" for its own laws; amendment 1's reader is not sent
  there.
- How I know: `grep` of the document for "Task 16", "Phase C", the three commits and
  any date after the approval.
- Fix: one dated sentence under section 7 (or in the status line): the laws are on the
  twin since Task 14 and on the device since Tasks 16, 16b and 16c, with a pointer to
  the settling design's 9.1 note of 2026-12-27.

### 7.3 What I read and found right, by the six points

**1. Stage 2: `stage_p2g.gd` against `liq_p2g.glsl` part 0.** The range adds three
sums and moves one line. Both sides: every live particle adds its amount to
`cell_amount_all` and to `cell_sub_amount` at its substance; a particle that is not gas
adds it to `cell_amount_liquid` and to `cell_sub_condensed` (S19), and, when both
velocity words are inside `QUIET_SPEED_Q` in magnitude, to `rest_liquid` (S21). The
velocity words are the particle's own, unchanged, on both sides. The twin's
`absi(v) < Q` and the device's `v > -Q && v < Q` agree for every word, -2^31 included
(both false). Integer safety: one-word sums of amounts, each at most the cell's amount
sum (N1's premise; the twin asserts the store, the device adds). Conservation: the three
sums are views of the same amounts; nothing is written to a particle. Order-freedom:
atomic adds only. The shader's own `QUIET_SPEED_Q` (16 384) equals the constant.
Part 1 (`mass_of`, read in the first pass against `stage_mass.gd`) again: the predicate
is evaluated before the kind on both sides; a gas particle's product goes to the mass
words, a liquid's amount to one entry of the bank.

**2. Stage 8, the pressing cell's terms: `stage_jacobi.gd` (`terms`, `_sweep`) against
`liq_jacobi.glsl` (`gather`, `sweep`, `copy_back`), and stage 9 with it.** A WALL side
or a side outside the grid adds nothing; an AIR side weighs the cell's own `inv_rho`
against `p_air[n]` (S22: 0 unless it presses); a FLUID side weighs the neighbour's
`inv_rho` when it is below, the mean when it is in the row, the cell's own when it is
above (S24), against the sweep's source pressure. Both sides, line for line; the face
between an upper and a lower FLUID cell gets the lower cell's weight from both cells'
equations and in stage 9's loss (`stage_gradient.gd`, `liq_gradient.glsl`), as S24
asks ("the same value in both"). Integer safety: the mean is formed unsigned on the
device and by a 64-bit sum on the twin, equal for weights of 0 or more; the weight sum
is a signed word by N14 (four weights under 2^29; the twin asserts it); each product is
two words; the settle band's gap is formed unsigned on the device and in 64 bits on the
twin, equal. The dispatch rows (`LiquidDispatchPlan.jacobi_rows`): part 0 for the first
sweep, part 2 (compared with the value overwritten) for the later ones, the two buffers
exchanged on odd sweeps, part 1 (the copy back, compared) once on an odd count: the
twin's `against_over` and `against_cur`. Order-freedom: a sweep reads the source and
writes its own cell of the target; the flag is an atomic OR.

**3. Stage 1: `stage_clear.gd` against `liq_clear.glsl`.** The plan added six arrays
to the state (`liquid_state.gd`'s diff). Three are sums and are cleared in stage 1 on
both sides, in the same stage: `cell_sub_condensed`, `rest_liquid`,
`cell_slab_amount`. `p_air` is cleared on neither: stage 3c stores it for every cell
every substep on both sides (the twin's second loop; the device's `p_air[c] =` at the
end of `density`), so no word of it outlives a substep. `slab_order` is the table's,
formed once in `set_substance_table` (densest first, the lower id first on a tie, by a
stable insertion) and uploaded as a row; `LiquidStateRange` refuses an id outside the
table. `settle_orders` is the settle plan's to clear (first pass). The device's type
test for the cell below reads `fill_all` and the obstacle (`type_of`), not `type[]`,
which other threads of the same dispatch are writing: order-free, and equal to the
twin's read of the stored type.

**4. The crowded cell's merge and the compaction.** The range changes no code line of
`merge_run`, of the twin's `_merge` and `_lowest_pair`, of `stage_compact.gd`,
`stage_merge.gd`, or of the three compaction shaders and the two merge shaders (they
change by include-hash lines). What the range does change under them is the join, read
in the first pass: the credit is the amount-weighted mean on both sides, by the same
two-word product and division as the position and velocity words. The walk's order is
the same on both sides: the mend, the count (with the least amount taken after the
mend), the merge above `MERGE_ABOVE`, the count again, the divisions. A compaction
moves all sixteen words of a slot on both sides (`liq_compact_scatter.glsl:88-89`,
`:110-111`; `LiqCompact`'s `WORDS`), so the credit goes with its particle; a division
copies every word and halves the summed ones, so the credit is copied; a spawned and a
spigot particle are written whole from words of 0. The order words are not moved by a
compaction on either side and need not be: every word of them is 0 at a boundary.

**5. `liquid_gpu_frame.gd` and `liquid_gpu_solver.gd`.** The solver changes by
comments alone. The frame gains five state rows and one non-state row and renames one
word of the push block:

| row | words | written by | read by |
|---|---|---|---|
| `cell_sub_condensed` | cells by `sub_cap` | `liq_clear`, `liq_p2g` | `liq_normalise` part 0 (the ranking) |
| `rest_liquid` | cells | `liq_clear`, `liq_p2g` | `liq_normalise` part 1 (`air_pressure`) |
| `cell_slab_amount` | cells by `sub_cap` | `liq_clear`, `liq_p2g` part 1 | `liq_normalise` part 1 (`slabs_density`) |
| `p_air` | cells | `liq_normalise` part 1 | `liq_jacobi`, `liq_gradient` |
| `slab_order` | `sub_cap` | the upload (the state's array) | `liq_normalise` part 1 |
| `settle_orders` | 6 a slot | `liq_settle_plan`, `liq_settle_apply` | the same two |

Each row has the twin array's name and size and a writer and a reader on both sides;
none is left that nothing reads. The push block's word 12 is `reserved_12`, 0, read by
no stage: it held the density correction's constant and is kept so that the block's 32
words keep their places; the include (`liquid_grid.glslinc:46`, `:69`), the frame
(`:69-76`, `:371`) and a unit test (`test_liquid_gpu_frame.gd:378`) all say so. No
readback word was added: `liquid_readback.glslinc` gains only `same_key` under its own
section, which `liq_merge_split.glsl` reads. The support predicate and the flight test
of `liquid_grid.glslinc` (`dominant_of`, `is_majority`, `carried_below`, `supported`,
`rests_in_medium`, `in_flight`) against `LiqBuoyancy` and `LiqSettlePair.in_flight`:
equal clause for clause, the fit test `fill_all <= FRAC_ONE - amount` on both.

**6. Amendment 1's design as text.** Each law and bound read in its own paragraph
(5.1 to 5.5, 6.2) and held against the twin. Amendment 3 replaces none of them ("S19
to S25 are outside the stage", its line 334); S23 is withdrawn in the document itself
and has no code (no `AIR_WEIGHT_MAX_Q`); there is no N12.

| law or bound | the twin's code | |
|---|---|---|
| S19 the leading substance is condensed where the cell holds any | `LiqNormalise.run`: ranks `cell_sub_condensed` where `cell_amount_liquid > 0`, else `cell_sub_amount`; strict `>` gives the lower id on a tie; 0 where empty | right |
| S20 a field at rest changes no particle by its change | `LiqG2p.field_at_rest` (four samples under `REST_SPEED_Q`), then the saved samples read as the new: the FLIP term is 0; the rest rule and the cap after it | right |
| S21 the resting amount | `LiqP2g.run` (point 1 above) | right |
| S22 a borne AIR cell with liquid at rest presses | `LiqDensity.air_pressure`: AIR, `rest > 0`, `inv > 0`, the cell below outside the grid, an obstacle or FLUID; `rest_weight / inv`; read by stage 8's AIR side and stage 9's non-FLUID side | right |
| S24 a vertical face between two FLUID cells weighs by the lower cell | `LiqJacobi.terms`, `LiqGradient._loss` (point 2 above) | right |
| S25 the slabs, their order, the density, the mass | `LiqMass.run` (held: its own slab; not held: the leader's), `slab_order`, `LiqDensity.rho_liquid` (the floored squares' difference), `total * rho_liquid` added to the gas's products | right |
| N10 | `rest_fits`, asserted where an AIR cell's value is read | right |
| N11 | `air_pressure_fits` against `AIR_PRESSURE_MAX` = 209 663; `INV_RHO_MIN` 1 024 = 2^36 / 2^26 | right |
| N13 | `pressing_fits` at every AIR side (weight under 2^29, `p_air` under 2^18) | right |
| N14 | `weight_sum_fits` | right |
| N15 | `slab_total_fits`, `slab_height_fits`, `slab_weight_fits`, `slab_density_fits`, `slab_sum_fits`, `rho_liquid_fits`, each where the value is formed | right |

No clause without code; no branch the law does not have. On the device the same
arithmetic by `udiv64_32`, `mul_shr`, `mul64`, `add64` and `shr64`, each inside its
routine's range: `below >> 12` is under `total` for the 64-by-32 division; `ht * ht` is
at most 2^40; a density by a weight is under 2^46; `rest * GRAVITY_SUBSTEP_Q` is a
positive word and its high word after the shift (under 2^15) is under the divisor 2^19.

Statements of fact. The document has three dated paragraphs; I took what they and the
undated section 7 and 8.9 state as figures, and worked each from the code's formula:

| statement | check | |
|---|---|---|
| 6.1: none of the constants is added; `REST_SPEED_Q` 655, `QUIET_SPEED_Q` 16 384, `GRAVITY_SUBSTEP_Q` 3 276, `INV_RHO_SHIFT` 16, `FLUID_FILL_Q` 524 288, `FRAC_SHIFT` 20 | `liquid_constants.gd`, `fixed_math.gd` | right |
| N11: at most 214 695 526, `p_a` at most 209 663 | 524 287 * 3 276 >> 3 = 214 695 526; over 1 024 is 209 663 | right |
| 8.9, S22: water at a quarter of a cell reads 1 638, at `FLUID_FILL_Q - 1` 3 275 | `rest_weight` over water's `inv_rho` 65 536: 107 347 968 / 65 536 = 1 638; 214 695 526 / 65 536 = 3 275 | right |
| 8.9, S25: an eighth of mercury under water reads 1 253 376 | `rho_liquid`: w = 16 384 and 1 032 192; (14 155 776 * 16 384 + 1 048 576 * 1 032 192) >> 20 | right |
| 8.9, S20: 1 000, 100, 40 gives 1 012 in force and 955 under S20; 5.7: mercury's `inv_rho` 4 854 | `_blend` with 19 / 20; 2^36 / 14 155 776 | right |
| 259 (2026-12-27): 1 q of density 132 under 524 288 q of 131 reads 131 and stores `rho` 129 | `rho_liquid` gives w = 0 and 2^20, so 131; mass 68 681 859, m 65, 65 * 2^20 / 524 289 = 129 | right |
| 240 (2026-12-27): the unit test `settle_deep_column_creep_sleeps`, 8 by 44, 116 cells in rows 8 to 42 | `tests/unit/test_liquid_settle_scenes.gd:846-860` | right |
| 7: a buffer formed once with the table, `density_q` falling, the id rising on a tie | `LiquidState.set_substance_table` | right |
| 7: `rest_liquid`, `p_a` and the slab sums are derived each substep; the hash and the save unchanged in form | cleared or stored whole each substep; `state_hash` walks the particles, `p` and the spigot | right |
| 7: the plan's GPU phase has not begun | the device runs S19 to S25 | **not so at the head (M8)** |

Also settled by this pass: row 33 of part 3 (Task 16c's M3, "not determined" in the
first pass) is fixed: `tests/integration/liquids/liquid_parity_scenes.gd:735-742` lays
by hand a FLUID cell over a pressing AIR cell, (12, 8) over (12, 9). The counts of
part 3 do not move (the row was counted fixed).

Branches of these stages that I think no fixture reaches: M7's guard alone. The
clause `inv <= 0` of S22 is the law's and is reachable (an AIR cell whose mass sum is
under a quantum of mass, for example under 8 005 q of a liquid of density 131); I did
not look for the fixture that takes it.

### 7.4 What is still not checked

- Nothing was run in this pass either: no Godot process, no scratch copy, no mutation.
- Code the range does not change, by the scope given: the walk of `merge_run` against
  `_merge` as an equivalence (both predate the range), the compaction's scan, the
  scatter of the faces in stage 2, stages 4 to 6, 10 to 12, 14 and 15.
- `liquid_gpu_solver.gd` and `liquid_gpu_frame.gd` beyond their diff in the range (the
  solver's is comments; the frame's is the rows above and the push block's word).
- Amendment 1's sections 3, 8 (but 8.9's figures above), 11 and 12 (the measurements,
  the acceptance, the risks): records and gates, not laws.
- Whether a fixture takes each clause of S19 to S25 on the device I took from the
  fixtures' own headers (`liquid_parity_scenes.gd:711-742`,
  `test_liquid_parity_stages.gd:363-370`, `:651-660`), not from a run.

### 7.5 Runs made

None. No process was started or signalled; the hook refused no command; the checkout
is unchanged but for this file.

### 7.6 The list to fix before the plan closes, restated whole

All text; one headless unit run after them (through `tests/godot_safe.sh`).

1. `src/cells/liquid_bridge.gd:174`: "All are under the bound" to "All are under
   `PORTION_MAX_Q`". Three words.
2. `src/liquids/liquid_math.gd:222-223`: `less64`'s last sentence (M1). One sentence.
3. `docs/superpowers/specs/2026-11-23-liquid-settling-design.md:427`: "or parity
   compare" (M3). One clause.
4. `tests/integration/liquids/liquid_settle_states.gd`, the header: one sentence saying
   that the comment at a state gives the first law's course (M2). One sentence.
5. `tests/integration/liquids/liquid_apply_states.gd:172`: "The last case alone" to
   "Three cases are laid here (laid_ceiling and laid_lone_over's two)". One sentence.
6. `tests/unit/test_liquid_settle_pair.gd:378`: drop "or read a particle's flight after
   it crossed". One clause.
7. `tests/unit/test_liquid_settle_sink.gd:201`: drop "pace at >= (mercury would lose a
   quantum)", or say it is equivalent. One clause.
8. `docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`, under
   section 7: one dated sentence that the laws are built, on the twin and on the
   device, with the pointer to the settling design's 9.1 (M8). One sentence.

Findings over both passes: Critical 0, Important 0, Minor 8 (M1 to M8).
