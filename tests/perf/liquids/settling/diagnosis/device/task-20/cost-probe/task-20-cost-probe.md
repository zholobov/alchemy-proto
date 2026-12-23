# Task 20 cost probe: where the settle stage's work goes, by counting

Date: 2026-12-23. Branch feature/liquids (head c3c4d21), Godot 4.8, headless only, no windowed run.
Measurement only: nothing in the repository was changed, staged or committed. Godot crash reports
(`ls ~/Library/Logs/DiagnosticReports/ | grep -ic godot`): 2 before the first run, 2 after the last.

## Method

- **The counting copy.** `tests/integration/liquids/liquid_settle_pack.gd` was copied verbatim to the
  scratch directory, and a script (`make_copy.py`) made these edits and no others, printing each one:
  - removed the `class_name` line;
  - added `_k_call("<fn>")` at the start of every function, which counts calls;
  - added `_k_step("<fn>/w<n>")` at the start of every member walk (`while walk_more(...)`, 19 loops)
    and of is_paced's loop over the paced keys. **One step is one iteration of one of these loops.**
    exchanges_from's loop over classes (`while rho_c > 0`) is counted on its own as "class-loop
    iterations" and is not included in the steps;
  - added hooks that keep a record for each pair (invocation, settle_pair, begin_pair, begin_pass,
    apply_best), and `_k_val()` at the six places where a candidate's value is formed (moves,
    swaps, try_exchange, try_change, shares, exchange_shares). These are the same places where the
    twin raises `best.valued`;
  - renamed the seven keyed leaf walks (slopes, next_class, read_key, first_of_key, is_paced,
    gain_of, change_receiver) to `_k_orig_<fn>`, with a wrapper under the old name. The wrapper
    counts the call and records the result under its key, once per pass and once per pair, so
    repeated work can be measured (item 3);
  - appended the counters' code (`count_tail.gd.part`).

  The runner does what `run_phase_on` does, without the asserts: a fresh scratch filled with
  WORK_STALE, then `Copy.new(state, scratch).invocation(cell, phase)` for every cell in ascending
  order. It does this because the copy's own `run_phase_on` calls `LiquidSettlePack.new`, which
  would run the real class.
- **The state.** `cost_scene.gd` runs `T.scene("poured")` on the twin with `C.begin(t, false)`, then
  `C.advance` until the hash point of tick 57. It takes a copy of the state there and runs
  `LiquidParityScenes.twin_stages()` on the copy up to `liq_settle`, as the Task 20 profile runner
  did. It then reproduces the profile's figures: 478 live, 63 cells holding particles, 16 at most in
  one cell, 32 in the largest pair. For each phase it rebuilds the cell lists and runs the phase
  four ways on copies of the same state: the counting copy, `LiquidSettlePack.run_phase(...,
  true)`, `LiqSettle.run_phase(..., 0, tally)`, and `LiqSettle.run_phase(..., PLAIN, tally)`. The
  next phase starts from the twin's result.
- Wall times printed in the logs are side figures, each labelled with `uptime`'s load. Other runs
  of mine were going at the same time, so no timing here is of record.

## Proof of equality

On every state counted, for every phase, the logs print the copy's result against the real
LiquidSettlePack's and against the twin's. Each comparison is `LiquidParity.compare` (every array
and scalar) plus the particle words compared directly. All were "equal" and "true". The twin under
PLAIN also equals the twin.

| state | phases | particle words the phase changed |
|---|---|---|
| poured tick 57 | p0 to p3, all equal | 106, 119, 72, 0 |
| fill tick 52 | p0 to p3, all equal | 51, 42, 0, 0 |
| crowd n = 64, 128, 256, 512 (as laid) | p0, all equal | 0 |
| crowd scaled n = 64, 128, 256 | p0, all equal | 54, 32, 32 |

The count sites check out too: in every phase, the copy's largest count of valuations in one pair
equals the twin's `valuations_most` under PLAIN (poured: 588, 525, 479, 95; fill: 74, 65, 16, 30;
crowd scaled: 17922, 45553, 89922). The twin without PLAIN removes duplicates and reports
492, 525, 479, 52 on poured, which are the Task 20 profile's figures.

## Item 1: poured, tick 57, by function

