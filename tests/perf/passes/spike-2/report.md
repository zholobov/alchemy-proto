# Spike 2 of the pass-speed work: what is left of the tick after spike 1, and what each further speed-up saves with every result unchanged

Measured on 2026-12-28, 06:04 to 07:55, under
`/private/tmp/claude-501/s/920716249564/scratchpad/pass-spike-2/`. Nothing in the checkout
was edited (its `git status` shows only the `project.godot` change that stood before the
spike), nothing in spike 1's trees was edited. Every figure names the log it was read from
(`logs/`); the per-candidate diffs are in `diffs/`, each against the starting tree.

## How it was done

- **The trees.** `start/` is a copy of spike 1's `comb/` (checked equal to it, `diff -rq`
  of `src/` and `tests/`). `c1/` to `c9/` are copies of `start/`, one candidate each;
  `comb/` holds all nine; `base1/` is a copy of spike 1's `base/` (the untouched base),
  made so that running Godot in it writes nothing into spike 1's folder. All were
  imported already (copies of imported trees, `.import` files included).
- **The equality oracle** (`scripts/check.sh`, `scripts/compare.py`): the bridge probe with
  `--parts` (five scenes, each plain and timed: ten state hashes), the idle probe with
  `--parts` (three rows) and the gas probe (`tests/perf/gas_probe.gd`, idle, a pour of 57
  sand blobs, a puff of steam), whose lines are compared once the milliseconds and the
  timing gates are taken out (spike 1's controller's normalisation). The reference is
  `logs/start-check-*.log`; its 13 hashes are byte-equal to spike 1's `h_base.txt`.
- **The one-process benches** (`bench/`, outside every tree, run as
  `godot --path <tree> --script /abs/bench/x.gd`): the start tree's statements extracted
  into a subclass or a copy (`scripts/extract.py`: `bench/orig_bridge.gd`,
  `orig_advection.gd`, `orig_heat.gd`, `orig_pooling.gd`, `orig_field.gd`, `orig_powder.gd`,
  `orig_displacement.gd`), the tree's own form beside it, each on its own `CellTick` of the
  same scene, ticked in turn in one process, the two worlds' state hashes compared after
  every tick (20 ticks of warm-up, 30 timed). This is the figure to trust for a
  candidate's own part: the load falls on both forms alike.
- **Whole-tick takes** (`scripts/rounds.sh`, `scripts/summarize.py`,
  `logs/time-r<round>-<tree>.log`, `logs/timing-summary.md`): the bridge probe
  `--parts --only=moving,layered_moving`, start, comb and base1 in turn, one process at a
  time, `uptime` at the head and foot of every take.
- **Counts** (`bench/count_gas.gd` with `count_pooling.gd`, `bench/count_heat_run.gd`,
  the `--count` mode of `bench/bench_adv.gd`, the profile counters of
  `bench/orig_bridge.gd`): per tick, `moving`, 10 ticks after 20, in the start tree.
- **The unit suite** under `-d` through `tests/godot_safe.sh`, `GODOT_SAFE_TIMEOUT=3000`
  (`scripts/units.sh`, `logs/<tree>-units.log`).
- **The load.** Other projects' runs kept the machine at load 10 to 18 until about 07:45
  and 5 to 10 after it (`uptime` lines in every log), and the load moved by a factor of two
  within minutes: the
  start tree's `moving` tick was 65.0, 120.8 and 149.1 ms in three takes of the same
  quarter hour (`logs/time-r1..3-start.log`). Single takes of a candidate tree are
  therefore not compared with each other; each candidate's figure is its bench's.

## 1. The table

Benches: mean of 30 ticks, start form then tree's form, same process
(`logs/<c>-bench-*.log`). "Check take" is the candidate tree's own part in its one check
take (`logs/<c>-check-bridge.log`) against the start tree's check take
(`logs/start-check-bridge.log`, load 9.9 to 13.4); the two takes ran at different
loads, so only a part that falls far more than the rest of its take says anything. Hashes:
"13/13" is the bridge probe's ten and the idle probe's three, all equal to the start
tree's; "gas 33/33" the gas probe's lines, equal (`scripts/compare.py`, output in the
queue logs and reproduced by rerunning it on `logs/<c>-check-*.log`).

