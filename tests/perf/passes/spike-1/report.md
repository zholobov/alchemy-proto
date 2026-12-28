# Spike 1 of the pass-speed work: what each speed-up of the cell world's CPU passes saves, results unchanged

Measured on 2026-12-28 in scratch copies of commit `40d9f59`, under
`/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-1/`. Nothing in the
checkout was edited. Every figure below names the log it was read from; the logs are
in `logs/`, the per-candidate diffs in `diffs/` (each against the untouched copy
`base/`).

## How it was done

- **The copies.** `base/` is `git archive 40d9f59`, imported; `c1/` to `c6/` are copies
  of it, one candidate each; `comb/` holds every candidate that passed; `countree/`
  holds counting instruments only (static counters in the passes, `diffs/counting_instruments.diff`,
  probe `logs/spike_count.gd.txt`), which are never timed.
- **The equality oracle.** `tests/perf/liquids/bridge_probe.gd -- --parts` (all five
  scenes, each run plain and with the timed passes, ten hashes) and
  `tests/perf/liquids/idle_probe.gd -- --parts` (three rows), run by `check.sh`; the
  hashes are compared to the base's by `hashes.sh` (`logs/base_bridge_all_parts.log`,
  `logs/base_idle_parts.log` against `logs/<tree>-check-bridge.log`,
  `logs/<tree>-check-idle.log`).
- **The unit suite** under `-d` through `tests/godot_safe.sh` with
  `GODOT_SAFE_TIMEOUT=3000` (`units.sh`, `logs/<tree>-units.log`).
- **Milliseconds.** Three rounds, each the base and then every candidate tree and the
  combined tree, one Godot process at a time, each take
  `bridge_probe.gd -- --parts --only=moving,layered_moving` (`rounds.sh`,
  `logs/time-r<round>-<tree>.log`, `uptime` at the head and foot of each). Summed by
  `summarize.py` (`logs/timing-summary.md`). The machine was loaded by other projects
  throughout: load 65 at the first base run (03:30), 11 to 19 for most of the work.
  All figures here run at about twice the record's milliseconds for the same code
  (the base's `moving` tick 248 ms against the record's 118): read the ratios, not
  the absolute figures.
- **Counts** (`logs/counts.log`) are per tick, 40 ticks after 20 of warm-up, from
  `countree/`; they do not depend on load.

## 1. The table

