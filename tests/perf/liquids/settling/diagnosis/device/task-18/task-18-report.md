# Task 18 report: the settle stage in the device's form, in GDScript

**After fix round 1 (the section "Fix round 1" near the end of this report): status DONE, commit `1b5c718` on top of `beef3a8`; the sections before it are the report of `beef3a8`, with the sentences the review named corrected in place and marked.**

Status: **DONE_WITH_CONCERNS**. Commit `beef3a8` on `feature/liquids`, not pushed: `test(liquids): the settle stage in the device's form, held to the twin`, with the two trailers. `project.godot` is not staged; it is the owner's.

Headless gates of record, both through `tests/godot_safe.sh`: unit suite 1047 run, 1047 passed, 0 failed, no warning, `godot_safe: no script error (Godot's exit status 0).` (06:21:00 to 06:26:21); integration runner 11 run, 1 passed, 0 failed, 10 skipped (the ten that need a rendering device), `godot_safe: no script error (Godot's exit status 0).` (06:26:21 to 06:26:23). No shader was touched and no window opened. All dates are 2026-12-23 PST; clock times were read with `date`.

The pack was written without a cap: no bound of the form can change a result (decision 7's condition for stopping did not arise).

## 1. The brief's names against the code

Checked before any code was written.

| The brief's name | The code | My call |
| --- | --- | --- |
| `LiquidMath.less64`, `sub64`, `mul64_32` | none existed in `src/liquids/liquid_math.gd` or `liquid_math.glslinc` | added under the brief's names and signatures (section 6) |
| `LiquidSettleStates`, `LiquidSettlePack` | neither existed | created under those names |
| `LiquidSettlePack.run_phase(s, phase, ascending)` | new | as the brief has it; beside it `run(s, ascending)` (the stage: the cell lists rebuilt before each of the four phases, which the scene test and the stage's equality need), `fresh_work(s)` and `run_phase_on(s, phase, ascending, scratch)` (a phase on a scratch handed in, which the order test uses to hand garbage) |
| `LiquidApplyPack.set_particle`'s form | stands at `tests/integration/liquids/liquid_apply_pack.gd`, `set_particle(s, i, at, value)` | the pack's one store is a call of it (`LiquidSettlePack.set_particle`), which the text guard holds |
| `LiqSettle.run_phase` | `run_phase(s, phase, flags = 0, tally = null)`; `run(s, flags = 0, tally = null)`; flags `REVERSED`, `PLAIN` | the pack is held to `flags = 0` and, beside it, to `PLAIN`'s words |
| "the scene of Task 9" | `LiquidTestHelpers.every_kind_scene()`, run by the twin's own test as twelve substeps of `L.settle_fields(s)` then `LiqSettle.run` | the same loop |
| `FixedMath.hash32` | stands | `LiquidSettleStates.drawn` draws by it under the seed 1812 |
| the twin's function names `LiqSettlePotential.less`, `LiqSettlePair.cross`, `swap` | `less` is one of Metal's function objects, `cross` a GLSL built-in, `swap` a name Metal's library may hold | the pack's functions are `value_under`, `cross_over`, `swap_places`; the twin is unchanged |
| the twin's class index (`klass`, an index into `pair.rho`) | a list of classes is a list the device would have to keep | the pack names a class by its density (`class_of`, `best_rho`) and walks the classes densest first by `next_class`; no index exists |
| the base's unit total, "1 038" (the context file) | the tree at `636bbc3` runs 1 039: `lost_read_counts_follow_buffer_rows` came with `2d365f9`, after `unit_task17.log` | the red and green totals below are read against 1 039 (the name lists of `unit_task17.log` and of this task's logs differ by that test and this task's eight) |

Two names of the tally I laid and then dropped, each with its reason in `LiquidSettleStates` (section 8): "exchange: one for one" (held at none by `NEVER_MET`) and "share: the giver left dead". Four names and three states are mine and come from no law test of Tasks 3 to 9 (section 8).

## 2. What was built, file by file

- `src/liquids/liquid_math.gd`: `less64`, `sub64`, `mul64_32` (section 6), and a sentence in the header saying that their GLSL functions come to the include with the stage (Task 19), since the header's rule is that every function here has one.
- `tests/unit/test_liquid_math.gd`: `liquid_math_less64_sub64` and `liquid_math_mul64_32_edges`, with the helpers `_wide` and `_draw64`.
- `tests/integration/liquids/liquid_settle_pack.gd` (`LiquidSettlePack`, 1295 lines): the stage in the device's form. An object is one invocation: its member variables are the shader's globals, its 70 methods the shader's functions. The header states every form that is not the twin's line for line, the arithmetic, the scratch and the stores.
- `tests/integration/liquids/liquid_settle_states.gd` (`LiquidSettleStates`): `MUST_MEET` (85 names), `NEVER_MET` (1), `tally(s, phase, seen)` (the twin's phase run by its public parts with what it meets counted), the fixtures' builders, `cases()` (190 states) and `drawn(n, props)` (the drawn pairs), with `registry_props()`, `heavy_props()` (a liquid of class 1_048_575) and `light_props()` (one of class 9, which paces).
- `tests/unit/test_liquid_settle_pack.gd`: six tests (section 8).
- The `.uid` files of the three new scripts (the repo tracks them).
- Logs and the record under `tests/perf/liquids/settling/logs/device/` (section 13).

## 3. Decision 7, clause by clause

| Clause | Where the pack holds it |
| --- | --- |
| "One stage file `liq_settle.glsl`, its part the phase (0 to 3)" | one class; `run_phase`'s `phase` is the part; `invocation(cell, phase)` is the stage's main |
| "one invocation a cell, which runs the pair when its cell is the pair's `a` and returns otherwise" | `run_phase_on` makes a new object for every cell of the grid and calls `invocation`; `invocation` returns unless the cell's x (phases 0, 1) or y (2, 3) has the phase's parity and the neighbour is on the grid, neither cell is an obstacle and a run holds a live particle (`holds_live`) |
| "No arrival log" | nothing is remembered of a particle that crossed; a particle's cell is read from its position words at every use (`side_of`, `member_of`) |
| "no cap that can change a result" | none: no list and no fixed array but the paced keys' (below). Every loop is a walk of the pair's two runs |
| "a cell's order is the merge of the pair's two sorted runs filtered by each particle's present cell" | `walk_start`, `walk_more`, `walk_in_a`, `walk_head`, `walk_next`: the two runs of the cell lists merged by particle index; every user filters by `member_of(i, side)` |
| "classes and class sums are re-formed by scans" | `next_class` (the classes densest first, by a scan each), `slopes` (the denser classes' amounts, the class's own and the lighter ones' weights of both cells by one scan a slope), `begin_pass` (fills, largest amount, densest class), `gain_of` (a class's amount over the pair and its viscosity) |
| "the pace's working state (a holder's accrued credit and its gain) lives in a scratch buffer of two words a particle slot, `settle_work`, that no state compares" | `work`, section 5. It holds two flag bits beside the gain; that is my call and is set out there |
| "the paced keys are a fixed array of 64, which the pass cap of 32 bounds exactly" | `paced_keys`, `PACED_KEYS = 64`; `mark_paced` asserts the count is under 64, and the proof stands at the constant: a pass marks at most two keys (an exchange share's two; a share marks one; nothing else marks), a marked key shares no more in its pair so none is marked twice, and a pair has at most 32 passes |
| "The cell lists are rebuilt before every phase" | `run`: `LiqCellLists.run` before each phase; the lists are read for the indexes alone and are not rebuilt inside a phase |
| "Stage constants are `const int` lines of an include held to `LiquidConstants` by a headless test (Task 19)" | the pack's constants are named in section 11 for that test; here `settle_pack_range_rows` holds `GUARD_SHIFT`, `GUARD_LIMIT_HI`, the kinds, `PHASES` and `PACED_KEYS` equal to the twin's and `LiquidConstants`' |
| "Should a cap prove necessary, Task 18 stops" | none proved necessary |

## 4. The walk: plain

The pack takes the twin's `PLAIN` walk: every candidate is valued and nothing is remembered of the candidates seen. The twin's other walk passes over a candidate equal to one already valued, by a set of figures seen (`seen_a`, `seen_b` in `LiqSettleWhole`): that set is a list with no bound the device could hold without a cap, and plan decision 2 says the device's form does not deduplicate. The twin's own law holds the two walks to the same words; the tests hold `LiqSettle`'s default walk, its `PLAIN` walk and the pack equal on every state, every drawn pair and the scene.

One pass-over the pack does make, which is exact and not a deduplication: `swaps` returns at once in a pair of one class (every pair of particles is then of one class, which the twin passes over one by one). Without it the state at the word's end, 2049 particles of one class, would walk four million pairs a pass for nothing.

## 5. The scratch, `settle_work`

As the pack holds it: a `PackedInt32Array` of `2 * capacity` words (`WORK_WORDS = 2` a particle slot), made by `fresh_work(s)`, handed to every invocation of a phase and, in `run`, from phase to phase.

- Word 0: the holder's credit as accrued (S18): its stored credit plus its gain at its first asking in the pair, less what it pays.
- Word 1: bits 0 to 15, the holder's gain (1 to `SINK_Q` = 10_922, asserted; so the bits are 0 exactly when the particle has held no paced candidate in this pair); bit 16, `WORK_OUT`: the particle takes no part (S4); bit 17, `WORK_UPPER`: it was a live particle of the upper cell at the pair's start.

**My call, beyond the decision's letter.** Decision 7 names the accrued credit and the gain. The two flags are there because neither can be read again later in the pair: whether a particle is out (S4) is read from its cell and its amount, which a crossing and a share change, and the twin reads it once at the pair's start; S18's reset takes the particles that were live in the upper cell at the pair's start "wherever they stand and whatever they hold by then", which no later read can tell from a particle that came up. With no arrival log, a bit a particle is the least the form can keep. The buffer stays two words a slot and no state compares it. Mutations 12 and 32 (section 9) show both flags are needed: with the out flag read again at each use, or the upper flag given to every live particle, the states, the drawn pairs and the scene differ from the twin.

**Never cleared.** `begin_pair` writes both words of every particle of the pair's two runs (0 and the flags) before any of them is read, so the buffer needs no clear between phases, substeps or ticks. `run_phase` hands a scratch of `WORK_STALE = 0x2D2D2D2D` in every word (every flag set and a gain), and `settle_pack_order_free` hands zeros and -1 as well: one state.

**What Task 19 gives the device:** a buffer `settle_work` of `2 * capacity` int words, writable by the stage, in no parity compare, no readback and no upload (any content will do); an invocation writes only the slots of the particles in its own pair's two runs, which no other invocation of the phase touches, so the writes need no atomics.

## 6. The routines added to `LiquidMath`

No routine beyond the brief's three was needed.

| Routine | Range | The GLSL it will be |
| --- | --- | --- |
| `less64(hi_a, lo_a, hi_b, lo_b) -> bool` | high words signed words (asserted), low words unsigned in either reading; nothing is formed, nothing can wrap | `bool less64(int hi_a, uint lo_a, int hi_b, uint lo_b) { if (hi_a != hi_b) { return hi_a < hi_b; } return lo_a < lo_b; }` |
| `sub64(hi_a, lo_a, hi_b, lo_b) -> [hi, lo]` | the difference must fit 64 bits (the high word asserted a signed word) | `void sub64(int hi_a, uint lo_a, int hi_b, uint lo_b, out int hi, out uint lo) { lo = lo_a - lo_b; hi = hi_a - hi_b - (lo_a < lo_b ? 1 : 0); }` |
| `mul64_32(hi, lo, b) -> [hi, lo]` | `b` a signed word (all of it, -2^31 included); the product must fit 64 bits, -2^63 to 2^63 - 1 (asserted: the high product's high word 0, the top word under 2^31, or 2^31 with a low word of 0 for a negative product) | `void mul64_32(int hi, uint lo, int b, out int r_hi, out uint r_lo)`: `bool neg_v = hi < 0; uint mag_lo = neg_v ? 0u - lo : lo; uint mag_hi = neg_v ? (0u - uint(hi)) - (lo != 0u ? 1u : 0u) : uint(hi); uint mag_b = b < 0 ? 0u - uint(b) : uint(b); uint low_hi; uint low_lo; umulExtended(mag_lo, mag_b, low_hi, low_lo); uint top = mag_hi * mag_b + low_hi;` then, when `neg_v != (b < 0)`, `r_lo = 0u - low_lo; r_hi = int(0u - top - (low_lo != 0u ? 1u : 0u));` and otherwise `r_hi = int(top); r_lo = low_lo;` |

Each GDScript routine's comment states its GLSL function and the law of its carry or borrow. `tests/perf/exact_arith/gpu_liquid_math.gd` (the windowed exactness probe, whose sections end at (l) `carry_of`) gains the three in Task 19, with the stage.

The pack uses these and the existing `add64`, `mul64`, `shr64`, `mul_div_u`, `udiv64_32`, `div_oriented64` and `fits_i32` (in asserts), and no other.

## 7. The eight carried notes

| Note | Where the pack holds it | Where a test holds it |
| --- | --- | --- |
| Line 5: the slope's factor and the guard's `m` pass a word; `GUARD_SHIFT`, `GUARD_LIMIT` named; N3's numerator held before the division | `slope_of`: the factor `hh + below + own` is formed in two words (`add64`), multiplied by the class in two words (`mul64_32`), the lifted weights added and the sum doubled in two words. `guard_open`: `m` is two words (`add64`), the product `mul64_32`, the compare `less64` against `(GUARD_LIMIT_HI, 0)`. `optimum`: the numerator `2 * (A - B) + w_a - w_b` is held to `[-4B, 4A]` by `held_to` before `div_oriented64` (the gravity optimum is divided and then held, as the twin has it: its quotient is a word by N4, under `(FRAC_ONE + fill_a) / 2`) | `settle_pack_range_rows`: the guard at a word fill with the top class (m = 2_149_580_799) and its two sides at 2_873_852 and 2_873_853; `GUARD_SHIFT == LiqSettlePotential.GUARD_SHIFT`, `GUARD_LIMIT_HI << 32 == GUARD_LIMIT`. The states `edge_fill_at_the_words_end`, `edge_guard_open`, `edge_guard_closed`, `edge_pressure_top_*`. Mutation 13 (the hold removed): the quotient's assert fails on the states of the top pressure. Mutation 14 (the shift 19) fails the rows, the states and the drawn pairs. Task 19's include-constants test names the two constants |
| Line 10: a key is four words, the figure never formed; `carried_fit`'s form; the mirror | `same_key` compares substance, kind and the two solutes word by word; `is_paced` and `mark_paced` keep a particle of the key, never a figure. `in_flight` calls `LiqBuoyancy.carried_below`, the twin of the grid include's `carried_below`, whose test is already `fill_all[below] > FRAC_ONE - amount`. `cross_over`: `face + (face - 1 - pos)` | the states `one_class_two_keys`, `share_two_keys`, `xshare_keys_order_and_ties`, `change_receiver_keyed`, `flight_over_air`; the drawn pairs (solutes drawn) |
| Line 15: the guard's densest class as the pair stands; the fill after a move not formed | `begin_pass` reads the densest class and the largest amount of the live particles at every pass, the out ones among them, as `LiqSettle.gravity_open` does. `comp_change(fill, x, w)` forms the excess after from the excess: `max(0, (fill - FRAC_ONE) + x)`, a word where `fill + x` is not | `settle_pack_range_rows`: `comp_change(2^31 - 1, +FRAC_ONE, 0)` = 4_502_500_113_645_568, the row whose fill after passes a word. Mutation 15 (the fill after formed and held to a word): that row fails. The state `guard_closed_by_an_out_particle` (mine) and mutation 24 hold the guard's reading of the out particles |
| Line 24: the remainder rule on t* before the clamp, `FRAC_ONE + 1` in a loud pair or a closed pass; the share's fill after | `shares`: the rule reads `t_star` before `clampi`, with `least_a`, `least_b` = `FRAC_ONE + 1` when `relief_only`; the share's compression is `compression(t)`, through `comp_change` | the states `share_remainder_under`, `share_remainder_at`, `share_over`, `share_over_loud`, `share_crowd_closed`, `share_heavy_closed`, `share_whole_amount_ties`. Mutations 3 and 25 fail the states |
| Line 28: the k1-outer nesting scene; the fill between an exchange share's two passes | `exchange_shares`: a's keys outer, b's inner. `take_exchange_share`: two `pass_amount` calls; no fill is formed between them or anywhere but `begin_pass` | the state `xshare_keys_nesting` (the origin test's scene), equal to the twin in every phase |
| Line 29: N7's comparison before the quotient; three edges | `xshare_amount`: `-g` (two words) is compared with `2 * h * t_max` (two words) by `less64`; only when it is under is `udiv64_32` formed, and the quotient is then under `t_max` | `settle_pack_range_rows`: g = -2 * h * t_max = -411_277_721_600 gives 502_048; one quantum short gives 502_047; g = 1 - 2^55 with h = 1 and t_max = FRAC_ONE gives 1_048_576 (the quotient would not fit a word); each beside the twin's routine |
| Line 33: S17's receiver order; "other than i" by the class; amount + need; two transfers | `change_receiver`: the source cell in its order, then the crossing group in the walk's order, strictly smaller wins (`<`); `i` is of another class and so of another key (the comment says so; no index test); the room is `amount <= SHARE_CEIL_Q - need`, no sum formed; `try_change` values it as `pair_change` of two transfers of the particle's amount | the states `change_receiver_smallest`, `_keyed`, `_tie`, `_first`, `_crossing`, `change_ceiling_met`, `_over`, `change_no_receiver_of_the_key`. Mutations 18 and 19 (ties to the last) and 6 (the group not sought) |
| Line 35: the medium's amounts compared in two words; the cap one word; the credit of a particle that died; the medium re-formed by scans | `gain_of`: the two classes' amounts over the pair are `add64` sums compared by `less64`; `share_cap` is `gain << 4`; `finish_pair` walks the two runs whole, dead particles among them, and stores by the scratch's bits alone; the medium is re-formed by a scan at each asking | the states `sink_gain_water_first`, `sink_gain_sand_first`, `sink_medium_at_equal_amounts` and `sink_medium_of_two_substances` (mine, section 8), `sink_share_cap_*`, `xshare_dead_giver` (meets "credit: stored on a particle that died in the pair"). Mutations 10, 23, 31, 33 |

## 8. The tests, and where the hand derivations stand

`tests/unit/test_liquid_math.gd`:

- `liquid_math_less64_sub64`: sixteen rows of `less64` and ten of `sub64` by hand in the test's comment (the ends of two words, equal high words with low words on both sides of 2^31, a borrow across the words with a negative term), then 1024 drawn rows against GDScript's own compare and difference, with both answers and both borrows counted among them.
- `liquid_math_mul64_32_edges`: sixteen rows by hand in the comment (the ends of 64 bits on both signs, -2^63 among them, `b = -2^31`, a carry from the low product into the high word with a negative factor, zero, three of the stage's own figures), then 1024 drawn rows against GDScript's own product, both signs counted.

`tests/unit/test_liquid_settle_pack.gd`:

- `settle_pack_range_rows` (mine, for notes 5, 15, 29, 35): the pack's own routines on the arithmetic's edges, every row derived in the comment and held beside the twin's routine on one int: the constants; `guard_open` (4 rows); `comp_change` (8 rows); `xshare_amount` (8 rows); `gain` (5 rows); `paced_amount` (7 rows).
- `settle_pack_equals_twin_on_states`: for each of the 190 states, the device takes it (`LiquidGpuFrame.upload_refusal`, `LiquidTableRange.fault`, `LiquidStateRange.fault`); in each of the four phases `LiqSettle.run_phase`, the same under `PLAIN`, the tally's run and the pack leave one state (`LiquidParity.compare`); the whole stage `LiqSettle.run` against `LiquidSettlePack.run`; every name a state declares is met in it; all 85 names of `MUST_MEET` are met and none of `NEVER_MET`; and eighteen outcomes derived by hand in the comment are what the pack leaves (`leaves`: the cell, the amount or the credit of every particle): `level_three_one`, `level_one_three`, `level_two_one`, `ties_to_first_around`, `guard_closed_three`, `guard_closed_by_an_out_particle`, `share_worked_water`, `share_worked_mercury`, `share_film`, `tracer_first_swap`, `sink_tracer_waits`, `sink_tracer_even_row`, `sink_stored_range`, `sink_medium_at_equal_amounts`, `sink_medium_of_two_substances`, `exchange_one_for_two`, `change_grain`, `xshare_amount_and_bands`. The figures of each stand in that test's comment; the guard state's guard figures stand in its comment in `LiquidSettleStates`.
- `settle_pack_equals_twin_drawn`: 1024 pairs of `LiquidSettleStates.drawn` on the registry's table; the twin's stage, its `PLAIN` walk and the pack's stage (ascending for even pairs, descending for odd) leave one state; every draw is a state the device takes; and the draws are not idle: every kind taken, waits, closed passes, a capped pair, the three fixtures. No hand figure (the comment says so).
- `settle_pack_order_free`: every state, each phase, ascending against descending, and a scratch of zeros and of -1 against the fresh one; the whole stage in both orders; at least 8 phases of more than one pair (15) and at least 100 phases in which the pack changes the state (176), so the equalities are not of a pack that does nothing.
- `settle_pack_every_kind_scene`: `L.every_kind_scene()` over twelve substeps, `L.settle_fields` then the stage; the twin, its `PLAIN` walk, and the pack ascending and descending equal after every substep; every kind taken and pairs waiting.
- `settle_pack_text_guards` (mine): what holds the rules of the text (section 10).

The laws themselves are derived by hand in the law tests of Tasks 3 to 9; the states are those tests' pair states under their names. The states' groups in `LiquidSettleStates.cases()`: levels, pressures, speeds at the gate, ties, the pass cap, the guard, gas (`_level_cases`); classes, keys, dead and out particles (`_pair_cases`); swaps and exchanges (`_whole_cases`); shares (`_share_cases`); exchange shares (`_xshare_cases`); exchanges with change (`_change_cases`); the pace (`_sink_cases`); the arithmetic's edges (`_edge_cases`: the fill at the word's end, `p = 2^31 - 1` and a negative pressure, the guard's two sides, classes 2 and 1_048_575, credits at both ends in `sink_credit_read_*`); and four scenes (`_scene_cases`).

**Two names dropped, four names and three states added, by my call:**

- "exchange: one for one" cannot be met: an exchange of one particle for a group of one is the swap of the same two particles, with the swap's value and holder, and S7 offers the swaps first with ties to the first. 4096 drawn pairs meet it nowhere (`names_probe_task18.log`). It stands in `NEVER_MET`, which the test holds at none.
- "share: the giver left dead" cannot be met: a share of a giver's whole amount is that particle's move, valued alike and offered first (design 6.6; `settle_share.gd`'s header says the same). The exchange share's name of the same sort stands and is met.
- Three states are of no law test of Tasks 3 to 9. Each is there because a wrong form of the pack (a mutation of section 9) was equal to the twin on every other state and on the 1024 drawn pairs; each name was laid before its state and seen unmet; each state's outcome is derived by hand in the states test's comment:
  - `sink_medium_at_equal_amounts` (mutation 10): a full cell of water over a full cell of ash. Two classes of equal amounts, the denser the one that paces: the medium is the more viscous, water, and every water's credit is 2730, where ash's viscosity would give 5461. Name: "pair: two classes of equal amounts under the pace, the denser the one that paces".
  - `sink_medium_of_two_substances` (mutations 23 and 33; on `light_props()`): an eighth of steam and seven of mercury over six eighths of Light and a quarter of steam. Class 9 is the medium by the steams' amounts (nine eighths to seven; six without them), and its viscosity is Light's, the largest, where its first and last particles are steam: credits of 5460, where mercury or steam as the medium would give 10_921. Names: "pair: under the pace, the medium named by the amount of a particle that takes no part" and "pair: under the pace, the medium's most viscous substance neither its first particle's nor its last's".
  - `guard_closed_by_an_out_particle` (mutation 24): twenty eighths of water, a whole cell of steam and forty eighths of mercury beside an empty cell. The guard reads the steam's whole cell among the live amounts and is closed at all 32 passes, so the first eighth in order crosses each time: the twenty waters, then twelve mercuries. Read from the particles that take part the guard would be open and gravity would choose others. Name: "pass: the guard closed by the amount of a particle that takes no part". (Its first form, one pass of difference, ended in the twin's state under the mutation too; the present form ends at the pass cap.)

  These three read the twin's law from its text (`LiqSettle.gravity_open`'s comment: "the out particles among them: they stand in the fills"; `LiqSettleSink`'s header: the medium's amounts and viscosity "among the live", "the out particles among the live") and the twin's run agrees with each hand figure. They are for the controller to confirm as states of record.

## 9. TDD evidence

Every run through `tests/godot_safe.sh` under `-d`; the wrapper's last line is quoted.

**Red 1, the names before the states** (scratch runner of the eight new tests; `LiquidMath`'s three routines and the pack as stubs that answer wrongly; `MUST_MEET` laid, `cases()` empty). Log `unit_task18_red_names.log`: 8 run, 0 passed. `settle_pack_equals_twin_on_states` fails on `got 0 state(s) ... unmet ["cell: no pair in the phase", "pair: skipped for an obstacle", ...]`, all 83 names then laid. `godot_safe: no script error (Godot's exit status 1).`

**Red 2, the states laid** (the full unit suite). Log `unit_task18_red.log`: **1047 run, 1039 passed, 8 failed**, the eight new tests and no other; no warning. `godot_safe: no script error (Godot's exit status 1).` Each fails for its reason:

- `liquid_math_less64_sub64`: `got [false, false, ...]`, 1024 mismatches; `liquid_math_mul64_32_edges`: 1024 mismatches.
- `settle_pack_range_rows`: every list wrong, 30 rows beside the twin.
- `settle_pack_equals_twin_on_states`: `187 state(s) ... 337 wrong: level_three_one, phase 1: PLAIN equal, the tally's run equal, the pack particles[0]: twin 180223, gpu 81920 ...`, `unmet []`, and the hand outcomes off (`level_three_one: cells [5, 5, 5, 6] for [6, 5, 5, 6]`): the tally is met whole and the failure is the pack's.
- `settle_pack_equals_twin_drawn`: 639 wrong of 1024, `PLAIN equal`.
- `settle_pack_order_free`: `0 in which the pack acts` (the test was first green on the stub, since a pack that does nothing is order free; I added the count of phases in which the pack changes the state and saw it fail before going on).
- `settle_pack_every_kind_scene`: 12 wrong of 12 substeps.
- `settle_pack_text_guards`: `missing ["invocation", "settle_pair", ...]`.

Between the two reds, three scratch runs that are not reds of record (section 12 lists them): one RUN INVALID by a fault of my states (a particle of 51 * 65_536 q in `ties_across_classes`; the origin test's unit is 16_384), and two that left "exchange: one for one" and three declared names unmet, which I resolved as section 8 says.

**Green** (the routines and the pack in place): the scratch runner, 8 of 8 on the first run. `godot_safe: no script error (Godot's exit status 0).`

**Mutation checks.** 36 changes of the pack, each run alone on the eight new tests through the wrapper, the pack restored and compared byte for byte after each (`mutations_task18.log` has each run's times, failing tests and the wrapper's line):

| | Mutation | Result |
| --- | --- | --- |
| 0 | ties to the later candidate | states, drawn, scene fail |
| 1 | no reset of an upper particle that held no candidate | states, drawn, scene fail |
| 2 | the even row pays no gain | states, drawn, scene fail |
| 3 | the remainder rule off | states, drawn fail |
| 4 | the second transfer valued on the sums as they stand | states, drawn, scene fail |
| 5 | the holder of an exchange from below is its single particle | states, drawn, scene fail |
| 6 | the change's receiver not sought in the crossing group | states, drawn, scene fail |
| 7 | an exchange share marks no key | states, drawn fail |
| 8 | no cap on an exchange share under the pace | states, drawn, scene fail |
| 9 | a particle in flight takes part | states, drawn, scene fail |
| 10 | the medium of equal amounts is the lighter class's | **passed all at first**; states fail since `sink_medium_at_equal_amounts` |
| 11 | the scratch's gain kept from what the buffer held | states, drawn, order, scene fail |
| 12 | the out flag read again at every use | states, drawn, scene fail |
| 13 | N3's numerator not held before the division | the quotient's assert fails (`LiquidMath.div_oriented_i64: the quotient does not fit a signed word`); `RUN STOPPED` at the wrapper's cap of script errors, the engine not aborted |
| 14 | the guard's shift 19 | range rows, states, drawn fail |
| 15 | the excess after formed from the fill after, held to a word | range rows fail |
| 16 | the giver stored before the receiver in `pass_word` | **passes all**: GDScript cannot see the order of two stores to different words (R165 is the device's; section 11, item 1) |
| 17 | the reaching count of an exchange tried before the count one short | **passed all at `beef3a8`**: no state then laid a tie of the two tries (section 15). Corrected in fix round 1: the state `exchange_tries_tie` lays one and the mutation fails since |
| 18, 19 | the change's receiver among equals is the last (the cell's walk; the crossing group) | states, drawn fail (19: scene too) |
| 20, 21 | a share's giver, its receiver, among equals is the last | states, drawn, scene fail |
| 22 | a crossing keeps its carry | states, drawn fail |
| 23 | a class's viscosity is its last particle's | **passed all at first**; states fail since `sink_medium_of_two_substances` |
| 24 | the guard's largest amount among the particles that take part | **passed all at first**, and again on the state's first form; states fail since `guard_closed_by_an_out_particle` ends at the pass cap |
| 25 | the remainder rule of b read from a's least | states, drawn, scene fail |
| 26 | a dead particle's class among the classes | **passes all**: an equal form (a class of no live particle offers no exchange) |
| 27 | the quiet gate strict on the negative side | states, drawn fail |
| 28 | a pair of no live particle runs | **passes all**: an equal form (nothing is taken and nothing stored) |
| 29 | the gravity optimum divided and then held to its range | passed all, and is right: the quotient is a word by N4 and the twin has this form. The pack took it; my first form held the numerator before the division on a wrong reading of the range |
| 30 | the credit stored as accrued, not held to its range | states, drawn, scene fail |
| 31 | an exchange share capped by the gain, not 16 times it | states, drawn, scene fail |
| 32 | the upper flag for every live particle of the pair | states, drawn, scene fail |
| 33 | the out particles left out of a class's amount and viscosity (the medium) | **passed all at first**; states fail since `sink_medium_of_two_substances` took its present form |
| 34 | the out particles left out of the class sums of a slope | states, drawn fail |
| 35 | the out particles left out of the fills | states, drawn fail |

So 30 fail a test, one fails an assert, one became the pack's form, and four stood at `beef3a8`: 16 is a gap no headless test closes (section 15), 17 was one until fix round 1 laid its state, 26 and 28 are equal forms. Mutations 0 to 22, 25, 27 and 30 to 32 ran before the last states were laid and before the pack took mutation 29's form; 17, 26 and 28 were run again at 06:10:22 to 06:12:33. (Corrected in fix round 1: this sentence said "on the tree as committed". Those three runs were on the tree before its two last edits of 06:20, two rows of `liquid_math_mul64_32_edges` and a sentence of `LiquidSettleStates`' header comment, neither to the pack nor to a state.)

**The later names, each red before its state** (the states test alone, through the scratch runner): `unit_task18_red_medium_name.log` (`unmet ["pair: two classes of equal amounts under the pace, the denser the one that paces"]`), `unit_task18_red_guard_name.log` (`unmet ["pass: the guard closed by the amount of a particle that takes no part"]`), `unit_task18_red_medium_out_name.log` (`unmet ["pair: under the pace, the medium named by the amount of a particle that takes no part"]`); each `3 run, 2 passed, 1 failed`, `godot_safe: no script error (Godot's exit status 1).` Then each state, green, and its mutation run again fails on it (for instance `sink_medium_at_equal_amounts, phase 3: PLAIN equal, the tally's run equal, the pack particles[14]: twin 2730, gpu 5461`). The name of the medium's most viscous substance was met at once in its first two forms by states that did not tell the law (`group_passes_over_out` among them); I gave it its present form together with its state, so that one name was not seen unmet in its final wording.

**The gates.** The unit suite went green first at 06:01:44 to 06:09:19 (1047 of 1047; `unit_task18_first.log`), the integration runner at 06:10:15 to 06:10:16 (11 run, 1 passed, 10 skipped; `integration_task18_first.log`), and the unit suite again at 06:13:57 to 06:19:19 for its wall time (1047 of 1047; `unit_task18_again.log`). I then made two last edits, neither to the pack, a state or `LiquidMath`: two rows added to `liquid_math_mul64_32_edges` (the product -2^63, reached two ways, which my self-review found the rows did not lay though the routine's comment claims it) and a sentence in `LiquidSettleStates`' header naming the three states that are of no law test. After them: the import (06:20:58 to 06:21:00, exit 0, no error, no warning), then **the gates of record**: the unit suite, 06:21:00 to 06:26:21, **1047 run, 1047 passed, 0 failed**, no `WARNING` line, `godot_safe: no script error (Godot's exit status 0).` (`unit_task18.log`); the integration runner, 06:26:21 to 06:26:23, **11 run, 1 passed, 0 failed, 10 skipped**, `godot_safe: no script error (Godot's exit status 0).` (`integration_task18.log`). No file of the tree changed after 06:20:58 but the logs and `task18.md`.

### The time the new tests add

About 50 s on this machine when nothing else loads it, which is close to the minute the context file names, so here it is by test (each test prints its own clock; three runs of the whole suite):

| Test | 06:01 (loaded) | 06:13 | 06:21, of record |
| --- | --- | --- | --- |
| `settle_pack_equals_twin_on_states` | 21 792 ms | 13 774 ms | 13 821 ms |
| `settle_pack_equals_twin_drawn` | 9 736 ms | 5 904 ms | 5 955 ms |
| `settle_pack_order_free` | 39 176 ms | 27 998 ms | 28 292 ms |
| `settle_pack_every_kind_scene` | 2 158 ms | 2 257 ms | 2 240 ms |
| the four others | under 30 ms | under 30 ms | under 30 ms |
| the whole suite | 7 min 35 s | 5 min 22 s | 5 min 21 s |

The red run of the whole suite, with the stubs, took 4 min 02 s (the eight tests about 6 s of it). More than half of the pack's time is one state, `edge_fill_at_the_words_end` (4.7 s a stage), which the order test runs in each order and on each scratch. I trimmed no count. If the suite's time matters, the cut that costs least is that one state's place in `settle_pack_order_free` (it has one pair, so the order of invocations cannot show on it; the scratch's content can): the controller's call, not mine.

## 10. What holds the two-words rule, the names and the stores

- **Two words.** (a) `settle_pack_text_guards` reads the pack's code lines (comments cut, strings emptied): every `*` stands between a name and `WORDS` or `WORK_WORDS` (an index by a constant), so no product is formed outside `LiquidMath`; `to_i64`, `from_i64`, `PackedInt64Array`, `float(` and `**` are absent; the only `/` divides a cell index by the width. (b) The sums a text cannot judge are held by asserts under states at the arithmetic's edges, which run with the asserts on: `begin_pass` asserts each fill a signed word; `LiquidMath`'s routines assert every high word and every result; `set_particle` asserts the stored value a signed word. (c) `settle_pack_range_rows` gives the rows where a one-word form would be wrong. The pack uses neither `to_i64` nor `from_i64`, in an assert or elsewhere.
- **Names.** The same test collects every name behind `func`, `var`, `const` and `for` and every parameter (302 names) and holds none to be a GLSL keyword, reserved word, built-in function or type of one word, a one-word function of Metal's library, or one of the nineteen function objects. It also holds the 70 functions of the stage to be defined, so the reading reads a stage.
- **Stores.** The pack's code holds `LiquidApplyPack.` on one line, `LiquidApplyPack.set_particle(s, i, word, value)` in `LiquidSettlePack.set_particle`; `s.set_particle(` (the twin's store) is absent. The scratch is written by plain index stores.
- **Not the twin.** No name beginning `LiqSettle` stands in the pack's code.

## 11. What Task 19's implementer must know that the pack's text does not say

1. **The re-read rule (R165) is not held by any headless test.** GDScript cannot see it: mutation 16 (the giver stored before the receiver in `pass_word`) leaves every test green. The pack's storing functions are written to the rule and the transcription must keep their order of statements: `pass_word` stores the receiver's word first and the giver's last (`whole` and `part` are formed from the giver's word and are used behind no store to it); `pass_amount` stores the three shared words, then the receiver's amount, then the giver's (`held` is the giver's amount, last used in the store to its own word); `cross_over` forms the mirror inside the store's operand; `swap_places` passes its four reads as the arguments of `exchange_words`, whose parameters are passed by value; `take_share` and `take_exchange_share` form `marks` from the substance words, which the stage never stores. `tests/perf/exact_arith/STAGES_REREAD.md` owes the stage's rows.
2. **The scratch**: section 5. `settle_work` is written and read by plain stores; `due` writes word 0 then ORs the gain into word 1; `pay` reads both.
3. **Two-word values are `PackedInt32Array [hi, lo]` here and `int hi, uint lo` there.** `slopes` returns four words (two `out` pairs); `held_to` takes and returns three two-word values; `read_key` returns a `Vector3i` (an `ivec3`: giver, receiver, least); the walk's cursor is a `Vector2i` (an `ivec2`).
4. **Word reads are signed.** `fill_a`, `fill_b`, the amounts and the class sums `below`, `own`, `in_a_h` and their like are signed words (N1: a fill is at most 2^31 - 1, asserted). The factor `hh + below + own` and `m` pass a signed word and are formed by `add64` from words; `uint` sums would do in GLSL but the pack's form is `add64` and `mul64_32`, and the transcription should keep it.
5. **No quotient past a word.** `div_oriented64` and `udiv64_32` need a quotient that fits: `optimum` holds N3's numerator to `[-4B, 4A]` before dividing (the weights reach 2^39); the gravity optimum's quotient is a word by N4 and is divided, then held; `xshare_amount` compares before dividing. Removing N3's hold fails an assert on the pack (mutation 13) and would wrap on the device.
6. **`speeds` forms no magnitude**: a velocity word of -2^31 has none. The drawn pairs lay that word.
7. **The buffers the stage reads**: `particles` (read and written), `changed` (written through `set_particle`), `cell_start`, `cell_particles`, `obstacle`, `type`, `p`, `fill_all` and `dominant` (through `carried_below`: the grid include's `LIQUID_GRID_SUPPORT`), `substance_density`, `substance_viscosity`, and `settle_work`.
8. **The constants for the include and its equality test**: from `LiquidConstants`, `SETTLE_PASS_CAP`, `SETTLE_RHO_SHIFT`, `SETTLE_PV_W`, `QUIET_SPEED_Q`, `SHARE_CEIL_Q`, `SHARE_MIN_Q`, `SHARE_PACE_Q`, `SINK_Q`, the particle words and kinds, `TYPE_AIR`, `TYPE_FLUID`; from `FixedMath`, `FRAC_ONE`, `POS_ONE`, `POS_SHIFT`; the pack's own `PHASES`, `VERTICAL_FROM`, `RHO_END` (2^20), `GUARD_SHIFT` (20) and `GUARD_LIMIT_HI` (256: note 5 asks that the guard's two be named in the test against `LiqSettlePotential`'s), `CAP_SHIFT` (4), the kinds `NONE` to `CHANGE` (`LiqSettleChoice`'s 0 to 7), `PACED_KEYS` (64), `WORK_WORDS`, `WORK_GAIN_MASK`, `WORK_OUT`, `WORK_UPPER`.
9. **Cost.** Every valuation re-forms its class sums by a scan of the two runs: a pass costs on the order of n^3 particle reads for the swaps and the exchanges (n the particles of the pair), and a pair has up to 32 passes. In GDScript (`cost_probe_task18.log`): the stage over all 190 states takes 6.9 s, of which 4.7 s is `edge_fill_at_the_words_end` (2049 particles, 2048 in one cell, one class: the twin 1.0 s, its `PLAIN` walk 2.6 s); `guard_closed_by_an_out_particle` (61 particles in a cell, 32 passes) 361 ms; `pass_cap_forty` 200 ms; `exchange_from_below` (15 particles) 158 ms. On the device one invocation does a pair's whole work alone, so a cell of thousands of particles is one long invocation: the windowed tasks will show what that costs; this task measured nothing of the device.
10. **`LiquidSettleStates` is the parity's fixture**: `cases()` (each with its table in `props`: three tables are in use, the fixture's, `heavy_props()` and `light_props()`, so the solver is set up per table), `drawn(n, registry_props())`, and `tally` with `MUST_MEET` for the device's run. A state's fields are formed (`form`: `L.settle_fields` then `changed` cleared) and its pressures laid by hand; `edge_fill_at_the_words_end` has its lists alone formed (2049 particles in a 13 by 10 grid).
11. **The exactness probe** `tests/perf/exact_arith/gpu_liquid_math.gd` owes sections for `less64`, `sub64` and `mul64_32`; the rows of `test_liquid_math.gd`'s two new tests are the rows to give it.
12. **Names**: `value_under`, `cross_over`, `swap_places` stand for the twin's `less`, `cross`, `swap`; the unit guard `shaders_names_clear_of_metal_functors` will read the stage when it exists.
13. **The order of an exchange's two tries is law and is held by a state** (added in fix round 1): `exchange_with` tries the count one short before the reaching count, and `exchange_tries_tie` is the one state on which the other order leaves another result. The parity that reads `LiquidSettleStates` holds the shader to it; the drawn pairs do not (none of 4096 lays the tie).
14. **The asserts are not transcribed** (fix round 1): the pack now carries the twin's at the same reads (the stored credit's range in `due`; a shared word not negative in `pass_word`; the amount passed and a live receiver in `pass_amount`). They are no GLSL; none changes a result on a state the twin runs.

## 12. Every command that ran Godot

One Godot process at a time; the probe lock was checked absent before each; stdin from `/dev/null`; each with a time limit (the wrapper's own, raised by `GODOT_SAFE_TIMEOUT` where the table names it, and the shell tool's limit over every command; the imports ran a second or two each).

All through `tests/godot_safe.sh --path . --headless -d --script <script>` except the imports (`godot --headless --import --path .`, which runs no script under `-d`). "Scratch runner" is `run_new.gd` in the scratch folder, which runs the task's eight tests (or those named in `T18_ONLY`).

| Start to end | Command | Result |
| --- | --- | --- |
| 04:57:41 to 04:57:42 | import | exit 0 |
| 04:57:47 to 04:57:50 | scratch runner (red 1) | 8 run, 0 passed; no script error, exit status 1 |
| 04:57:57 to 04:57:58 | import | exit 0 |
| 04:57:58 to 04:58:02 | scratch runner | **RUN INVALID**, 4 script error lines: my state `ties_across_classes` laid a particle past `FRAC_ONE` (`append_particle`'s assert). The engine did not abort. Not a red of record |
| 04:59:15 to 04:59:22 | scratch runner | 8 run, 1 passed (the order test on the stub), "exchange: one for one" unmet |
| 05:00:01 to 05:00:06 | `probe_names.gd` (4096 drawn pairs' tally) | no script error |
| 05:00:37 to 05:00:44 | scratch runner | 7 failed, 1 passed |
| 05:01:00 to 05:01:06 | scratch runner | 8 run, 0 passed (the order test now counts the phases in which the pack acts) |
| 05:01:15 to 05:05:17 | **the unit suite, red** | 1047 run, 1039 passed, 8 failed; no script error, exit status 1 |
| 05:06:18 to 05:06:19 | import | exit 0 |
| 05:06:19 to 05:07:02 | scratch runner (green) | 8 of 8; no script error, exit status 0 |
| 05:07:47 to 05:23:45 | mutations 0 to 16, one run each (scratch runner, limit 300 s) | `mutations_task18.log`; mutation 13: **RUN STOPPED** by the wrapper at its cap of script errors (152 script error lines, the quotient's assert) |
| 05:24:22 | `probe_table.gd` (the tables' classes and viscosities) | no script error |
| 05:25:08 to 05:25:22, 05:25:32 to 05:25:46 | scratch runner, the states test | the new name met at once by states that did not tell the law; sharpened |
| 05:26:02 to 05:26:15 | scratch runner, the states test (red on the medium's name) | 3 run, 1 failed |
| 05:26:47 to 05:27:01 | the same, green | 188 states, 16 hand outcomes |
| 05:27:06 to 05:27:53 | mutation 10 again | fails the states test |
| 05:28:32 to 05:40:59 | mutations 17 to 32 | `mutations_task18.log` |
| 05:44:44 to 05:44:58 | scratch runner, the states test (red on the guard's name) | 3 run, 1 failed |
| 05:46:06 to 05:46:19 | the same, green | 190 states, 17 hand outcomes |
| 05:46:42 to 05:49:50 | mutations 23, 24, 33, 34 | 23 and 34 fail; 24 and 33 pass |
| 05:52:39 to 05:52:53 | scratch runner, the states test (the guard's state relaid) | green, 18 hand outcomes |
| 05:52:58 to 05:55:17 | mutations 24 again, 35 | both fail |
| 05:55:51 to 05:56:04 | scratch runner, the states test (red on the medium-by-out name) | 3 run, 1 failed |
| 05:56:21 to 05:56:37 | the same, green | |
| 05:56:42 to 05:58:35 | mutations 23 and 33 again | both fail |
| 05:59:21 to 05:59:48, 06:00:07 to 06:00:50 | `probe_ties.gd`, twice | tried 33600, differing 0, each |
| 06:01:10 to 06:01:23 | `probe_cost.gd` | no script error |
| 06:01:34 to 06:01:37 | import | exit 0, no error, no warning |
| 06:01:44 to 06:09:19 | the unit suite | 1047 of 1047; no script error, exit status 0 |
| 06:10:15 to 06:10:16 | the integration runner (`GODOT_SAFE_TIMEOUT=600`) | 11 run, 1 passed, 0 failed, 10 skipped; no script error |
| 06:10:22 to 06:12:33 | mutations 17, 26, 28 again | each passes all eight |
| 06:13:57 to 06:19:19 | the unit suite again (`GODOT_SAFE_TIMEOUT=900`) | 1047 of 1047 |
| 06:20:25 to 06:20:26 | import (after the header sentence) | exit 0 |
| 06:20:58 to 06:21:00 | import (after the two rows) | exit 0, no error, no warning |
| 06:21:00 to 06:26:21 | **the unit suite, of record** (`GODOT_SAFE_TIMEOUT=900`) | 1047 run, 1047 passed, 0 failed; `godot_safe: no script error (Godot's exit status 0).` |
| 06:26:21 to 06:26:23 | **the integration runner, of record** (`GODOT_SAFE_TIMEOUT=600`) | 11 run, 1 passed, 0 failed, 10 skipped; `godot_safe: no script error (Godot's exit status 0).` |

No new crash report in `~/Library/Logs/DiagnosticReports/` (checked at 05:08, 06:13 and after the last run: the newest Godot report is of 2026-12-16). The probe lock was absent at every check. No hook refused a command.

## 13. Files

In the commit:

- `src/liquids/liquid_math.gd` (modified)
- `tests/unit/test_liquid_math.gd` (modified)
- `tests/unit/test_liquid_settle_pack.gd` and its `.uid` (new)
- `tests/integration/liquids/liquid_settle_pack.gd` and its `.uid` (new)
- `tests/integration/liquids/liquid_settle_states.gd` and its `.uid` (new)
- under `tests/perf/liquids/settling/logs/device/` (new): `task18.md` (the record, in `task17.md`'s form); `unit_task18_red.log`, `unit_task18_red_names.log`, `unit_task18_red_medium_name.log`, `unit_task18_red_guard_name.log`, `unit_task18_red_medium_out_name.log`; `unit_task18.log` and `integration_task18.log` (the gates of record); `unit_task18_first.log`, `unit_task18_again.log`, `integration_task18_first.log` (the earlier green runs, kept for the times); `mutations_task18.log`; `names_probe_task18.log`, `cost_probe_task18.log`, `tries_order_probe_task18.log`

No line of `src/liquids/twin/` changed, no `.tres`, no shader.

Not in the commit: `project.godot` (the owner's, modified before the task, never staged). Scratch files (the runner, the probes, the mutation driver and its logs) are under `/private/tmp/claude-501/s/920716249564/scratchpad/t18`.

## 14. Self-review

- **The Interfaces, statement by statement.** `less64`, `sub64`, `mul64_32` have the brief's signatures and `mul64_32` asserts the fit. `LiquidSettleStates` holds the law tests' pair states by name, each with what it meets (`meets`), and the brief's edges, each found by name in `cases()`: the fill at the word's end (`edge_fill_at_the_words_end`), `p = 2^31 - 1`, the guard's two sides at 2_873_852 and 2_873_853, whole-cell particles of mercury, classes 2 and 1_048_575, credits at both ends. `LiquidSettlePack.run_phase(s, phase, ascending)` exists with that shape (its first parameter is spelled `p_s`, the object's member being `s`). No int holds a value past a word: section 10. The stores: section 10.
- **Decision 7**: section 3; no cap.
- **The eight notes**: section 7, each with its function and its test.
- **Found and mended in self-review**: the routine `mul64_32` allows a product of -2^63 and its comment says so, but no row laid it; two rows added (and the gates run again). The pack's first `optimum` held the gravity numerator before its division on a wrong reading of its range; mutation 29 showed the simpler form equal, the algebra shows it right, and the pack took the twin's form. The order test was green on a stub; it now counts the phases in which the pack acts.
- **Checked**: no `@warning_ignore`; no `GODOT_SAFE` set by hand; no new runner or probe in the tree (so the entry guard has nothing new to hold); `git diff --check` clean; the tree's pack and states are byte for byte the scratch finals the mutations restored to; `project.godot` unstaged.
- **Not done, by the task's bounds**: no GLSL, no include, no `STAGES_REREAD.md` rows, no exactness-probe sections (Task 19's).

## 15. Concerns

1. **The order of an exchange's two tries was held by no state at `beef3a8`** (mutation 17); **fix round 1 closes this.** The twin tries the count one short of the reach before the reaching count, and the pack does the same; swapped, every test of `beef3a8` passed. What I wrote here then was wrong in one part and is out of date in the other: I said a tie needs a vertical pair I could not lay, and that the pack's order was the twin's by reading, not by test. A tie needs both tries to leave the compression as it is and to stand at one distance either side of the particle's amount in the gravity; none was found in a vertical pair, by my searches or the review's; in a pair side by side of equal fills it stands, and it is the pass's best where the exchange with change has no receiver. My two searches of 33 600 small pairs did hold horizontal pairs and found none on which the order shows, because they laid every water of one key: the exchange with change then always has a receiver (the crossing group holds one) and stands under both tries. The review found the state; `exchange_tries_tie` lays it, and the order is now held by test (the last section).
2. **The re-read rule (R165) cannot be seen from GDScript** (mutation 16). The pack's stores are written in the rule's order and section 11, item 1 lists them; Task 19 owes the rows of `STAGES_REREAD.md` and its windowed parity is the first test of it.
3. **Two flag bits in the scratch beyond decision 7's letter** (`WORK_OUT`, `WORK_UPPER`; section 5): my call, with the reason and the mutations that show the need. The buffer is still two words a slot.
4. **Names and states of my own.** Two laid names dropped as unreachable, one held at none by `NEVER_MET`; four names and three states that come from no law test of Tasks 3 to 9, read from the twin's text and derived by hand (section 8). They want a reviewer's eye as law: if one of them misreads the spec, the twin and the pack agree with each other and with my figure all the same.
5. **Time**: the new tests add about 50 s to a unit suite of about 4.5 min (section 9), most of it one state. No count trimmed.
6. **Cost on the device** (section 11, item 9): every valuation scans the pair's two runs; a crowded cell is one long invocation. Not measured here.
7. **`LiquidMath`'s three routines have no GLSL function until Task 19**; the file's header now says so. The exactness probe owes their sections.
8. **The base count** was 1039, not the context file's 1038 (section 1).
9. **Two mutants are equal forms** (26, 28) and are not gaps.
10. One scratch run was `RUN INVALID` (a fault of my own state, 4 script error lines) and one mutation run `RUN STOPPED` (the wrapper's cap); neither aborted the engine and neither is counted as a red or a green.

## Fix round 1 (2026-12-23)

The review (`review-18-report.md`) found one Important gap and five Minors. All six are taken in one commit on top of `beef3a8`: `1b5c718`, `test(liquids): the tie of an exchange's two tries is laid and held; the pack takes the twin's asserts`, with the two trailers, staged by path, not pushed; `project.godot` not staged. No line of `src/liquids/twin`, no shader, no `.tres`; `src/liquids/liquid_math.gd` and its test are as at `beef3a8`. No cap arose. Status of the task after the round: **DONE**.

Gates of the round, on the tree as committed, both through `tests/godot_safe.sh`: the unit suite, 07:15:01 to 07:19:26, **1047 run, 1047 passed, 0 failed**, no `WARNING` line, `godot_safe: no script error (Godot's exit status 0).` (`unit_task18_fix1.log`; 4 min 25 s, against 5 min 21 s at `beef3a8`); the integration runner, 07:19:26 to 07:19:28, **11 run, 1 passed, 0 failed, 10 skipped**, `godot_safe: no script error (Godot's exit status 0).` (`integration_task18_fix1.log`). The total is unchanged: the round adds a state, a name to meet, a name never to meet and checks inside the task's tests, and no test.

### F1. The tie of an exchange's two tries (Important 1)

**What the state showed against the review's figures: it ties as given, and every figure of the review's is what my runs and my arithmetic give.**

| | The review | This round |
| --- | --- | --- |
| the two tries' value | (0, -28_006_760_182_710_272) | by hand: (-32 * 221_184 + 34 * 16_384) * 2^32 = -6_520_832 * 2^32, the same; by `LiqSettlePotential` on the state as laid: the same for 3 and for 5 sixteenths |
| the twin's first pass | kind 4, i 0, m 2 | the same, under both walks |
| the swaps with particles 3 and 4 | -26_880_860_275_867_648, -27_584_547_717_644_288 | the same, by hand and by run |
| the change, which has no receiver | -28_147_497_671_065_600 | the same, by hand and by run |
| after phase 1, the pack | cells [6, 5, 5, 5, 5, 6, 6], amounts [259_717, 264_571, 327_680, 98_304, 131_072, 131_072, 491_520] | the same from the twin and the pack, and derived by hand through its four passes |
| after phase 1, the tries the other way | cells [6, 5, 5, 6, 5, 5, 6], the amounts as laid | the same from mutation 17 |

The steps, in the order asked:

1. **The name, red.** "exchange: the two tries at one value, the count one short taken" in `MUST_MEET`. `tally` counts it where the twin's choice is read before it is applied (`_tally_taken`, the exchange's branch, through the new `_tries_tie`): when the exchange taken is the count one short, the reaching try is valued as the twin values a try (the compression of its net transfer, `LiqSettlePotential.transfer_pair`) and held beside the value the choice carries. `unit_task18_fix1_red_tie_name.log`, 07:02:13 to 07:02:25, the states test (with the two routine tests the scratch runner always runs): 3 run, 2 passed, 1 failed; `unmet ["exchange: the two tries at one value, the count one short taken"]`; `godot_safe: no script error (Godot's exit status 1).` The 190 states of `beef3a8` meet "one short of the reaching count" and none ties.
2. **The state**, `exchange_tries_tie` in `LiquidSettleStates._whole_cases`, as the review lays it (fixture "h", the fixture's table; a: mercury 262_144 and 262_144, water 327_680; b: water 65_536, 131_072, 131_072, 524_288; `W_SOLUTE_A = H.ASH` on particles 2, 3, 4, 6). Its comment derives by hand:
   - why the two values are equal: in a pair side by side a cell of M of mercury under W of water holds rho_m * M^2 + rho_w * W * (2 * M + W); when t of mercury crosses to b and s of water to a the part that depends on s is 2 * rho_w * (s^2 - s * (F_b - F_a + 2 * t)), which at equal fills is 2 * rho_w * ((s - t)^2 - t^2): the group's sum counts by its distance from the particle's amount alone. S8's walk sums 1, 3, 5 sixteenths against a particle of 4: the count one short (3) and the reaching count (5) stand one sixteenth either side;
   - the value's figure, -28_006_760_182_710_272, and that both tries leave the compression as it is;
   - the first pass's choice: every other candidate valued or ruled out (the moves, the swaps, the exchanges out of b, particle 1's tries, the shares), the change under the tries but refused for want of a receiver, which is what the solute words are for; S8 gives the count one short first and S7 a tie to the first;
   - why a pair side by side (in a vertical pair the upper cell's height puts the tie where the lower cell is a whole cell fuller, over a cell, where the two tries change the compression unlike; no search found one).
   The outcome after the stage is the nineteenth hand outcome of `settle_pack_equals_twin_on_states` (`leaves`: cells and amounts), derived in that test's comment through the four passes: the exchange; the ash key's share of 32_768 from particle 6 to particle 3 (optimum 65_536, paced by water; valued -105_553_116_266_496, under the mercury share's -10_424_999_018_496); mercury's share of 2427 from particle 0 to particle 1 (2_147_483_648 / 884_736, toward zero); then nothing (mercury's optimum 229_376 / 884_736 = 0, the ash key marked, the exchange share that would take the mercury back without a water key in both cells). All of it is by hand; the whole candidates of the second to fourth passes are surveyed by their reasons, not valued one by one, and the comment says so. I checked the figures with a scratch script of my own arithmetic (the spec's potential in Python, not the twin) before writing them.
3. **Green, and mutation 17.** The eight tests, 07:11:16 to 07:11:55: 8 of 8, 191 states, 86 names met and none of `NEVER_MET`, 19 hand outcomes, `no script error (Godot's exit status 0)`. Mutation 17 on that tree, 07:13:10 to 07:13:49 (`mutations_task18_fix1.log`, run 1): 8 run, 7 passed, 1 failed, `settle_pack_equals_twin_on_states`: `exchange_tries_tie, phase 1: PLAIN equal, the tally's run equal, the pack particles[6]: twin 259717, gpu 262144`, the stage likewise, and the hand outcome off (`cells [6, 5, 5, 6, 5, 5, 6] for [6, 5, 5, 5, 5, 6, 6]`); `godot_safe: no script error (Godot's exit status 1).` No code file changed between that run and the gates.
4. **The sentences corrected**: the comment of `exchange_with` in the pack (the order is law; what a tie needs; none found in a vertical pair; where it stands side by side; the state that holds it); `task18.md`'s section on the mutation checks; this report's mutation table (17), the sentence under it, concern 1 of section 15, and two items added to section 11 (13 and 14). `LiquidSettleStates`' header now names four pairs no law test lays.

`tie_state_probe_task18_fix1.log` (07:12:29 to 07:12:30) is the run behind the table's right column. `names_probe_task18_fix1.log` (07:14:41 to 07:14:45): over 4096 drawn pairs the tie's name is met 0 times, so the state alone holds the order.

### F2. The Minors

- **M1, the twin's asserts.** In the pack: `due` asserts the stored credit in -POS_ONE to POS_ONE where it reads it (`LiqSettleSink._stored`); `pass_word` the giver's shared word not negative; `pass_amount` the amount passed 1 to the giver's, and a live receiver (`LiqSettlePair.pass_amount`). Each is an assert alone: no statement of the stores moved, so the store orders of section 11, item 1 stand. `asserts_probe_task18_fix1.log` (07:13:01 to 07:13:02) lays a state or a call to break each and shows the four messages; the wrapper calls that run `RUN INVALID: 40 script error line(s)`, as meant; it is no red and no green of any test, and the engine did not abort. Not taken, because the review did not name them and they guard the candidate's own logic rather than a read of the state: the twin's other asserts of `pass_amount`, `cross` and `swap` (a particle passing to itself, an out particle, two keys, the mirror in the pair).
- **M2, the text guard.** It refuses every shift that is not one of the stage's forms (`1 << 16`, `1 << 17`, `1 << 20` as constants; `<< 1`, `<< 2`, `<< CAP_SHIFT`, `<< POS_SHIFT`; `>> SETTLE_RHO_SHIFT`) and every integer literal past a word, and holds `CAP_SHIFT` 4 and `POS_SHIFT` 16. Red on a copy of the pack with `(hi << 32) | lo` in `value_under` (`mutations_task18_fix1.log`): the guard as it was passes it (run 2, 07:06:48 to 07:06:49); the guard of the round fails on it, `offenders ["line 639: a shift that is none of the stage's forms (it could join or split two words)"]`, and the seven other tests pass (run 3, 07:13:49 to 07:14:28). What it still cannot refuse, said in its comment only by what it does refuse: a join built from two allowed shifts (`<< POS_SHIFT` twice); the asserts and the range rows hold the sums. `GLSL_TAKEN`: the rest of GLSL 4.50's keywords, reserved words and built-in functions (the specification's sections 3.6 and 8) and the Vulkan dialect's types, 271 names from my reading of the specification from memory, 469 in all; the eight the review names are among them; no name of the pack collides (302 read).
- **M3, the order test.** `acted_many` counts the phases of more than one pair in which the pack changes the state: 11 of 15, at least 8 asked, beside the 100 asked of all phases (177). The descending run is dropped where a phase holds one pair or none; the two scratch runs stay for every phase of every state, `edge_fill_at_the_words_end` among them; the stage in both orders stays for every state. 1734 comparisons for 2470; the test took 20.4 s in the gate against 28.3 s.
- **M4, the record.** `mutations_task18.log`'s header, `task18.md` and this report (the sentence under the mutation table) now say that mutations 17, 26 and 28 ran last at 06:10:22 to 06:12:33, before the two last edits of 06:20, and not on the tree as committed. `task18.md` says that the tie probe's first run has no log.
- **M5, "share: the giver left dead".** In `NEVER_MET`, counted by `tally` where a share is taken (the share's amount is the giver's), held at none by the states test over 191 states, with its reason at the list. Over 4096 drawn pairs: 0 (`names_probe_task18_fix1.log`).

### F3. The time

The new tests' clocks in `unit_task18_fix1.log`: states 11 535 ms, drawn 4 939 ms, order 20 448 ms, scene 1 867 ms: about 39 s, about 50 s at `beef3a8`. The order test's fall is the round's (M3). The rest is the machine's: the drawn pairs' test, untouched, took 4.9 s against 6.0 s.

### F4. Every command of the round that ran Godot

| Start to end | Command | Result |
| --- | --- | --- |
| 07:02:13 to 07:02:25 | scratch runner, the states test (the tie's name laid, no state) | 3 run, 1 failed: the name unmet; no script error, exit status 1 |
| 07:06:48 to 07:06:49 | mutation J (a shift join), the text guard as at `beef3a8` | 3 run, 3 passed |
| 07:11:16 to 07:11:55 | scratch runner, the eight tests, every change of the round in | 8 of 8; no script error, exit status 0 |
| 07:12:29 to 07:12:30 | `probe_tie_state.gd` | no script error |
| 07:13:01 to 07:13:02 | `probe_asserts.gd` | **RUN INVALID** by design, 40 script error lines: the four asserts |
| 07:13:10 to 07:13:49 | mutation 17 | 8 run, 1 failed (the states test) |
| 07:13:49 to 07:14:28 | mutation J, the guard of the round | 8 run, 1 failed (the text guard) |
| 07:14:41 to 07:14:45 | `probe_names_fix1.gd` (4096 drawn pairs' tally) | no script error |
| 07:15:00 to 07:15:01 | import | exit 0, no error, no warning |
| 07:15:01 to 07:19:26 | **the unit suite** (`GODOT_SAFE_TIMEOUT=900`) | 1047 run, 1047 passed, 0 failed; no script error, exit status 0 |
| 07:19:26 to 07:19:28 | **the integration runner** (`GODOT_SAFE_TIMEOUT=600`) | 11 run, 1 passed, 0 failed, 10 skipped; no script error, exit status 0 |

All through the wrapper but the import; one at a time; the probe lock absent at each check; stdin from `/dev/null`. No hook refused a command. No new crash report (the newest is of 2026-12-16).

### F5. Files of the round's commit

- `tests/integration/liquids/liquid_settle_states.gd`: the name, `_tries_tie`, the state and its derivation, `NEVER_MET`'s second name with its count and reason, the header's sentence.
- `tests/integration/liquids/liquid_settle_pack.gd`: the four asserts, `exchange_with`'s comment, two paragraphs of the header (the shifts, the asserts). No statement of the stage changed.
- `tests/unit/test_liquid_settle_pack.gd`: the nineteenth hand outcome and its derivation, the order test's one count and its dropped runs, the text guard's shift and literal rules, `GLSL_TAKEN`.
- under `tests/perf/liquids/settling/logs/device/`: `unit_task18_fix1_red_tie_name.log`, `unit_task18_fix1.log`, `integration_task18_fix1.log`, `mutations_task18_fix1.log`, `tie_state_probe_task18_fix1.log`, `asserts_probe_task18_fix1.log`, `names_probe_task18_fix1.log` (new); `task18.md` (two sentences corrected, the section "Fix round 1" added); `mutations_task18.log` (two sentences of its header corrected).

### F6. What stands after the round

Of section 15's concerns: 1 is closed. 2 (R165 unseen by GDScript), 6 (the device's cost) and 7 (`LiquidMath`'s three routines without GLSL until Task 19) stand as they were and are Task 19's. 3 is ruled (R306: the two flag bits stand). 4: the review confirmed the three states and the two dropped names; both dropped names are now held at none. 5: the tests add about 39 s.

One thing of my own to name: `GLSL_TAKEN`'s 271 added names are from memory of the specification, not from its text; the names the review listed are in, and a name missing from it can only let a collision pass, never fail a clean pack.

### Processes stopped (fix round 1)

none. I sent no signal to any process in this round. The run `probe_asserts.gd` ended by itself (its own `quit`); the wrapper stopped nothing. No background task or wait loop of mine is running at hand-back.

## Processes stopped:

none by me: I sent no signal to any process, and no background task or wait loop of mine is running at hand-back. One stop to know of: in mutation 13's run (05:20:51 to 05:21:15) `tests/godot_safe.sh` stopped its own Godot child at its cap of 100 script errors (`RUN STOPPED`); that process was started by that same command of mine, and the wrapper's stop can reach no other.

## The controller's dated note (2026-12-23, ruling R308)

The green run of the eight tests named in "Fix round 1" (07:11:16 to 07:11:55, "8 of 8; no script error, exit status 0") has no log kept. Its counts (191 states, 86 names, 19 hand outcomes) are shown by `unit_task18_fix1.log` and the mutation logs; its wrapper line is the implementer's word alone. The gates of record of the round are `unit_task18_fix1.log` and `integration_task18_fix1.log`.
