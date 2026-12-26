# Spike 8: the candidate's five cures on the device, held to the twin; K11

Task F1 of amendment 3's plan (`docs/superpowers/plans/2026-12-26-liquid-settling-amendment-3.md`; the brief and its context are in `.superpowers/sdd/2026-11-23-liquid-settling/task-F1-brief.md` and `task-F1-context.md`). Done on 2026-12-26 from 04:53, in the scratch worktree `/private/tmp/claude-501/s/920716249564/scratchpad/a3dev` (detached at `079f573`, with `spike-7/spike-4.diff` applied, then this spike's changes). The worktree's whole change against `079f573` is `spike.diff`; the runners are in `tools/`, every log in `logs/`. No file of the repository outside this folder and the README's paragraph changed.

Driver lines as the logs print them: **"Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max"** and **"Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)"**.

## 1. The answer

**The device equals the twin under LZ word for word, through each of the five cures, on both drivers.** The four cures of the settle stage (`rounds4`, `seatshare`, `loudway`, `liqfall`) went into spike 6's two shaders one at a time, each followed by a parity run that was 0; S33 (`lone`) went into `liq_merge_split.glsl` and was compared through the boundary. Over the states compared every count of the cures is above 0. The five game scenes (the two-liquid pour among them) agree with the twin at every tick's hash point on both drivers and end on the reference hashes of spike 7's LZ runs. Each of the five mutants turned the check red.

**K11 is met on both drivers** (section 7): T1, LZ's four settle phases on poured tick 57, 1.98 ms on Vulkan and 1.66 ms on Metal for a gate of 3.0 (the tree's 31.4 and 29.8); T2, no call of 12 substeps at or over 100 ms in poured, wash or fill on either driver (the longest 67.6 ms). The machine was loaded through every run (26 to 42) but the Metal T1 retake (7); a first Metal T1 take under a load of 31 read 3.16 ms and is kept.

## 2. Steps 1 to 3: the copy is the law, and spike 6's device equals its twin