Milliseconds are the mean of three takes, then (min to max), from
`logs/timing-summary.md` (`logs/time-r1..3-<tree>.log`; load 9.1 to 33.2 at the takes,
each take's load in the summary's foot). "Pass" is the pass's own figure in the
plain run (`CellTick.timings_us`), "part" the timed pass's step. The whole tick's
spread is about 50 ms in every tree (the base's three takes: 263.6, 218.4, 267.9), so
a saving under about 30 ms does not show in it and I say so in the row.

| # | what (one line) | lines changed (src, comments included) | the counts that explain it (`logs/counts.log`, per tick, `moving`) | `moving`: own figure, base to candidate | `moving`: whole tick | `layered_moving`: own figure | `layered_moving`: whole tick | hashes (bridge 5 scenes x2, idle 3 rows; timed takes) | unit suite | verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | powder: a chunk with no powder-owned slot and no fall carry is passed by, flag found per substep by the engine's search of the owners' array | +27 -5 (+1 line in the timed double) | 99.3 active chunks walked three times; 0 powder-owned slots in the world; 0 fall carries | powder pass 42.6 (37.6-45.7) to **1.3 (1.1-1.4)** | 250.0 (218.4-267.9) to 216.7 (194.0-235.2) | 43.6 (36.8-47.8) to **1.1 (0.8-1.3)** | 256.9 (216.8-282.2) to 185.4 (143.9-219.1) | 13/13 equal (`c1-check-*`); 12/12 in the timing takes | **1077 of 1077**, no script error (`c1-units.log`; a first run without the `.import` files, 1076, `c1-units-first-no-import-files.log`) | works |
| 2 | gas snapshot: refresh only the cells marked since the last snapshot (the sleeper lists them) | +39 -5 (+3 in the timed double) | 6358 refreshed, of which 1959 change a value; 2486 marked; 0 changed unmarked; 476 change kind, bodies rebuilt 40 of 40 ticks | snapshot part 28.1 (25.0-30.3) to **18.8 (18.2-20.1)**; cells refreshed 6372 to 2483 (`c2-check-bridge`) | 250.0 to 266.2 (248.9-290.5): inside the spread, no saving visible | snapshot 28.5 (25.2-32.6) to **18.5 (17.4-20.2)** | 256.9 to 254.4: inside the spread | 13/13 equal before the fix round (`c2-check-*`), 13/13 equal after it (`c2-fix-check-*`); 12/12 in the timing takes (after) | first form 1075 of 1077 (`gas_marking` and the import artefact, `c2-units-first-before-fix.log`); after the fix round **1077 of 1077**, no script error (`c2-units.log`) | works with a condition: every write marks the cell it writes |
| 3 | gas advection: pass by a column segment with no live cell; diffusion: test a cached sole gas before listing a pair | +51 -6 | advection: 21 547 origin cells processed over 10 substeps, 453 feeding, 2.5 exchanges; diffusion: 8901 pairs, 7736 out on one same sole gas, 0 fluxes | advection 61.6 (54.2-66.7) to **21.9 (19.8-23.4)**; diffusion 18.9 (16.6-20.3) to **5.2 (4.5-6.2)**; gas pass 135.0 to 86.7 | 250.0 to **215.0 (196.2-227.6)** | advection 64.1 to **19.7**; diffusion 19.9 to **4.4**; gas 138.4 to 84.3 | 256.9 to **208.8 (187.3-224.1)** | 13/13 equal (`c3-check-*`); 12/12 in the timing takes | **1077 of 1077**, no script error (`c3-units.log`) | works |
| 4 | heat: an active chunk nothing marked since the last heat run began, and not heat-active, is passed by (one conduction cycle a tick) | +26 -2 (+1 in the timed double) | 99.3 chunks visited, 12 623 pairs, 8233 at one temperature, 697 move a quantum; 41.5 chunks move none | heat pass 26.2 (22.7-28.2) to **21.0 (18.1-23.5)**; pairs' walk 25.1 to 18.3; chunks visited 99.6 to 67.3 (`c4-check-bridge`) | 250.0 to 262.4 (224.7-301.1): inside the spread | heat 27.2 to **19.2**; walk 25.2 to 20.4 | 256.9 to 232.5: inside the spread | 13/13 equal (`c4-check-*`); 12/12 in the timing takes | **1077 of 1077**, no script error (`c4-units.log`) | works with a condition: one conduction cycle a tick (falls back otherwise); marks |
| 5 | bridge build: leave alone a cell whose merge slots already are its portions | not built | 2377 cells entered, 102 left as they were (87 layered) | - | - | - | - | - | - | not worth it in these scenes (bound about 0.7 ms; section 4) |
| 6 | the snapshot's refresh, same statements in one loop (`GasField.refresh_list`) | +105 -9 | 6400 cells; 3.365 to 0.905 us a cell in one process, fields equal word for word (`c6-bench.log`) | snapshot part 28.1 to **13.3 (11.4-15.4)** | 250.0 to 258.6 (203.1-294.0): inside the spread | snapshot 28.5 to **13.2 (11.7-14.0)** | 256.9 to 247.4: inside the spread | 13/13 equal (`c6-check-*`); 12/12 in the timing takes | **1077 of 1077**, no script error (`c6-units.log`, the bench moved out; a first run with my unguarded bench script in the tree, 1076, `c6-units-first-bench-unguarded.log`) | works |
| all | 1 to 4 and 6 together | +248 -21 | as above | gas 135.0 to **59.1**, powder 42.6 to **1.3**, heat 26.2 to **20.5** | 250.0 (218.4-267.9) to **128.8 (111.7-137.5)** | gas 138.4 to 63.2, powder 43.6 to 1.3, heat 27.2 to 21.1 | 256.9 (216.8-282.2) to **136.5 (111.1-162.5)** | 13/13 equal (`comb-check-*`), 13/13 after the fix round (`comb-fix-check-*`); 12/12 in the timing takes | **1077 of 1077**, no script error (`comb-units.log`) | works |

In the idle probe's marked pool (one take each, `logs/<tree>-check-idle.log` against
`logs/base_idle_parts.log`, whole tick 56.1 ms at the base): powder 21.6 to 1.1 (c1),
gas 21.7 to 19.6 (c2: 2193 of its 3840 cells are written every tick by the probe's own
marking), gas 21.7 to 21.0 (c3: the pool holds no gas to move), heat 12.6 to 9.4 (c4:
42 chunks visited where 60 were), gas 21.7 to 17.3 (c6); all together 56.1 to 23.3.