Total steps by phase: **p0 154 535, p1 147 518, p2 131 317, p3 8 772.**

| function (real pack: def / walk line) | p0 calls | p0 steps | p0 share | p1 steps | p1 share | p2 steps | p2 share | p3 steps | p3 share |
|---|---|---|---|---|---|---|---|---|---|
| slopes (560 / 574) | 4 278 | 83 072 | 53.8% | 77 061 | 52.2% | 82 801 | 63.1% | 1 018 | 11.6% |
| next_class (735 / 740) | 1 653 | 30 993 | 20.1% | 30 630 | 20.8% | 20 910 | 15.9% | 2 625 | 29.9% |
| swaps (701 / 707 outer, 713 inner) | 58 | 7 965 | 5.2% | 7 717 | 5.2% | 5 161 | 3.9% | 1 389 | 15.8% |
| read_key (910 / 922) | 460 | 7 432 | 4.8% | 7 764 | 5.3% | 4 546 | 3.5% | 350 | 4.0% |
| change_receiver (850 / 860, 870) | 323 | 7 309 | 4.7% | 6 806 | 4.6% | 7 027 | 5.4% | 0 | 0 |
| exchange_with (767 / 787) | 551 | 7 079 | 4.6% | 6 575 | 4.5% | 2 555 | 1.9% | 875 | 10.0% |
| first_of_key (882 / 886) | 1 098 | 3 732 | 2.4% | 3 836 | 2.6% | 2 631 | 2.0% | 155 | 1.8% |
| moves_from (669 / 672) | 116 | 1 738 | 1.1% | 1 700 | 1.2% | 1 224 | 0.9% | 562 | 6.4% |
| exchange_shares (1065 / 1074, 1084) | 58 | 1 357 | 0.9% | 1 497 | 1.0% | 856 | 0.7% | 121 | 1.4% |
| exchanges_from (748 / 755) | 116 | 1 102 | 0.7% | 1 220 | 0.8% | 796 | 0.6% | 242 | 2.8% |
| begin_pair (435 / 454, 473) | 31 | 902 | 0.6% | 896 | 0.6% | 836 | 0.6% | 562 | 6.4% |
| begin_pass (486 / 495) | 58 | 869 | 0.6% | 850 | 0.6% | 612 | 0.5% | 281 | 3.2% |
| shares (997 / 1004) | 58 | 869 | 0.6% | 850 | 0.6% | 612 | 0.5% | 281 | 3.2% |
| finish_pair (1198 / 1204) | 0 | 0 | 0 | 0 | 0 | 397 | 0.3% | 276 | 3.1% |
| gain_of (1126 / 1141) | 0 | 0 | 0 | 0 | 0 | 292 | 0.2% | 0 | 0 |
| is_paced (896 / 898) | 269 | 74 | 0.0% | 85 | 0.1% | 32 | 0.0% | 0 | 0 |
| holds_live (415 / 418) | 2 945 | 31 | 0.0% | 31 | 0.0% | 29 | 0.0% | 35 | 0.4% |
| cross_group (1229 / 1234) | 1 | 11 | 0.0% | 0 | 0 | 0 | 0 | 0 | 0 |

Class-loop iterations (not steps): 1 102, 1 220, 796, 242.

Where slopes is called from: transfer_change (613, slopes at 617) once per move, share or
transfer, and pair_change (626) calls transfer_change twice for each swap, exchange try, exchange
with change and exchange share; optimum (978) and xshare_g (1044, 1045) call it as well. In p0 its
4 278 calls come from 4 117 transfer_change calls, 85 optimum calls and 38 xshare_g calls (two
each). That averages 19.4 steps a call, about the length of the pair's two runs.

Reads per step in p0, counted as calls (the pack's form; the GLSL is its transcription, but how
the compiler treats these reads was not measured): word_of 535 806 (3.47 a step), class_of 235 798
(1.53 a step; one word plus one density-table entry each), side_of 122 717 (0.79 a step; two
position words each), walk_in_a 308 922 (2.0 a step; reads up to two cell_start and two
cell_particles entries each), walk_more 165 841 (1.07 a step; two cell_start entries each).

## Item 2: poured, tick 57, by pair

