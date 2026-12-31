# Spike 4 of the pass-speed work: per-cell marks for the powder pass

Run on 2026-12-31, 01:37 to 03:24, by one measuring seat (Opus, high effort) in the session's scratch folder; nothing in the checkout was edited. The owner asked for it on 2026-12-31 ("start all three in parallel now", the second of the three: the still sand pile made cheap with no result changed). Its question: on the merged code (`0a534e6`) with the eight candidates of spike 3 that the third speed round builds applied as spike 3 wrote them, can the powder pass know, cell by cell, that a still pile has nothing to do, and what does that ask of the code that writes the world?

Nothing here is built in the repository and nothing here is decided. It puts a new duty on writers of the world, so whether it is built is the owner's decision.

## What is here

- `report.md`: the seat's report, as written. In it `S/` is the scratch folder: `S/logs/<name>` is `logs/<name>` inside `logs.tar.xz`, `S/scripts/<name>` is `scripts/<name>.txt`, `S/diffs/` is `diffs/`. The trees it names (`tree-base`, `tree-cand`, `tree-cand1`, `tree-broken`, `tree-broken2`) were scratch copies and are not kept: each is `git archive 0a534e6` with the diffs named.
- `brief.md`: what the seat was asked. `handback.md`: its closing message to the controller, as sent.
- `diffs/`: `base-eight.diff` (the base: round 3's eight candidates against `0a534e6`, as spike 3 wrote them), `cell-marks.diff` (the split form against the base), `cell-marks-v1.diff` (the first form against the base), and the two forgotten marks built on purpose, `broken-bridge-build-marks.diff` and `broken-paint-mark.diff`.
- `logs.tar.xz`: all 195 logs (the checks, the timing rounds, the verifying runs, the in-process benches, the unit logs).
- `scripts/`: the seat's shell, Python and GDScript files, each with `.txt` added to its name (they are not part of the project's scripts and are not held to its rules for entry points). `test_zz_cell_marks_spike.gd.txt` is the scratch differential test of five scenes.
- `controller-checks/`: `paired-all.txt` and `timesum-all.txt`, the two summaries the headline figures are read from, copied out of the logs. The controller read the report whole and compared with these two files and with the logs: the paired figures of the table below, the three unit totals (1159, 1159 and the 1158 of the bridge's forgotten mark), the split form's check lines (sixteen hashes and the three probes equal), the 7 022 326 cells of the 12-row verifying run and the ash scene's failing line. They agree with the report.

## The result in short

The idea: `ChunkSleep.mark_cell` also sets a byte for its cell, and the powder pass keeps a verdict a cell, "no powder portion of this cell can move toward any of its three targets", that a mark of the cell or of a target clears. A cell with a verdict is passed by.

Two forms were built, each with every result identical:

- **The first form** changes no writer. Every writer of a word the verdict reads already calls `mark_cell` with the exact cell it wrote.
- **The split form** adds a lighter mark (`mark_gas_or_energy`: the chunk alone) and moves 22 call sites of the gas and heat writers to it, in six files. Without that the gas moving through a pile clears most verdicts every tick.

Timings, ms, the paired median over the rounds (each candidate's run against the base's of the same round), the machine shared with other runs throughout (load 4 to 14); `controller-checks/paired-all.txt`:

| scene | base | split form | first form |
|---|---|---|---|
| sand block `stroke`, 12 rows, the 1 553 awake ticks: the tick | 12.549 | 10.873, -18.6 %, lower in 7 of 8 rounds | 11.384, -10.3 %, lower in 7 of 8 |
| the same: the powder pass | 4.010 | 2.074, -51.7 %, 8 of 8 | 2.931, -29.8 %, 7 of 8 |
| `stroke`, 30 rows, the 9 213 awake ticks: the tick | 32.886 | 26.353, -18.2 %, 3 of 3 | 33.574 (one round) |
| the same: the powder pass | 12.667 | 4.806, -61.5 %, 3 of 3 | 9.806 (one round), -22.6 % |
| `pour`, the 41 awake ticks: the tick | 9.456 | 7.998, -12.3 %, 8 of 8 | 8.568 |
| `moving`: the tick | 25.671 | 25.607, +0.3 %, lower in 3 of 8 | 25.400, lower in 5 of 8 |
| `rest`, the idle pool | within the spread in both forms | | |

The 30-row whole tick carries some of the load: the split form's runs met lower loads than the base's in all three rounds. The powder pass's figure does not.

Identity, both forms: the sixteen state hashes equal the base's; the gas probe's and the sand block probe's `stroke` and `pour` lines equal with the timings out, at 12 and at 30 rows; the unit suite 1159 of 1159 (the base's 1154 and the five scenes of the scratch differential), no warning, no script error. With the seat's instrument on, every cell passed by was walked again as before: no wrong verdict in about 35 million cells over both forms.

It does not make the pile sleep sooner: the block stays awake for the same 1 553 and 9 213 ticks, each cheaper.

## The catch: a duty that today's tests do not hold

1. The rule on writers is read more strictly: a write marks the cell it wrote, not merely a cell of its chunk. Every writer in `src` already does.
2. In the split form, each of the 22 gas and heat call sites may use the lighter mark only while its function writes gas-owned slots, energy and the rise carry and nothing else. A later change to one of those functions that writes a room-taking word must take the full mark again.
3. A mistake in either is silent today. The seat built two on purpose (report, section 6):
   - the bridge's build marking its chunks only: all sixteen hashes, every probe line and all 1158 unit tests stayed green; only a new scene (ash, lighter than water, over the moving pool) parts, at tick 7. A player would see floating powder hang where the water under it went.
   - the paint marking its chunk only: the `stroke` probe's lines part from tick 1 and seven unit tests fail (four existing, three of the new scenes).

## What a build would owe (report, sections 6 and 9)

A switch in `PassSpeedHelpers.set_rules` and a count; a soak scene; a differential at the verdict's level and at the result's, with a scene a writer that writes beside still powder (the paint, the powder's own moves, the bridge's build, the handoff pass's sediment rest and erosion, and for the split form the gas and heat writers beside a pile), each with its mutation (that writer's mark made coarse, the scene must fail); for the split form a static guard on the 22 sites; and the convention's sentence in `CLAUDE.md`.

## What was not done (report, section 10)

No mutation a writer beyond the two; no scene for the handoff pass or a burner under a pile; the static guard described, not written; the first form's 30-row figure one round; no windowed run. The 2.1 ms left of the awake 12-row powder pass (the visits of the cells passed by, the holders' search, the rest rule's and the settle's walks) was not split further.

## What the owner decides

Whether to build it, and in which form: the split form (the whole saving, with the new duty on the 22 gas and heat call sites and the tests above), the first form (about half the saving at 12 rows and a third at 30, nothing new asked of any writer's code), or neither. If built, it would be further tasks on the speed round's branch, as a rule in the design's sense.

**The owner's answer, 2026-12-31 at about 05:30: "sand marks idea after playtest".** The decision waits for the playtest of 2027-01-03; nothing of it is built before then.