Hashes: "13/13" means the ten state hashes of the bridge probe's five scenes (each scene
plain and with the timed passes) and the idle probe's three rows all equal the base's;
"12/12 in the timing takes" means the two scenes' hashes, plain and timed, in each of
the tree's three timing takes, all equal the base's (3357900841158740455 and
974940593262287895).

## 2. The combined run

Candidates 1, 2 (with its fix round), 3, 4 and 6 in one tree (`comb/`,
`diffs/combined.diff`; the gas field's `refresh_list` computes the sole gas of
candidate 3 too, and the snapshot hands it the written list of candidate 2).

| scene | part | base, mean (min-max) | all together, mean (min-max) |
|---|---|---|---|
| `moving` | **whole tick** | 250.0 (218.4-267.9) | **128.8 (111.7-137.5)** |
| `moving` | gas pass | 135.0 (117.3-145.5) | 59.1 (51.9-63.3) |
| `moving` | powder pass | 42.6 (37.6-45.7) | 1.3 (1.1-1.4) |
| `moving` | heat pass | 26.2 (22.7-28.2) | 20.5 (17.5-22.1) |
| `moving` | the build (untouched) | 35.4 (31.2-37.7) | 36.8 (31.7-39.7) |
| `moving` | snapshot / advection / diffusion | 28.1 / 61.6 / 18.9 | 10.7 / 21.6 / 4.8 |
| `layered_moving` | **whole tick** | 256.9 (216.8-282.2) | **136.5 (111.1-162.5)** |
| `layered_moving` | gas / powder / heat | 138.4 / 43.6 / 27.2 | 63.2 / 1.3 / 21.1 |

(`logs/timing-summary.md`.) The three passes together go from 203.8 to 80.9 ms in
`moving`; the whole tick to 52 percent of the base's, in both scenes. Taken at this
machine's load the figures are about twice the record's; applied as a ratio to the
record's 117 ms (2026-12-27, load 8) that would be about 60 ms, which is an
expectation and not a measurement. The tick's largest part left is the bridge (the
build about 36 ms here, 16 in the record, and the apply), then the gas pass's
advection listing (21.6), the pairs' walk of heat (19.6), pooling, links and the
snapshot's body rebuild.

Hashes: every scene of both probes equal to the base's (`logs/comb-check-*.log`,
taken before candidate 2's fix round, and `logs/comb-fix-check-*.log` after it), and 12/12 in the
timing takes, which ran with the fix. Unit suite: **1077 of 1077, no script error**
(`logs/comb-units.log`, with the fix). Idle pool, marked: whole tick 56.1 to 23.3 ms
(`logs/comb-check-idle.log`, one take).

## 3. For each candidate that passed: what a real build would have to prove