| phase | pairs that run (holds_live true) | of them taking a candidate | passes | heaviest pair's steps | its share of the phase | device ms (Task 20) | rough ns a step |
|---|---|---|---|---|---|---|---|
| p0 | 31 | 14 | 58 | 50 882 | 32.9% | 46.8 | 920 |
| p1 | 31 | 16 | 59 | 40 585 | 27.5% | 36.8 | 907 |
| p2 | 29 | 8 | 40 | 28 812 | 21.9% | 29.0 | 1 007 |
| p3 | 35 | 0 | 35 | 989 | 11.3% | 0.9 | 910 |

The ns per step is rough. It is the whole dispatch's measured time (all invocations, plus launch
and wait) divided by the heaviest invocation's steps. Every pair that ran had at least one step, so
no invocation ran a pair and walked nothing.

The five heaviest pairs by steps (members = live at the pair's start; flags as begin_pair reads them):

| phase | # | cells | flags | members | passes | valuations | taken | steps | share |
|---|---|---|---|---|---|---|---|---|---|
| p0 | 1 | 6580, 6581 | h many | 27 | 5 | 588 | 4 | 50 882 | 32.9% |
| p0 | 2 | 6680, 6681 | h many | 20 | 4 | 382 | 3 | 23 759 | 15.4% |
| p0 | 3 | 6678, 6679 | h many | 25 | 2 | 245 | 1 | 18 340 | 11.9% |
| p0 | 4 | 6682, 6683 | h many | 19 | 3 | 310 | 2 | 18 306 | 11.8% |
| p0 | 5 | 6676, 6677 | h many | 19 | 2 | 150 | 1 | 9 826 | 6.4% |
| p1 | 1 | 6579, 6580 | h many | 24 | 5 | 525 | 4 | 40 585 | 27.5% |
| p1 | 2 | 6679, 6680 | h many | 23 | 3 | 350 | 2 | 24 314 | 16.5% |
| p1 | 3 | 6681, 6682 | h many | 19 | 3 | 288 | 2 | 17 320 | 11.7% |
| p1 | 4 | 6677, 6678 | h many | 22 | 2 | 187 | 1 | 12 831 | 8.7% |
| p1 | 5 | 6675, 6676 | h many | 17 | 2 | 117 | 1 | 6 825 | 4.6% |
| p2 | 1 | 6580, 6676 | v many paced | 22 | 3 | 479 | 2 | 28 812 | 21.9% |
| p2 | 2 | 6581, 6677 | v many paced | 23 | 2 | 356 | 1 | 21 826 | 16.6% |
| p2 | 3 | 6583, 6679 | v many paced | 18 | 3 | 313 | 2 | 16 507 | 12.6% |
| p2 | 4 | 6569, 6665 | v many paced | 16 | 3 | 301 | 2 | 14 352 | 10.9% |
| p2 | 5 | 6579, 6675 | v many paced | 19 | 2 | 270 | 1 | 14 178 | 10.8% |
| p3 | 1 | 6485, 6581 | v many paced | 13 | 1 | 13 | 0 | 989 | 11.3% |
| p3 | 2 | 6481, 6577 | v loud many paced | 30 | 1 | 74 | 0 | 947 | 10.8% |
| p3 | 3 | 6484, 6580 | v many paced | 12 | 1 | 12 | 0 | 853 | 9.7% |
| p3 | 4 | 6483, 6579 | v many paced | 11 | 1 | 11 | 0 | 727 | 8.3% |
| p3 | 5 | 6672, 6768 | v loud many paced | 27 | 1 | 95 | 0 | 703 | 8.0% |

How the heaviest pair's steps split (p0, pair 6580/6581): slopes 28 674, next_class 10 935,
change_receiver/w1 3 213, exchange_with 2 097, read_key 1 890, swaps inner 1 836, first_of_key 822,
moves_from 270. The other heavy pairs split their steps in the same order (full lines in the log).
The pair with the most members (32, cells 6480/6481) is not among the five heaviest.

## Item 3: which walks repeat work

Within one pass, the state does not change between begin_pass and apply_best: every builder only
values candidates, and apply_best runs after all of them. The only writes inside a pass go to
`best_*` and, through `due`, to a holder's scratch words, and no walk reads either. The copy's memo
tests this directly: a keyed walk whose key repeats within a pass gave **0 differing results** in
every phase of every state.

What each walk computes, and what it depends on:

| walk (real pack line) | computes | depends on | class |
|---|---|---|---|
| slopes/w1 (574) | the class sums of one class rho_k in both cells: amounts of the denser classes, its own, the lighter classes' rho*amount | the pass-start amounts, sides and classes, and the class rho_k (2 to 4 distinct values in a pair) | A, keyed by class |
| next_class/w1 (740) | the densest class under `under` | the pair's live classes; 0 differing results per key across a whole pair as well (the classes stand for the pair's life) | A, keyed by `under` |
| read_key/w1 (922) | a side's giver, receiver and least amount for one key | pass-start amounts, out flags and keys; the key | A, keyed by (side, key) |
| first_of_key/w1 (886) | whether i is the first of its key in its cell | pass-start membership and keys; i | A, keyed by (i, side) |
| is_paced/w1 (898) | whether i's key has shared at its pace | paced_keys, which change only in apply_best, between passes | A, keyed by key |
| gain_of/w1 (1141) | the class amounts and viscosities of two classes | pair-life constants (R183, R184); the two classes | A, keyed by class pair |
| begin_pass/w1 (495), moves_from/w1 (672), swaps/w1 (707), swaps/w2 (713), exchanges_from/w1 (755), shares/w1 (1004), exchange_shares/w1 (1074), exchange_shares/w2 (1084) | the enumeration of the candidates' members: each walks the two runs in full and filters by side, live and out flag | pass-start membership only. The inner walks (713, 1084) repeat the same enumeration of b once per particle (or key) of a | A, enumeration |
| exchange_with/w1 (787) | the prefix of class rho_c's taking-part particles on the other side, until their sum reaches i's amount | the candidate: i's amount and the class rho_c | B |
| change_receiver/w1, w2 (860, 870) | S17's receiver: a particle of the giver's key with room for `need`, on i's side and in the crossing group | the candidate: the giver's key, `need`, rho_c and the crossing count | B |
| cross_group/w1 (1234) | the group that crosses, inside apply_best | the state as the apply changes it | C |
| holds_live (418), begin_pair (454, 473), finish_pair (1204) | once per invocation or pair | the pair's start or end | P (once, not repeated) |

