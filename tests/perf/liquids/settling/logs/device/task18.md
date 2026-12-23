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

`mutations_task18.log`: 36 changes of the pack, each run alone on the eight new tests through the wrapper, the pack restored and compared byte for byte after each. 30 fail a test; one (13, N3's numerator not held before the division) fails the quotient's assert and the wrapper stops the run at its cap of script errors, `RUN STOPPED`, with no abort of the engine; one (29) is the form the pack then took; four are left standing: 16 (the order of two stores, which GDScript cannot see), 17 (the order of an exchange's two tries, which no state lays: `tries_order_probe_task18.log`, 33 600 small pairs in each of two runs, none on which the order shows) and 26 and 28 (equal forms). Mutations 10, 23, 24 and 33 passed every test at first; each brought a name to `MUST_MEET` and a state to `LiquidSettleStates` (`sink_medium_at_equal_amounts`, `sink_medium_of_two_substances`, `guard_closed_by_an_out_particle`) and fails since.

## The scratch probes

Run through the wrapper from the scratch folder, not in the tree:

- `names_probe_task18.log` (05:00:01 to 05:00:06): the tally of 4096 drawn pairs by name, as the list stood then. "exchange: one for one" is met by none, which with its reason (the swap of the same two particles stands first) put the name in `NEVER_MET`.
- `cost_probe_task18.log` (06:01:10 to 06:01:23): the pack's stage by state beside the twin's.
- `tries_order_probe_task18.log` (06:00:07 to 06:00:50; a first run of the same size at 05:59:21 to 05:59:48): the pack against a copy with an exchange's two tries the other way, on small pairs of mercury over or beside water.
- A probe of the tables' classes and viscosities (05:24:22), no log kept.