**1. Powder: pass by a chunk that holds no powder** (`diffs/c1_powder_skip.diff`).
What I tried for "no powder here": at each substep's start, the engine's search of the
owners' array for `OWNER_POWDER` (one `find` a cell that holds one, jumping to the next
cell) and the engine's count of zeros in `fall_carry` (a GDScript walk of the carries
only when one is not 0); a per-chunk flag `_has`, set again by every move a grain
makes into a chunk. No world-kept count was needed: in the probes the search finds
nothing and costs almost nothing (powder 42.3 ms to 1.3 ms in `moving`,
`logs/c1-check-bridge.log`; what is left is the three substeps' fills and the
chunk-flag reads, 0.20 us a cell of an active chunk against 6.69).
- *Invariant.* A chunk with no powder-owned slot and no fall carry at a substep's start
  has nothing to move, rest or settle, except grains that enter it during the
  substep; those enter only cells the phase has already walked (a move goes one row
  down, every walk goes bottom up, a unit owns its columns), and each entry sets the
  chunk's flag so that the rest rule and the settle see the carry it brings. The
  pass's scratch (`_moved`, `_fed`) is filled whole by the engine at the run's and the
  substep's start, so a chunk passed by leaves nothing stale. A slot that is
  powder-owned with no amount, or a cell beyond `count`, only makes the flag
  conservative.
- *The test that would fail.* A grain that crosses from one chunk row into a
  powder-free chunk below with a carry remainder (`carry - POS_ONE` inherited), which
  the rest rule of that substep must clear or keep: held by hash to the same scene
  with the flag forced to 1 everywhere, both unit orders (`reverse_units`). And a
  stale carry in a powder-free cell (the `count(0)` road), which the rest rule must
  still clear and mark.
- *Cost where there is powder.* The search costs a `find` per cell that holds powder,
  three times a tick; not measured in a scene with powder (none of the probes has
  any).

**2. Gas, the snapshot: refresh only the cells written since the last snapshot**
(`diffs/c2_snapshot_written.diff`). `ChunkSleep.mark_cell` also lists the cell, once
(a stamp and a list); the snapshot refreshes the listed cells and empties the list;
`mark_all` means "every cell"; the cells of the active chunks are still listed for the
sweeps. Counts (`logs/counts.log`, `moving`): 6358 cells refreshed a tick, of which
1959 change a cached value; 2486 cells marked since the last snapshot; **0 cells whose
cached values changed without a mark**, in `moving`, `layered_moving` and the idle
pool. (The coarser option, only chunks marked since the last snapshot, would refresh
4291 cells; not built.)
- *Invariant.* Every write of a cell's slots, energy or mask between two snapshots
  passes that cell to `mark_cell`. Today the sleeper only needs a write to mark some
  cell of its chunk; this needs the cell itself. The unit suite found the one place
  where a caller writes and does not mark: `gas_marking` (`tests/unit/test_gas_pass.gd`)
  adds a puff to cell 0 by hand and runs the pass again under the same flags; the
  candidate's first form failed it (`logs/c2-units-first-before-fix.log`, 1075 of
  1077: that test and the import artefact below). The fix round: a snapshot with no
  `begin_tick` since the last one refreshes every cell of the active and changed
  chunks, as before (`begun_since_snapshot`); every tick of a `CellTick` begins one,
  so the probes' figures are the list's.
- *The test that would fail.* A field kept by the snapshot against a field refreshed
  whole, word for word, at every tick of every probe scene and of the unit scenes that
  run passes (an extension of `gas_field_exact_at_tick_end` to every cell and tick);
  and a static guard that every writer of `CellWorld`'s per-cell arrays outside the
  passes' own refresh marks the cell it writes.

