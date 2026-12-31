J is not clean: stroke 12 stays awake 688 ticks after the last paint (start 1 553, G 754), with pores 65 220 a cell at the painting's end, 24% over the share; stroke 30 3 952 (9 213, 4 392); events 12 is clean at 5 (1 502, 151); pour 39 (41, 40); steam 689 (716, 723).
The rest no longer comes from the gas pass: the links now take nothing from the free air (free to pile 0). It comes from the powder pass, which runs before the levelling and moves grains into the paint's still-overfilled exits (10.1 M quanta over the painting). N moves the levelling before the powder pass: 581 ticks, pores 20% over, stroke 30 3 561.
J moves: 4 unit tests of 1 150 (G's reference-run test, tick_golden_pour, scenario_5_stream_washes_sand, soak_timed_doubles_in_step), 0 of 16 hashes, 0 gas probe lines; paint tick 14.9 ms against 12.8 (start) and 12.6 (G); awake tick 12.1 against 14.7 and 11.7.
Sealed vessel: J keeps "painting into a sealed vessel raises its pressure": free air at 1.105 ambient when the painting ends and 1.105 asleep (start 1.074 and 1.093). It sleeps after 587 ticks (start 1 984), but its paint tick costs 35.3 ms (start 26.2), because the levelling then works on the whole unpinned body.
No-exit slot (a lid over row 59, the last free row 60 painted): pores at 3.55 ambient in all three trees; the start sleeps after 3 163 ticks, but G and J do not sleep in 8 000 ticks (30 chunks awake, gas moves of at most 96 quanta a tick). This comes from A + C, not from the levelling.
Worse: the slot scene (G, J), the sealed paint tick, +2.1 ms on every open paint tick, pour 71 for I alone, and N adds a fifth failing test and costs 16.6 ms a paint tick.

# Sand block, round 2: the levelling before the pile links (trees I to N)

The measuring seat's second report, for the brief `brief-2.md`. Round 1's report (`report.md`) is unchanged. Every figure below comes from a log in `logs/` under the name given. Every run was a single Godot process with its own time limit; the load averages over these runs were 1.38 to 2.50. No Godot crash report appeared in `~/Library/Logs/DiagnosticReports` for this round.

## The table

"Awake" is the number of ticks awake after the last paint. "Pores" is the pore gas a pile cell holds when the painting ends (stroke 12); the share is 52 428. "Steam" is shown as out / asleep / largest pressure. "Paint tick" and "awake tick" are mean milliseconds for stroke 12. Rows start, A, C, G and H are round 1's.

| Tree | stroke 12 | events 12 | pour | stroke 30 | pores (over the share) | air | unit tests failing | gas probe lines changed | hashes changed | steam | paint tick | awake tick |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| start | 1 553 | 1 502 | 41 | 9 213 | 343 704 (556%) | conserved | 0 (1 150 pass) | - | 0 of 16 | 4 / 716 / 11.32 | 12.8 | 14.7 |
| A | 885 | 1 502 | 71 | 4 697 | 77 269 (47%) | conserved | 0 | 0 | 0 of 16 | 4 / 689 / 11.32 | | |
| C | 1 557 | 151 | 40 | not run | 342 625 | conserved | 1 | 0 | 0 of 16 | 4 / 692 / 11.32 | | |
| G (A+C) | 754 | 151 | 40 | 4 392 | 69 534 (33%) | conserved | 1 | 0 | 0 of 16 | 4 / 723 / 11.32 | 12.6 | 11.7 |
| H (G+E) | 371 | 141 | 39 | 2 016 | 67 094 (28%) | conserved | 16 | 0 | 0 of 16 | 4 / 377 / 9.16 | 13.2 | 13.3 |
| **I** (levelling) | 1 552 | 1 484 | 71 | 9 117 | 340 863 (550%) | conserved | 3 | 0 | 0 of 16 | 4 / 716 / 11.32 | 15.0 | 14.6 |
| **J** (A+C+I) | **688** | **5** | 39 | 3 952 | 65 220 (24%) | conserved, every tick | 4 | 0 | 0 of 16 | 4 / 689 / 11.32 | 14.9 | 12.1 |
| K (A+I) | 802 | 1 484 | 40 | not run | 73 032 (39%) | conserved | not run | not run | not run | not run | 15.0 | 13.0 |
| L (C+I) | 1 536 | 5 | 48 | not run | 339 736 (548%) | conserved | not run | not run | not run | not run | 15.5 | 15.0 |
| M (J+E) | 297 | 5 | 64 | 1 674 | 61 500 (17%) | conserved | 17 | not run | not run | 4 / 387 / 9.15 | 15.0 | 13.2 |
| **N** (J, levelling before the powder pass) | 581 | 5 | 38 | 3 561 | 62 862 (20%) | conserved, every tick | 5 | 0 | 0 of 16 | 4 / 688 / 11.32 | 16.6 | 11.7 |

Unit tests failing, by suite (`logs/fails-var-<X>.txt`). Every run ended with "godot_safe: no script error".
- **I (3):** test_cell_tick `tick_golden_pour`; test_liquid_scenarios `scenario_5_stream_washes_sand`; test_pass_speed_soak `soak_timed_doubles_in_step`.
- **J (4):** I's three, plus test_gas_displacement `displacement_run_is_the_reference_run` (C's, as in G).
- **M (17):** H's 16 (13 in test_gas_pass, plus tick_golden_pour, the reference run and scenario_5), plus `soak_timed_doubles_in_step`.
- **N (5):** J's four, plus test_liquid_bridge_rest `rest_far_activity_leaves_the_pool_at_rest`.

