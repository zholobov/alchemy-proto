# The painted sand block that stays awake: why, and what each remedy would do

A measuring seat's record, 2026-12-30. Item 4 of the work before the playtest (`../README.md`): a remedy for the painted sand block on paper. Nothing here is built in the repository. Every variant ran in a scratch copy of the merged code, and the choice is the owner's after the playtest of 2027-01-03. The design draft this record feeds is `docs/superpowers/specs/2026-12-30-painted-sand-block-design.md`.

The fact it starts from (`../../2026-12-28-pass-speed-round-2/sand-block/README.md`, and checklist item 33): a 12-row block of sand laid with the brush keeps the world awake 1,553 ticks after the last stroke (about two and a half minutes), though no grain moves.

## Round 1 (15:03 to 16:35): why it takes so long, and eight variants

The seat (Opus, high effort) ended DONE_WITH_CONCERNS. Its report is `report.md`, verbatim; its brief `brief.md`; its hand-back `handback.md`.

### Why

The pile link's rate sets the pace. A link closes a quarter of its pair's pressure gap a tick (gas design 4.3, `PORE_SHIFT` 2), so pressure spreads through sand as a diffusion of 1/8 cell² a tick, and the time grows with the block's depth squared, times the logarithm of how far the paint over-filled the pores. The band (`PRESSURE_EPS_Q`) decides only where the decay ends. Pooling and the sky never hold the air back.

A column model of the integer link law alone (`scripts/column_model.py.txt`), taking nothing from the probe, gives 1,391 and 7,020 ticks for the record's two bare depths against the measured 1,254 and 6,478, and 10,321 against 9,213 for the 30-row stroke: 8 to 12 percent slow everywhere, in the same direction.

A pore must end the painting within about 3 percent of its share for the block to sleep within a few dozen ticks. The stroke ends it at 6.5 times the share.

### The variants

Ticks awake after the last paint. "Pore" is the gas in a sand cell when the stroke's painting ends; the share is 52,428.

