# The headless gates after the settling plan's Task 18 (2026-12-23)

Task 18 writes no shader and opens no window. It writes the settle stage out in the device's form in GDScript, `LiquidSettlePack` (`tests/integration/liquids/liquid_settle_pack.gd`): one invocation a cell, every value past a signed word held as two words through `LiquidMath`, the device's stores, the scratch `settle_work` as its own array. It adds the word routines `less64`, `sub64` and `mul64_32` to `LiquidMath`, lays the states the stage is judged on (`LiquidSettleStates`: 190 states, 85 names their tally must meet, the drawn pairs), and holds the pack equal to the twin's stage (`LiqSettle`) by headless tests. Task 19 transcribes the pack into `liq_settle.glsl`.

Every run went through `tests/godot_safe.sh` under `-d`, one Godot process at a time, stdin from `/dev/null`, each with a time limit; no new crash report in `~/Library/Logs/DiagnosticReports/` (the newest is of 2026-12-16). Clock times from `date`, PST. Each log's last line, `exit N`, is the wrapper's exit status appended by the command that ran it.

## Totals

| run | log | time | run | passed | failed | the wrapper's last line |
| --- | --- | --- | --- | --- | --- | --- |
| the base, Task 17's last unit run | `unit_task17.log` | 02:31:46 to 02:36:17 | 1038 | 1038 | 0 | no script error |
| red, the names before the states (scratch runner of the eight new tests) | `unit_task18_red_names.log` | 04:57:47 to 04:57:50 | 8 | 0 | 8 | `godot_safe: no script error (Godot's exit status 1).` |
| red, the states laid (the unit suite) | `unit_task18_red.log` | 05:01:15 to 05:05:17 | 1047 | 1039 | 8 | `godot_safe: no script error (Godot's exit status 1).` |
| the unit suite, green first | `unit_task18_first.log` | 06:01:44 to 06:09:19 | 1047 | 1047 | 0 | `godot_safe: no script error (Godot's exit status 0).` |
| the integration runner, first | `integration_task18_first.log` | 06:10:15 to 06:10:16 | 11 | 1 | 0 (10 skipped) | `godot_safe: no script error (Godot's exit status 0).` |
| the unit suite again, for its wall time | `unit_task18_again.log` | 06:13:57 to 06:19:19 | 1047 | 1047 | 0 | `godot_safe: no script error (Godot's exit status 0).` |
| **the unit suite, the tree as committed** | `unit_task18.log` | 06:21:00 to 06:26:21 | 1047 | 1047 | 0 | `godot_safe: no script error (Godot's exit status 0).` |
| **the integration runner, the tree as committed** | `integration_task18.log` | 06:26:21 to 06:26:23 | 11 | 1 | 0 (10 skipped) | `godot_safe: no script error (Godot's exit status 0).` |

The first three green runs are of the tree before its last two edits, neither of them a change of the pack, of a state or of `LiquidMath`: two rows added to `liquid_math_mul64_32_edges` (the product -2^63, reached two ways) and a sentence of `LiquidSettleStates`' header comment. The import (06:20:58 to 06:21:00, exit 0, no error and no warning) and the two runs in bold followed those edits and are the gates of record.

No warning in any run (no `WARNING` line in a log). The suite's count before the task is 1039, not the 1038 of `unit_task17.log`: `lost_read_counts_follow_buffer_rows` came with commit `2d365f9`, after that log. The names of `unit_task18.log` are those of `unit_task17.log`, that test and the task's eight.

The integration runner's eleven are the base's: `liquid_table_refused` passes, the ten others skip for want of a rendering device. The two new classes under `tests/integration/liquids/` carry no `test_` prefix and the runner does not take them for tests.

## The red run's failing tests

`unit_task18_red.log`: `LiquidMath`'s three routines and the pack were stubs that answer wrongly; the states and the tally were whole. The eight new tests fail and no other:

- `liquid_math_less64_sub64`: sixteen rows `[false, false, ...]` for the hand rows, 1024 drawn mismatches.
- `liquid_math_mul64_32_edges`: the fourteen hand rows wrong, 1024 drawn mismatches.
- `settle_pack_range_rows`: every list wrong, 30 rows beside the twin's routines.
- `settle_pack_equals_twin_on_states`: 187 states, 337 comparisons wrong (`level_three_one, phase 1: PLAIN equal, the tally's run equal, the pack particles[0]: twin 180223, gpu 81920`), `unmet []`, the hand outcomes off (`level_three_one: cells [5, 5, 5, 6] for [6, 5, 5, 6]`): the tally is met whole and the failure is the pack's.
- `settle_pack_equals_twin_drawn`: 639 of 1024 pairs wrong, the twin's `PLAIN` walk equal on each.
- `settle_pack_order_free`: `0 in which the pack acts`.
- `settle_pack_every_kind_scene`: 12 of 12 substeps wrong.
- `settle_pack_text_guards`: `missing ["invocation", "settle_pair", "walk_start", ...]`.