The levelling's own three failures read as follows:
- `tick_golden_pour` is a pinned hash after 100 ticks of the pour.
- `scenario_5_stream_washes_sand` changes its hash and its erosion figures (eroded 29 649). Its requests, books and conservation hold.
- `soak_timed_doubles_in_step` fails because the timed doubles under `tests/perf/liquids/` do not carry the new step. The pour's state hash parts after tick 0, and the pass counts match.

N's extra failure: the far-activity rest test counts the clauses the bridge denied. Two ticks lose their 16 denials, apparently because the second snapshot (the one before heat) changes what the bridge reads.

More figures for each mode:
- **Paint tick, other modes (ms).** Pour: start 14.1, G 14.3, I 16.2, J 15.3, N 19.2. Stroke 30: start 28.6, G 28.4, I 31.2, J 30.4, M 30.8, N 34.1.
- **Awake tick, stroke 30 (ms).** Start 42.0, G 37.2, I 42.5, J 37.4, M 37.9, N 37.2.
- **Pore gas at the end of the painting, stroke 30.** Start 276 073, G 76 264, I 274 050, J 73 379, M 67 465, N 69 839.
- **Events 12, pores at the end.** J, L, M and N give 52 545 (0.2% over).

### Top-to-floor pressure profile at sleep

The probe's column 48, in ambient units (`PROFILE` lines).

| Mode | Tree | Top pile cell to floor |
|---|---|---|
| stroke 12 | start | 1.0087 to 1.0513 |
| stroke 12 | G | 1.0095 to 1.0518 |
| stroke 12 | I | 1.0087 to 1.0515 |
| stroke 12 | J | 1.0072 to 1.0498 |
| stroke 12 | N | 1.0095 to 1.0524 |
| stroke 12 | K, L, M | top 1.0092, 1.0099, 1.0076 |
| events 12 | start | 1.0090 to 1.0563 |
| events 12 | I | 1.0091 to 1.0569 |
| events 12 | J, N | 1.0033 to 1.0000 |
| pour | all trees | 1.0000 throughout |
| stroke 30 | start | top 1.0084 |
| stroke 30 | J | top 1.0095 |

- In the stroke modes every tree rises about 5 000 FRAC a row towards the floor, the weight term, as in round 1.
- In events 12, J and N are flat and slightly falling towards the floor. The pores start at the share and sleep in 5 ticks with every link inside the band. G's profile in round 1 was half-way between the two.
- In stroke 30 the rows rise by the same steps.

### Air

Every run of this round closed its books, with 0 overflows. Both pooling runs book into the one `GasLedger` that `GasPass.run` clears once at its head: the levelling and the usual pooling at the end of the pass. In N, `level_now` clears the ledger and the run keeps it. The probe sums `ledger.left` and `ledger.entered` after every tick, so a tick's sky figure is the sum of both runs.

With `--books`, the probe checks `air0 - left + entered - air now` after every tick. It found 0 ticks with the books not closed in:
- J stroke 12 (781 ticks);
- J events 12 (65 ticks);
- J sealed (680 ticks);
- N stroke 12 (674 ticks).

The logs are `logs/var-J-stroke-books.log`, `var-J-events-books.log`, `var-J-sealed-books.log` and `var-N-stroke-books.log`.

## Question 1: where J's rest comes from, and N