| | What changes | stroke 12 | events 12 | pour | stroke 30 | pore | unit tests failing | hashes changed |
|---|---|---|---|---|---|---|---|---|
| start | the merged code | 1,553 | 1,502 | 41 | 9,213 | 343,704 | 0 | 0 |
| A | the paint's exits take no powder cell | 885 | 1,502 | 71 | 4,697 | 77,269 | 0 | 0 |
| B | the paint's shares by exit capacity | 1,551 | 1,502 | 39 | | 321,240 | 3 | 0 |
| C | a painted cell keeps the pore share of ambient air (R23 reversed) | 1,557 | 151 | 40 | | 342,625 | 1 | 0 |
| D | B and C | 1,560 | 151 | 40 | | 320,011 | 3 | 0 |
| E | `PORE_SHIFT` 1 (a link moves a half) | 781 | 776 | 40 | 4,322 | 297,040 | 15 | 0 |
| F | `PRESSURE_EPS_Q` doubled | 1,390 | 1,298 | 39 | | 343,702 | 31 | 4 |
| G | A and C (the seat's) | 754 | 151 | 40 | 4,392 | 69,534 | 1 | 0 |
| H | A, C and E (the seat's) | 371 | 141 | 39 | 2,016 | 67,094 | 16 | 0 |

- Air is conserved in every one of the 44 probe runs, with no portion overflow.
- No variant changes a line of the gas probe.
- No variant is clean. Under G and H the pores still end the painting 28 to 33 percent over the share, by a third route: in each paint tick the pile links carry displaced air from the over-pressured free cells beside the blob into the sand, before pooling levels those cells.
- E halves every slow case and puts the link on the edge of stability in two dimensions (a checkerboard of equal pores would keep its size); gas design 4.3's "pile-to-pile pairs keep the quarter clamp, so the scheme stays stable in full cells" would no longer hold as written.
- F is weak and moves pooling's band and the lift threshold with it, since the three share the constant.
- The cost of one awake tick barely moves (about 12 to 15 ms at 12 rows); the variants change how many awake ticks there are.

### The controller's checks of round 1 (16:35 to 16:41)

All passed.

- **Ticks, pore figures, air:** the seat's table (`logs/table.txt` in the archive) read line by line against the report's table; the `RESULT` lines of the start's, G's and H's stroke logs read raw; all 44 probe logs end `status 0`, none holds a script or parse error; every `AIR` line reads "conserved" with zero overflows.
- **Unit suite:** nine logs read. The start and A: `Total: 1150  Passed: 1150  Failed: 0`. B 1147, C 1149, D 1147, E 1135, F 1119, G 1149, H 1134 passed, each with as many `[FAIL]` lines as failures. Every log: 0 `SCRIPT ERROR`, 0 `WARNING`, no `PARTIAL RUN`, and the wrapper's "no script error".
- **Hashes:** my own `cmp` of the nine hash files with `tests/perf/passes/spike-1/hashes/h_base.txt`: sixteen lines each; all equal except F's, which differs in 4.
- **Gas probe:** each variant's normalised gas log against the start's: 0 differing lines of 30.
- **Trees against diffs:** `diff -ru start/src var-X/src` carries the same changed lines as `diffs/variant-X.diff` for all eight; each tree's `tests` and `data` equal the start's; no `@warning_ignore`; the start's `src` equals `ps-ctl/tree-merge/src` and the merged head `95a7d50`.
- **Processes:** the five shell scripts read: every Godot run is under `timeout` or the wrapper's limit, one at a time, and nothing signals a process.
- **The machine:** the checkout holds only the owner's `project.godot` change at `6bbcbee`; the owner's worktree is clean at `95a7d50`; two crash reports, the old ones.

Not checked: the instruments of the analysing run (`sv_sleep.gd`, `sv_heat.gd`, `sv_powder.gd`, `sv_gas.gd`) line by line; the column model's arithmetic beyond its agreement with the measured ticks; the seat's reading of which design sentences each variant would change.

### The controller's reading of round 1

- The paint is the one place where matter appears from nothing, so where the air it pushes out goes is the paint's own rule (core design 6.1 and 6.4, ruling R23), not a law of the world's physics. A poured heap rests at ambient pressure and sleeps in 41 ticks; a painted block could do the same if the paint left the pores at their share.
- Three routes over-fill the pores, and each needs its own stop: the paint pushes air straight into the sand beside it (A stops it); a cell painted later in the same tick keeps the compression earlier events put into it (C stops it); and the links read the over-pressured exits before pooling levels them (unmeasured in round 1).
- The link's rate (E) is a different lever. It changes how fast gas goes through sand everywhere, fails 15 tests and sits on the stability edge. It shortens what over-filling remains; it does not stop the over-filling.
- The seat's "untested risk under A" (a blob with no free exit keeps all its air) may be no worse in kind than the start, where the same air goes into the neighbouring pores; round 2 measures it.

## Round 2 (16:41 to 17:36): the third route, and a fourth

The same seat, resumed with `brief-2.md`; it ended DONE_WITH_CONCERNS. Its report is `report-2.md`, verbatim; its hand-back `handback-2.md`.

**The levelling (I):** a tick whose paint displaced gas levels its bodies of free gas before the pile links read them; the tick's usual pooling at the end of the gas pass stays.

| | What changes | stroke 12 | events 12 | pour | stroke 30 | pore (over the share) | unit tests failing | hashes changed | paint tick |
|---|---|---|---|---|---|---|---|---|---|
| start | the merged code | 1,553 | 1,502 | 41 | 9,213 | 343,704 (556%) | 0 | 0 | 12.8 ms |
| G | A and C (round 1) | 754 | 151 | 40 | 4,392 | 69,534 (33%) | 1 | 0 | 12.6 |
| I | the levelling alone | 1,552 | 1,484 | 71 | 9,117 | 340,863 | 3 | 0 | 15.0 |
| J | A, C and the levelling | 688 | 5 | 39 | 3,952 | 65,220 (24%) | 4 | 0 | 14.9 |
| K | A and the levelling | 802 | 1,484 | 40 | | 73,032 | | | 15.0 |
| L | C and the levelling | 1,536 | 5 | 48 | | 339,736 | | | 15.5 |
| M | J and E | 297 | 5 | 64 | 1,674 | 61,500 (17%) | 17 | | 15.0 |
| N | J with the levelling before the powder pass | 581 | 5 | 38 | 3,561 | 62,862 (20%) | 5 | 0 | 16.6 |

- **The levelling closes the third route.** Under J the links take nothing from the free air during the painting (G: 140,000 to 190,000 quanta a tick), and a block laid in one tick sleeps in 5 ticks with its pores 0.2 percent over the share.
- **The stroked block is still not clean, by a fourth route.** The powder pass runs before the gas pass. While the stroke is painted, grains shuffle, and `PowderPass._push_gas_back` carries pressure into the pile: 10.06 million quanta over the painting under J. With the levelling moved before the powder pass (N) that falls to 6.09 million, and what is left is a writer the seat located and did not explain: full pile cells in rows 61 and 62, under the top row, raised by 100,000 to 190,000 quanta each while their powder stays unchanged.
- **A paint with no free exit (the slot):** a lid over row 59, rows 61 to 71 laid full, row 60 painted. The start sleeps after 3,163 ticks. G and J do not sleep in 8,000 ticks: the pressure ends flat, yet 30 chunks stay awake with gas moves of at most 96 quanta a tick. The cause lies in A and C together, since G shows it without the levelling; it is not analysed.
- **A sealed vessel** (a lid at the rim): J keeps "painting into a sealed vessel raises its pressure" (free air at 1.105 of ambient when the painting ends and at sleep; the start 1.074 and 1.093). J sleeps after 587 ticks (the start 1,984), and its paint tick costs 35.3 ms against 26.2, because the levelling then works on the whole body.
- **Steam under a heap** keeps the world awake 689 ticks under J and 688 under N (the start 716); only E moves it (M: 387).
- **What the levelling fails in the unit suite:** two pinned hashes (`tick_golden_pour`, `scenario_5_stream_washes_sand`) and `soak_timed_doubles_in_step` (the timed doubles do not carry the new step); N adds `rest_far_activity_leaves_the_pool_at_rest`.
- Air is conserved in every run, and the books close after every tick in the four runs checked tick by tick (J's stroke, events and sealed vessel; N's stroke).

### The controller's checks of round 2 (17:37 to 17:41)

All passed.

- **Ticks, pore figures, air:** the `RESULT` lines of 28 probe logs read raw against the report's table and scenes (the slot's "-1" is "never asleep" within the run's 8,000 ticks); all 38 new probe logs end `status 0`, none holds a script or parse error; the four `BOOKS` lines read "0 with books not closed" over 781, 65, 680 and 674 ticks.
- **Unit suite:** four logs read. I 1,147, J 1,146, M 1,133, N 1,145 passed of 1,150, each with as many `[FAIL]` lines as failures and the names the report gives; every log: 0 `SCRIPT ERROR`, 0 `WARNING`, no `PARTIAL RUN`, and the wrapper's "no script error".
- **Hashes and gas probe:** my own `cmp` of I's, J's and N's hash files with `h_base.txt`: sixteen lines each, all equal; their normalised gas logs against the start's: 0 differing lines. M has neither, as the brief asked.
- **Trees against diffs:** the six new trees carry the same changed lines as their diffs; `tests` and `data` equal the start's; no `@warning_ignore`.
- **Processes:** the three new queue scripts read; `run.sh` and `check2.sh` are byte-equal to round 1's; every Godot run is under `timeout` or the wrapper's limit, one at a time, and nothing signals a process.
- **The machine:** the checkout held only the owner's `project.godot` change; the owner's worktree is clean at `95a7d50`; two crash reports, the old ones; `report.md` is byte-equal to round 1's.

Not checked: the budget run's instruments line by line; the seat's account of why N's fifth test fails; why the slot stays awake.

### The controller's reading after both rounds

- **The paint is not the root. The slow seepage is.** Four routes were found in two rounds, each closed route showing the next, and the last one is in the powder pass, not in the paint. Steam under a poured heap keeps the world awake about 700 ticks with no paint rule involved. Anything that leaves a pore a few percent off its share costs hundreds of ticks, because the link closes a quarter of a gap a tick.
- **No measured change is a remedy for the stroked block.** The best without touching the link (N) leaves 581 of 1,553 ticks; with the link's rate doubled as well (M) 297. Each halves; none ends it.
- **The two paint changes carry a regression nobody understands yet:** the slot that never sleeps. Until that is traced, A and C are not candidates to build.
- **The block laid in one tick is fixed by J** (1,502 to 5 ticks), but no player lays a block in one tick; it is the probe's case.
- So the measuring stops here, after two rounds, and the draft says so: leave the law, and if the awake block troubles the owner at the playtest, make a still pile cheap to keep awake (the result-identical work spike 3 measured), which helps every over-filled pile however it came about.

## Files

- `report.md`, `brief.md`, `handback.md`: round 1, verbatim.
- `report-2.md`, `brief-2.md`, `handback-2.md`: round 2, verbatim.
- `diffs/variant-A.diff` to `variant-N.diff`: one diff a tree, against the start tree.
- `scripts/`: the seat's probe (`sv_probe.gd.txt`; round 1's text is `sv_probe_round1.gd.txt`, and so for `sv_gas` and `sv_heat`), its instruments, its shell scripts and its summary scripts, each with `.txt` added so that nothing here is a script entry point.
- `logs-round-1.tar.xz`: the 116 logs of round 1 (the probe runs `<tree>-<mode>.log`, the checks `check-<tree>-{bridge,idle,gas,unit}.log`, `table.txt`, `part1-table.md`, `column-model.log`, `fails-<tree>.txt`, `h_<tree>.txt`).
- `logs-round-2.tar.xz`: the 64 logs of round 2 (trees I to N, the slot and sealed scenes, the analysing, budget and books runs, the queues' own output).