| # | what (one line) | lines (+/-, comments in) | the counts that explain it | own part: bench, start form to tree's form | check take, `moving` (`layered_moving`) | hashes / gas probe | unit suite | verdict |
|---|---|---|---|---|---|---|---|---|
| 1 | the bridge's build: step 1's drop and step 3's two direct paths written in the build's loops with the arrays taken once; the blob's test in one walk; `GasDisplacement.run` with arrays a cell for `blob.has` and the dictionary, and a stable bucketing for its walk over the whole blob at each distance | +418 -19 (`liquid_bridge.gd`, `gas_displacement.gd`) | 2377 cells a build: 948 dropped by the whole-cell path, 1429 by the general one (they keep their air); 1428 entered by the general functions; blob of 238 cells, all at distance 0 (`logs/c1-bench-moving.log`, profile) | `moving` **35.4 to 16.7 ms** (14.90 to 7.02 us a cell of liquid; `logs/c1-bench-moving.log`); `layered_moving` **23.7 to 11.1 ms** (`logs/c1-bench-layered.log`); 50 of 50 ticks' hashes and edits equal in both | build 36.0 to 9.7 (31.9 to 17.9) | 13/13, gas 33/33 (`logs/c1-check-*`) | **1077 of 1077**, no script error (`logs/c1-units.log`); a first run met a script error (`_enter_alone` removed) and hung, stopped by me (`logs/c1-units-first-enter-alone-removed.log`, section 6) | works |
| 2 | gas advection: the listing's feeding test and `_rise_column`'s cell with `_walks`, `_is_origin`, `_process_cell`, `_lift` and `_set_carry`'s clearing in the loop; what the upper neighbour alone rules out asked before the slots are walked (also in `_feeding_slot`) | +100 -18 | listing: 4343 origin cells a tick, 4342 gas slots, 612 ruled out by the cell above, **59.2 feeding**, 3.3 whose verdict differs from the tick before (`logs/c2-count-moving.log`) | advection **12.9 to 7.5 ms**, of which the listing **6.0 to 1.8** (`logs/c2-bench2-moving.log`) | advection 20.1 to 7.3 (17.5 to 10.5) | 13/13, gas 33/33 | **1077 of 1077**, no script error (`logs/c2-units.log`) | works |
| 3 | heat: `_exchange`, `_prep`, `thermal_mass` and `conductivity_of` in one loop; a pair out on no mass or one temperature before anything else; a cell's conductivity formed once a substep and only for a pair that needs it | +141 -9 | 67.4 chunks, 4583 cells prepared, **8647 pairs**, 4298 at one temperature, 4349 needing a conductivity, **712 moving a quantum**, 0 with no mass (`logs/count-heat-moving.log`) | heat pass **18.5 to 8.9 ms** (`logs/c3-bench-moving.log`) | pairs' walk 18.9 to 4.9 (16.6 to 6.9) | 13/13, gas 33/33 | **1077 of 1077**, no script error (`logs/c3-units.log`) | works |
| 4 | gas links: a free cell calls `_list_link` only toward a pile (its own rule); pooling: `_classify` and `_collect_sides` in one walk, `_remove_surplus` with `energy_share`, `thermal_mass_fine(_of)`, `_pool_index` and the compaction in place, `_distribute`/`_deliver` with `_pool_total`, `_pool_thermal_mass` and `add_portion` in place | +195 -43 (`gas_pass.gd`, `gas_pooling.gd`) | links: **0 pile cells** in the world, so 0 links listed of the 6372 cells' four neighbours; pooling: 35.5 bodies holding 4855 cells, one of them the sky body of 4775 cells; 4.5 bodies triggered a tick, all 4855 cells classified; **577.5 surplus and 715.5 deficit cells, 1352.5 cells changed** (`logs/count-gas-moving.log`) | pooling **4.6 to 3.0 ms** (`logs/c4-bench-pooling.log`); links: no bench | links 7.4 to 0.7, pooling 9.4 to 3.0 (6.4 to 0.7, 8.2 to 3.0) | 13/13, gas 33/33 | **1077 of 1077**, no script error (`logs/c4-units.log`) | works |
| 5 | the bridge's apply: the SET_ENERGY walk with `liquid_energy_share` in place (as candidate 1's drop), the mask's walk with `is_obstacle` in place | +86 -17 | 2377 cells walked, 951 SET_ENERGY edits a tick; of the start form's apply 3.76 ms the walk, 0.42 the mask, 0.13 the sort and books (`logs/c5-bench-moving.log`, profile) | apply **4.3 to 2.0 ms** (1.82 to 0.86 us a cell; `logs/c5-bench-moving.log`) | apply 9.2 to 2.6 (8.1 to 1.9) | 13/13, gas 33/33 | **1077 of 1077**, no script error (`logs/c5-units.log`) | works |
| 6 | gas, the bodies' rebuild: the same flood fill with `_scan_neighbour` in place, the arrays taken once, a stack with its own top | +66 -24 | 476 cells change kind a tick; the full rebuild's numbering (`body_of`) differs from the tick before at **every tick**, in 550 cells, and the body count changes every tick (`logs/count-gas-moving.log`): a rebuild that is passed by cannot pay here | rebuild **4.28 to 2.66 ms**, bodies equal word for word (the bench's world: 43 bodies, 4855 cells; `logs/c6-bench-bodies.log`) | snapshot 10.3 to 8.0 (9.0 to 7.7) | 13/13, gas 33/33 | **1077 of 1077**, no script error (`logs/c6-units.log`) | works |
| 7 | gas, the touched cells' refresh by spike 1's `refresh_list` | +3 -1 | 1352.5 cells touched by pooling a tick (`logs/count-gas-moving.log`); `refresh_list` 3.7 times faster a cell than `refresh_cell` (spike 1, `c6-bench.log`) | no bench of its own (spike 1's) | refresh 6.2 to 1.9 (5.5 to 1.0) | 13/13, gas 33/33 | **1077 of 1077**, no script error (`logs/c7-units.log`) | works |
| 8 | gas diffusion: both cells' `_diffuses` and `is_active` read in the walk before `_list_diffusion` | +25 -8 | spike 1 counted 1164 pairs out on kind and 0 fluxes (`tests/perf/passes/spike-1/logs/counts.log`) | no bench | diffusion 4.5 to 1.8 (4.0 to 1.4) | 13/13, gas 33/33 | **1077 of 1077**, no script error (`logs/c8-units.log`) | works |
| 9 | powder: `_fall_cell` and `_roll_cell` with `is_powder` written in the walks, the arrays taken once | +77 -13 | a scratch scene of sand falling into the moving pool: 27.1 active chunks hold powder at a tick's start (1734 cells of them; `logs/c9-bench-powder.log`) | powder pass **21.1 to 17.4 ms**, 12.18 to 10.01 us a cell of those chunks, 60 of 60 ticks' hashes equal (`logs/c9-bench-powder.log`); a second run 16.9 to 13.7 ms, ratio 1.23 (`logs/c9-bench-powder-2.log`) | (no powder in the probes) | 13/13, gas 33/33 (the gas probe's pour holds 57 sand blobs) | **1077 of 1077**, no script error (`logs/c9-units.log`) | works, small |
| all | 1 to 9 in one tree | +1095 -151 (`diffs/combined.diff`) | as above | see section 2 | see section 2 | 13/13, gas 33/33 (`logs/comb-check-*`); 12/12 in the timing takes | **1077 of 1077**, no script error (`logs/comb-units.log`) | works |

## 2. The combined run

All nine in `comb/`. Whole-tick takes in six rounds, each round start, comb, base1 in turn,
one process at a time (`logs/time-r1..6-<tree>.log`, summed by `scripts/summarize.py` into
`logs/timing-summary.md`). Rounds 1 to 3 ran at load 13.6 to 18.2; **rounds 4 to 6 at load
5.0 to 9.7**, near the record's load 8, and their takes are steady (start's `moving` 58.6,
58.7, 51.2 ms). The plain run's whole tick, then the parts (the timed run's steps for the
gas pass and heat's walk), in ms.

| scene | part | base1 (spike 1's untouched base), r4-6 | start (spike 1's combined), r4-6 | comb (spike 2), r4-6 | comb, all six rounds |
|---|---|---|---|---|---|
| `moving` | **whole tick** | 108.0 (116.8, 101.6, 105.7) | 56.2 (58.6, 58.7, 51.2) | **27.5 (29.7, 26.8, 26.0)** | 45.7 (26.0 to 76.9) |
| `moving` | the build | 14.9 | 15.6 | 7.2 | 12.0 |
| `moving` | the apply | 4.0 | 4.1 | 1.5 | 2.6 |
| `moving` | heat pass (its pairs' walk) | 11.4 (11.0) | 8.8 (8.4) | 4.0 (3.6) | 6.6 (6.1) |
| `moving` | powder pass | 19.1 | 0.6 | 0.5 | 0.8 |
| `moving` | gas pass | 57.9 | 26.3 | 13.6 | 22.6 |
| `moving` | gas: snapshot / links / advection / diffusion / touched refresh / pooling | 12.4 / 3.3 / 26.6 / 8.6 / 2.5 / 3.8 | 4.6 / 3.4 / 8.9 / 2.1 / 2.7 / 4.0 | 3.2 / 0.6 / 4.9 / 1.1 / 0.7 / 2.6 | 5.5 / 1.0 / 8.3 / 1.8 / 1.2 / 4.4 |
| `moving` | handoffs | 0.6 | 0.7 | 0.6 | 1.0 |
| `layered_moving` | **whole tick** | 109.2 (118.6, 102.2, 106.7) | 56.5 (58.7, 58.9, 51.9) | **27.6 (30.2, 26.0, 26.6)** | 48.8 (26.0 to 77.1) |
| `layered_moving` | build / apply / heat / gas | 15.1 / 4.1 / 11.6 / 58.6 | 15.7 / 4.2 / 8.9 / 26.4 | 7.2 / 1.5 / 4.0 / 13.6 | 12.8 / 2.7 / 7.1 / 24.1 |

**The ratio within a round** (the three trees ran within about a minute and a half of each
other), `moving`: comb against start 0.61, 0.62, 0.52, **0.51, 0.46, 0.51**; comb against
spike 1's base 0.25, 0.25, 0.26, **0.25, 0.26, 0.25**. `layered_moving`: comb against
start 0.78, 0.53, 0.51, **0.51, 0.44, 0.51**; against the base 0.28, 0.25, 0.61, **0.25,
0.25, 0.25** (the two outliers are rounds whose takes straddled a change of load). Read it
as: with the nine candidates the tick's CPU side is **about half of spike 1's combined
tree's and a quarter of the untouched base's**, in both moving scenes. At load 5 to 10 the
combined tree's `moving` tick took **26.0 to 29.7 ms** and the base's 101.6 to 116.8 ms
(the record's 117 ms at load 8 is of the same code as the base); so the tick's CPU side
now fits the 100 ms period about three times over in these scenes, measured, not
extrapolated.

Hashes: every scene of both probes equal (`logs/comb-check-bridge.log`,
`logs/comb-check-idle.log`), the gas probe's lines equal (`logs/comb-check-gas.log`), and in
every timing take of every tree the two scenes' hashes, plain and timed, are
3357900841158740455 and 974940593262287895 (`logs/time-r*-*.log`). Unit suite in `comb/`:
**Total 1077, Passed 1077, Failed 0**, no `[FAIL]`, no `WARNING`, "godot_safe: no script
error (Godot's exit status 0)" (`logs/comb-units.log`).

## 3. For each candidate that passed: the invariant, the test that would fail, where a law is written twice

Every candidate is the same statements with fewer calls; the only reorderings are of pure
tests (a test that reads nothing the walk writes, moved before or after another such
test). So the invariant of each is "the fast form computes the same words as the
functions it replaces, in the same order of writes", and the test that holds it is a
differential test of the two forms on worlds that reach every branch. What differs is
what each form must not forget, and which law it now writes a second time.

**1. The bridge's build** (`diffs/c1_bridge_build.diff`).
- *Invariant.* (a) The drop's plain path (no wall, no dissolved slot) is `_drop_liquid`'s
  words: the share is `energy_share(cell, liquid_fine_mass)` with the cell's whole
  `thermal_mass_fine` summed in the same walk, the compaction keeps the non-zero slots in
  order and clears every slot behind them (all `SLOTS`, as `compact` does), and leaves the
  slots alone when nothing became empty. (b) The open-cell path of step 3 applies only
  when no add can be refused (`count + slots in use <= SLOTS`), no slot is of no amount,
  and the cell has no escaped and no overflow entry; then `_enter_slots`, `_take`,
  `_add_liquid`, `add_with_energy`, `add_portion`, `_note_fill` and `_note_portion` reduce to
  the loop written, `_enter_escaped` and `_enter_overflow` do nothing, and `compact` would
  return at once (no empty, no dissolved slot; otherwise it is called). (c) The blob's test
  is `gas_quantity > 0 and _closes` with `room`'s and the merge's sums in one walk; a cell
  with an overflow entry goes to `_closes` itself. (d) `GasDisplacement.run`: `blob.has`
  becomes an array a cell, the distance dictionary an array (only blob cells get one),
  the neighbours are formed in `_open_neighbours`' order, and the cells of each distance
  are taken in blob order by a stable counting sort, which is the original walk over the
  blob filtered by distance. `is_target` is still asked at the same points.
- *The test that would fail.* The existing differential
  (`tests/unit/reference_liquid_bridge.gd` against the product bridge) and
  `rest_direct_paths_write_the_worlds_own_words`, which calls `_drop_liquid` and
  `_enter_alone` by name. That test is what the first unit run met: I had removed
  `_enter_alone`, which the build no longer calls, and the test calls it through `call`
  (`logs/c1-units-first-enter-alone-removed.log`, a script error; see section 6). It was put
  back unchanged, and `_drop_plain` forms its tables when a test calls `_drop_liquid`
  before any build. A real build must extend that test to the in-loop copies (they are no
  longer `_enter_alone`), and add a displacement differential of `GasDisplacement.run`
  against the dictionary form on blobs with several distances, unreachable cells and
  duplicates.
- *Laws written twice (now thrice).* `CellWorld.liquid_energy_share`, `energy_share`,
  `thermal_mass_fine_of` (by the per-substance split `_fine_hi`/`_fine_lo`) and `compact`'s
  no-dissolved case, in the build's drop loop and in `_drop_plain`; `add_portion` and
  `add_with_energy` in the open-cell path; `_enter_alone`'s words in the build's loop (the
  function stays for the test); `room` and `gas_quantity` in the blob's test.

**2. Gas advection** (`diffs/c2_advection_walks.diff`).
- *Invariant.* `_lift` is 0 for every slot alike when the cell above is off the grid, a
  wall or closed, when `min(perm[cell], perm[u])` is 0 or when `density[u] <= 0`; so
  `_feeding_slot` is -1 without its walk; and "some slot lifts" (`f >= LIFT_EPS_Q`) is
  `_feeding_slot >= 0`. The flags and the carries are read live through the locals (the
  arrays are shared, a mark written during a substep is seen by the next segment, as
  `_walks` read it).
- *The test that would fail.* A differential of the listing against
  `_feeding_slot` over every origin cell (wall, closed, sky and pile above; perm 0; a slot
  of no amount; several gas slots with a tie), and the existing advection scenes by hash
  under both unit orders.
- *Laws written twice.* `_lift`'s formula (`w`, `f`, the clamp and the floor) in
  `_list_columns`; `_set_carry`'s clearing in both walks; `_walks` and `_is_origin`.

**3. Heat** (`diffs/c3_heat_one_loop.diff`).
- *Invariant.* The walk writes only the pass's scratch; the world (amounts, substances,
  mask) is unchanged until `_apply`, so a conductivity formed lazily during the substep
  equals the one `_prep` formed at the cell's first touch; `_touched` keeps its order
  (prep a, then b, pair by pair), so `_apply` marks in the same order. `_cond` is read only
  where `_cond_stamp` is this substep's (its own stamp, reset with `_stamp` on a resize).
- *The test that would fail.* A differential of the walk against `_exchange`/`_prep` per
  pair on a world with walls, empty cells (no mass), equal temperatures and two
  substeps; the existing `heat_*` tests by value.
- *Laws written twice.* `CellWorld.thermal_mass` (with the wall's term) and
  `conductivity_of`, and `_exchange`'s flux formula, in `_conduct_chunk`.

**4. Gas links and pooling** (`diffs/c4_links_and_pooling.diff`).
- *Invariant.* Links: `_list_link` lists nothing for a free cell unless its neighbour is
  a pile, so the call is made only then; a pile cell's four calls are unchanged.
  Pooling: `_collect_sides` fills scratch that only a triggered body reads, so forming it
  for every body changes nothing; in `_remove_surplus` the energy share's thermal mass is
  formed afresh for every share, on the cell's amounts as they then stand (the original
  calls `energy_share` per slot after the previous slot's amount fell); a missing pool
  index writes `_pool_amount[-1]`, as the original's `_pool_index` of -1 does; the
  compaction is `compact`'s words for a cell with no dissolved slot.
- *The test that would fail.* The pooling tests (`pooling_*` in the unit suite) by value,
  plus a differential of `_remove_surplus`/`_deliver_fast` against the original on cells
  with two gas portions, a full cell (refused add, `overflow_count`) and a wall-less sky
  body; links: the pour scene of the gas probe (piles), held by its lines.
- *Laws written twice.* `CellWorld.energy_share`, `thermal_mass_fine(_of)`, `compact`
  (no-dissolved case) and `add_portion` in pooling; `_note_change`, `_pool_index`,
  `_pool_total` and `_pool_thermal_mass` in place.

**5. The bridge's apply** (`diffs/c5_bridge_apply.diff`).
- *Invariant.* As candidate 1 (a): the SET_ENERGY figure of a no-wall, no-dissolved cell
  is `liquid_energy_share` from one walk; the mask's entry is `is_obstacle`, with the
  powder sum formed only for a settled cell (the `and` of `is_obstacle`).
- *The test that would fail.* The reference bridge's differential (it compares the edits
  sent) and the mask tests of the liquid bridge (`rest_*`, the obstacle mask's).
- *Laws written twice.* `liquid_energy_share`, `energy_share`, `thermal_mass_fine_of` (a
  third time beside candidate 1's), `is_obstacle` and `owner_amount`.

**6. The bodies' rebuild** (`diffs/c6_bodies_flood_fill.diff`).
- *Invariant.* The stack pops the same cells in the same order (push at the top, pop the
  top); `_scan_neighbour` is written four times in `right, down, left, up` order.
- *The test that would fail.* The bench's word-for-word comparison
  (`logs/c6-bench-bodies.log`) made a unit test: every body array of the two forms on a
  world with sky, several bodies and a body that touches the sky.
- *Laws written twice.* `_scan_neighbour` (four times in the loop).

**7. The touched cells' refresh** (`diffs/c7_refresh_touched_list.diff`).
- *Invariant.* A cell's refresh reads the world and writes that cell's field entries
  alone; `kinds_changed` is an OR; so a list refresh equals the cell-by-cell one in any
  order. Spike 1 compared `refresh_list` with `refresh_cell` word for word.
- *The test that would fail.* Spike 1's: a differential of `refresh_list` against
  `refresh_cell` on every kind and owner; `test_gas_field`'s `refresh_touched` test.
- *Laws written twice.* None new (spike 1's `refresh_list` already holds
  `refresh_cell`'s words a second time); with it, `refresh_cell` is now called only by
  advection's exchange and `refresh_all`.

**8. Diffusion's walk** (`diffs/c8_diffusion_walk.diff`).
- *Invariant.* `_list_diffusion` returns first when either cell does not diffuse, so the
  test moved before the call lists the same pairs; `is_active` is `active[chunk_of]`.
- *The test that would fail.* The diffusion tests by value; a pair where one cell is
  closed and the other free (the moved test).
- *Laws written twice.* `_diffuses` and `ChunkSleep.chunk_of`.

**9. Powder** (`diffs/c9_powder_one_loop.diff`).
- *Invariant.* `_has` and `_fed` are read live through the locals (shared arrays) as
  `_advance` writes them; the first powder slot with a positive factor moves, as before.
- *The test that would fail.* The powder tests by value under both unit orders, and a
  differential of the walk against `_fall_cell`/`_roll_cell` (kept, unused).
- *Laws written twice.* `CellWorld.is_powder`, `idx`; `_fall_cell` and `_roll_cell` kept
  beside their in-loop copies.

## 4. What I did not get to, and ideas that would change results

**Not built, result-identical in principle:**
- **A cached listing for advection.** Of 4343 origin cells, the feeding verdict differs
  from the tick before in 3.3 a tick (`logs/c2-count-moving.log`). A listing that
  re-tests only cells whose field entries (kind, perm, density, tau of the cell and the
  one above) or slots changed would reproduce it; it needs the snapshot's written list
  (spike 1's candidate 2) to cover every field write. Bound: the listing's 1.8 ms after
  candidate 2 (`logs/c2-bench2-moving.log`).
- **The displacement's moves in place.** All 238 blob cells sit at distance 0; the moves'
  phase took 5.0 ms in an interim run, of which `move_amount` 1.9 ms over 688 moves and
  `compact` 0.4 ms over 238 (`logs/c1-interim-console.txt`, transcribed from the console).
  Writing `move_amount` (with `energy_share`) in place would be `CellWorld`'s law a fourth
  time; not built. A memo of `is_target` a run gave nothing (same file, run 3) and was
  taken out.
- **Advection's substeps** (5.7 ms of the 7.5 after candidate 2,
  `logs/c2-bench2-moving.log`): ten walks of the live segments; the exchange path
  (`_exchange`, `refresh_cell`) is rare (2.5 a tick in spike 1's count).

**Ideas that would change results (not built):**
- **Gas kind hysteresis.** 476 cells change kind a tick and the bodies' numbering differs
  from the tick before at every tick in 550 cells (`logs/count-gas-moving.log`): the
  rebuild runs every tick and cannot be passed by in this scene. A band around the closed
  rule would end most flips. Bound: the rebuild (2.66 ms after candidate 6,
  `logs/c6-bench-bodies.log`) and part of the trap and the refreshes.
- **Heat below a quantum.** Of 8647 pairs a tick, 4298 are at one temperature and 4349
  differ, of which 712 move a quantum (`logs/count-heat-moving.log`): 3637 pairs a tick
  are formed to floor to nothing. A temperature threshold would change which round to
  zero. Bound: the pairs' walk, 3.6 ms at load 5 to 10 with candidate 3 (rounds 4 to 6, `logs/timing-summary.md`).
- **Pooling's trigger.** Of 35.5 bodies 4.5 trigger a tick (the sky body alone holds 4775 of their 4855 cells) and 1352 cells a
  tick receive or give gas (`logs/count-gas-moving.log`); a wider `PRESSURE_EPS_Q` for the
  body would change results. Bound: pooling 2.6 ms and the refresh of the touched cells
  0.7 ms at load 5 to 10 (rounds 4 to 6, `logs/timing-summary.md`).
- **Advection's substeps** fewer than ten: 59.2 feeding cells a tick
  (`logs/c2-count-moving.log`). Bound: the 7.5 ms left.

## 5. What is left and what it is made of

`moving`, comb, means of rounds 4 to 6 (load 5 to 10; `logs/time-r4..6-comb.log`,
`logs/timing-summary.md`), 27.5 ms in all:

| part | ms | made of |
|---|---|---|
| the bridge's build | 7.2 | 2377 cells dropped and entered and a blob of 238 cells displaced every tick: the cost of a cell's few dozen GDScript operations, and the displacement's 688 moves a tick, which stay `CellWorld` calls (`move_amount`, `compact`) |
| gas: advection | 4.9 | ten substeps over the live segments, and the listing over 4343 origin cells (in the bench about a quarter of advection, `logs/c2-bench2-moving.log`) |
| heat: the pairs' walk | 3.6 | 8647 pairs over 4583 prepared cells, of which only 712 move anything (`logs/count-heat-moving.log`): loop cost |
| gas: snapshot | 3.2 | the refresh of the cells written since the last snapshot (2486 marked a tick in spike 1's count, `tests/perf/passes/spike-1/report.md`) by `refresh_list` and the bodies' rebuild, which runs every tick |
| gas: pooling | 2.6 | work the rules ask for: 1352 cells changed a tick (`logs/count-gas-moving.log`) |
| the apply | 1.5 | 2377 cells' SET_ENERGY walk, 951 edits |
| gas: diffusion, touched refresh, links | 1.1, 0.7, 0.6 | walks that list nothing, or nearly |
| handoffs, powder, the rest of gas (trap, sky, sort) and the sleep flags | 0.6, 0.5, about 1 | |

Reading: what is left is **mostly the cost of GDScript walking the cells the rules ask
it to walk** (the build's 2377 cells, the 8647 heat pairs, the 4343 origin cells, the
4855 body cells), at roughly 0.5 to 7 us a cell; the calls and the indexing that rewriting
removes are largely gone from the walks touched here (the benches' ratios of 1.5 to 2.2
are what removing them gave). What more rewriting could still take is in the walks that
call `CellWorld` per move (the displacement's `move_amount` and `compact`, advection's
exchanges, pooling's adds), at the price of writing `CellWorld`'s laws again. Nothing
large remains that is not either that or work the rules really ask for: the large
remaining savings need a change of results (kind hysteresis, a heat threshold, pooling's
trigger), or a change of language for the hot walks, which the project's conventions put
aside unless performance demands it.

## 6. Surprises, concerns, and what went wrong on the way

- **A test calls a private bridge function by name.** My first form of candidate 1
  removed `_enter_alone`, which the build no longer called; the unit suite's
  `rest_direct_paths_write_the_worlds_own_words` calls it through `call` and met a script
  error, after which the runner's `_init` failed on the empty result and Godot never quit
  (`logs/c1-units-first-enter-alone-removed.log`). The wrapper would have held it until its
  3000 s limit; I stopped my own background task (TaskStop on the task that started it),
  and checked that no process of that run was left (`ps` read only, nothing signalled
  from a listing). The function was put back and the suite ran green
  (`logs/c1-units.log`). A real build must remember that these direct-path tests name the
  functions.
- **Two bench runs failed on my own mistakes.** The pooling bench met a mistake in my
  first patch of candidate 4 (it dropped `_deliver`, which `_exit_leftover` still calls):
  the script failed to compile, a `SceneTree` script whose `_init` fails never quits, and
  I stopped my own queue task with TaskStop
  (`logs/c4-bench-pooling-first-deliver-dropped.log`). One advection bench recursed into
  itself through a replacement in my bench script, not in the candidate
  (`logs/c2-bench2-moving-recursion-in-my-bench.log`); fixed and rerun
  (`logs/c2-bench2-moving.log`). After that every tree and every bench script was
  compiled first (`bench/parse_check.gd`, `bench/parse_bench.gd`), the benches' limit
  lowered to 300 s and the checks' to 400 s.
  Candidate 4's check ran after the fix (`logs/c4-check-*`).
- **The load.** Single takes of the same tree differ by more than two times within a
  quarter hour; the candidates' own figures are their benches', where both forms share
  the load. The check takes' parts (table, column 6) are one take each, at whatever load.
- **Candidates 7 and 8 have no bench of their own**: their figures are their check
  takes' parts and the combined rounds' (rounds 4 to 6: touched refresh 2.7 to 0.7,
  diffusion 2.1 to 1.1, `logs/timing-summary.md`).
- **Candidate 9** measured what spike 1 left open: the powder pass where there is powder.
  In a scratch scene (`bench/bench_powder.gd`: the `moving` pool, 3x3 sand blobs laid over
  the air above it and a row more every fourth tick up to tick 40; it prints a state hash,
  529707129695229941 in every run) 27.1 active chunks hold powder at a tick's start (1734
  cells), and the powder pass costs 21.1 ms (12.18 us a cell of those chunks) in the start
  form against 17.4 ms (10.01) with candidate 9 (`logs/c9-bench-powder.log`); a second run
  16.9 to 13.7 ms (`logs/c9-bench-powder-2.log`). **Spike 1's search for powder costs 0.086 ms
  a call, 0.26 ms a tick** (three substeps) in that scene, about 1.5 percent of the pass
  (`logs/c9-bench-powder-2.log`, and `logs/start-bench-powder-search.log`, the same bench in
  the start tree, where the two forms are one and the bench reads ratio 1.01: the bench
  itself favours neither side). All the sand ends handed to the liquid (0 cells hold powder
  at the end), so the scene also runs the hand-off. Candidate 9 is small (1.22 and 1.23): it
  leaves `_speed_factor`, `_advance` and `_move` as calls, and I did not measure them
  apart.
- **Candidate 1 keeps `_enter_alone`** only because a unit test calls it by name; the
  build no longer does, so that test now holds a function the build does not run. A real
  build should point the test at the in-loop path (section 3).
- Nothing was edited in the checkout or in spike 1's trees. No process was signalled but
  my own tasks, through TaskStop; every Godot run had a time limit.