J's analysing run (`logs/var-J-stroke-analyse.log`, round 1's `--analyse`) answers the first part. Free-to-pile flux is 0 at every tick of the painting, where G had 140 000 to 190 000 a tick. So the levelling closes the third route. Yet the pores rise from 52 428 at tick 3 to 65 220 at tick 33.

A budget run (`--budget`, `logs/var-J-stroke-budget.log`) sums the pile's gas around each pass, every tick. The pile is the cells at or over `POWDER_SOLID_Q`.
- **The paint.** It gives each new cell its share to within 1 000 quanta a tick for 15 to 18 cells: 15 182 over the share in all 34 ticks.
- **The gas pass.** The levelling, advection, diffusion, trap, pooling and sky stages add 0. The links take 4.2 M out over ticks 0 to 35.
- **The powder pass.** It adds 10.06 M over the share in ticks 4 to 31, from 50 000 to 780 000 a tick, without changing the number of pile cells.

The paint's displacement pushes the blob's air into the free exits before the powder pass runs. In I and J the levelling waits for the gas pass, so the powder pass moves grains while those exits are still overfilled. `PowderPass._push_gas_back` keeps in the entered cell `R_MIN_Q / C_before` of what it held, which is the pressure share. A grain that settles into such an exit, or shuffles beside one, therefore carries the exit's raised pressure into the pile.

**N, the one step.** The levelling moves to the head of the tick, right after the sleeper's `begin_tick`. It runs before heat and powder, so the snapshot sees this tick's active chunks.
- **What it fixes.** The powder pass's excess falls to about 100 quanta a tick in the lower two bands (ticks 4 to 6 and 8 to 10). The total falls from 10.06 M to 6.09 M.
- **What it leaves.** In the top band (ticks 23 to 31) the powder pass still raises full pile cells by 100 000 to 190 000 each. Their powder does not change. They lie in rows 61 and 62, at x = 23, 29, 35, 41, 47 and 53: the left column of each two-brush blob, under the top row (`BUDGET3` lines, `logs/var-N-stroke-budget.log`). That writer was not traced further: one step, not a search.
- **N's results.** 581 ticks awake, pores 62 862 (20% over). Events 5, pour 38, steam 688, stroke 30 3 561. Hashes and gas probe lines unchanged; 5 unit tests fail.
- **N's cost.** A paint tick costs 16.6 ms, because the snapshot is taken twice on a levelling tick.

## Question 2: sand painted with no free exit (the slot)

**The scene** (`--mode=slot`).
- An iron lid is laid over every open cell of row 59 before the air.
- The 432 open cells of rows 61 to 71 are filled by the unit tests' paint fixture (`_fill_sand`, pores at the share).
- The one free row between them, row 60 (67 cells), is painted six cells a tick for 12 ticks.
- No painted cell has free air anywhere below the lid except the row's own still-unpainted cells.

The scene is honest in that every blob's only exits are the row's remaining free cells. It is extreme, because it is also sealed: the whole row's air must go into the pores.

| Tree | Ticks awake | Pores when the painting ends | Pores at the end | Air |
|---|---|---|---|---|
| start | 3 163 | 186 179 a cell (3.551 ambient), largest cell 25.4 ambient | 3.551, largest 3.705 | conserved |
| G | never asleep in 8 000 ticks | 186 179 (3.551), largest cell 1 026 ambient | 3.551, largest 3.790 | conserved |
| J | never asleep in 8 000 ticks | 186 179 (3.551), largest cell 1 056 ambient | 3.551, largest 3.795 | conserved |

Logs: `logs/start-slot.log`, `logs/var-G-slot.log` and `logs/var-J-slot.log`.

- **Why the largest cell is so high under A.** A's exits are cells without powder. So the earlier blobs push their air sideways into the row's last free cells. The last blob then has no exit at all and keeps everything, about 54 ONE in one cell.
- **Why G and J stay awake.** Both end flat at 3.551 ambient (column 48 within 60 FRAC, no weight gradient). Yet 30 chunks stay awake, with gas moves of at most 86 to 96 quanta a tick and energy changes every tick to tick 8 000. The start ends with a 4 000-a-row gradient and sleeps. G behaves the same as J, so this comes from A + C, not from the levelling. It is not analysed further here.

## Question 3: the sealed vessel

**The scene** (`--lid=12`). Stroke 12 with an iron lid over every open cell of row 12, the rim row. The 4 201 free cells below it hold the vessel's air, and nothing reaches the sky: left and entered are both 0. The free air's pressure is sum Q over sum `capacity_of` of the open non-pile cells below the lid (`VESSEL` lines).

