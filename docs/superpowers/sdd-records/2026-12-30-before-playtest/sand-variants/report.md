# The painted sand block that stays awake: why it takes so long, and what each remedy would do

1. **What sets the pace:** the pile link's rate. A link closes a quarter of its pair's gap a tick, so pressure spreads through sand at 1/8 cell² a tick. The time grows with the block's depth squared, times the log of how far the paint over-fills the pores. The band only says where the slow decay ends, and pooling and the sky never hold it back.
2. **Fastest single change:** E (a pile link moves a half) halves every slow case: stroke 1 553 to 781 ticks, 30 rows 9 213 to 4 322, events 1 502 to 776, steam 716 to 391. G (A+C) gives stroke 754, 30 rows 4 392 and events 151. H (A+C+E) is the soonest: stroke 371, 30 rows 2 016, events 141. A, B, C, D and F alone do less: stroke 885 (A), 1 551 (B), 1 557 (C), 1 560 (D), 1 390 (F); C and D take events to 151.
3. **No variant is clean:** even under the best (G and H), a stroked block still holds 28 to 33 percent too much air in its pores when the painting ends (69 534 and 67 094 a pore, against a share of 52 428). The cause is a third route, not on the brief's list: in each paint tick the pile links push the blob's displaced air back into the pile before pooling evens it out. A pore needs to end within about 3 percent of its share for the block to sleep within a few dozen ticks.
4. **What else moves:**
   - **Unit tests that fail** (out of 1 150; the start passes all 1 150): A 0; C and G 1 (the displacement's reference differential); B and D 3; E 15; H 16; F 31.
   - **Gas probe and hashes:** no variant changes a line of the gas probe. Every variant leaves all 16 hashes equal except F, which changes 4: the bridge probe's `moving` and `layered_moving` scenes, plain and timed, where pooling's band moved.
   - **What a player could see:** under E, gas flows through sand twice as fast, so a pressurised pocket under a pile vents twice as fast. Under F, piles at rest keep twice the pressure slope, and both pooling and the lift of rising gas tolerate twice the difference. The paint variants (A to D, G) change only where the gas a stroke pushes out goes: into open cells rather than the sand beside it. A player sees that only when the gas is steam. Steam leaves a pile 4 ticks after the last steam paint in every variant.
5. **Worse:** A alone makes the pour sleep later (41 to 71 ticks); G mends that (40). E puts the link at the edge of stability: in 2D a checkerboard of equal pores keeps its size. No scene here showed it, and every E run slept. F keeps larger leftover gradients (the pore pressure at the floor after the 12-row events case is 1.112 of ambient against 1.056). Air is conserved in every run of every variant.
6. **Not decided here:** every one of these changes a law, and the choice is the owner's after the playtest.

Everything below was run on copies of the merged tree `ps-ctl/tree-merge` (`src` equal to the merged head's), headless, with no `-d` for the probes, one Godot process at a time. Each figure names its log; logs are under `/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/logs/` (written `logs/` below), scripts under `scripts/`, one diff a variant under `diffs/`. Machine load was between 1.1 and 2.8 for every run (each log starts and ends with `uptime`).

## Part 1: why it takes 1 553 ticks

### The start, confirmed

- `logs/start-stroke-plain.log`: asleep at tick 1 586, 1 553 ticks after the last paint (tick 33). Pores hold 343 704 quanta a cell when the painting ends. With timings taken out (`scripts/norm.py`), its lines are the same as the controller's merged-code log `ps-ctl/pre-playtest/headless-sand-stroke-12.log`.
- No grain moves after tick 33 (the last tick with a powder change: 33).
- The analysing run `logs/start-stroke-analyse.log` gives the same probe lines (checked against both logs). Its instruments are in `scripts/sv_sleep.gd`, `sv_heat.gd`, `sv_powder.gd` and `sv_gas.gd`: subclasses that only label the marks and read the link list, calling the passes' own code through `super`.
- **Spike 3's figures:**
  - "874 pile-link fluxes a tick": confirmed as the mean over ticks 0 to 299, which is the span that bench measured (`pass-spike-3/logs/bench-links-stroke.log`: "300 ticks kept"). Over the whole awake period the mean is 630 a tick (`logs/start-stroke-analyse.log`). The figure falls from about 930 a tick (ticks 34 to 400) to 112 (around tick 1 500), because the links drop out one by one at the end.
  - "Every one moved": this run counts listed fluxes, not moved ones. All of them are at least one quantum from a single-gas cell, so each moves.
  - "448 pile cells" and "1 891 link calls a tick": I did not count these again. The block has 476 sand cells.
  - Cost: an awake tick is 14.19 ms (powder 6.02, gas 6.93, heat 1.17) at load 2.1 to 2.5 (`logs/start-stroke-plain.log`), against spike 3's 14.8 ms (gas 7.3, powder 6.3) at load 2. That is the same within noise.

### What the counts show (`logs/start-stroke-analyse.log`, table `logs/part1-table.md`)

The figures are window means a tick, plus a snapshot at the tick itself. "dp" is the pressure difference across a link, in FRAC (ambient = 1 048 576). The band is `PRESSURE_EPS_Q` = 5 242. The block has 855 links between two pile cells and 105 between a pile cell and a free one.

| tick | active chunks | pore gas a cell | pile-pile links driving / 855 (vertical, horizontal) | now: median dp, largest dp (row) | pile-free links driving | leaving the pile a tick: through the top, through the sides (quanta) | sky: air left a tick | chunks marked by |
|---|---|---|---|---|---|---|---|---|
| 99 | 64 | 241 308 | 836 (408, 427) | 234 088, 1 453 382 (61) | 105 | 576 679, 161 812 | 739 710 | heat 24, links 18, advection 6, pooling 24, sky 8 |
| 199 | 64 | 169 217 | 823 (409, 414) | 165 606, 920 534 (61) | 105 | 266 993, 76 159 | 342 658 | heat 25, links 18, advection 6, pooling 24, sky 9 |
| 399 | 61 | 101 924 | 812 (409, 403) | 78 263, 432 486 (61) | 102 | 96 280, 27 097 | 120 224 | heat 14, links 17, advection 1, pooling 23 |
| 599 | 58 | 74 238 | 790 (406, 385) | 35 881, 202 464 (61) | 98 | 40 943, 11 244 | 50 791 | heat 21, links 16, advection 5, sky 6 |
| 799 | 46 | 62 198 | 743 (397, 346) | 18 561, 93 122 (61) | 87 | 18 041, 4 806 | 22 002 | heat 17, links 16, advection 4, pooling 22, sky 1 |
| 999 | 40 | 56 894 | 606 (375, 231) | 10 681, 43 382 (61) | 70 | 8 145, 1 899 | 11 323 | heat 9, links 16, advection 3, pooling 22, sky 1 |
| 1 199 | 32 | 54 616 | 348 (305, 43) | 8 960, 19 901 (61) | 42 | 3 696, 580 | 4 640 | heat 7, links 12, advection 3 |
| 1 399 | 24 | 53 748 | 182 (177, 5) | 6 221, 10 541 (61) | 20 | 1 362, 159 | 2 292 | heat 3, links 8 |
| 1 499 | 12 | 53 592 | 102 (100, 2) | 5 799, 7 040 (61) | 11 | 662, 80 | 771 | heat 1, links 4 |
| 1 586 | 0 | 53 576 | 16 in the last window, none now | - | 1 | 89, 1 | 0 | none |

What the table says:

- **Almost every link drives for most of the time.**
  - 812 of the 855 pile-pile links still drive at tick 399, and 606 at tick 999. The band does not ration the flow to a few links at a time.
  - Links drop into the band only in the last third (348 at tick 1 199, 102 at tick 1 499). The horizontal links drop out first; at the end only vertical links drive.
  - The largest difference is always in row 61, the link from the top sand cell to the one below it. That is where a diffusion that drains through its top keeps its steepest gradient.
- **The air leaves through the pile's top, and nothing above holds it back.**
  - About 78 percent leaves into the free cells above the pile and 22 percent into free cells beside its ragged top row; none leaves downward.
  - The sky's ledger books, tick for tick, what the pile lets out: at tick 399 the pile's net outflow is 123 377 and the sky's air left is 120 224 (window means). Pooling holds the air body at ambient because the body touches the sky.
  - So the vessel's air, pooling and the path to the sky never hold the pile back.
- **Which marks keep the chunks awake:**
  - The pile's chunks (chunk rows 7 and 8) are marked by the links in every tick until the end.
  - Until about tick 1 100, the air above (chunk rows 0 and 1, by the sky) is also kept awake by pooling, sky, advection and heat marks. Heat marks come from energy carried with the moving air; the last energy change is at tick 1 522.
  - From tick 1 199 on, every awake chunk has a links mark in its 3 by 3 neighbourhood, and no chunk is kept awake by heat alone. **The last writer is the pile link.**
- **The excess decays exponentially.** The pore gas over its end value (53 576) falls by a factor of 0.65 every 100 ticks, steadily from tick 99 to tick 1 199: 188 000, 116 000, 74 000, 48 000, 32 000, 21 000, 13 400, 8 600, 5 400, 3 300, 1 900. That is a time constant of about 232 ticks. After tick 1 200 the decay speeds up, as links stop one by one at the band.

### The mechanism, in plain words

**It is the quarter of the transfer, acting over the block's depth.**

- **The rate.** Between two sand pores of equal capacity C, the equalising transfer is `q_eq = dp * C / 2`, and the link moves a quarter of it (`PORE_SHIFT` 2). Each link therefore closes a quarter of its pair's gap a tick. Summed over a cell's links, that is the explicit diffusion of pressure with coefficient D = 1/8 cell² a tick.
- **The pore's capacity cancels out of that rate.** A small pore does not slow sand-to-sand flow.
- **The depth.** Pressure that has to leave through the top of a block L cells deep decays with a time constant of about 4L²/(π²D) = 3.2 L² ticks.
- **What the other suspects do:**
  - The band does not set the pace. It sets the end: the decay stops once every link is within one band, which leaves the resting slope of about 250 quanta a row seen in every log.
  - The time awake is therefore about τ × ln(excess at the painting's end / the excess the band tolerates). The band tolerates an excess of about L × band / 2 a cell, roughly 3 percent of the pore share for 10 rows.
  - The pore's small capacity matters only one way: the same displaced air raises a pore's pressure twenty times as much as a free cell's. That is how the stroke ends at 6.5 times the share, and so the large logarithm.
  - Pooling and the path to the sky are not involved (see above).

### Checked against the record's two depths

I checked the account with a model that takes nothing from the probe. `scripts/column_model.py` applies the exact integer link law to one column under free air held at ambient, with a closed floor: snapshot pressures, `mul_div` floors, the quarter and the band. Output in `logs/column-model.log`.

| Case | The column model | Measured in the 2D bowl |
|---|---|---|
| `bare`, 12 rows (deepest column 11 cells) | 1 391 ticks; end top 52 170 to floor 49 689 | 1 254; 52 044 to 49 552 (record) |
| `bare`, 30 rows (deepest column 29) | 7 020; τ 1 813 | 6 478 (record) |
| growth, 30 rows over 12 | 5.05 times | 5.17 times |
| `stroke`, 12 rows (column 48 is 10 deep), from 343 704 | 1 735; end 52 684 to 54 932 | 1 553; 52 885 to 55 116 |
| `stroke`, 30 rows (28 deep), from 276 073 | 10 321 | 9 213 (`logs/start-stroke30.log`) |
| G's `stroke`, 30 rows, from 76 264 | 4 584 | 4 392 (`logs/var-G-stroke30.log`) |

- **The fit.** The column model is 8 to 12 percent slower than the bowl, everywhere and in the same direction. The bowl's shallower edges drain the deep centre sideways: the horizontal links drive until tick 1 000.
- **The growth.** It closes: τ grows as the depth squared (307 to 1 813 ticks for 11 to 29 cells). The logarithm shrinks a little with depth, because a deeper column tolerates more excess under the band. Together that gives 5.05 times, against the measured 5.17.
- **A small excess still costs a lot.** In the model, a 10-cell column that ends painting at 60 000 a pore (14 percent over the share) is awake 544 ticks; at 54 000 (3 percent) 66 ticks; at 53 000 (1 percent) 6 ticks (`logs/column-model.log`). So a remedy for the stroked block has to leave the pores within about 3 percent of the share. Halving the excess saves only about τ × ln 2, roughly 160 ticks at 12 rows.

What the account predicted before the variants ran (column model): E halves the time (1 735 to 886), F takes off about 12 percent (1 735 to 1 520), and A to D help only as far as they bring the pores near the share. The measurements below agree.

## Part 2: the variants

### How each was built

Each variant is a scratch copy of the start tree with one diff (`diffs/variant-<X>.diff`). No `.tres` was changed and no `@warning_ignore` was added.

- **A** (`cell_tick.gd`, `_displace_blob_gas`): the paint's `is_target` accepts only a cell with no powder (`variant-b.diff` as it stands).
- **B** (`gas_displacement.gd`, `run`): when `keep_pore_gas` (the paint), each portion's leaving gas is shared among the downhill targets as `mul_div(out, capacity_of(target), sum of the targets' capacity_of)`. The floor's remainder stays with the giver, as before. The bridge's build (keep 0) is unchanged.
- **C** (`gas_displacement.gd`, `run`): when `keep_pore_gas`, a cell keeps `pore_q = (R_MIN_Q * tau) >> FRAC_SHIFT`, the filled pore's capacity at the cell's temperature (pressure one). It keeps everything when it holds less than that, or when its room is at or under `R_MIN_Q`. It does this as the fraction `keep = mul_div(pore_q, FRAC_ONE, held)` of each gas portion and gives the rest downhill.
- **D**: B and C together.
- **E** (`gas_pass.gd`): `PORE_SHIFT` 1.
- **F** (`gas_field.gd`): `PRESSURE_EPS_Q` 10 484. That constant is also pooling's band and advection's `LIFT_EPS_Q`, so F moves all three.
- **G** (my addition, from Part 1): A and C together. **Why:** Part 1 says only pores left at the share are cheap. B cannot help a blob cell whose only exits are sand: such a cell is at exit distance 0 and gives everything to sand, whatever the weights. C stops the compression inside the blob, and A stops it in the sand beside the blob. A, B, C and D were measured alone first; B and D left the stroke as it was, and A and C each fixed a different part.
- **H** (my addition): G and E together. **Why:** G only shortens a case whose pace E sets; the two act on different factors (the excess and τ), so their effects should multiply.

### The table

Ticks awake are counted after the last paint. "Pore at end" is the gas in a sand cell when the stroke's painting ends (the share is 52 428). Air counts as conserved when air at the start, less the sky ledger's air left, plus its air entered, equals air at the end, summed every tick, with zero portion overflows. The steam figures are: last steam out of the pile, world asleep (both in ticks after the last steam paint), and the largest pore pressure, in multiples of ambient.

| | stroke 12 | events 12 | pour | stroke 30 | pore at end (stroke 12) | air | unit tests failing | gas probe lines changed | hashes changed | steam: out / asleep / largest |
|---|---|---|---|---|---|---|---|---|---|---|
| start | 1 553 | 1 502 | 41 | 9 213 | 343 704 | conserved | 0 (1 150 of 1 150 pass) | - | 0 of 16 | 4 / 716 / 11.32 |
| A | 885 | 1 502 | 71 | 4 697 | 77 269 | conserved | 0 | 0 | 0 of 16 | 4 / 689 / 11.32 |
| B | 1 551 | 1 502 | 39 | not run | 321 240 | conserved | 3 | 0 | 0 of 16 | 4 / 705 / 11.32 |
| C | 1 557 | 151 | 40 | not run | 342 625 | conserved | 1 | 0 | 0 of 16 | 4 / 692 / 11.32 |
| D | 1 560 | 151 | 40 | not run | 320 011 | conserved | 3 | 0 | 0 of 16 | 4 / 706 / 11.32 |
| E | 781 | 776 | 40 | 4 322 | 297 040 | conserved | 15 | 0 | 0 of 16 | 4 / 391 / 9.16 |
| F | 1 390 | 1 298 | 39 | not run | 343 702 | conserved | 31 | 0 | 4 of 16 | 4 / 493 / 11.32 |
| G (A+C) | 754 | 151 | 40 | 4 392 | 69 534 | conserved | 1 | 0 | 0 of 16 | 4 / 723 / 11.32 |
| H (A+C+E) | 371 | 141 | 39 | 2 016 | 67 094 | conserved | 16 | 0 | 0 of 16 | 4 / 377 / 9.16 |

Logs:
- the probe runs are `logs/<tree>-<mode>.log`, with `<tree>` one of `start` and `var-A` to `var-H`, and `<mode>` one of `stroke`, `events`, `pour`, `steam` and `stroke30`;
- the checks are `logs/check-<tree>-{bridge,idle,gas,unit}.log`;
- the one-line summaries are from `scripts/table.py` (`logs/table.txt`).

**The steam scene** is the `steam` mode of `scripts/sv_probe.gd`:
- a pour (as `pour`) left to sleep;
- then 62 916 quanta of steam a cell a tick, for ten ticks, on the sandbox's 3 by 3 blob at the floor under the heap, (48, 70). Four of its cells are open. 62 916 is `STEAM_PER_FRAME_Q` 10 486 times the six 60 Hz frames of a 100 ms tick.

The steam rises out through the pores by advection within 4 ticks. Air comes down in exchange, so the pore pressure the steam built (11.3 times ambient at the floor) stays behind. That pressure then drains by the pile links, at the pace Part 1 describes.

**The pile's pressure from top to floor when it sleeps.** These are column 48's `PROFILE` lines, from the top sand cell to the floor, in multiples of ambient:

| | stroke 12 | events 12 | stroke 30 |
|---|---|---|---|
| start | 1.0087 to 1.0513 | 1.0090 to 1.0561 | 1.0084 to 1.1393 |
| A | 1.0071 to 1.0500 | the same as start | 1.0089 to 1.1403 |
| B | 1.0072 to 1.0499 | the same as start | |
| C | 1.0080 to 1.0506 | 1.0071 to 1.0094 | |
| D | 1.0062 to 1.0487 | 1.0071 to 1.0094 | |
| E | 1.0064 to 1.0460 | 1.0062 to 1.0516 | 1.0082 to 1.1353 |
| F | 1.0159 to 1.1010 | 1.0170 to 1.1121 | |
| G | 1.0095 to 1.0518 | 1.0071 to 1.0094 | 1.0077 to 1.1389 |
| H | 1.0085 to 1.0488 | 1.0071 to 1.0317 | |

A resting pile keeps a slope of up to one band a link, so under F, twice that. The pour's heap rests at ambient in every variant: 1.0000 at the floor.

**The tick's cost while awake** is the probe's `SUMMARY awake` mean, the whole tick in ms, at loads 1.5 to 2.7 for these runs, written beside each run in its log:

| | stroke 12 | stroke 30 |
|---|---|---|
| start | 14.68 (load 1.65 to 1.86); 14.19 in the plain run (load 2.1 to 2.5) | 42.00 (load 1.8 to 1.95) |
| A | 12.56 | 37.24 |
| B | 14.76 | |
| C | 14.82 | |
| D | 14.77 | |
| E | 15.20 | 43.03 |
| F | 13.33 | |
| G | 11.74 | 37.21 |
| H | 13.27 | |

- **The cost of a tick barely moves.** Powder is about 6 ms of it in every variant: the still pile's fall and roll walks, spike 3's D2. The variants change how many awake ticks there are, not what one costs.
- **The CPU a stroked 12-row block costs after its last stroke:**
  - start: 1 553 × 14.7 ms, about 22.8 s;
  - E: 781 × 15.2 ms, about 11.9 s;
  - G: 754 × 11.7 ms, about 8.9 s;
  - H: 371 × 13.3 ms, about 4.9 s.
- **How far to trust the milliseconds.** At these loads, the whole-tick figures are worth about ±5 percent between runs. The start's own two runs differ by 3.4 percent.

### Where G's remaining excess comes from (`logs/var-G-stroke-analyse.log`)

**Why this matters:** it says why no variant here is clean.

- Under G the painted pores keep exactly the share, and no air is put into sand. Even so, while the painting lasts the links carry 140 000 to 190 000 quanta a tick from free cells into the pile (the column "in from free" in `scripts/part1.py`'s table, ticks 9 to 33).
- **The route:** the paint puts the blob's air into the free cells next to it, at many atmospheres. The gas pass's first transport is the pile links (gas design 4.5); pooling, which would bring those cells back to ambient, comes after. So in each paint tick a quarter of that difference goes into the sand next to the exits.
- Over 33 paint ticks this is about 11 000 quanta a sand cell. With the links' own spreading during the painting, it accounts for the pores ending at 69 534.
- The start has the same route (73 642 quanta a tick from free cells into the pile while it paints, `logs/start-stroke-analyse.log`). It is smaller there only because the start puts most of the air straight into sand.
- **The natural next candidate**, not built or measured: the paint's displaced air is levelled by pooling before the links read it. That changes the order of the gas pass in a paint tick, or the paint's own treatment of its exits, and so is a design question of its own.

### Each variant: the tests that fail, and what the law would then say

The failing tests are grouped by suite (`scripts/fails.py` on `logs/check-<tree>-unit.log`). The start's own suite passed 1 150 of 1 150, with the wrapper's "godot_safe: no script error" (`logs/check-start-unit.log`). Every variant's run also ends "no script error": no run was INVALID or STOPPED.

**A: no powder cell is an exit.** 0 tests fail (`logs/fails-var-A.txt`).
- **The law:** the paint's displacement (core design 6.1 and 6.4, as `CellTick._displace_blob_gas` calls `GasDisplacement.run`, where "the paint accepts every cell") would take only cells with no powder as exits.
- **Nothing in the suite pins which cells the paint may push into.**
- **A risk, from the code, not measured:** a blob with no open way out (sand painted into a hole inside a pile) keeps all its air ("gas in a blob with no way out stays where it is"). Its pores would then hold up to twenty times their share.

**B: shares by capacity.** 3 fail (`logs/fails-var-B.txt`):
- `test_gas_displacement.gd`: `displacement_run_is_the_reference_run` (three `keep true` cases);
- `test_liquid_inputs.gd`: `inputs_paint_owner_agrees_with_phase` and `inputs_displaced_gas_into_liquid_cell_books_hold`. In the second, the pool cell beside the painted cell now takes 666 594 of air, not 773 325, since its capacity is half a cell's.

**The law:** `GasDisplacement.run`'s "share = out / targets" (equal shares, core 6.1 and 6.4) would become shares by `capacity_of` for the paint, so every exit's pressure rises by the same amount. The bridge's build keeps equal shares.

**C: the ambient pore share.** 1 fails (`logs/fails-var-C.txt`): `test_gas_displacement.gd`, `displacement_run_is_the_reference_run`, in six `keep true` cases.
- **The law:** ruling R23 ("the pore keeps the cell's pressure") would be reversed: a painted cell keeps the pore share of ambient air.
- **A consequence:** the paint would no longer mirror the powder pass's own displacement in core 6.1, where a grain that fills a cell keeps the cell's pressure in the pore. A falling grain and a painted one would then treat compressed air differently.
- **Only the reference holds R23.** The suite's law tests paint into air at ambient, where the two rules agree (52 428 kept either way), so only `ReferenceGasDisplacement` holds R23 as it stands.

**D: B and C.** 3 fail, the same three as B (`logs/fails-var-D.txt`). The law is both of the above.

**E: `PORE_SHIFT` 1.** 15 fail (`logs/fails-var-E.txt`):
- `test_gas_pass.gd` (13): `gas_closed_cell_takes_nothing`, `gas_full_cell_beside_air_settles`, `gas_link_rates`, `gas_link_carries_composition_and_energy`, `gas_link_floor`, `gas_link_cross_sleeping_pair`, `gas_sealed_pile_holds_pressure`, `gas_steam_emerges_through_pile`, `gas_bodies_rebuilt_on_kind_change`, `gas_no_cap_at_tick_dt`, `gas_link_pile_pair_cross_sleeping`, `gas_link_quanta` and `gas_orientation_link`;
- `test_cell_tick.gd`: `tick_golden_pour`;
- `test_liquid_scenarios.gd`: `scenario_5_stream_washes_sand`.

What the failures show:
- **The qualitative tests fail on numbers alone.** `gas_full_cell_beside_air_settles` reports "0 growing, 0 flips", with first sleep at tick 9 instead of 21. `gas_sealed_pile_holds_pressure` still finds the sealed row unchanged.

**The law:** gas design 4.3 and 4.7 would change on two counts:
- `PORE_RATE` 2.5 to 5 per second;
- the clamp `EQUALISE_FRACTION` 0.25 to 0.5 (the code implies the clamp through `PORE_SHIFT`). 4.3's "pile-to-pile pairs keep the quarter clamp, so the scheme stays stable in full cells" would no longer hold as written. In 2D a half per link is the stability edge: a checkerboard of equal pores keeps its size.

**F: `PRESSURE_EPS_Q` doubled.** 31 fail across eight suites (`logs/fails-var-F.txt`):
- `test_gas_pooling.gd` (5): `pooling_sealed_conserves`, `pooling_floor_and_marks`, `pooling_remainder_to_lowest_giver`, `pooling_trigger_band_quanta`, `pooling_walks_are_the_reference_walks`;
- `test_gas_advection.gd` (5): `advection_greatest_lift_feeds`, `advection_lift_floor`, `advection_passed_segments_count`, `advection_feeding_slot_is_as_it_was`, `advection_walks_are_the_reference_walks`;
- `test_gas_pass.gd` (5): `gas_trace_loss_bounded`, `gas_full_cell_beside_air_settles`, `gas_link_floor`, `gas_steam_emerges_through_pile`, `gas_pass_by_dead_handed_on`;
- `test_liquid_scenarios.gd` (8): `liquids_golden_hash`, `golden_scene_shape`, `liquids_golden_mirror_every_tick`, `liquids_determinism_twice`, `liquids_save_load_mid_run`, `scenario_1_spigot_fill_rests`, `scenario_2_water_laid_on_mercury`, `scenario_5_stream_washes_sand`;
- `test_liquid_settle_scenes.gd` (3): `scenario_1_fill_eleven_sixteenths_rests`, `scenario_2_water_poured_on_mercury`, `settle_pit_holds_a_cell`;
- `test_liquid_bridge_rest.gd` (2): `rest_golden_scene_three_ways`, `rest_far_activity_leaves_the_pool_at_rest`;
- `test_pass_speed_soak.gd` (2): `soak_pool_moving`, `soak_layered_pool_moving`;
- `test_cell_tick.gd` (1): `tick_golden_pour`.

**The law:** gas design 4.3 and 4.7 `PRESSURE_EPS` 0.005 to 0.01. Through the shared constant, F also moves pooling's band (4.2) and the advection's lift threshold `LIFT_EPS_Q` (4.4). That is why the liquid scenes' golden hashes, the settling scenes and the bridge probe's two moving scenes change: the air above a moving pool is levelled differently.

**G: A and C.** 1 fails (`logs/fails-var-G.txt`): `test_gas_displacement.gd`, `displacement_run_is_the_reference_run`. The law is A's exit rule and C's reversal of R23 together.

**H: A, C and E.** 16 fail (`logs/fails-var-H.txt`): E's 15 and G's one. The law is the three together.

## What I did not get to

- 30-row strokes for B, C, D and F. Each is no better than A or E at 12 rows, and Part 1's scaling says the 30-row case would rank the same.
- A sweep of each variant over the playtest's configuration (the GPU solver, with liquid in the vessel).
- The steam scene "beside" the heap: I painted only under it, on the floor at (48, 70). The 3 by 3 blob has 4 open cells there.
- The sleep rule the brief suggests for G ("a chunk whose only change is gas inside the band of a pile may sleep"). Part 1 shows that the chunks of a slow pile are kept awake only by links that drive, at or above the band. So such a rule would need a sleep threshold of its own above the band, which works as F does for the end state. I did not build it.
- The candidate that G's analysis points to (levelling the paint's displaced air before the links read it).
- I did not run `bare` on the merged code. Its ticks are from the record, which the brief says the merged code reproduces.

## Files

- **Trees:** `start/` (the untouched copy of `ps-ctl/tree-merge`) and `var-A/` to `var-H/` (each the start with its diff), all under `/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/`. Nothing was written in the repository or in `ps-ctl/` or `pass-spike-3/`.
- **The probe** is `scripts/sv_probe.gd`: the record's probe with spike 3's `SUMMARY` line, plus the `AIR`, `PROFILE`, `RESULT` and `STEAM` lines, the `steam` mode and `--analyse`. Its instruments are `scripts/sv_*.gd`.
- **The scripts that run it:** `scripts/run.sh` runs one probe; `queue1.sh`, `queue2.sh` and `queue3.sh` run the matrix; `check2.sh` runs the hashes, the gas probe and the unit suite through each tree's own `tests/godot_safe.sh`.
- **The summaries:**
  - `logs/table.txt` (from `scripts/table.py`): every probe run in one line;
  - `logs/part1-table.md` (from `scripts/part1.py`);
  - `logs/column-model.log` (from `scripts/column_model.py`);
  - `logs/fails-<tree>.txt` (from `scripts/fails.py`);
  - `logs/h_<tree>.txt`: the sixteen hash lines.
- **Variants B, C and D** were written by `scripts/make_bcd.py`.
- **How the report was written:** drafts were edited with small scripts; this final text was written whole with the file tool.
