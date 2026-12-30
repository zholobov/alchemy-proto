# Spike 3 of the pass-speed work: what a third round could take off the merged code

Run on 2026-12-30, 12:47 to 14:58, by one seat (Opus, high effort) in the session's scratch folder; nothing in the checkout was edited. The owner asked for it on 2026-12-30 ("do all 6", item 3 of `docs/superpowers/sdd-records/2026-12-30-before-playtest/README.md`). Its question: on the merged code (rounds 1 and 2 in, `src` as at `03aade7`), what further speed-up of the cell world's CPU passes keeps every result identical, what does each candidate save, and does either of the design's two end conditions hold (design `docs/superpowers/specs/2026-12-28-pass-speed-design.md`, section 9).

Nothing here is built in the repository and nothing here is decided. The owner decides after the playtest of 2027-01-03 whether a third round is made.

## What is here

- `report.md`: the seat's report, as written. In it `S/` is the scratch folder: `S/logs/<name>` is `logs/<name>` inside `logs.tar.xz`, `S/scripts/<name>` is `scripts/<name>.txt`, `S/diffs/` is `diffs/`. The trees it names (`start`, `work`, `c_<id>`, `t40d`, `t4b7`) were scratch copies and are not kept: `diffs/` holds what each differed by.
- `brief.md`: what the seat was asked. `handback.md`: its closing message to the controller, as sent.
- `diffs/`: one diff a candidate against the start tree, and `combined.diff` (nine candidates, 263 lines added and 5 removed, in five files of `src/cells`).
- `logs.tar.xz`: all 222 logs (benches, counts, checks, the twelve unit logs, the three queue logs).
- `hashes/`: the sixteen state hash lines of each tree (`h_start.txt`, `h_work.txt`, `h_c_<id>.txt`).
- `scripts/`: the seat's shell, Python and GDScript files, each with `.txt` added to its name (they are not part of the project's scripts and are not held to its rules for entry points).
- `controller-checks/`: `timesum.txt` and `three-summary.txt`, the two summaries the headline figures are read from, copied out of the logs.

## The result in short

Whole tick, one world a process, the merged tree and the combined tree taken in turn, three rounds each at machine load 1.6 to 2.5; each figure the median of three means, ms (`controller-checks/timesum.txt`):

| scene | merged | with the nine candidates | change |
|---|---|---|---|
| `moving` | 25.855 | 22.918 | -11.4 % |
| `layered_moving` | 26.067 | 23.125 | -11.3 % |
| `rest` | 0.586 | 0.092 | -84.3 % |
| idle pool, no chunk marked | 0.545 | 0.055 | -89.9 % |
| sand block `stroke`, the 34 paint ticks | 13.336 | 11.208 | -16.0 % |
| sand block `stroke`, the 1 553 awake ticks after the paint | 14.836 | 10.763 | -27.5 % |

With all nine in: the sixteen state hashes equal the base's, the gas probe's and the sand block probe's lines are equal with the timings taken out, and the unit suite reads 1150 of 1150 with no warning.

The candidates, by what each costs:

| id | what | saves | a law written again |
|---|---|---|---|
| P8 | the powder pass returns at its head when no chunk is active | 61.6 % of the resting tick | none |
| S1 | `ChunkSleep.begin_tick` with no mark fills its two arrays | 11.3 % of the resting tick | none |
| H2 | the boundary's relaxation passes by a quiet chunk | 12.6 % of the resting tick; costs 0.038 ms where everything is awake | none; it reads the marks |
| P9 | a powder substep with no chunk holding powder passes its walks by | 1.9 % of the moving tick | none |
| G2 | the gas snapshot passes by a chunk only a neighbour's mark woke | 3.0 % of the moving tick, 3.7 % of the sand tick | none; it reads the marks |
| H1 | a pair's clamp tested before its conductivities are formed | 2.0 % of the moving tick | the clamp's formula twice in one function |
| A3 | the rise's feeding test written into its walk | 5.4 % of the moving tick, 3.2 % of the sand tick | `_feeding_slot` and `_lift`, a third text |
| P6 | the fall's and the roll's speed factor in one walk of the target | 15.6 % of the sand tick | about nine functions of `CellWorld` and the lighter-powder test: the largest copy |
| L1 | a pile cell's four links listed in one function | 2.5 % of the sand tick | three: `_list_link`, `GasField.pressure`, `ChunkSleep.is_active` |
| A3b | the listing's verdict kept for the substeps (not in the combined tree) | about 2 % of the moving tick | none; a cache with a clearing rule |

The seat's verdict: build P8, S1, H2, P6, A3, G2, H1, and P9 since it is one line; leave out L1 and A3b.