Steps in each class (from `classes.py` over the logs). The keyed A walks are split by the memo into
calls whose key had already been met earlier in the same pass and calls that were the first:

| state, phase | total | A | A: keyed repeats within the pass | A: enumeration walks (of which swaps' and exchange_shares' inner walks) | B | C | P |
|---|---|---|---|---|---|---|---|
| poured p0 | 154 535 | 90.1% | 75.7% (116 924) | 9.0% (7 168 + 826) | 9.3% | 0.01% | 0.6% |
| poured p1 | 147 518 | 90.3% | 75.1% (110 852) | 9.4% (6 910 + 887) | 9.1% | 0 | 0.6% |
| poured p2 | 131 317 | 91.7% | 80.2% (105 263) | 7.1% (4 570 + 458) | 7.3% | 0 | 1.0% |
| poured p3 | 8 772 | 80.1% | 33.0% (2 899) | 32.8% (1 113 + 0) | 10.0% | 0 | 10.0% |
| fill p0 | 18 497 | 97.1% | 74.5% | 12.6% | 0 | 0 | 2.9% |
| crowd scaled 256 p0 | 61 168 437 | 93.0% | 89.5% | 2.6% | 7.0% | 0.0004% | 0.0% |

Per function, the keyed repeats within the pass (poured p0): slopes 81 470 of its 83 072 steps
(4 176 of its 4 278 calls repeat a class already summed in that pass); next_class 29 340 of 30 993;
read_key 4 612 of 7 432; first_of_key 1 454 of 3 732; is_paced 48 of 74; change_receiver (class B)
432 of 7 309. The same pattern holds in p1 and p2 (log lines MEMO). A further, smaller amount repeats
a key from an earlier pass of the same pair with the same result (slopes 44, next_class 1 071,
first_of_key 1 199, read_key 759 in p0). Between passes the state does change: slopes gave a
different result for the same class in a later pass of the same pair 48 times in p0.

## Item 4: how the steps grow (one pair of n slivers in one cell, phase 0)

