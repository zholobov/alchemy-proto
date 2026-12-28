# Spike 2 of the pass-speed work: what is left of the tick after spike 1

Run on 2026-12-28, 06:04 to 07:55, by one seat (Opus, high effort) in the session's scratch folder; nothing in the checkout was edited. Its question: starting from spike 1's combined tree, what further speed-up of the cell world's CPU passes leaves every result unchanged, and what each saves. It bears on the design's section 9 (`docs/superpowers/specs/2026-12-28-pass-speed-design.md`): the rounds after W1 to W5. Everything here is throwaway code and its measurements; none of it is in the product.

## What is here

- `report.md`: the seat's report, as written. `brief.md`: what it was asked.
- `diffs/`: one diff a candidate against the start tree, and `combined.diff` (all nine, +1095 -151 lines).
- `logs/`: every probe, bench, count and timing log; `timing-summary.md`; the hash files `h_<tree>-check.txt`. The ten unit logs and two logs of runs that failed on the seat's own mistakes are packed in `unit-logs-and-failed-runs.tar.xz` (one of them is 11 MB of one repeated error), with `unit-logs-summary.txt` saying what each holds.
- `scripts/`: the seat's shell and Python scripts, each with `.txt` added to its name. `bench/`: its one-process bench scripts, each `.gd` with `.txt` added (they are not part of the project's scripts and are not held to its guards); `bench-intermediate.tar.xz` holds three working copies of sources the seat kept beside them.
- `controller-checks/summary.txt`: the controller's own reading of the logs (below).

## The result in short

Nine candidates, each "the same statements with fewer calls" (a pass's inner functions written into its loops, arrays taken once into locals, a pure test moved ahead of a call). Every one left all 13 probe hashes equal, the gas probe's lines equal once timings are taken out, and the unit suite at 1077 of 1077 with no script error.

Whole tick with a pool moving, mean of three rounds taken in turn at machine load 5 to 10 (near the record's load 8):

| scene | untouched base (`40d9f59`) | spike 1's combined tree | spike 2's combined tree |
|---|---|---|---|
| `moving` | 108.0 ms | 56.2 ms | 27.5 ms |
| `layered_moving` | 109.2 ms | 56.5 ms | 27.6 ms |

Each candidate's own part, old form and new form timed in turn in one process: the bridge's build 35.4 to 16.7 ms; advection 12.9 to 7.5; heat 18.5 to 8.9; pooling 4.6 to 3.0; the bridge's apply 4.3 to 2.0; the bodies' rebuild 4.28 to 2.66; powder where there is powder 21.1 to 17.4 (a scene the seat made). Links, the touched cells' refresh and diffusion have no bench of their own (links 3.4 to 0.6, the refresh 2.7 to 0.7 and diffusion 2.1 to 1.1 ms in the low-load rounds).

What the report says is left (27.5 ms): the build 7.2, advection 4.9, heat's pairs 3.6, the snapshot 3.2, pooling 2.6, the apply 1.5, and small walks. Its reading: what remains is GDScript walking the cells the laws ask it to walk; the large savings still open need a change of results (a band around the gas kind's closed rule, a heat threshold, pooling's trigger) or another language.

## What it costs

The candidates write laws a second and a third time: `CellWorld`'s `energy_share`, `liquid_energy_share`, `thermal_mass_fine_of`, `compact` (its no-dissolved case) and `add_portion` in the bridge's build, its apply and pooling; `thermal_mass`, `conductivity_of` and the flux formula in heat's walk; the lift rule in advection's listing. The design's section 9 admits such a speed-up only with a test that holds the two texts together on a world reaching every branch; the report's section 3 names that test for each candidate. One existing test calls a bridge function by name (`_enter_alone`) that the build would no longer run; a real build points that test at the new path.

## The controller's checks (2026-12-28, 07:56 to 08:00)

Read off the seat's logs, nothing rerun (`controller-checks/summary.txt`):

- Each tree's hash file is byte-equal to the start tree's, and the start tree's to spike 1's untouched base.
- The gas probe's lines: equal in every tree once milliseconds are taken out, except timing gates that read PASS where the start tree's read FAIL (in the combined tree: the pour's gate and both throughput gates). One take each; no claim rests on them.
- Each tree's unit log: `Total: 1077  Passed: 1077  Failed: 0`, no `[FAIL]`, no `WARNING`, no `SCRIPT ERROR`, and the wrapper's line `godot_safe: no script error (Godot's exit status 0).`
- The report's whole-tick figures of rounds 4 to 6 and its bench figures match the logs; in all eighteen timing takes both scenes' hashes are the scene's own, plain and timed.
- The start tree's sources equal spike 1's combined tree's; no file of spike 1's trees changed after the spike began.
- Every Godot run in the seat's scripts carries a time limit, and the unit runs go through `tests/godot_safe.sh`. The scripts signal nothing.

## Two things to know when reading the figures

- **The start tree is spike 1's combined tree, which holds spike 1's candidate 2** (the snapshot refreshing only written cells). The design leaves that candidate out (its call C3: about 1 percent of the base's tick, the snapshot at 13.3 against 10.7 ms in spike 1's takes of a 250 ms tick), so a tree built from W1 to W5 refreshes more cells in its snapshot than these figures show, by about that much.
- **Two of the seat's runs did not end by themselves**, and the seat stopped them through its own background tasks: a unit run in which a test met a script error (the runner's own loop then met a second error before its `quit`, and Godot ran on), and a bench whose script failed to compile. The controller checked afterwards: no Godot process of this work was left running, and the crash reports folder held the four reports known before and no new one. The first of the two is a fault of the unit runner, which the pass-speed plan's Task 0 mends.
