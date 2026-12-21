# Review of task A7, parts a, b and d (S9 6c495aa to S13 ac75c67)

Reviewer: one seat, Opus, read-only on the repository. Date 2026-12-20.

## Verdicts

- **Spec compliance: compliant, with 2 Minor gaps** (0 Critical, 0
  Important; Minors 1 and 6 below). Under `src/` the diff is comments and
  the two assert messages of `stage_jacobi.gd` and nothing else. Every
  value I sampled has its reason, and the floors match the record. The
  nine tests A7d re-did still test their subjects, and each mutant is the
  change its break line names.
- **Quality: approved, with 4 Minors** (Minors 2 to 5). There is no
  Critical or Important finding. Each derivation I made by hand agrees
  with the test's figure.

Six findings in all, all Minor.

The working tree equals snapshot ac75c67 for `src/` and `tests/`. I
compared every tracked file of the snapshot with the working tree. The
only mismatches were paths with spaces, which my shell loop split, so
they are not real differences.

## Findings (all Minor)

**Minor 1 (spec compliance; the A7b report).** Three bullets of
`task-A7-carried.md` section B are neither done-and-named nor
not-done-with-a-reason in `task-A7b-report.md`. The list's header asks
for one or the other.

- (a) "`rest_gas_painted_into_a_resting_cell` passes again on its old
  pin: confirm it is the law's doing and say so". The report does not
  mention it.
- (b) "A spread bound may join `settle_mixed_row_sleeps_level`'s pins".
  The report does not say whether a spread bound was added or why not.
  None was added.
- (c) R188's three tests (`merge_mends_up_to_spawn_amount`, now
  `mend_takes_slivers_before_the_merge`; `pool_dead_slot_is_in_use`;
  `pool_split_once_each`). They were to be checked green with their
  class said. The report does neither.

All the tests in (a) and (c) pass in `task-A7d-logs/r2_gate_unit.log`, so
the gap is in the report only. Fix: one line each in the A7b record, or
in the commit body.

**Minor 2 (quality: claims the laws no longer make, in the comments of
re-pinned tests).**

- `tests/unit/test_liquid_scenarios.gd:1084-1088`
  (`scenario_2_water_laid_on_mercury`). The break line says: "let a full
  cell carry nothing (LiqBuoyancy.carried_below false over a liquid
  cell), or let stage 7's pull act at a free surface
  (LiqDivergence.at_free_surface false under an open cell): under either
  the pool does not come to rest by the run's end."
  - I ran the first change on a scratch copy as mutant M2: in
    `carried_below`, the last return replaced by `return false`
    (`review-A7-logs/m2.diff`, `m2.log`). The pool still comes to rest,
    and from the same tick: asleep from 24, moving at 5 hash points, at
    most 19 particles moving.
  - The test fails only on its replay pins (UNEVEN_MOVING_TICKS,
    UNEVEN_MOVING_PEAK, UNEVEN_HASH). So the mutant is caught, but the
    stated consequence is false.
  - The second change names `LiqDivergence.at_free_surface`. Under `src/`
    that function now exists only in `src/shaders/liquids/liq_divergence.glsl`.
    The twin's stage 7 correction was removed by Task 14, so the line
    names a removed law.
  - A7b edited the sentences just above this line and left it.
- `tests/unit/test_liquid_probes.gd:786-791` (`twin_splash_rests`): "under
  R26 the holes a disturbance opens are pulled closed, so the pool
  rests". R26's pull is the stage 7 correction, which is gone from the
  twin. A7b edited the next sentence (SPLASH_LIVE) and left this one.
- `tests/unit/test_liquid_probes.gd:389` (`twin_pool_rests`): the rest
  substep is still said to be "pinned by replay at 79dea16". Its constant
  was re-taken in A7, and the constant's own comment says so.

**Minor 3 (quality: the history of a change written into comments).**
The brief asks for comments that say what the test does now. These
sentences say how it got there instead:

- `test_liquid_scenarios.gd:1472-1474` ("under the laws before the settle
  stage the rows were five erosions and one hand-off").
- `test_liquid_scenarios.gd:1589-1593` (the scenario figures under the
  laws before).
- `test_cell_tick.gd:2049-2051` ("The old end ... was what the laws
  before the settle stage left").
- `test_liquid_boundary.gd:2174-2178` ("the scene as first laid, in cell
  9 of a 4x4 grid ... (amendment 1's Task A7 re-laid it)").
- `test_liquid_apply_pack.gd:228` ("re-derived for it by the amendment's
  Task A7").
- `tests/integration/liquids/liquid_edge_states.gd:468` ("added by
  amendment 1's Task A7").
- `src/liquids/liquid_apply_layout.gd:143` ("the walk before the rule made
  two at the most").

The eruption probe's history is excluded: A7b's brief asked for it. The
replay-pin provenance lines are also excluded: T4 asks a pin's comment to
say where it was taken. These are wording only.

**Minor 4 (quality: comment width).** The A7b boilerplate "the settling
plan's amendment Task A7 (2026-12-20) re-took it by replay" was put in
without re-wrapping. New comment lines run 82 to 130 columns:

- `test_liquid_probes.gd:47, 89, 115, 130, 169, 446, 799`;
- `test_liquid_scenarios.gd:843, 1082`.

The same sentence also says "re-took it" where it re-took several pins.
In `src/liquids/liquid_state.gd:180-184` the re-wrap of the `p_air`
comment removed the blank line after `var p_next` and leaves a short line
ending "(the". This is cosmetic, and that comment's claim is right: an
AIR side presses on its FLUID neighbour in any direction
(`stage_jacobi.gd:140-150`).

**Minor 5 (quality: the trapped-gas test's first line).**
`test_liquid_bridge_rest.gd:987` still opens "The displacement (design
7.4 step 2): gas in a cell the merge closes, with no way out, stays".
- A7d showed that no single change to the displacement fails this test:
  m3 passes, and n2 is equivalent here.
- R260(b) gives the test's subject as the bridge's rest, and R264(b)
  moved the break line to the gas pass's trap.
- The break line and its mutant n1 now agree, but the opening sentence
  still names the displacement as what is tested. This was ruled, so it
  is wording only. Something like "a closed cell's gas is trapped, and
  the bridge comes to rest" would fit.

**Minor 6 (spec compliance: Step 4's time clause).** The clause is "more
than 30 s added goes to the controller". The figures disagree:

| Run | Wall time |
|---|---|
| Task 14 Step 1 | 184 s and 199 s |
| A7b (two runs) | 201 s |
| A7d's gate | 261 s |
| The controller (review brief) | about 260 s |

A7d's own additions cost about 1.6 s: the bound tests about 0.25 s and
the mercury re-lay about 1.4 s. So the extra 60 s is most likely the
machine's load from runs going on alongside, not the tests. No figure was
taken on a quiet machine after A7d. The commit body should name which
figure stands.

## Check 1: every hunk under src/

`git diff -U0 6c495aa ac75c67 -- src` with comment and blank lines
stripped leaves exactly the two assert messages of
`src/liquids/twin/stage_jacobi.gd` (N13 and N14). Every other hunk is a
comment or a blank line:

- `liquid_bridge.gd`: the R24 sentence, now for gas alone since S25.
- `liquid_apply_layout.gd`: the split bound.
- `liquid_state.gd`: the p_air comment.
- `stage_merge_split.gd`: "a join".
- `stage_gradient.gd` and `stage_jacobi.gd`: a trailing newline each.

The messages read: N13 "an AIR side's weight ... (N13, asserted at every
AIR side, pressing or not)"; N14 "a signed word of 0 or more". Both are
correct for `pressing_fits` and `weight_sum_fits` as called.

## Check 2: changed values against their stated reasons (fourteen sampled)

Each value below is checked against the source, the design, or
arithmetic on the test's other figures.

1. **`apply_states_run_on_the_twin`, apply_dense** `[198,0,0]` to
   `[216,0,1]`: derived in full below. It agrees.
2. **The same test, apply_full** `[252,4,1]` to `[20,4,1]`: derived in
   full below. It agrees.
3. **K1_FAMILY_WITHIN_50** 53 to 58 and **K3_UNDER_SIXTEENTH** 64 to 66.
   The record's `gates.log` reads "within 50 ticks of the stop 58" and
   "under a sixteenth 66 of 66". The design's floors 53 and 64 are named
   in the comments. Detail under check 3.
4. **WASH_FIRST_SPEED 85_248 and the first request 17_177.** The comment
   derives floor(52_428 * (85_248 - 64_210) / 64_210):
   52_428 * 21_038 = 1_102_980_264, and that over 64_210 is 17_177.85.
   This equals `WASH_REQUESTS[0]`, and 85_248 is the figure the
   settling design's 10.1 itself gives for scenario 5.
5. **MERCURY_FIRST_MOVE 13, MERCURY_ROW 8, MERCURY_FLOOR_AT 78**, against
   S18's 5056 credit per substep:
   - 12 * 5056 = 60_672 < 65_536 and 13 * 5056 = 65_728, so the first
     move is at 13;
   - one row per about 13 substeps puts the tracer in row 8 at 60;
   - six rows need 393_216, and 393_216 / 5056 = 77.8, so the floor is
     reached at 78.

   The settling design's test list says "the first passage at substep 13
   and six rows by substep 78".
6. **RISE_END and RISE_RESTS** (C17). The figures hold together:
   - the left ledge rested 524_288 + 149_917 = 674_205 and holds 609_693,
     so 64_512 went into the well;
   - the right ledge rested 152_751 + 86_835 = 239_586 and still holds
     239_586;
   - the powder is 609_693 + 239_586 + 64_512 = 913_791, and the afloat
     ash is 93_372 + 41_413 = 134_785; together they make ONE;
   - the water is 26_668 + 14_745 + 1_007_163 = ONE;
   - 913_791 and 134_785 are the amendment's 8.6 scratch figures word for
     word.
7. **BED_REST_TICKS 112 to 11, with no gas request.** I checked that the
   test keeps its break line: mutant M1, in `gas_displacement.gd:97`
   `first := share` (the remainder left in the closing cell, the law
   until Task 14b). The test fails with 10 gas requests under 10 quanta
   and 37 hash changes in the quiet ticks (`review-A7-logs/m1.*`). Cells
   still close on the way down, so the crumb clause is not vacuous.
8. **`bridge_apply_requests_become_particles`.** Particle 8 goes from
   [ONE, 1382] to [ONE/2, 691], live goes 9 to 10 to 12:
   - ONE is above SIZE_MAX_Q, so it halves once per walk, because the
     appended half is not in that walk's list (`_split` reads the list
     built before);
   - 1382 / 2 = 691;
   - at tick 1 the two halves (524_288 each, still above the size) halve
     again: live 12.
9. **`bridge_apply_request_above_cell_enters_as_parts`.** 524_289 and
   524_288 at 691 become 262_145 and 262_144 at 346, with halves of
   262_144 at 345. The original keeps the odd quantum (R1). The positions
   are 71_832 + 8192 = 80_024 and 88_080 + 8192 = 96_272, as the comment
   says.
10. **`pool_tail_waits_tick_after_tick`, the whole table.** Derived below.
    It agrees.
11. **`scenario_4`'s 179 on the bubble's cell.** Derived below. It agrees.
12. **The trapped gas's 52_427.** Derived below. It agrees.
13. **`liquid_edge_states.gd` GAS_PUSH_DOWN and GAS_PUSH_UP.**
    - 3276 * 629 / 1258 = 1638 exactly.
    - 3276 * 14_155_147 = 46_372_261_572; the floor over 14_155_776 is
      3275, with 12_095_172 left.
    - The comment's vel_y figures match the code: I32_MAX - 100 =
      2^31 - 101, and so on.
14. **ERUPTION_FASTEST [3272, 3275].** These equal the eruption probe's
    new printed header ("3272 in the water and 3275 in the mercury").

Every other changed value is a replay pin, a hash or a count of a run. I
checked those for their stated rule in A7b's table, not for their figure.
I found no changed value without a reason.

## Check 3: the gates' floors

`settling_gates.gd` changes two floors:

- K1_FAMILY_WITHIN_50 from 53 to 58;
- K3_UNDER_SIXTEENTH from 64 to 66.

K1_FAMILY_AT_REST 58, K1_OUTSIDE_AT_REST 8, K4_FAMILY_SORTED 58 and
K4_OUTSIDE_SORTED 8 equal both the design's floor and the record, so they
stay. Each comment names the record's count and the design's floor. The
counted constants that are not floors (K1_SLACK_TICKS, K1_POUR_TICKS, K8,
K9, K10) are untouched.

Against `logs/record/gates.log`:

- K1 family reads "at rest 58 of 58, within 50 ticks of the stop 58".
- K3 reads "under a sixteenth 66 of 66 (floor 64 of 66)".
- K4 reads "58 of 58 (floor 58)" and "8 of 8 (floor 8)".

So no floor is set above the record.

`gates_floors.log` has 109 GATE lines, all PASS. A diff of its GATE lines
against `gates.log` differs only in K3's "(floor 66 of 66)".

The tests in `test_settling_gates.gd`:

- K1's PASS row now has all 58 at rest at 50 after the stop.
- The third K1 row has the first scene at 51: 58 at rest, 57 within, so
  FAIL. That still catches "the within count read as the at-rest count".
- K3's PASS row has all 66 at 65_535. The FAIL row has fill:6/16 at
  65_536, which gives 65 under 66. This catches "<= for <" and "the
  outside's rows left out".

The break "a scene never at rest counted within" is not caught by K1's
second row, because the at-rest count fails that row first. It was not
caught before A7 either, so it is not a regression of this diff.

## Check 4: A7d's nine tests and their mutants

Each judged from the test text and `task-A7d-report.md` and its logs.

- **The two `bound_*` tests.** The subject (the books and the mirror law
  over the bound; shares past 63 bits) is asserted at every tick of the
  37- and 36-tick runs. The break lines are unchanged and still name
  changes to the books, the report, the fine mass and mul_div, none of
  which the size rule touches. No mutant was run (the brief asked for
  tests 3 to 8). The derivation, which I re-did, holds.
- **`rest_trapped_gas_under_a_pool`.** The break is now the gas pass's
  trap, and the mutant n1 (`if false and ...` in `_trap_closed`) is
  exactly that change. It fails with the runs alike, no build from tick
  2, and the gas [1_048_576, 1_048_576]. Wording of the subject: Minor 5.
- **`rest_water_laid_on_mercury_three_ways`.** Re-laid with half-cell
  mercury on the floor row. The per-hash-point set of two-liquid cells is
  asserted: none before tick 11, then the seven floor cells.
  - m4c (`_enter_alone` adds energy for the first portion only) and m4a
    (`_dropped_n = mini(held, 1)`) are both "drop or enter a cell's second
    portion otherwise than its first", and both fail.
  - m4c against the old scene shows 0 steps differing, which is the
    evidence the re-lay was needed.
- **`refused`, `carried`, `fifth`, walled.**
  - m5 (clause 3 dropped) fails the refused test through the three-way
    differential.
  - m6b ("rest while a row is carried") fails the carried test by the
    differential and the held figures.
  - m7a (overflow never entered) and m7b (entered before the slots) fail
    the fifth-key test. These are the two halves of its break line.
  - Each comment says why the walls are there. The A7d note that dropping
    clause 2's bit alone is caught only by the row is true and was so
    before A7 (the row was [3, 15, 6, ...] at HEAD).
- **`pool_tail_waits_tick_after_tick`.** The scene is laid at SIZE_MIN_Q,
  so the clause (one pair joined per apply frees one slot per tick) is
  exercised. m8a is the first half of the break line and fails. The
  second half was removed by R264(c).
- **`scenario_4_bubble_to_atmosphere`.** The claim is R264(a)'s:
  - each SET_ENERGY of ticks 3 to 7 is on a cell holding liquid and gas
    at its liquid share (`set_energy_off` empty);
  - the one edit on the bubble's cell, its figure, and the fine masses
    are asserted as `on_bubble`;
  - the count of 23 is pinned.

  The break lines (trap energy, conversion place, escaped energy) are
  unchanged by the new clause. No mutant was run, and none was asked.

## Derivations by my own hand

### 5. One WHOLE row of `apply_states_run_on_the_twin` (two rows)

From `LiquidTwinSolver.apply` (lines 242-266), `LiqMergeSplit.run`,
`_mend`, `_merge` and `_split`, `LiqSpawn.run` and `parts_of`, and
`LiquidState.capacity_of` (POOL_SLOTS_PER_CELL = MERGE_ABOVE = 16),
without the test's comment.

**apply_dense** (`_dense_state`: 5x4, capacity 320; six cells of
DENSE_CELLS, each 31 x 1_048_576, 524_288 and 524_295; 198 live; six
SET_ENERGY edits; no spawn; spigot off):

- The edits only set energies, and no amount moves. The compaction finds
  no dead particle: 198. The spawn takes 0.
- Each cell: no sliver (all amounts are at least 524_288 > 16_384), so
  no mend. 33 > 16, but the least pair is 1_048_583 > SPAWN_AMOUNT_Q
  (131_072), so no merge.
- The split: every amount is > SIZE_MAX_Q (262_144). The cap is 3 per
  cell, and free slots stay ≥ 320 - 216 = 104, so each cell splits 3:
  18 halves, 216 live.
- The final compaction finds nothing dead: **216**.
- taken 0. Woken is set by `reshaped`, since edits holding no REMOVE,
  no spawns and the spigot off do not wake: **1**.

Row **[216, 0, 1]**, equal to the test's.

**apply_full** (`_numbered(256, 100, 104, 1)`: 4x4, capacity 256,
sixteen per cell, particle n of amount 2000 + n, water with solutes ASH
and GRAVEL, 100 to 103 dead; `_requests()`):

- The compaction drops 4: 252.
- The requests: water 2_621_440 (parts_of = 3), steam 5000, sand ONE,
  mercury 1, so 6 entries. The pool has 4 free slots and takes the first
  4: the three waters and the steam, all of cell 3. taken = 4, live 256,
  no free slot.
- Every numbered particle is a sliver (at most 2255 < 16_384) of one key.
  A cell's sum is at most 16 * 2000 + (240 + ... + 255) = 35_960 ≤
  262_144. `_sliver_pair` takes the lowest sliver with its lowest
  partner, and once the first grows past SIZE_MIN_Q the next sliver's
  lowest partner is the first. So each cell mends into its first
  particle: 15 dead per full cell; cell 6 has 12 live and 11 dead.
- Cell 3: its sixteen numbered mend into one (15 dead). The three spawned
  waters are another key (solute ids 0). They are above the size, but
  `free_slots()` is 0, so `_split` breaks at once. The steam is a sliver
  alone of its key and stays.
- No cell is above 16 after the mend, so nothing merges.
- The final compaction drops 14 * 15 + 11 + 15 = 236: **20** live
  (16 + 3 + 1).
- Woken by `spawns.size() > 0`: **1**.

Row **[20, 4, 1]**, equal to the test's.

### 6a. The sealed water cell: still from tick 33 with 136 particles (and the Dense cell, 32 and 132)

- Tick 0's apply spawns the trapped air (ONE) after the edits, so the
  walk sees 34 particles of 2^20. There is no sliver; the merge needs a
  pair ≤ 131_072 and none exists.
- `_split` halves any particle > 2^18 whatever the count, 3 per cell per
  boundary, and only from the list built before the walk. One particle
  of 2^20 needs 3 halvings to reach 2^18 (one to 2^19, then one each for
  the two halves).
- So 34 * 3 = 102 halvings at 3 per boundary takes 34 boundaries, ticks
  0 to 33. Every boundary finds 3: the laid particles go two ticks each,
  then the air at 22 and 23 along with the 2^19 halves, then the
  remaining halves. Live is 37 + 3k at tick k, and 136 = 34 * 4 at tick
  33.
- Pool: 144 slots, never short.
- Each split wakes the solver (R29): one substep before each of ticks 1
  to 34, which moves nothing in a sealed cell. So the hash stands from
  33.
- Energies: tick 0's partition gives 4_800_540 once and 4_800_511 x 32,
  plus the air's 1382.
  - 4_800_540 becomes 1_200_135 x 4.
  - Each 4_800_511 becomes 2_400_256 and 2_400_255, which become
    1_200_128 x 3 and 1_200_127.
  - 1382 becomes 691 x 2, which become 346 and 345 each.
  - Sorted: 345 x 2, 346 x 2, 1_200_127 x 32, 1_200_128 x 96,
    1_200_135 x 4. The sum is 4_800_540 + 153_616_352 + 1382 =
    158_418_274.
- The Dense cell has no air, so 33 particles need 99 halvings: ticks 0
  to 32, 36 + 3k live, 132 at 32. Energies: 19_202_056 becomes 4_800_514
  x 4, and 19_202_028 becomes 4_800_507 x 4; 128 + 4 particles, sum
  633_666_952.

All equal to the tests' figures (33, 136; 32, 132; both energy lists).

### 6b. The trapped gas: the well's gas capacity

From `GasField.capacity_of` and `tau_of`, and `CellWorld.room`,
`thermal_mass`, `e_ambient` and `mass_of`. Props: water density and heat
capacity 2^20; air 1258 and 251_658; T_AMBIENT_Q = 293 * 2^16 =
19_202_048. The two replay pins are the well's water 1_048_150 and its
energy 4_798_631.

| Step | Working | Value |
|---|---|---|
| Room | 1_048_576 - 1_048_150; under R_MIN_Q = 52_428, so 52_428 is used | 426 |
| Water's thermal mass | | 1_048_150 |
| Air's thermal mass | (52_427 * 1258) >> 20 = 62, then (62 * 251_658) >> 20 | 14 |
| Cell's thermal mass | 1_048_150 + 14 | 1_048_164 |
| Ambient energy | (1_048_164 * 19_202_048) >> 22 | 4_798_625 |
| tau | floor(4_798_625 * 2^20 / 4_798_631) | 1_048_574 |
| Capacity | (52_428 * 1_048_574) >> 20 | **52_427** |

This equals the test's figure and the well's gas. It is a fixed point:
the 14 of the air's thermal mass was computed at 52_427. I computed it in
Python with integer operations.

### 6c. Scenario 4: the bubble's energy after tick 6's edit

From `LiqApply._set_energy`: share = mul_div_wide(figure, fine_i, M),
and the remainder goes to the lowest live index.

- Steam density_q = from_ppm(600) = 629, and heat capacity = 524_288.
  The fine mass of 131_072 steam is (131_072 * 629 * 524_288) >> 30 =
  40_256.
- Water's density times heat capacity is 2^40, so a water particle's
  fine mass is amount * 1024 exactly. 887_541 * 1024 = 908_841_984.
- M = 908_882_240.
- The steam's share is floor(4_063_449 * 40_256 / 908_882_240) =
  floor(179.977) = **179**.

This equals the test's figure and BUBBLE_ENERGY. The inputs 4_063_449 and
887_541 are replay pins, as the comment says.

### 6d. `pool_tail_waits_tick_after_tick` (the fourth, made as well)

Tick 0's walk joins one pair in cell 0 (17 > 16, and 16_384 + 16_384 ≤
131_072). Nothing splits: each cell holds 15 or more, and nothing is
above 2^18. That frees one slot at the compaction. Each later apply takes
the one sure entry, the first by cell then amount, into cell 0, which
holds 17 again, and joins one pair.

| Tick | World water | Handed | Note |
|---|---|---|---|
| 1 | 4_194_304 | 16_384 + 16_384 + 16_385 = 49_153 | waiting [[0, 16_385], [15, 16_384]], first 1 |
| 2 | 4_210_688 | 49_155 | |
| 3 | 4_227_073 | 49_157 | |
| 4 | 4_243_459 | 49_159 | |
| 5 | 4_259_846 | 32_772 | |
| 6 | 4_276_234 | 16_384 | waiting empty |
| 7 | 4_292_618 | 0 | |

The joined particle gathers at most 7 amounts, at most 114_723, which is
under the spawn amount. Every row equals the test's.

## Other checks

- There is no `@warning_ignore` and no `float(` in any added line.
- No half-renames:
  - `merge_mends_up_to_spawn_amount` and the two `*_loads_medium` names
    remain only as "named ... until" history mentions;
  - `UNEVEN_HELD`, `A1_INTERFACE`, `_pinned`, `_open_width`,
    `_top_liquid_row` and `_two_keyed` are gone with no leftover caller;
  - `still_column` has no `skip` argument and one caller.
- No unset reduced-scene pin remains. Every former `_pinned(...)` check
  is now an equality.
- `scenario_2_water_poured_on_mercury`'s C12 check
  (`layering_rows`: least row with mercury over its grain ≥ greatest row
  with water over its grain) is exactly "there is a row r ...". The none
  values are the row count and -1, which pass correctly.
- The code of the three shared state packs and of the eruption probe is
  unchanged apart from A7a's edge-state addition (comment-only
  elsewhere).
- No Godot crash report since 2026-12-16 in
  `~/Library/Logs/DiagnosticReports`.

## Runs

On a scratch copy at
`/private/tmp/claude-501/s/920716249564/scratchpad/a7review/wt` (src,
tests, data, tools, project.godot and export_presets.cfg, imported once
under `timeout 400`). The runner was A7d's `run_named.gd`. Every run went
through `tests/godot_safe.sh` with `GODOT_SAFE_TIMEOUT=600`, one at a
time. Every result says "no script error". The scratch copy was removed
at the end. Logs and diffs are kept in `review-A7-logs/`.

| Run | Result |
|---|---|
| Baseline: `tick_light_bed_under_pool_comes_to_rest`, `tick_light_pile_under_water_rises` | both PASS |
| M1, `gas_displacement.gd:97` `first := share` | bed test FAIL (break line bites) |
| M2, `stage_buoyancy.gd:294` `return false` | `scenario_2_water_laid_on_mercury` FAIL, on its pins only; the pool rests (Minor 2) |

Each mutated file was put back and compared equal to the main tree's
before the next run. Nothing in the repository was edited apart from this
report and `review-A7-logs/`. No git command that writes was run.

Processes stopped: none.