**As laid** (the Task 20 crowd runner's fixture, verbatim; `cost_crowd.gd -- 64 128 256` and
`-- 512`):

| n | live | steps | heaviest pair | valuations | taken | exponent from the size before |
|---|---|---|---|---|---|---|
| 64 | 63 | 7 101 | 7 091 | 0 | 0 | |
| 128 | 126 | 14 341 | 14 331 | 0 | 0 | 1.01 |
| 256 | 251 | 28 867 | 28 857 | 0 | 0 | 1.01 |
| 512 | 502 | 57 896 | 57 853 | 0 | 0 | 1.00 |

At these sizes the cell does not become FLUID: 502 slivers of about 1 003 quanta hold less than
FLUID_FILL_Q = 2^19, so after the stages every particle is out (in flight, S4). No candidate is
valued. The steps are read_key (70.5%) and first_of_key (20.7%) in `shares`, which walk keys and
find no giver. This fixture at 64 to 512 is therefore not in the regime of the 1 200-sliver run,
whose cell is over-full: about 1.18 M quanta against FRAC_ONE = 2^20.

**Scaled variant** (my addition, labelled as such): the same fixture with each sliver's amount
multiplied by 1 200 / n, so that at every n the cell holds what the 1 200-sliver cell holds
(about 1.18 M quanta, over-full, typed FLUID). At n = 1 200 this variant is exactly the crowd
runner's fixture. It was run for n = 64, 128 and 256 (`-- scaled 64`, `-- scaled 128`,
`-- scaled 256`):

| n | steps | passes | taken | valuations (copy = twin PLAIN) | twin valuations (deduplicated) | steps a pass | exponent of steps from the size before | exponent of steps a pass |
|---|---|---|---|---|---|---|---|---|
| 64 | 3 637 285 | 29 | 28 | 17 922 | 10 373 | 125 424 | | |
| 128 | 16 342 753 | 32 (cap) | 32 | 45 553 | 9 503 | 510 711 | 2.17 | 2.03 |
| 256 | 61 168 437 | 32 (cap) | 32 | 89 922 | 5 720 | 1 911 514 | 1.90 | 1.90 |

In the scaled variant, slopes takes 62.5%, 69.8% and 72.9% of the steps, and next_class about 15%.
Repeats within the pass are 84.4%, 87.5% and 89.5% of all steps. Steps a valuation are 203, 359 and
680, about linear in n. Valuations a pass are 618, 1 424 and 2 810. n = 512 scaled was not run: the
copy with counters took 270 s at 256 (side figure), and at the measured exponent 512 would take
about 17 minutes for the copy alone, which is past the budget.

Not measured, arithmetic only: carried from 256 to 1 200 at the last exponent (1.90), the steps
would be about 1.2 x 10^9. At poured's ~0.9 µs a step that would be about 1 000 s, but the device
measured 400 s at 1 200. So either the exponent falls or the cost per step is lower at that size;
the counts here do not say which.

## Item 5: the twin's count for contrast

Done cheaply: the twin's own tally on each state (log lines TWIN and TWIN_PLAIN). On poured tick 57:

| phase | valuations_most (twin) | (twin PLAIN = copy) | taken (by kind: MOVE_AB, MOVE_BA, SWAP, EXCHANGE, SHARE, XSHARE, CHANGE) | waits | at the cap |
|---|---|---|---|---|---|
| p0 | 492 | 588 | 27 (5, 1, 0, 0, 19, 1, 1) | 0 | 0 |
| p1 | 525 | 525 | 28 (2, 1, 0, 0, 21, 4, 0) | 0 | 0 |
| p2 | 479 | 479 | 11 (1, 0, 0, 0, 4, 5, 1) | 6 | 0 |
| p3 | 52 | 95 | 0 | 0 | 0 |

Side figures (load about 2): poured p0 took the counting copy 694 ms, the pack 287 ms, the twin
25 ms, and the twin under PLAIN 26 ms. Crowd scaled 256 took the pack 98.9 s, the twin 0.27 s and
the twin PLAIN 1.1 s.