The seat on the end conditions: neither holds before such a round. After it the first holds at its edge (the best candidate left that needs no new duty, A3b, saves about 2 percent), and what remains of the moving tick's 22.9 ms is mostly work the laws ask for: the bridge's build 6.3 ms (95.7 percent of its cells have new inputs every tick), heat's walk 2.7, pooling 2.3, advection's ten substeps 2.0, the bodies' rebuild 1.7 (the numbering changes in 99 of 99 ticks). Two things are not the laws' work and need a new duty on every writer, which is the owner's to admit: a per-cell mark for the gas refresh (about 0.9 ms of the moving tick) and a per-cell mark for still powder (about 3.2 ms of the sand tick).

Also in the report: the powder pass on three trees (the sand block's awake tick 36.6 ms on the base, 22.2 at round 2's start, 14.8 merged; the powder pass alone 12.2, 7.6, 6.3 ms; the same lines printed by all three), the paint's displacement against its reference (84.3 us against 132.1 us a run, 170 runs each, no unequal pair), and bounds for the ideas that would change results (section 6; none built).

## What the first forms showed

Two candidates' first forms kept every hash and every probe line equal and still failed the unit suite:

- H1's first form formed fewer conductivities, and the count pinned in `soak_reference_tick_is_the_references` read 0: 1149 of 1150. The kept form keeps the count's figure through a stamp of its own, so a real build has to say what that count means.
- A3b's first form cleared stamps that a caller which never ran the listing had not sized (the reference advection in the unit suite): 221 script errors, and the wrapper stopped the run. The engine did not abort and no crash report was written.

So the hashes alone do not hold a form: the pinned counts and the references did the work the design gives them.

## The controller's checks (2026-12-30, 14:59 to 15:02)

- `logs/timesum.txt` holds the headline figures as the report gives them, three rounds a tree, loads 1.7 to 2.5.
- The twelve unit logs: ten read `Total: 1150  Passed: 1150  Failed: 0` with no WARNING, SCRIPT ERROR or `[FAIL]` line and the wrapper's `no script error (Godot's exit status 0)`; H1's first form reads 1149 of 1150; A3b's first form ends with the wrapper's `RUN STOPPED`.
- Each of the eleven hash files compared with `tests/perf/passes/spike-1/hashes/h_base.txt` by `cmp`, by the controller: sixteen lines each, all equal.
- The queue logs hold 13 `HASHES EQUAL`, and 12 each of `GAS PROBE LINES EQUAL`, `SAND stroke LINES EQUAL` and `SAND pour LINES EQUAL`; no `DIFFER` line.
- All 48 bench logs end `state hashes equal after N of N ticks`.
- `diffs/combined.diff` equals `diff -ru start/src work/src` as the two trees stood at 15:00 (md5 `e818e79e...`); the combined tree's sources were last written at 13:53:32 and its unit run began at 14:06:10; its `tests` and `data` equal the start tree's; it holds 103 `# In place:` lines and no `@warning_ignore`.
- The seat's eight shell scripts were read: every Godot run is under `timeout` or the wrapper's limit, and nothing in them signals a process.
- The checkout and the owner's worktree were as before the seat ran; the crash reports folder holds the two old `Godot-*` reports and no new one.

Not checked by the controller: the counting scripts line by line; the timed splits taken at higher load (the report says which); and the candidates' invariants, which are the seat's arguments. A real build would have to hold each by the test the report names for it (a differential against the walk it replaces, with a mutation), as the design's section 15 asks of every form.

## The controller's reading, for the owner's decision after the playtest

1. By the design's own rule a third round is admitted: neither end condition holds on the merged code. It would also be the last round of this road. After it the best candidate left saves about 2 percent, and the rest of the tick is the laws' work in GDScript.
2. What a player would see of it is small while liquid moves: 25.9 to 22.9 ms is a tick that takes longer than one frame either way. The resting tick's saving (half a millisecond every 100 ms) is not visible at all. The sand block's tick is where the round shows most (14.8 to 10.8 ms), and there the larger lever is the 1 553 ticks the block stays awake, which is a matter for the laws and has its own measurements and draft.
3. The costs are not even. P8, S1, P9 copy nothing and lean on nothing. H2 and G2 copy nothing but widen what a write without its mark breaks (today exact sleeping and rule W4; with them also the boundary's relaxation and the gas field's cache). H1 and A3 copy little. P6 is the one real trade: the largest saving where sand is awake, for the largest copy of the round.
4. Past such a round, a lower moving tick needs either one of the ideas that change results (section 6 of the report bounds each: pooling's trigger up to about 3.0 ms, a band on the gas kind at most 1.6 to 2.7, fewer substeps about 1.0, a heat threshold 0.3 to 0.6; each with something a player could see) or a road other than GDScript walking the cells.

All figures are headless, with the bridge probe's stub solver; no windowed run was made in this spike.