- **Step 1.** `git worktree add --detach .../a3dev 079f573`; `git apply spike-7/spike-4.diff` (clean); `godot --headless --import --path .` exit 0, no error line (`logs/import_worktree.log`; the one line with "Error" in it is the class name `ErrorCounter`). Every file the diff touches equals the same file in spike 7's worktree `spike5` (`cmp`). Spike 6's tools were copied to `tools/` (they ran from the main checkout's `spike-6/tools/` with `--script`, the worktree as `--path`; the same here), paths changed only.
- **Step 2.** `spike-7/tools/compare_arm.sh LZ '<LZ>' 'sink@sink:1' 'pours@pour:Water'` with `WT=.../a3dev`, `OUT=.../a3dev_logs` (`logs/step2/`). Against `spike-7/logs/controller/part4/ctl10/LZ/`:

  | job | stop | rest | first_sleep | ticks_run | hash | twin_hash |
  | --- | --- | --- | --- | --- | --- | --- |
  | sink:1 | 0 = 0 | -1 = -1 | 8 = 8 | 8 = 8 | 3476223121697598850 = | (none in either) |
  | pour:Water | 60 = 60 | 114 = 114 | 114 = 114 | 215 = 215 | 5222101072060675409 = | -4792675531135344439 = |

- **Step 3.** Spike 6's own `flat_parity.gd -- loudx states poured fill` on Vulkan, shaders as spike 6 left them (`logs/s3_fx_vulkan.log`): **975 stage runs (poured 57, fill 52, the 193 settle states), 0 differing words**; the twin changed particle words in 356 of them (6 866 words).

## 3. Step 4: the counts

Counters of `LiqSpike` in the scratch twin (`tools/patch_counts.py`; no law changed): `round4` (exchanges made whose two sides came equal at the fourth walk; `turn4`, those that reached a fourth walk), `seats` (seat orders applied to a receiver whose axis velocity is not 0; `seat_orders`, all seat orders applied), `fall_pairs` (pairs that asked their single transfers with gravity by S31's third clause), `way_skips` (particles a delivery's giving walk passed over as moving against its way; `way_avail`, those left out of the amounts that can take part), `lone_splits` (S33's divisions, spike 7's counter) and `lone_flight` (particles refused by S4's flight test alone, every other condition of S33 met; the twin's `elif` is split in two to count it, the law the same). With the counters in, Step 2's two jobs were run again: every field of both rows equal again (`logs/step4/`).

`tools/flat_parity.gd` takes `arm=<f9|fx|c1|c2|c3|c4|lz>` (c1 to c4: FX plus the cures in the brief's order) and prints the counts for each state compared and over all of them.

## 4. Steps 5 to 7: the red run, the cures one at a time, the parity through every cure

**Step 5, the red run** (`logs/s5_red_lz_vulkan.log`: arm LZ, shaders as spike 6 left them, Vulkan): **83 differing words**, in poured 57 (57 words), fill 52 (20), `share_upright` (2), `share_over_loud` (2) and `change_carries_energy_and_solutes` (2), every one a velocity word of a share's receiver: each of these states has `seats` above 0. The counts over spike 6's states: `round4` 0, `seats` 87, `fall_pairs` 14, `way_skips` 0, S33 not run by a settle check. The 14 `fall_pairs` there made no difference: in those states the single transfers asked with gravity are the ones asked without it, so the red run shows the seat alone. So `round4`, `loudway` and `liqfall` needed states added that tell them apart (Step 7), and S33 a check through the boundary.

**The states added** (found by two scouting runs on the red device, `logs/scout1_lz_vulkan.log`, `logs/scout2_lz_vulkan.log`):

| state | how it is reached | what it takes (Step 7's run) |
| --- | --- | --- |
| `pour2` at the hash point of tick 140 and of tick 150 | spk_run96's `w:pour2:Oil:Water` (60 ticks of oil, water from tick 130) on the device under the arm, then the twin's stages to the settle stage | seats, `fall_pairs`, `way_skips` (all 52 of them), `way_avail` |
| `bare rise:Oil`, tick 6 substep 0, tick 16 substep 6, tick 21 substep 7 | spk_run96's `b:rise:Oil` box on the twin under the arm; the first three substeps whose settle stage takes a fourth round, found by running the stage on a copy (uncounted) | `round4` (all 8) |

**Step 6, the cures one at a time**, each followed by a parity run of the full set of states on Vulkan (200 states, 1 000 stage runs), the twin's arm growing with them:

| cure | text | log | differing words | the count it adds, over the states |
| --- | --- | --- | --- | --- |
| 1 `rounds4` | `ROUNDS` 3 to 4 | `p6_c1_vulkan` | 0 | round4 8 |
| 2 `seatshare` | plan: OP_SEAT (bit 7, the twin's) on a share's receiver when `change == 0`; OP_OUT moved to bit 16; apply: the seat before the share, one product and one division (`mul_div_u(|v|, a, a + share)`) | `p6_c2_vulkan` | 0 | seats 535 |
| 3 `loudway` | `moving_against`; `Delivery.against`; the test in the giving walk and in `is_crosser`; the amounts that can take part leave such a particle out; `against` -1 for the delivery down, 1 for up, in a loud pair's exchanges only | `p6_c3_vulkan` | 0 | way_skips 80 |
| 4 `liqfall` | walk 2 sets a bit a class for a particle that is no gas; `fall = loud && gravity && !horizontal && type[a] == FLUID && bitCount >= 2`; the single transfers ask `!relief_only \|\| fall` | `p6_c4_vulkan` | 0 | fall_pairs 59 |
| 5 `lone` | `liq_merge_split.glsl`: `in_flight`, `lone_divides` (under `MS_LONE`), `split_clause` = the two clauses or S33, in `splits_due` and `split_run`; five buffers bound (obstacle, type, fill_all, dominant, substance_density); the frame defines `MS_LONE` when the arm at setup holds `lone` | `p6_c5_hand_vulkan`, `p6_c5_cases_vulkan` | 0 (18 + 488 cases) | S33 divisions 25 + 501 |

`tools/cures.py` writes cures 1 to N from spike 6's texts (`tools/spike6_texts/`), so each step and each mutant is reproducible. The device's form of each cure is the twin's text; nothing in it needed more than the pair's or the particle's thread. One rename: the first S33 text called its clause function `divides`, which the Metal translation finds ambiguous with `metal::divides` (the same defect ruling R301 recorded for Task 17; the function is `split_clause` now). The two Metal runs made with that text failed to compile the boundary and are kept as `*_invalid_divides.log`; every run after the rename is on the final text. The runs before it (Step 6's and `p7_lz_vulkan`) ran on the `divides` text; the settle check does not run `liq_merge_split`, so for them the name is the only difference. One more invalid run is kept: `p6_c5_lone_vulkan_invalid.log`, the first boundary run, which the wrapper called invalid (`RUN INVALID: 2 script error line(s)`, a typed-array error in `lone_parity.gd`'s `put`); its total reads 0 words but it counts for nothing, and the tool was mended and the run made again (`p6_c5_hand_vulkan`, `p6_c5_cases_vulkan`).

**Step 7, the parity through every cure**, all five in, arm LZ:

| check | Vulkan | Metal |
| --- | --- | --- |
| settle stage, phase by phase and whole, 200 states, each device run twice (`repeat`) | `p7_lz_vulkan`: 1 000 runs, **0 words**, repeat 0 (on the `divides` text, before the `FLAT MISSING` line existed; its per-state lines show no -1 and no "no device"); on the final text with `FLAT MISSING` 0: `m0_green_lz_vulkan` and `m0_green2_lz_vulkan` (1 000 runs, 0 words, no `repeat`) | `p7_lz_metal`: 1 000 runs, **0 words**, repeat 0; `FLAT MISSING` 0 |
| the same after the review's reorder of the apply (section 9) | `r1_p7_lz_vulkan`: 1 000 runs, **0 words**, repeat 0, `FLAT MISSING` 0 | `r1_p7_lz_metal`: 1 000 runs, **0 words**, repeat 0, `FLAT MISSING` 0 |
| the boundary: the walk alone and the apply whole on 9 hand states, and the 488 cases of Task 17's preparation (`lone_parity.gd -- hand cases`) | `p7_lone_vulkan`: 506 cases, **0 words** | `p7_lone_metal`: 506 cases, **0 words** |

The counts over the states compared (Step 7's settle run; the boundary run for S33). A count is the twin's total over the five stage runs of a state (the four phases each alone on the state as it starts, and the stage whole), not occurrences in the state: `rise:Oil` tick 6, whose stage takes the fourth round three times, adds 6 to `round4`.

| count | over the states | states that take it |
| --- | --- | --- |
| round4 | 8 | the three `bare rise:Oil` states |
| seats (seat orders) | 545 (1 238) | 7 (orders in 99): poured, fill, pour2 140 and 150, `share_upright`, `share_over_loud`, `change_carries_energy_and_solutes` |
| fall_pairs | 54 | 8: pour2 140 and 150, `swap_loud_at_the_gate`, `swap_loud_relief`, `exchange_loud_at_the_gate`, `xshare_loud_water`, `xshare_loud_sand`, `change_loud_at_the_gate`; in the six settle states the clause takes without effect (the transfers asked with gravity equal those asked without: neither the red run nor mutant 4 differs there), so only the two pour2 states tell `liqfall` apart |
| way_skips (way_avail) | 52 (294) | pour2 140 and 150 (and `exchange_loud_at_the_gate`, `share_whole_amount_ties` for `way_avail`); the walk's skip has its own mutant (3), the exclusion from the amounts (`way_avail`) has a count but no mutant of its own: it is held by the parity alone |
| S33 divisions | 526 | 25 in the hand states, 501 over 244 of Task 17's cases |
| S33 flight refusals | 1 393 | 4 in the hand states, 1 389 in the cases |

**S33's clauses through the boundary** (`p7_lone_*`, each state as the walk alone and as the apply whole, every one 0 words on both drivers; the tool prints the five conditions of each live particle as the walk reads them first, `K A M C F`, a refused one in lower case):

| hand state | what the twin did |
| --- | --- |
| takes: FLUID cell; at two slivers (32 768 q) | 2 divided |
| takes: floor row (carried by the edge); over a FLUID-typed cell; over a full cell of denser majority (carried by the fit test) | 3 divided: each path of the flight test |
| refused: kind (a sand grain, a steam bubble) | 0 |
| refused: not alone (two waters of one key); beside it two keys alone | 0 in the first cell, 2 in the second |
| refused: amount (32 767 q) | 0 |
| refused: the count (a cell of 16; a cell of 15 whose second eligible particle reads 15 + 1) | 1 (the first of the cell of 15) |
| refused: in flight (over empty AIR; over a full cell of lighter majority) | 0, 2 flight refusals |
| the cap of three (four eligible) | 3 |
| the free-slot rule (one slot free, two eligible) | 1 in the walk alone (2 in the apply whole, whose compaction frees the dead slots first) |

**The re-read rule (R165)**, read for every new text: the plan stores `flat_orders` alone (its op word through `op_or`, which reads and stores in one statement); every new value it forms (`moving_against`'s velocity, the kind bits, `type[cell_a]`) is from a buffer it never stores: clear. The apply's seat: `v_was` is an operand of the one store to its word, and `a_was` is read before the share's store to the amount: held by order. `liq_merge_split`: `split_clause`, `lone_divides` and `in_flight` read only, and every caller calls them before its stores to the particle (`split_run` copies and halves `i` behind the call); a later turn's walk reads the amounts an earlier turn halved afresh, after the store, as the twin does: clear. **One place, in the apply, found by the review**: `apply()` formed `op` from the op word (`flat_orders[i * FLAT_WORDS] & OP_FLAGS`), stored the word 0 on the next line, and used `op` behind that store (the early-return test and every flag test after it). It came with spike 6's text (`tools/spike6_texts/liq_flat_apply.glsl` lines 51 to 52), and this task added two more uses behind the store (the seat's test). An order of statements removes it, so the rule's exception does not apply. **Mended in the review's round** (`tools/cures.py`, every N): the word is stored 0 behind `op`'s last use, as the function's last statement, and on the early return for `op == 0` before the `return` (the word's bits above `OP_FLAGS`, the class index and `OP_OUT`, are still zeroed on every path). No law changes; the parity was run again on both drivers (section 9). The apply read once more against the rule after the edit:

| value | read from | where its word is stored | where it is used |
| --- | --- | --- | --- |
| `op` | the op word, `flat_orders[i * 6]`, masked by `OP_FLAGS` | stored 0 on the early return (after the test) and as `apply()`'s last statement | the `op == 0` test, the seat test, the share's way, the upper, holder, pay, even and cross tests: all before either store |
| the order's share, energy, two solutes, gain | `flat_orders[i * 6 + 1]` to `+ 5` | never stored by the apply (the plan's words) | the seat's quotient, the four sums, the credit |
| `v_was` | the particle's velocity on the pair's axis | the seat's `set_particle`; the cross block stores the word 0 later without reading it | only as the operand of the seat's store |
| `a_was` | the particle's amount | the share's `set_particle(W_AMOUNT)` | in the seat's quotient, before that store |
| energy, solutes, amount in the share | `word_of` inline | the `set_particle` each is an operand of | only in that store |
| `credit` | the sink credit word | its one `set_particle` | before that store |
| `pos` | the position word on the axis | its one `set_particle` | `c`, `face` and the operand of that store |

No other value is read and used behind a store to its word.

## 5. Step 8: the whole scenes

`tools/scene_hashes.gd` (spike 6's, the arm `lz` and the scene `pour2` added): the twin headless without `-d` under `timeout` (`tools/twin_hashes.sh`), the device windowed through `godot_safe.sh` (`tools/dev_hashes.sh`), each scene to the reference `CRSR` line's `ticks_run`; `tools/compare_hashes.py` compares the full hash and the state hash at every tick.

| scene | ticks (reference) | twin's end hash = reference | device Vulkan: differing ticks | device Metal: differing ticks | device end hash |
| --- | --- | --- | --- | --- | --- |
| g:poured | 260 | 4488589862486720545, yes | 0 of 260 | 0 of 260 | equal |
| g:fill | 180 | 5112598319921404361, yes | 0 of 180 | 0 of 180 | equal |
| g:wash | 160 | 7655109031721733311, yes | 0 of 160 | 0 of 160 | equal |
| g:laid | 170 | 304710817385528841, yes | 0 of 170 | 0 of 170 | equal |
| w:pour2:Oil:Water | 410 | -2320693724441748596, yes | 0 of 410 | 0 of 410 | equal |

The twin took 162 to 848 s a scene (five at once on a loaded machine); the device 20 to 72 s.

## 6. Step 9: the mutants

Each a one-line break of its cure, Step 7's check on Vulkan (`tools/mutants.sh`, `tools/mutant1_again.sh`), the shader restored after each and compared with the good copy (`cmp`):

| mutant | the line | log | result |
| --- | --- | --- | --- |
| 1 the round bound at 3 | `const int ROUNDS = 3;` | `m1_vulkan` | **red**: 127 words, the three `rise:Oil` states (54, 9, 64) |
| 2 the seat's quotient not taken | the seat stores `|v_was|` back | `m2_vulkan` | **red**: 571 words (poured 66, fill 20, pour2 183 and 296, three settle states 2 each) |
| 3 the giving walk's test dropped | `if (false && against != 0 && moving_against(i, against))` | `m3_vulkan` | **red**: 37 words, pour2 150 |
| 4 the gather's count ignored | `bool fall = false;` | `m4_vulkan` | **red**: 2 086 words (poured, pour2 140 and 150) |
| 5 S33's "alone" test always true | `if (false && j != i && ...same_key(i, j))` | `m5_vulkan` | **red**: 35 099 words in 279 of 506 cases, the hand state "not alone" among them |

Restored, Step 7's check ran green again: `m0_green_lz_vulkan` (1 000 runs, 0 words), `m0_green_lone_vulkan` (506 cases, 0 words), and after mutant 1's second run `m0_green2_lz_vulkan` (1 000 runs, 0 words).

Mutant 1's first run (`m1_vulkan_first_overwritten.log`) lost its log: `run_one.sh` was edited on disk (a header line inserted) while that run was in Godot. The run itself went through `godot_safe.sh` and ended (145 s); then bash, resuming the edited script at its old byte offset, ran a fragment of the next line ("im", not found, exit 127), whose redirect emptied the log. So that run's result and the wrapper's verdict are unknown; no crash report came of it. Mutant 1 was run again with the file untouched (`mutant1_again.out`); no tool was edited while a run of it was going after that.

## 7. Step 10: K11

By spike 6's procedure (`tools/t_chain8.sh`): each run through `run_timed.sh` (the lock of record written for the run and removed after; a wait for the 1-minute load under 5, 40 polls of 30 s), one at a time, Vulkan then Metal. **The machine was never quiet**: every wait gave up (the load 29 to 40 all morning, other projects' runs); per the controller's rule the figures were taken anyway with the load beside each. For the scale of the load: the tree's own settle phases on the heavy substep read 31.4 ms (Vulkan) and 39.4 ms (Metal) here, where spike 6 read 29.8 ms at a load of 2 to 3.

**T1: the stage on poured tick 57** (`t1_settle.gd -- poured 57 3`: the device runs the tree's law to the hash point of tick 57, live 478 on both drivers; then the twin's stages to the settle stage, and the settle stage alone under each law, alternating, three takes; the middle of three):

| driver (log) | load (1, 5, 15 min) | tree: settle phases | LZ: settle phases (plan + apply) | LZ: lists before them | LZ: the stage as one submission | gate (LZ phases ≤ 3.0 ms) |
| --- | --- | --- | --- | --- | --- | --- |
| Vulkan (`t1_poured57_vulkan`) | 37.2 39.4 38.9 | 31.44 ms | **1.98 ms** (1.16 + 0.82) | 2.22 ms | 2.23 ms | **met** |
| Metal (`t1_poured57_metal`) | 31.2 30.0 31.6 | 39.44 ms | 3.16 ms (2.40 + 0.73) | 7.30 ms | 3.96 ms | not measured (a miss under load) |
| Metal, the retake (`t1_poured57_metal_retake`) | 6.8 17.8 25.8 | 29.76 ms | **1.66 ms** (1.02 + 0.63) | 1.94 ms | 2.07 ms | **met** |

Metal's three LZ takes: 3.18, 3.16, 3.06 ms. The plan is the part that grew: about 0.6 ms a phase in this Metal run for 0.3 in the Vulkan run before it, where spike 6's FX plan was 0.24 a phase on Metal at a load of 2 to 3. An earlier untimed trial on Vulkan (`try_t1_vulkan`, one take, load 38) read 3.53 ms with a plan of 0.65 a phase: the same state and text read 1.98 in the timed run, so the plan's time swings with the load by that much. The retake below settles it: the load.

**T2: calls of 12 substeps** (`t2_submissions.gd -- poured:tree,lz wash:tree,lz fill:tree,lz`):

| driver (log), load at the start | scene | law | longest call | mean call | calls ≥ 100 ms | longest whole tick | spike 6 at a load of 2 to 3 (FX on poured; F9 on wash and fill), longest / mean / ≥ 100 / tick |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Vulkan (`t2_vulkan`), 31.2 26.6 26.1 | poured | tree | 354.6 ms | 98.7 ms | 83 of 159 | 438.4 ms | 348.8 / 95.8 / 82 / 398.7 |
| | poured | **LZ** | **52.5 ms** | 20.1 ms | **0** | 153.4 ms | 51.1 / 21.3 / 0 / 116.0 |
| | wash | tree | 79.3 ms | 57.8 ms | 0 | 161.7 ms | 75.1 / 46.7 / 0 / 123.8 |
| | wash | **LZ** | **54.0 ms** | 47.6 ms | **0** | 156.1 ms | 55.6 / 39.2 / 0 / 117.2 |
| | fill | tree | 65.6 ms | 44.5 ms | 0 | 161.2 ms | 56.4 / 38.5 / 0 / 118.6 |
| | fill | **LZ** | **55.6 ms** | 41.0 ms | **0** | 159.5 ms | 61.1 / 34.0 / 0 / 119.8 |
| Metal (`t2_metal`), 32.9 28.4 28.0 | poured | tree | 357.1 ms | 106.5 ms | 87 of 159 | 439.1 ms | 347.8 / 95.6 / 81 / 397.2 |
| | poured | **LZ** | **64.3 ms** | 20.5 ms | **0** | 252.7 ms | 50.5 / 20.7 / 0 / 114.7 |
| | wash | tree | 95.3 ms | 59.3 ms | 0 | 250.5 ms | 77.1 / 46.3 / 0 / 125.5 |
| | wash | **LZ** | **67.6 ms** | 50.6 ms | **0** | 309.3 ms | 49.1 / 38.0 / 0 / 111.0 |
| | fill | tree | 68.4 ms | 45.8 ms | 0 | 271.1 ms | 55.3 / 38.3 / 0 / 115.7 |
| | fill | **LZ** | **66.7 ms** | 42.0 ms | **0** | 283.1 ms | 48.9 / 32.6 / 0 / 111.8 |

**T2's gate is met on both drivers**: no call of LZ at 100 ms or more in any of the three scenes (the tree's law has 83 and 87 on poured). The ticks run and skipped and the end hashes are the same under each law on both drivers (LZ's poured ends on 4488589862486720545, the Step 8 reference). The longest whole tick (the call, the boundary and the frame's other work) is the figure the load moves most: under the tree's law too it reads 250 to 440 ms here for spike 6's 116 to 399.

**The Metal T1 retake** (`t1_poured57_metal_retake`, by the same procedure after the chain, `t_retake.out`; the quiet wait gave up at a load of 6.7, so the machine had nearly quieted): the tree's phases 29.76 ms (spike 6's 29.8: the load no longer showing), **LZ 1.66 ms** (plan 1.02 + apply 0.63; takes 1.56, 1.66, 1.66), the lists 1.94 ms, the stage as one submission 2.07 ms, live 478. So the first Metal take's 3.16 ms was the load: the plan went from 2.40 to 1.02 ms between the two runs on the same text and state.

**K11: met on both drivers.** T1, the middle of three: 1.98 ms on Vulkan (load 37; on the review's final text 1.43 ms at a load of 5, section 9), 1.66 ms on Metal (load 7), gate 3.0 ms; spike 6's FX read 1.55 and 1.57 ms quiet, so the five cures cost about 0.1 ms on the heavy substep where it can be read. T2: no call of 12 substeps at 100 ms or more on either driver in poured, wash or fill; the longest call 52.5 / 54.0 / 55.6 ms (Vulkan) and 64.3 / 67.6 / 66.7 ms (Metal), the mean 20.1 / 47.6 / 41.0 and 20.5 / 50.6 / 42.0 ms, the longest whole tick 153.4 / 156.1 / 159.5 and 252.7 / 309.3 / 283.1 ms, all at a load of 26 to 42.

## 8. What was not done, and notes

- The other switches of `LiqSpike` were not ported. The twin's counters are a probe's, in the scratch twin only.
- The cures are always on in the scratch plan text (`liq_flat_plan`, both compiles); `MS_LONE` is a variant compile of `liq_merge_split` chosen at setup, so that a solver set up under the tree's law (T1's course, T2's tree runs) has the tree's boundary. F8's port has no variant compile.
- The worktree's unit suite and static guards were not run (spike 6's reasons stand: the spike's texts would fail some, such as the dispatch plan's row counts).
- Analyzer warnings in every `-d` run: `settle_flat.gd`'s unused parameter `s` of `_over` (spike 5's code, left as it is). The spike-8 copy of `t1_settle.gd` renames spike 6's `load` local to `load_now`.
- Spike 6's `flat_parity.gd` counted a missing device state (`diff_count`'s -1) as 0 differing words; the spike-8 copy counts and prints such runs (`FLAT MISSING`; since the review's round a run of 0 stage runs is marked not green as well). The line came in after `p7_lz_vulkan`: the runs that carry it are `p7_lz_metal`, the mutants `m1` to `m4`, `m0_green_lz_vulkan`, `m0_green2_lz_vulkan` and the review's `r1_p7_lz_*`, each green one at 0; the earlier runs (`s3_fx_vulkan`, `s5_red_lz_vulkan`, the scouts, `p6_c1` to `p6_c4`, `p7_lz_vulkan`) predate it, and their per-state lines show no -1 and no "no device". `lone_parity.gd` has no such guard (a missing state is totalled as 0; a case with no device only shortens the case count, 506 in every green run).
- Untimed trials: `try_t1_vulkan` and `try_t2_vulkan` were run through `run_one.sh` (no lock, no quiet wait) to see that the two timing scripts run on the final texts before the chain; they are not K11's figures.
- The house rules: no new crash report (`~/Library/Logs/DiagnosticReports/` holds the two known reports of 2026-12-25 and the `Retired` folder, checked at the start, after the timing chain and at the end); the lock of record absent at the start and at the end; every Godot run under `-d` through the worktree's `godot_safe.sh`, at most one device run at a time, the twin's headless runs at most five at once. Every device log was searched for `ERROR` lines as well as script errors (the two Metal runs with `divides` reported "no script error" while their shader failed to compile: the wrapper does not see a shader's compile error). One of my bounded wait loops on the chain's log lacked its "gave up" line (it ran out of polls quietly); the others print it.
- The scratch worktree `a3dev` is left in place, its shaders equal to the good copies (`cmp`), at the texts of `spike.diff`.

## 9. The review's round (2026-12-26)

The review (`.superpowers/sdd/2026-11-23-liquid-settling/task-F1-review.md`) found one Important item, the re-read rule in the apply, and some wording in this record. The parity and K11 results stood. What changed:

- **The apply's op word** is cleared behind `op`'s last use, and on the early return for `op == 0` (section 4, the re-read rule and its rows). `tools/cures.py` writes the reorder for every N, so the mutants' texts carry it too. The plan, `liq_merge_split`, the frame and the twin are unchanged; so the S33 boundary parity was not run again.
- **The parity again**, Step 7's settle check under LZ over the same 200 states with `repeat`:
  - `r1_p7_lz_vulkan`: "Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max"; "FLAT TOTAL runs 1000 (in 380 of them the twin changed particle words, 11020 words in all), differing words 0, repeat differences 0"; "FLAT MISSING stage runs with no device state 0, states with no device 0"; `grep -c ERROR` 0; godot_safe "no script error".
  - `r1_p7_lz_metal`: "Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)"; the same TOTAL and MISSING lines (0 words, repeat 0, missing 0); `grep -c ERROR` 0; godot_safe "no script error".
  - The counts are the same as before the reorder: round4 8, seats 545 (orders 1 238), fall_pairs 54, way_skips 52 (way_avail 294).
  - A first attempt of these two runs passed the state list as one quoted word (zsh does not split an unquoted variable), so the tool parsed no states and printed "FLAT TOTAL runs 0 … differing words 0" with `FLAT MISSING` 0: a run that compared nothing and looked green. Its logs are kept as `r1_p7_lz_*_empty_args.log` (`review_round_empty_args.out`). `flat_parity.gd` now marks a run of 0 stage runs "NOT A GREEN RUN" on its MISSING line. The runs above were made with the arguments written out.
- **One more T1 on Vulkan** on the final text (`t1_poured57_vulkan_review`, `t_review.out`; `tools/run_timed10.sh`, `run_timed.sh` with the quiet wait bounded at 10 minutes): the wait found the machine quiet at its 19th poll ("quiet at poll 19: load 4.94"), the run at a load of 4.94 10.49 16.68 at the start and 5.90 10.52 16.62 in the log. "Vulkan 1.2.357 - Forward+ - Using Device #0: Apple - Apple M5 Max"; live 478; `grep -c ERROR` 0. **LZ's settle phases: takes 1.61, 1.32 and 1.43 ms, the middle 1.43 ms** (plan 0.97 + apply 0.45; the lists 2.23 ms; the stage as one submission 3.24 ms); the tree's law in the same run 36.86 ms. Met, with the margin firm: below spike 6's FX quiet figure of 1.55 ms. The lock of record was absent before and after.
- **The record's wording**: section 4's re-read paragraph names the place; the Step 7 table says which Vulkan runs carry `FLAT MISSING` and that `p7_lz_vulkan` ran on the `divides` text; `p6_c5_lone_vulkan_invalid.log` is named; the `liqfall` and `loudway` coverage is said as it is; the counts are said to be per five stage runs.
- `spike.diff` was made again from the scratch copy (`tools/make_diff8.sh`).