**Not done:** the twin's own inner steps. Counting them without changing the twin's files would
mean copying its seven settle scripts (each with a `class_name`, and referring to one another by
name) and rewiring them. That is not cheap, so it was dropped. From reading the code only (not a
count): the twin's pair keeps the class sums current (`src/liquids/twin/settle_pair.gd`: header
line 51, `sums_a` at 170, built at the pair's start at 239 to 255, moved by `_carry` at 476 to 487
on each apply). LiqSettlePotential is handed those sums (`settle_share.gd:252` and 326), so the
twin forms a slope from kept sums where the pack walks the two runs.

## Item 6: fill at its heaviest tick

The scan (`cost_scene.gd -- fill -1`) timed the twin's four settle phases at every hash point;
these are side figures, taken with other runs of mine going and a load of about 2.3. The heaviest
was tick 52 at 18.0 ms; ticks 53 (17.7) and 51 (17.3) are within the noise. At tick 52: 284 live,
26 cells holding particles, 16 at most in one cell, 30 in the largest pair. Every pair is of one
class.

| phase | total steps | top function (share) | next | pairs that run / taking | heaviest pair: cells, members, passes, valuations, steps | its share |
|---|---|---|---|---|---|---|
| p0 | 18 497 | slopes 77.7% | moves_from 6.3%, read_key 3.5% | 13 / 11 | 6674/6675, 24, 3, 74, 2 328 | 12.6% |
| p1 | 16 568 | slopes 77.1% | moves_from 6.4%, read_key 3.6% | 13 / 10 | 6669/6670, 29, 2, 59, 2 116 | 12.8% |
| p2 | 4 797 | slopes 65.8% | begin_pair 11.2%, moves_from 11.2% | 25 / 0 | 6574/6670, 16, 1, 16, 353 | 7.4% |
| p3 | 1 241 | slopes 74.9% | begin_pair 5.2%, moves_from 5.2% | 3 / 0 | 6672/6768, 30, 1, 30, 1 227 | 98.9% |

Repeats within the pass are 74.5%, 74.0%, 60.3% and 72.5% of the steps (all slopes). No device time
for fill was measured, so no ns per step is given.

## Commands that ran Godot

All were run from the repository root, headless, through the wrapper. Every log is in the scratch
directory `/private/tmp/claude-501/s/920716249564/scratchpad/t20-cost/` and copied to
`task-20-cost-scratch/logs/`. Every wrapper's last line was `godot_safe: no script error (Godot's
exit status 0).`

1. `GODOT_SAFE_TIMEOUT=300 tests/godot_safe.sh --path . --headless -d --script <scratch>/cost_scene.gd -- poured 3`: smoke_poured_3.log
2. `GODOT_SAFE_TIMEOUT=900 ... cost_scene.gd -- poured 57 46.8 36.8 29.0 0.9`: cost_poured_57.log
3. `GODOT_SAFE_TIMEOUT=600 ... cost_crowd.gd -- 64 128 256`: cost_crowd_64_256.log
4. `GODOT_SAFE_TIMEOUT=600 ... cost_crowd.gd -- 512`: cost_crowd_512.log
5. `GODOT_SAFE_TIMEOUT=300 ... cost_crowd.gd -- scaled 64`: cost_crowd_scaled_64.log
6. `GODOT_SAFE_TIMEOUT=600 ... cost_crowd.gd -- scaled 128`: cost_crowd_scaled_128.log
7. `GODOT_SAFE_TIMEOUT=900 ... cost_crowd.gd -- scaled 256`: cost_crowd_scaled_256.log
8. `GODOT_SAFE_TIMEOUT=900 ... cost_scene.gd -- fill -1`: cost_fill_scan.log
9. `GODOT_SAFE_TIMEOUT=900 ... cost_scene.gd -- fill 52`: cost_fill_52.log

The runners, the copy and its tools are in `task-20-cost-scratch/` as `.txt` files: cost_scene.gd,
cost_crowd.gd, liquid_settle_pack_count.gd, count_tail.gd.part, make_copy.py and classes.py.

## Not done

- The twin's inner steps (item 5); see above.
- The scaled crowd at n = 512, which is past the budget. The 1 200 run was not repeated, as
  instructed.
- A device time for fill, so no ns per step for it.
- How the GLSL compiler treats the repeated buffer reads: the counts are the pack's, whose form the
  shader transcribes function for function.

## Processes stopped

None. Every run ended by itself, and no wait loop is running.