| | start | J |
|---|---|---|
| free air when the painting ends | 1.0735 ambient | 1.1048 |
| free air when the world sleeps | 1.0930 | 1.1054 |
| pores when the painting ends | 6.768 (largest 32.7) | 1.293 (largest 2.51) |
| pores when the world sleeps | 1.114 (largest 1.144) | 1.127 (largest 1.156) |
| ticks awake after the last paint | 1 984 | 587 |
| air | conserved | conserved, every tick |
| paint tick | 26.2 ms (gas 18.9) | 35.3 ms (gas 27.9) |
| awake tick | 17.4 ms | 13.2 ms |

Logs: `logs/start-sealed.log` and `logs/var-J-sealed.log`.

- **J keeps the rise.** The 499 cells displace about 497 M quanta into about 4 201 ONE of free air, roughly +11%. J shows +10.5% already when the painting ends. The start reaches +9.3% only at sleep, because it holds more of the air in the pores for longer.
- **What the sealed case costs J.** The paint tick costs 35.3 ms (+35%). The sealed body is not pinned by the sky, so the levelling levels all 4 201 cells of it on every paint tick. In the open vessel the same levelling costs about 2.1 ms a paint tick.

## What was built

All of this is scratch, under `/private/tmp/claude-501/s/920716249564/scratchpad/sand-variants/`.

**The levelling (I)**, `scripts/make_level.py`, diff `diffs/variant-I.diff`:
- `GasPass` gains `var level_first := false`. `run` reads and clears it right after `ledger.clear()`.
- When it was set, `run` calls `pooling.run(world, props, field, sleep, ledger)` and `field.refresh_touched(world, props)` right after `_snapshot` and before `_links`. The snapshot already refreshes every cell of the active and changed chunks and rebuilds the bodies on a kind change; the paint's exits were marked before `begin_tick`. Then everything runs as before, including the usual pooling at the end.
- `CellTick._displace_blob_gas` sums the blob's gas before and after `GasDisplacement.run`. It sets `gas.level_first = true` when the sum fell, that is when the displacement put gas into exits.

**Which paints set the flag.** In this tree only powder paints build a blob and call the displacement (`_apply_due` takes paint events with `owner == OWNER_POWDER`). So in practice it is every powder paint that moved gas. The reading is generic in that the flag is tied to the displacement having moved gas, not to a substance. The liquid bridge's build, which calls the same displacement with `keep_pore_gas` false, does not set it; no probe here has liquid.

**The trees:**
- J = G + I, K = A + I, L = C + I and M = H + I, each with a diff from `start/` in `diffs/variant-<X>.diff`.
- N = J + `scripts/make_n.py` (`diffs/variant-N.diff`). `GasPass.level_now`, called in `run_tick` after `sleep.begin_tick()`, clears the ledger, takes the snapshot, pools once, refreshes the touched cells and tells `run` to keep the ledger. `run` levels at its head only on the first tick, before the field exists.

**The probe** (`scripts/sv_probe.gd`; round 1's text is kept as `scripts/sv_probe_round1.gd`) gains:
- `--mode=slot`;
- `--lid=<row>`;
- `VESSEL` lines;
- `--budget`, which uses the scratch `sv_gas.gd` and `sv_heat.gd`, with `BUDGET`, `BUDGET2` and `BUDGET3` lines;
- `--books`.

**Queues:** `scripts/queue4.sh`, `queue5.sh` and `queue6.sh`. Outputs are in `logs/queue4.out` to `queue6.out`.

**Logs** are named `var-<X>-<mode>.log`, `check-var-<X>-*.log`, `fails-var-<X>.txt` and `h_var-<X>.txt`. No round 1 log was overwritten. `var-J-slot.log` began as a smoke run and is the run of record for J's slot.

## Not done or not reached

- The powder pass's remaining writer in N's top band (full pile cells raised by 100 000 to 190 000 with their powder unchanged) is located, not explained.
- Why G and J never sleep in the slot is not analysed, and neither is I alone in the slot (its expected cause, A + C, is not isolated by a K or L run).
- K and L got no checks and no stroke 30 or steam, as the brief asked. M got no hash or gas probe check, as the brief asked.
- `scripts/fails.py` needs the run's cwd at the scratch folder. The queue's own calls wrote "(no suite found)", and the `fails-var-*.txt` files were rewritten by hand afterwards from the same logs.