`unit_task18_red_names.log` is the run before it, with `MUST_MEET` laid and no state: `settle_pack_equals_twin_on_states` fails on `got 0 state(s) ... unmet [...]`, every name of the list. Four names came later. Three were laid before their states and seen unmet in a run of that test alone: `unit_task18_red_medium_name.log` (05:26:02 to 05:26:15), `unit_task18_red_guard_name.log` (05:44:44 to 05:44:58), `unit_task18_red_medium_out_name.log` (05:55:51 to 05:56:04). The fourth, the medium's most viscous substance, was met at once in its first forms by states that did not tell the law, and took its present form together with its state: it was not seen unmet in its final wording. Each of these three logs: 3 run (the two routine tests and the states test), 2 passed, 1 failed, `no script error (Godot's exit status 1)`.

## The time the new tests add

Each test prints its own clock. In `unit_task18_first.log` (a run of 7 min 35 s, the machine loaded), in `unit_task18_again.log` (5 min 22 s) and in `unit_task18.log` (the gate of record, 5 min 21 s):

| test | first | again | of record | what it runs |
| --- | --- | --- | --- | --- |
| `settle_pack_equals_twin_on_states` | 21 792 ms | 13 774 ms | 13 821 ms | 190 states: the twin, its `PLAIN` walk, the tally's run and the pack in each of four phases, and the stage whole |
| `settle_pack_equals_twin_drawn` | 9 736 ms | 5 904 ms | 5 955 ms | 1024 drawn pairs: the twin, its `PLAIN` walk and the pack, the stage whole |
| `settle_pack_order_free` | 39 176 ms | 27 998 ms | 28 292 ms | 190 states: the pack four times in each of four phases (ascending, descending, two scratches) and the stage in both orders |
| `settle_pack_every_kind_scene` | 2 158 ms | 2 257 ms | 2 240 ms | twelve substeps of the scene: the twin twice, the pack twice |
| `settle_pack_range_rows`, `settle_pack_text_guards`, the two routine tests | under 30 ms together | the same | the same | |
| together | about 73 s | about 50 s | about 50 s | |

The scratch runner of the eight tests alone took 44 s from start to end in each of the last three mutation runs (06:10:22 to 06:12:33), which pass every test. So the new tests add about 50 s to the unit suite on this machine when nothing else loads it: the red run took 4 min 02 s with the stubs in place (the eight tests about 6 s of it by their own clocks: the states test 3 839 ms, the drawn pairs 1 430 ms), and the two later runs of the whole suite 5 min 22 s and 5 min 21 s. The 7 min 35 s of `unit_task18_first.log` is a loaded machine's: the new tests' own clocks are longer there in about the same ratio (73 s for 50 s). More than half of the pack's time is on one state, `edge_fill_at_the_words_end` (2049 particles, 2048 of them in one cell: 4 680 ms a stage, against 6 885 ms for the stage on all 190 states; `cost_probe_task18.log`), which the order test runs in each order and on each scratch. No count was trimmed.

## The mutation checks

`mutations_task18.log`: 36 changes of the pack, each run alone on the eight new tests through the wrapper, the pack restored and compared byte for byte after each. 30 fail a test; one (13, N3's numerator not held before the division) fails the quotient's assert and the wrapper stops the run at its cap of script errors, `RUN STOPPED`, with no abort of the engine; one (29) is the form the pack then took; four are left standing: 16 (the order of two stores, which GDScript cannot see), 17 (the order of an exchange's two tries, which no state of this commit lays: `tries_order_probe_task18.log`, 33 600 small pairs in each of two runs, none on which the order shows; corrected in fix round 1: a tie exists in a pair side by side, the review found it, the state `exchange_tries_tie` lays it and mutation 17 fails since, see below) and 26 and 28 (equal forms). (Corrected in fix round 1: `mutations_task18.log`'s last runs of 17, 26 and 28, at 06:10:22 to 06:12:33, were on the tree before its two last edits of 06:20, not on the tree as committed.) Mutations 10, 23, 24 and 33 passed every test at first; each brought a name to `MUST_MEET` and a state to `LiquidSettleStates` (`sink_medium_at_equal_amounts`, `sink_medium_of_two_substances`, `guard_closed_by_an_out_particle`) and fails since.

## The scratch probes

Run through the wrapper from the scratch folder, not in the tree:

- `names_probe_task18.log` (05:00:01 to 05:00:06): the tally of 4096 drawn pairs by name, as the list stood then. "exchange: one for one" is met by none, which with its reason (the swap of the same two particles stands first) put the name in `NEVER_MET`.
- `cost_probe_task18.log` (06:01:10 to 06:01:23): the pack's stage by state beside the twin's.
- `tries_order_probe_task18.log` (06:00:07 to 06:00:50): the pack against a copy with an exchange's two tries the other way, on small pairs of mercury over or beside water. A first run of the same size at 05:59:21 to 05:59:48 has no log: the second run's log took its place (corrected in fix round 1).
- A probe of the tables' classes and viscosities (05:24:22), no log kept.

## Fix round 1 (2026-12-23)

The review of the commit `beef3a8` found one Important gap and five Minors; this round takes all six, on top of that commit. The sections above are the record of `beef3a8` and keep its figures (190 states, 85 names, 18 hand outcomes), with the two sentences the review named corrected in place and marked.

### The tie of an exchange's two tries (Important 1)

The review found a state in which an exchange's two tries stand at one value and the order of the two decides the pass: a pair side by side, both cells at 13 sixteenths, particle 0 (a quarter of mercury) against b's water of 1, 2, 2 and 8 sixteenths, with a solute word on four of the five waters so that the exchange with change has no receiver. My concern 1 at `beef3a8` said I could lay none; that was wrong for a horizontal pair.

- The name first: "exchange: the two tries at one value, the count one short taken" in `MUST_MEET`, counted by `tally` where the twin's choice is read before it is applied (`_tries_tie`: the reaching try valued by `LiqSettlePotential` on the pair as it stands and held beside the value the twin's choice carries). `unit_task18_fix1_red_tie_name.log` (07:02:13 to 07:02:25, the states test with the two routine tests): 3 run, 2 passed, 1 failed, `unmet ["exchange: the two tries at one value, the count one short taken"]`, `godot_safe: no script error (Godot's exit status 1).` None of the 190 states met it.
- The state, `exchange_tries_tie`, as the review gives it. Its comment in `LiquidSettleStates` derives the tie by hand (in a pair side by side of equal fills the water's sum counts by its distance from the mercury's amount alone; 3 and 5 sixteenths stand either side of 4; each try is valued (-32 * 221_184 + 34 * 16_384) * 2^32 = -28_006_760_182_710_272) and the rest of the first pass; the outcome of the stage, four passes, is derived by hand in the comment of `settle_pack_equals_twin_on_states` and is the nineteenth hand outcome: cells [6, 5, 5, 5, 5, 6, 6], amounts [259_717, 264_571, 327_680, 98_304, 131_072, 131_072, 491_520].
- Against the review's figures (`tie_state_probe_task18_fix1.log`, 07:12:29 to 07:12:30, the state read from `LiquidSettleStates.cases()`): the twin's first choice is kind 4, i 0, m 2, value (0, -28_006_760_182_710_272) under both walks; `LiqSettlePotential` values particle 0 against 3 and against 5 sixteenths of water alike, against 1 at -26_880_860_275_867_648, against 2 at -27_584_547_717_644_288 and against 4 (the change's transfer) at -28_147_497_671_065_600; the twin and the pack leave the cells and amounts above after phase 1. Every figure is the review's. The state ties as given.
- Mutation 17 again (`mutations_task18_fix1.log`, run 1, 07:13:10 to 07:13:49, on the tree that was then gated and committed): 8 run, 7 passed, 1 failed: `settle_pack_equals_twin_on_states`, `exchange_tries_tie, phase 1: PLAIN equal, the tally's run equal, the pack particles[6]: twin 259717, gpu 262144`, and the hand outcome off: `cells [6, 5, 5, 6, 5, 5, 6] for [6, 5, 5, 5, 5, 6, 6]` with the amounts as laid, which is what the review's swapped copy left. `godot_safe: no script error (Godot's exit status 1).`
- The drawn pairs do not lay the tie: over 4096 of them the name is met 0 times (`names_probe_task18_fix1.log`, 07:14:41 to 07:14:45). The state is what holds the order.

### The Minors

1. **The twin's asserts in the pack.** `due` asserts the stored credit in its range where it reads it; `pass_word` the giver's shared word not negative; `pass_amount` the amount passed 1 to the giver's and the receiver live. `asserts_probe_task18_fix1.log` (07:13:01 to 07:13:02) is a scratch run laid to break each: the four messages are printed, the credit's at each of the holder's 17 askings; the wrapper's line is `RUN INVALID: 40 script error line(s)`, as meant, and the run is neither a red nor a green run of any test. The engine did not abort.
2. **The text guard.** It now refuses a shift that is none of the stage's forms (the three constants `1 << 16`, `1 << 17`, `1 << 20`; `<< 1`, `<< 2`, `<< CAP_SHIFT`, `<< POS_SHIFT`; `>> SETTLE_RHO_SHIFT`) and an integer literal past a word, and holds the two named shifts at 4 and 16. `mutations_task18_fix1.log`: the pack with `(hi << 32) | lo` in `value_under` passed the guard as it was (run 2, 07:06:48 to 07:06:49: 3 run, 3 passed) and fails it now (run 3, 07:13:49 to 07:14:28: 8 run, 7 passed, 1 failed, `offenders ["line 639: a shift that is none of the stage's forms (it could join or split two words)"]`; the seven others pass, the join changing no result in GDScript). `GLSL_TAKEN` takes the rest of GLSL 4.50's keywords, reserved words and built-in functions and the Vulkan dialect's types: 271 names added, 469 in all; no name of the pack is among them (302 names read).
3. **The order test.** One count holds that the pack acts in a phase of several pairs: 11 of the 15 such phases, at least 8 asked (beside the 100 phases in which it acts at all: 177). A phase of one pair or none is no longer run descending; its two scratch runs stay, `edge_fill_at_the_words_end`'s among them, and the stage is still run in both orders for every state. 1734 comparisons, 2470 before.
4. **The record.** `mutations_task18.log`'s header and this file's section on the mutation checks said mutations 17, 26 and 28 were run again "on the tree as committed": they ran at 06:10:22 to 06:12:33, before the two last edits of 06:20 (two rows of a routine test and a sentence of a header comment; neither to the pack nor to a state). Both now say so. The first run of the tie probe (05:59:21 to 05:59:48) has no log: the second run's log took its place; the scratch probes' section says so.
5. **"share: the giver left dead"** stands in `NEVER_MET` beside "exchange: one for one", counted by `tally` where a share is taken (the share's amount is the giver's) and held at none by the states test; the reason is written at the list. Over 4096 drawn pairs it is met 0 times (`names_probe_task18_fix1.log`).

### The gates of the round

| run | log | time | run | passed | failed | the wrapper's last line |
| --- | --- | --- | --- | --- | --- | --- |
| the unit suite, the tree as committed | `unit_task18_fix1.log` | 07:15:01 to 07:19:26 | 1047 | 1047 | 0 | `godot_safe: no script error (Godot's exit status 0).` |
| the integration runner, the tree as committed | `integration_task18_fix1.log` | 07:19:26 to 07:19:28 | 11 | 1 | 0 (10 skipped) | `godot_safe: no script error (Godot's exit status 0).` |

The import before them: 07:15:00 to 07:15:01, exit 0, no error and no warning. No `WARNING` line in either log. The suite's total is unchanged, 1047: the round adds a state, a name to meet, a name never to meet and checks inside the task's tests, and no test. No code file changed between mutation 17's run and the gates, nor after them. The suite's wall time is 4 min 25 s (5 min 21 s at `beef3a8`); the new tests' own clocks: `settle_pack_equals_twin_on_states` 11 535 ms (13 821 ms), `settle_pack_equals_twin_drawn` 4 939 ms (5 955 ms), `settle_pack_order_free` 20 448 ms (28 292 ms), `settle_pack_every_kind_scene` 1 867 ms (2 240 ms): about 39 s together, about 50 s before. Not all of the difference is the round's: the machine was quicker in this run (the drawn pairs' test, which the round did not touch, took 4.9 s against 6.0 s, and the states test, with a state more, 11.5 s against 13.8 s). The order test's part is the round's: it runs 1734 comparisons where it ran 2470.

Every run of the round under `-d` went through `tests/godot_safe.sh` (every run but the import), one Godot at a time, with a time limit, stdin from `/dev/null`, the probe lock checked absent before each. No new crash report in `~/Library/Logs/DiagnosticReports/` (the newest is of 2026-12-16).