**3. Gas, advection and diffusion: pass by what provably produces nothing**
(`diffs/c3_advection_diffusion.diff`).
- *Advection.* Counts (`logs/counts.log`, `moving`): 46 columns listed, 30 728 cells
  walked over the ten substeps, 21 547 origin cells processed, 453 of them with a
  feeding slot, 2.5 exchanges a tick. The candidate keeps a flag per column segment
  (a chunk row of one column): a segment walked when the columns were listed and with
  no live cell is passed by; a cell is live while it has a feeding slot, and an
  exchange makes the cell, the one above and the one below live. A segment that turns
  walked during the run (a chunk marked live) is processed whole, as before.
  *Invariant:* within one advection run a column's cells change only by an exchange
  in that column, which writes and refreshes the cell and the one above; a cell's
  feeding slot reads the cell and the one above only; so a cell no exchange touched
  keeps the verdict it had, and a non-feeding origin cell with a carry of 0 (which the
  listing leaves every non-feeding origin cell) writes nothing when processed.
  *The test that would fail:* a sinking front that creates a feeding cell below an
  exchange in the same substep and crosses into a chunk that was neither active nor
  marked (the P5 case the code's comment names), held by hash to the full walk, both
  unit orders.
- *Diffusion.* Counts (`logs/counts.log`, `moving`): 8901 pairs listed a tick, 1164
  out on kind, **7736 out because both cells hold one gas portion of one substance**,
  2 with no gas, 0 scanned, **0 fluxes**. The candidate caches that sole gas per cell
  in the field (`GasField.sole`, written by `refresh_cell`) and tests it before the
  call. *Invariant:* the field is current for every cell when diffusion lists its
  pairs, the same currency the pass already leans on for `kind` and `perm` of the
  neighbours it reads; every early return of `_list_diffusion` lists nothing, so the
  order of the tests does not matter. *The test that would fail:* a pair where one
  cell gains a second gas portion between the snapshot and diffusion (by a link or an
  exchange), and `gas_field_exact_at_tick_end` extended to `sole`.

**4. Heat: pass by an active chunk nothing marked since the last heat run**
(`diffs/c4_heat_by_marks.diff`). The record's "None" was tested and is not so for the
pass's walk: counts (`logs/counts.log`, `moving`): 99.3 chunks visited, 6501 cells
prepared, 12 623 pairs, 8233 at one temperature, 3693 with a difference that floors
to no quantum, 697 that move one; 41.5 chunks moved no quantum, 27.7 had every pair at
one temperature. The candidate visits a chunk when it is heat-active, or when it is
active and was marked since the previous heat run began (a per-chunk epoch written by
`mark_cell`, the heat pass's own marks counted for the next run); 67.3 chunks are
visited where 99.6 were (`logs/c4-check-bridge.log`), 42 where 60 were in the idle
pool (`logs/c4-check-idle.log`).
- *Invariant.* With one conduction cycle a tick (the candidate falls back to the old
  rule for `substeps` above 1), a chunk that is not heat-active and that nothing marked
  since the previous run began holds pairs whose cells have not changed since a run
  in which no pair of the chunk moved a quantum (a pair that moves keeps both its
  chunks heat-active), so none moves now; a pair it shares with a visited chunk is
  exchanged by that chunk (the walk's own cross-pair rule, read through the new
  predicate; a pair is the same pair whichever side lists it). It leans on every
  energy and slot write marking its chunk, which the sleeper already requires.
- *The test that would fail.* A chunk woken only by its neighbour's mark beside a
  chunk whose border cell was written: the cross pair must still be exchanged, by the
  written chunk; and the same scene with `substeps = 2`. The existing
  `heat_visits_transport_active` sets the flags by hand without marks; the predicate
  keeps it green by asking `active` as well (marked since the last run implies active
  in a real tick).

**6. The loops themselves, same statements: the snapshot's refresh**
(`diffs/c6_refresh_one_loop.diff`). Chosen because the snapshot's refresh is the
walk with the most microseconds a cell that the other candidates leave in place
(4.46 us a cell in `moving`, `logs/base_bridge_all_parts.log`; powder's 6.69 is
higher but candidate 1 removes that walk where there is no powder, and heat's is
3.91), and because `refresh_cell` is also what `refresh_touched` and advection call.
`GasField.refresh_list` is `refresh_cell` over a list in one loop: the world's and the
table's arrays read through locals taken once, `mass_of`, `thermal_mass` (whose own
walk of the slots is folded into the one walk), `e_ambient`, `mul_div`, `_kind_from`,
`_density_from` and `_perm_from` written in place; the snapshot's `y / CHUNK` became
`y >> 3`. Measured in one process, the two forms taken in turn 30 times on the
`moving` world after 20 ticks, 6400 cells (`logs/c6-bench.log`, load 11.6):
**refresh_cell a cell at a time 3.365 us a cell (21.5 ms), refresh_list 0.905 us a
cell (5.8 ms): 3.7 times**; the two fields equal word for word over all 6912 cells,
fresh and after the 30 turns. In the probe the snapshot went from 28.4 to 13.2 ms
(`logs/c6-check-bridge.log`), of which `rebuild_bodies` is about 7.0 ms
(`logs/c6-bench.log`).
- *What a real build would prove.* That the two forms agree on every cell of a world
  holding every kind and owner (wall, sky, closed, pile, body coverage, dissolved,
  gas only): a differential test of `refresh_list` against `refresh_cell` (the
  `reference_liquid_bridge` pattern); and a note that `CellWorld`'s laws of mass,
  thermal mass and ambient energy are then written a second time, as the bridge's
  `_drop_liquid` already does.

## 4. What I did not get to, and ideas that would change results

**Not built (result-identical in principle):**
- **Candidate 5, the bridge's build leaving alone a cell whose merge slots already are
  its portions.** The counts bound it below the record's "a fifth": of the 2377 cells
  the build enters a tick, the build leaves **102** (`moving`) and **87**
  (`layered_moving`) as they were (no mark; `logs/counts.log`, `build_cells_unchanged`),
  4 percent. By amount alone the merge equals the cell's portions in 477 cells (the
  probe's own line: 1900 of 2377 hold another amount at each tick), but 238 of those
  take another energy, and the heat pass moves energy in about 930 cells a tick. At the
  record's 6.9 us a cell that bounds the saving at about 0.7 ms of a 16 ms build
  (record), before the comparison's own cost on every cell. Reading the build showed
  what a skip would also have to hold: step 2's displacement reads the room and the
  free slots of the cells in and beside a closing blob as step 1 left them (liquid
  dropped), so a cell left alone (its liquid kept) must be neither in the blob nor
  beside it; the portions' order (liquid behind the kept ones) and the energy (the
  share dropped equal to the merge's energy) must match. It would pay in the record's
  `settling` scene (6 of 2377 cells change), which neither probe runs. Not built for
  that reason; no milliseconds.
- **The bodies' rebuild** in the snapshot: about 7.0 ms a tick at load 12
  (`logs/c6-bench.log`), made at every tick of `moving` because 476 cells change kind
  a tick (`logs/counts.log`). An incremental relabelling that reproduces the flood
  fill's numbering exactly was not tried.
- **Diffusion's remaining walk**: 4.2 ms with candidate 3 (`logs/c3-check-bridge.log`)
  for no flux at all (0 pairs scanned, `logs/counts.log`).
- **Advection's listing**: 18.4 ms remain with candidate 3, mostly `_list_columns`'s
  feeding test over every origin cell of the walked chunks (about 4300 a tick).
- **Heat, a lazy conductivity**: `conductivity_of` is read only for pairs whose
  temperatures differ and whose masses are not 0, 4390 of 12 623 pairs
  (`logs/counts.log`); the same statements in another order. Not built.

**Ideas that would change results (not built), with what bounds them:**
- **Gas kind hysteresis.** A full cell of the poured pool is four quanta short of
  closed, and 476 cells a tick change kind (`logs/counts.log`), which forces the
  bodies' rebuild at every tick (7.0 ms) and the trap's and the refresh's work on
  those cells. A band around the closed rule would end most flips. Bound: the rebuild
  plus part of the trap (1.0 ms) and the refreshes.
- **Heat below a quantum.** 3693 pairs a tick differ in temperature and move nothing
  (the floor), 8233 are at one temperature (`logs/counts.log`); a temperature
  threshold below which a pair is not formed would change which pairs round to zero.
  Bound: the pairs' walk, 18.7 ms with candidate 4 (`logs/c4-check-bridge.log`).
- **Advection's substeps.** 453 feeding cell-substeps a tick, 2.5 exchanges a tick
  (`logs/counts.log`): fewer than ten substeps, or the carry of a tick added at once,
  would change when a parcel moves. Bound: the 18.4 ms left with candidate 3.
- Powder and diffusion: nothing left to win in these scenes by changing results.

## 5. Surprises and concerns

- **The record's expectations against the counts.** The build's "a fifth" is 4 percent
  here once energy is counted (section 4). Heat's "None" is not so: a third of the
  visited chunks can be passed by. Diffusion moves nothing at all in the poured pool,
  for 19 ms; advection exchanges 2.5 times a tick for 62 ms.
- **Candidates 2 and 4 make the sleeper's marks carry more weight.** Today a write
  must mark some cell of its chunk; candidate 2 needs the written cell itself, and
  candidate 4 needs that nothing changes a cell without a mark between two heat runs.
  The probes ran no powder, bodies, burner, paint or reactions, so they exercised
  only the bridge's, heat's, gas's and handoffs' writers; in them no cached value
  changed without a mark (counts). The unit suite is the wider check, and it found
  one unmarked hand write (`gas_marking`), answered by the fix round rather than by
  changing the test.
- **The whole tick's spread under this load** hides savings under about 30 ms
  (candidates 2, 4 and 6 alone): their own parts are clear (the snapshot's three takes
  18.2, 20.1, 18.2 against 30.3, 25.0, 29.1), the tick's are not. The machine's load
  ranged from 9 to 33 during the takes.
- **Two unit-suite failures that are my scratch copies', not the candidates'.**
  `*.import` files are ignored by git, so the archive copies lacked them: the first
  run of candidate 1 failed `guard_liquids_spirv_no_float_type` ("is not imported")
  and nothing else (`logs/c1-units-first-no-import-files.log`, 1076 of 1077); the
  files were then copied from the imported `tree/` into every copy. The first run of
  candidate 6 failed `guard_entry_points_refuse_a_bare_debugger` because my scratch
  bench script had no `-d` refusal (`logs/c6-units-first-bench-unguarded.log`, 1076
  of 1077); the bench was moved out of the tree (kept as `logs/spike_refresh_bench.gd.txt`
  and in `diffs/c6_refresh_one_loop.diff`). Both reran green: `logs/c1-units.log` and `logs/c6-units.log`, 1077 of 1077, no script error.
- The bench of candidate 6 is a separate entry point, not a probe of record; its
  turns ran in one process so load fell on both forms alike (30 takes each, spread
  20.9 to 22.7 ms against 5.4 to 6.9).
- **A Godot crash report on the machine during the work**:
  `~/Library/Logs/DiagnosticReports/Godot-2026-12-28-040605.ips`, SIGABRT, a process
  launched at 03:58:19 and ended at 04:06:02. By its times it is not one of mine: my
  only Godot process then was candidate 1's unit run, launched at 03:54 and ended
  normally at 04:02:54 with its totals printed, and candidate 2's run began at
  04:02:54 and ended normally at 04:09:52; the unit suite starts no child process.
  Other projects' Godot runs were on the machine. Named here so the owner can place
  it.
- Nothing was edited in the checkout. No process was signalled; every Godot run had a
  time limit (`timeout 900`, or the wrapper's 3000 s).
