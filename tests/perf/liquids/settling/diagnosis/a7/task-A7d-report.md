# Task A7d: nine unit tests derived again under the laws in force

Seat: implementer. Test files only; nothing under `src/`, `docs/`,
`project.godot` or `tests/COVERAGE.md` changed; no git command that
writes was run. Scratch copy of the working tree:
`/private/tmp/claude-501/s/920716249564/scratchpad/a7d/wt` (imported once),
mutants made there one at a time and the file put back after each
(`run_mut.sh`, which checks the restored file equals the main tree's).
Logs and mutant diffs: `task-A7d-logs/` beside this report.

Runner: `task-A7d-logs/run_named.gd.txt` (an entry script with the entry
guard, in the scratch copy as `res://a7d/run_named.gd`), calling
`_test_<name>` of one suite by name; every run through
`tests/godot_safe.sh` with a time limit (`GODOT_SAFE_TIMEOUT=600`).

## 1 and 2. `bound_sealed_cell_over_the_bound_keeps_the_books`, `bound_dense_cell_shares_past_63_bits` (`tests/unit/test_liquid_portion_bound.gd`)

Before: both fail on the hashes and the substep counts of ticks 2 and 3
(`task-A7d-logs/bound_before.log`), as diagnosis 1 item 2/3 says.

**Claim now.** The scenes, the books, the mirror law, the message, the
trap (1382), the SET_ENERGY and its partition, the fine mass, the
big-number share and the Dense figures are as before, asserted at every
tick run. What changed is the walk at each boundary, derived in the
comments from design 6.11 (`LiqMergeSplit._split`):

- a particle of FRAC_ONE comes to `SIZE_MAX_Q` = 2^18 in three halvings;
  at most `SPLIT_BELOW - 1` = 3 splits a cell a boundary, the first of
  the list in index order; no mend (no sliver), no merge (no pair within
  the spawn amount); 144 pool slots, never short;
- water: 33 laid + the trapped air, which the apply spawns at tick 0
  before the walk as a 34th particle of FRAC_ONE: 102 halvings, the
  boundaries of ticks 0 to 33, live 37 + 3k at tick k, 136 from tick 33;
- Dense: 33 particles, no air (sand in its place, nothing trapped): 99
  halvings, ticks 0 to 32, live 36 + 3k, 132 from tick 32. That is why
  the two differ by one tick and four particles;
- order (why every boundary finds three to halve): particles 3j..3j+2 at
  ticks 2j and 2j+1 (j = 0..10), then (water) the air at 22 and 23, then
  the 2^19 halves one halving each;
- each split wakes the solver (R29): one substep before each of ticks 1
  to 34 (water) / 1 to 33 (Dense), none after; the substep moves nothing
  (every face of a sealed cell is a wall's); the hash is new at every
  tick before the last split's, and fixed from it;
- the end energies are the halvings of tick 0's partition (the odd
  quantum kept by the original): water sorted 345 x 2, 346 x 2,
  1_200_127 x 32, 1_200_128 x 96, 1_200_135 x 4 (sum 158_418_274); Dense
  4_800_507 x 128, 4_800_514 x 4 (sum 633_666_952); every amount 2^18.

**Form chosen:** the longer run, stillness asserted. Water 37 ticks
(0 to 36: still from 33, one substep at 34, none at 35 and 36), Dense
36 ticks (0 to 35: still from 32). Cost: 135 ms and 128 ms for the two
tests (they took about 6 and 4 ms with 4 and 3 ticks), about a quarter
of a second added to the suite.

**Derived:** the live count at every tick, the substeps at every tick,
the tick from which each is still, that the hash is new at each tick
before it (asserted by `_hashes_marked`: the row shows "new" where no
earlier tick's hash equals it), every energy and amount at the end, and
every figure the tests had before. **Pinned by replay:** the four state
hashes `SEALED_WATER_HASH_0` (2891375174846638845), `SEALED_WATER_HASH`
(-1816818545034277218, ticks 33 to 36), `SEALED_DENSE_HASH_0`
(-6227362414573587459), `SEALED_DENSE_HASH` (2181208001863832037, ticks
32 to 35); the values equal diagnosis 1's measured ones. The constant
comment says so.

The measured figures agree with diagnosis 1 (still from 33 with 136, from
32 with 132). Both pass at the first run of the new text
(`task-A7d-logs/bound_after.log`; a first run had an analyzer warning
on a ternary of mixed types, removed with an if).

Break lines: unchanged and not part of this task's mutation list (the
brief asks it for 3 to 8); not run.

## 5, 6, 7. `rest_refused_portion_is_built_at_every_tick`, `rest_carried_portion_is_built_until_it_enters`, `rest_fifth_substance_three_ways` (`tests/unit/test_liquid_bridge_rest.gd`)

New helper `_walled(t, cells)`: `_wall_up` on the given cells, then the
twin's obstacles set again from the world's walls as
`LiquidTestHelpers.tick_over` sets them (what diagnosis 2's
`d_walled.gd` did). `_full_cell` and `_five_keys` are not changed (the
latter is used by `rest_readback_slots_are_taken_from_the_first`); the
three tests wrap them: refused and carried wall 49 and 51, the fifth key
50 and 52.

**Claims now:** every figure as written before (rows `[1, 13, 4 x 6]`
with `REFUSED_ALONE` 2, `[3, 15, 6 x 5, 25 x 3]` with `CARRIED_BOTH` 2,
`FIFTH` `[1, 29, 29, 13, 13, 13]`, the messages, the handed 262_144, the
held [131_072, 262_144, 0], the five portions). The comments gain the
reason for the walls: the level law (design 6.10) moves a half of the
water (refused, carried) or the lighter keys (fifth) whole into the open
floor cells beside, which brings a SET_ENERGY at every tick (bits 1, 8,
16 beside 3 / beside 2 and 3) or parts the five keys, so the clause
under test never acts alone. Rows pinned by replay as before (no value
changed).

**The fifth key's density and carrier mass** (the figure diagnosis 2 did
not read): the test asserts `[liquid_density, carrier_mass]` of cell 51
at the end = [7_602_176, 65_536 * 15_204_352]; it passes with the walls,
so the figure stands as written.

All three pass (`task-A7d-logs/rest_walled_after.log`).

**Mutants** (on the scratch copy, `src/cells/liquid_bridge.gd`; diffs and
logs in `task-A7d-logs/mutants/`):

| test | mutant | result, failing line |
|---|---|---|
| refused | m5: clause 3 dropped (`denied |= 4` -> `pass`) | FAIL: denied `[1, 9, 0, 0, 0, 0, 0, 0]`, counts `[2, 6, 0]`, 12 steps differing: "step 2 (tick 3), built: overflow_count, messages, handed, handed_energy; ... was: ..." |
| carried | m6: clause 2's bit dropped (`denied |= 2` -> `pass`) | FAIL, but on the row alone: denied `[1, 13, 4, 4, 4, 4, 4, 25, 25, 25]`, 0 steps differing, held [131072, 262144, 0] |
| carried | m6b: rest while a row is carried (`if not carried_over.is_empty(): denied = 0`) | FAIL: denied `[3, 0 x 9]`, counts `[1, 9, 0]`, 20 steps differing ("step 1 (tick 2), built: overflow_count, messages, handed, handed_energy; ..."), held [0, 0, 1]: the steam never credited |
| fifth | m7a: `_enter_overflow` not called (not at all) | FAIL: denied `[1, 25 x 5]`, 6 steps differing: "step 0 (tick 1), was: the world's hash, substance, amount, owner, count, energy, messages, edits sent, the solver's hash, the tick's hash" |
| fifth | m7b: `_enter_overflow` before `_enter_slots` | FAIL: row as pinned, 6 steps differing: "step 0 (tick 1), was: the world's hash, substance, the tick's hash" |

Finding on m6 (not new, not made by the walls): dropping clause 2's bit
alone is caught by the pinned row's figure (6 against 4) and by nothing
else, because clause 3 denies the same ticks (the carried row's message
is said at every tick), so the builds are the same and the steam is
credited. The break line's words, "rest while a row is carried (the
steam is never credited once a slot is free)", are what m6b does, and
m6b fails the test by the differential and by the held figures. The row
was `[3, 15, 6, ...]` under HEAD too, so the same holds there (inferred
from the row; HEAD was not run with m6).

## 8. `pool_tail_waits_tick_after_tick` (`tests/unit/test_liquid_pool.gd`)

**Scene changed** (`tail_scene`): the 256 particles laid at
`TAIL_DROP` = `SIZE_MIN_Q` = 16_384 (a new constant; `DROP` stays for the
other tests), cell 15's paint 16_384, cell 0's paints 16_384 + k (k = 0
to 4): diagnosis 2's second run (`d5_pool_wti_16384_big.log`) exactly.
No amount is a sliver, so the mend joins nothing; the merge alone frees
the slot. `tail_scene` is also used by the windowed parity test
`tests/integration/liquids/test_liquid_parity_boundary.gd` (scene
"tail"), which compares the device with the twin and pins nothing of
this scene; headless it is skipped. Its scene now has the new amounts.

**Claim now**, all derived by hand in the comment: the walk per cell (no
sliver; the merge joins cell 0's lowest pair within the spawn amount
whenever it holds 17; no cell under SPLIT_BELOW, no particle above
SIZE_MAX_Q, the joined one at most seven amounts, under 114_723); the
merge joins one pair at the applies of ticks 0 to 5, the entry of tick
6 goes into cell 15 (16, no join) and the pool is full again. Rows:

```
[4_194_304, 32_768, [[0, 16_384], [15, 16_384]], 0, 0, 0]
[4_194_304, 49_153, [[0, 16_385], [15, 16_384]], 1, 0, 1]
[4_210_688, 49_155, [[0, 16_386], [15, 16_384]], 1, 1, 1]
[4_227_073, 49_157, [[0, 16_387], [15, 16_384]], 1, 1, 1]
[4_243_459, 49_159, [[0, 16_388], [15, 16_384]], 1, 1, 1]
[4_259_846, 32_772, [[15, 16_384]], 1, 1, 1]
[4_276_234, 16_384, [], 0, 1, 1]
[4_292_618, 0, [], 0, 1, 0]
```

books empty, 4_292_618 in the particles at the end. Nothing pinned by
replay. The derivation equals diagnosis 2's measured rows figure for
figure. Passes (`task-A7d-logs/pool_tail_after.log`).

**Break line.** "hand again only the entries behind the count when the
count is waiting_first (the tail is dropped at tick 2), or let a newer
request overtake the count (cell 15's entry is taken for the 16_385)".

| mutant (`liquid_bridge.gd` unless named) | result |
|---|---|
| m8a: `waiting.slice(maxi(0, taken))` (the count read as a place in the waiting rows: the head dropped at tick 2) | FAIL: row 2 `[4210688, 32770, [[15, 16384]], ...]`, books "tick 2: substance 4: world 4210688 + handed 32770 = 4243458, expected ... 4259843" |
| m8c: the recorded L33-TAKEN-AT-FIRST of the 21b fix round (`review-21b-probes/fixes/gen_families.py`): `slice(maxi(1, taken - waiting_first))` | FAIL: row 1 `[4194304, 32769, [[15, 16384]], 1, 0, 1]`, books "tick 1: ... = 4227073, expected ... 4243457" |
| m8e: the recorded L36-TAIL-LAST: `slice(maxi(taken - waiting_first, waiting.size() - 1))` | FAIL: row 1 `[4194304, 32769, [[15, 16384]], ...]`, books at tick 1 |
| m8b: the apply's `world.sort_spawn_requests()` removed | PASS: an equivalent change here; the build hands the rows again before the powder, gas and handoff passes, each of which sorts the list at its end |
| m8d (`cell_world.gd`): the canonical order by amount before cell | RUN INVALID (LiqSpawn's assert "the requests are not sorted by cell"): not a result |

**Finding:** the first half of the break line bites (m8a, and the two
recorded mutants of this test). The second half, "let a newer request
overtake the count", names no change I could make as one valid change
of source: the records hold no mutant for it (the 21a fix-1b mutation
log and the 21b fix round hold L33 and L36 alone for this test), the
order of the requests is the canonical order re-sorted by every pass, and
my two attempts were equivalent (m8b) or tripped an assert (m8d). Not a
consequence of the new scene: m8b is equivalent in the old scene as
well, for the same reason. The parenthetical is re-worded to the new
amounts ("the 7000 is taken for the 4001" -> "cell 15's entry is taken
for the 16_385"), keeping its sense.

## 3. `rest_trapped_gas_under_a_pool` (`tests/unit/test_liquid_bridge_rest.gd`)

Before: fails with the row `[1, 27, 25 x 6, 17, 17, 25, 17, 1, 0 x 5]`,
counts [13, 5, 0], the well's gas [52427, 52427]
(`task-A7d-logs/trapped_mercury_before.log`).

**Claim now.** The comment follows diagnosis 1 item 4 step by step with
its clause: the trap at tick 0 (a request of air ONE, halved at the
apply by the size clause), tick 1's substeps (13b pushes while the well
holds water, S19; the water is driven out; the gas loses its medium; G2P
carries the halves into (8, 9) and back down into the emptied well;
stage 15 converts them there), the escape credited to the well at the
build of `TRAPPED_ESCAPED`, the gas pass leaving the well its gas
capacity. Asserted: the three runs alike, no build from `TRAPPED_FROM`,
the counts, bit 2 at `TRAPPED_ESCAPED`, the well's gas [fast, was] =
[52_427, 52_427], the well's [water, energy, room, thermal mass, tau,
`GasField.capacity_of`] = [1_048_150, 4_798_631, 426, 1_048_164,
1_048_574, 52_427], no gas particle in the three runs' solvers.

**Derived** (in the comment): room 426 under R_MIN_Q 52_428; thermal
mass 1_048_150 + the air's 14 = 1_048_164; at ambient
(1_048_164 x 19_202_048) >> 22 = 4_798_625; tau =
floor(4_798_625 x 2^20 / 4_798_631) = 1_048_574; capacity
(52_428 x 1_048_574) >> 20 = 52_427. **Pinned by replay:**
`TRAPPED_FROM` 13 (was 14), `TRAPPED_ESCAPED` 1 (was 3), the counts, the
well's water 1_048_150 and energy 4_798_631. Passes
(`task-A7d-logs/trapped_after.log`). The per-tick figures are in
`task-A7d-logs/trap_probe.log` (probe `trap_probe.gd.txt`, the fast run
alone): no gas particle from tick 1, the escaped entry [168, air,
1_048_576] in tick 1's readback, the well at capacity from tick 3.

**Break line does not bite (finding).** "Break: leave a cell the merge
closes out of the blob's walk (the air stays in the well, no bubble is
made and the runs part at tick 0)". Mutant m3: in `_displace`,
`blob.append(cell)` -> `pass` (a cell the merge closes is never walked).
On the working tree the test **passes** under it
(`mutants/m3.log`). On HEAD 84ef44e (a `git archive` export, imported in
scratch, the same one-line change) the HEAD test **fails**: the runs part
from step 2 (tick 3), "was: the world's hash, amount, energy,
sleep.changed, spawn requests, handed, ..." (`mutants/m3_head.log`; note
that on HEAD too the runs parted at tick 3, not at tick 0 as the
parenthetical says). Why, measured on the fast run with the blob walk
instrumented (`mutants/i3_instrumentation.diff`, `mutants/i3_wt.log`):
the blob is non-empty at one build only, tick 0's, `[168]` with gas
1_048_576, and the displacement moves nothing there (no exit); the
bubble is made by the gas pass whether or not the well is walked. From
tick 1 the well never closes again (the merge brings 1_048_150 of water,
426 under a cell, so `room - merge room-taking` is 426 > 0), so no later
build walks a blob. Under HEAD the bubble rose through the pool and a
closed cell with gas and an exit stood at tick 3. So the scene still
traps a bubble, but nothing in it now depends on the blob's walk. I left
the break line as it was and did not change the scene (no ruling for
it); the controller's to rule.

## 4. `rest_water_laid_on_mercury_three_ways` (`tests/unit/test_liquid_bridge_rest.gd`)

Before: fails, peak 0 two-liquid cells, row `[1, 9, 25, 16, 0 x 7, 1, 25
x 15, 16 x 9, 0 x 6]` (`task-A7d-logs/trapped_mercury_before.log`).

**Scene changed** (`_layered`): mercury ONE in the well and ONE / 2 in
each of the seven floor cells (5 to 11, 9), painted at tick 0; the water
layer at tick 10 as the scenario lays it (eight full cells and one at
two eighths in row 8). Written in the test as events (the scenario's
`_laid` lays whole cells of mercury and is used by its own suite; not
changed). Diagnosis 2's `d_merc_var.gd` at 4 eighths, the same events.

**Claim now.** Derived in the comment: why the old scene exercised no
second portion (no cell holds two liquids on whole-cell mercury under
the laws in force) and why this one does (each floor cell keeps half a
cell free over its mercury, the water of row 8 falls into it); the
seven floor cells, and no other, hold two liquids' portions at every
hash point from tick 11 (the paint's spawns enter at tick 10's apply and
fall in that tick's substeps) to the run's end, so every build from tick
11 drops and enters a second liquid portion in each; no build from tick
`UNEVEN_MERCURY` to 10 (the mercury alone rests; the paint is an input
behind the build); tick 11's build on a readback built anew (bit 1); the
tail: tick `UNEVEN_ALONE` denied by clause 5 alone (16), then no build to
the run's end. Asserted: the three runs alike at 42 hash points; the row
`UNEVEN_ROW`; the zeros of ticks 4 to 10; bit 1 at tick 11; 16 at tick
29; no build from 30 (`_ends_at_rest`); counts [23, 19, 0]; the set of
cells holding two liquids at each hash point (none to tick 10, the seven
floor cells 149 to 155 from 11). **Pinned by replay:** `UNEVEN_ROW`
(`[1, 9, 25, 16, 0 x 7, 1, 25 x 17, 16, 0 x 12]`, diagnosis 2's measured
row), `UNEVEN_MERCURY` 4, `UNEVEN_ALONE` 29 (new; `UNEVEN_HELD` 38 is
gone with the run of 16s), the counts. The cells and ticks of the
two-liquid set are derived in kind (the floor cells, from the first hash
point after the paint) and their exact tick is measured. Passes
(`task-A7d-logs/mercury_after.log`; 8.9 s, was 7.5 s).

**Break line bites.** "drop or enter a cell's second liquid portion
otherwise than its first":

| mutant (`liquid_bridge.gd`) | result |
|---|---|
| m4c: `_enter_alone` adds a slot's energy only for the cell's first portion (`if n == 1:`) | FAIL: 62 steps differing from step 22 (tick 12): "was: the world's hash, amount, energy, sleep.heat_active, edits sent, the solver's hash, the tick's hash"; the row turns to 25 to the end |
| m4a: `_drop_liquid`'s whole-cell path records one dropped portion (`_dropped_n = mini(held, 1)`) | FAIL: 26 steps differing from step 58 (tick 30): "was: sleep.active"; the row's tail 16 to the end |
| m4c against the old scene (HEAD's text of this test, run on the working tree) | 0 steps differing, the row unchanged: the old scene did not exercise the break (the test failed there on its pins alone) |

## 9. `scenario_4_bubble_to_atmosphere` (`tests/unit/test_liquid_scenarios.gd`): STOPPED, not changed

The ruling: "every SET_ENERGY edit of those ticks is on a cell that holds
liquid beside gas and carries that cell's liquid energy share as the cell
world's function gives it; **none is on the bubble**; the bubble's energy
is unchanged. The count of edits is pinned by replay."

**It cannot be carried out as written: tick 6's apply sends a
SET_ENERGY on the bubble's cell.** Measured with
`task-A7d-logs/bubble_probe.gd.txt` (the test's scene, ticked as the
test ticks it; per tick the gas particle's index, cell and energy after
the apply, and every SET_ENERGY sent as [cell, a, the cell's
`liquid_energy_share` at the hash point, its liquid, its gas, its
energy]); log `task-A7d-logs/bubble_probe.log`:

```
TICK 3 bubble [[64, 168, 179]] | SET_ENERGY []
TICK 4 bubble [[64, 168, 179]] | 11 edits: cells 135 to 138 (films beside air) and 149 to 155 (gas 52_427 / 52_428 beside water)
TICK 5 bubble [[64, 168, 179]] | SET_ENERGY []
TICK 6 bubble [[64, 152, 179]] | [[135, 369981, ...], [136, ...], [152, 4063449, 4063449, 1018613, 52427, 4063519], [153, ...], [154, ...], [168, 4200446, 4200446, 917504, 131072, 4200619]]
TICK 7 bubble []                | 6 edits: 135, 136, 138, 151, 152, 154
```

At tick 6 the bubble (particle 64, steam 131_072) is in cell 152 after
the apply (as `BUBBLE_CELLS[3]` = `OVER_WELL` says), and the apply's
SET_ENERGY on 152 (4_063_449) is partitioned by the twin among the
cell's particles, the steam's among them; its energy word comes out 179
again (diagnosis 2 item 6 saw the same and called it "the partition's
rounding, not a guarantee"). The other two parts of the ruling hold on
the tree: every one of the 23 edits of ticks 3 to 7 is on a cell whose
world holds liquid and gas both, and its figure equals that cell's
`liquid_energy_share` at the hash point (no refused energy here); the
bubble's energy is 179 at every hash point it lives. So the claim the
tree supports is "every edit is on a cell that holds liquid beside gas
and carries its liquid share; one of them, tick 6's on cell 152, is on
the bubble's cell, and the partition leaves the bubble at 179". Whether
that replaces "none is on the bubble" is the controller's to rule; the
test is left as it was and still fails (its "SET_ENERGY 0" and the hash
pin, as before).

## Gate (main tree)

1. `godot --headless --import --path .` (under `timeout 400`): exit 0, no
   error or warning line (`task-A7d-logs/gate_import.log`).
2. `tests/godot_safe.sh --path . --headless -d --script
   tests/unit/run_unit_tests.gd`: **Total 1027, Passed 1025, Failed 2**,
   wall 261 s, "godot_safe: no script error", no `WARNING` line
   (`task-A7d-logs/gate_unit.log`). Failing names, taken by grepping the
   runner's `[FAIL]` lines: `scenario_4_bubble_to_atmosphere` (item 9,
   stopped, above) and `twin_lone_tracer_pool_rests` (untouched, expected).
   So one more than the brief's expected one, for item 9's reason.
3. `tests/godot_safe.sh --path . --headless -d --script
   tests/integration/run_integration_tests.gd`: Total 11, Passed 1,
   Failed 0, Skipped 10, no script error, 2 s
   (`task-A7d-logs/gate_integration.log`).

No other test's value moved: every test but the two named passes, the
re-laid `tail_scene` is read elsewhere only by the windowed parity test
(skipped headless, no pin of this scene), `_five_keys` and `_full_cell`
are unchanged (the walls are laid by the tests that need them), and the
scenario suite's `_laid` is unchanged. No Godot crash report since Dec 16
in `~/Library/Logs/DiagnosticReports`.

## Files changed

- `tests/unit/test_liquid_portion_bound.gd`: the two sealed tests, their
  helpers (`_sealed_rows` with the live count, `_hashes_marked`,
  `_sealed_want`, `_sorted_words`, `_repeat`), the hash pins and two
  tick-count constants.
- `tests/unit/test_liquid_bridge_rest.gd`: `_walled` (new), `_layered`
  re-laid, `_two_keyed` replaced by `_two_keyed_cells`, the mercury test
  and its constants (`UNEVEN_ALONE`, `UNEVEN_ROW`; `UNEVEN_HELD` gone),
  the trapped-gas test and its two pins, the walls in the refused,
  carried and fifth-key tests.
- `tests/unit/test_liquid_pool.gd`: `TAIL_DROP` (new), `tail_scene`, the
  tail test.
- Not changed: `tests/unit/test_liquid_scenarios.gd` (item 9 stopped),
  anything under `src/`, `docs/`, `project.godot`, `tests/COVERAGE.md`.
  COVERAGE.md's rows for the sealed tests ("four ticks", "the one hash of
  ticks 1 to 3") now describe the old run; left for the controller, as
  the brief forbids the file to me.

## Concerns, in short

1. Item 9 stopped: tick 6's SET_ENERGY falls on the bubble's cell (152);
   "none is on the bubble" does not hold (the rest of the ruling does).
2. Item 3's break line no longer bites: the mutant that leaves a closed
   cell out of the blob's walk passes on the tree (it failed on HEAD, at
   tick 3); the blob is walked once, at tick 0, with no exit, and the
   well never closes again.
3. Item 8's break line, second half ("let a newer request overtake the
   count"): no recorded mutant, and none I could make was both valid and
   non-equivalent; the first half bites.
4. Item 6: dropping clause 2's bit alone is caught by the pinned row's
   figure only (clause 3 denies the same ticks); the break line's literal
   change (rest while a row is carried) is caught by the differential.
   As on HEAD.
5. COVERAGE.md's two rows for the sealed tests are stale (not mine to
   edit).

## Scratch and processes

- Scratch `/private/tmp/claude-501/s/920716249564/scratchpad/a7d/` (the
  working-tree copy `wt`, the HEAD export `head`, the mutants) removed at
  the end. Every mutant was run on the copy, its file put back and
  checked equal to the main tree's by `run_mut.sh`; the HEAD export's
  bridge put back after m3_head.
- One run INVALID and not used as a result: m8d (LiqSpawn's assert).
- Every Godot run went through `tests/godot_safe.sh` with
  `GODOT_SAFE_TIMEOUT`, or `timeout` for the imports; at most one at a
  time (two never ran together); none left running.
- Processes stopped: none.

## Fix round 2

Scratch copy: `/private/tmp/claude-501/s/920716249564/scratchpad/a7d2/wt`
(removed at the end). Logs, probes and mutant diffs: `task-A7d-logs/r2/`.
The named-test runner now passes `{}` to a test that takes the figures
argument (`run_named.gd.txt`); its first scenario 4 run hit "Expected 1
argument(s)" at a debugger break and was stopped by its task id (no Godot
process left; checked).

### 1. `scenario_4_bubble_to_atmosphere`: done

The "The energy." paragraph is rewritten to the ruling's claim, and the
loop over ticks 3 to 7 now records, for each SET_ENERGY sent: whether its
cell's world holds liquid and gas both and its figure is
`liquid_energy_share` of the cell at that hash point (any edit that is
not goes into `set_energy_off`, asserted empty), and, for an edit on a
cell that holds a gas particle, [tick, cell, figure, the water's fine
mass, the steam's, the bubble's energy after]; asserted equal to
`[[6, 152, 4_063_449, 908_841_984, 40_256, 179]]`. The count is pinned by
replay as `BUBBLE_SET_ENERGIES := 23`. The bubble's energy at every hash
point was already asserted (`carried`, 179 at ticks 3 to 6); it stays.

The derivation in the comment: M = 908_841_984 (seven water particles)
+ 40_256 (steam 131_072) = 908_882_240; the steam's share is
floor(4_063_449 * 40_256 / 908_882_240) = floor(163_578_202_944 /
908_882_240) = floor(179.977) = 179. Why it equals the trap's 179: the
cell is at ambient (energy per fine mass 4_063_449 / 908_882_240 =
0.00447082, water's ambient 4_800_512 / 2^30 = 0.00447083), and the trap
gave the steam the well's energy by the same fine mass at ambient,
floor(179.978). Equal temperatures make the two quotients nearly equal
(179.977 and 179.978); that they floor to the same integer is rounding
(neither is within 0.023 of 180), and the comment says both. The
remainder of the floors, 4, goes to the lowest live index, a water
particle. Passes on the scratch copy (`r2/scenario4_after.log`) and in
the gate.

### 2. `rest_trapped_gas_under_a_pool`: done

Mutants on the scratch copy (`r2/n1.diff` to `r2/n3.diff`, logs beside):
- n1, `GasPass._trap_closed`: `if false and field.kind[cell] ==
  GasField.KIND_CLOSED and _trap(...)` (the gas pass does not trap a
  closed cell's gas). FAILS: the runs stay alike (0 steps differing),
  the denied row is [1, 25, 0, ...] (no build from tick 2), counts
  [2, 16, 0], the well's gas [1048576, 1048576], figures [1048576,
  4801890, 0, 1048877, 1048576, 52428], gas particles [0, 0, 0].
- n3, `GasPass._trap`: the `spawn_requests.append` removed (the trap
  zeroes the gas and takes its energy but makes no bubble: the gas is
  dropped). FAILS: denied [1, 25, 16, 0, ...], counts [3, 15, 0], the
  well's gas [0, 0], figures [1048576, 4800508, 0, 1048576, 1048576,
  52428].
- n2, `GasDisplacement.run`: a no-exit blob's cell given distance 0 by
  any open neighbour outside the blob (`if not blob.has(nb):` for
  `if _is_exit(...)`, the "move the gas though there is no exit" half).
  PASSES, and is equivalent here: the target list of a distance-0 cell
  still asks `_is_exit`, so nothing moves (`r2/n2_probe*.log`: the same
  gas at ticks 0 to 2 with and without it). Moving the gas out of a
  no-exit blob takes two statements, so no single-statement change of
  that half was found; the trap half carries the break line.

The break line now reads: "Break: let the gas pass leave a closed cell's
gas untrapped (GasPass._trap_closed skips the trap): the air stays in the
well beside its water, no bubble is made, no build is made from tick 2
on and the well ends with water and gas ONE each (gas [1_048_576,
1_048_576])." The mutant's failing line is n1's above.

### 3. `pool_tail_waits_tick_after_tick`: done

The break line's second half is removed; it reads "Break: hand again only
the entries behind the count when the count is waiting_first (the tail is
dropped at tick 2)."

### 4. `tests/COVERAGE.md`: partly done, stopped on six tests

Only three of the nine tests are named in any row of `tests/COVERAGE.md`
(grep on every name; no other markdown under `tests/` or `docs/` has
rows for them):
- row "4.4 / liquids 7.4 (rulings R65 and R135)",
  `bound_sealed_cell_over_the_bound_keeps_the_books`: four ticks became
  37, with the size rule's walk and the derived stillness, the hash
  pinned at tick 0 and for ticks 33 to 36.
- row "4.3 / R2 (rulings R65 and R135)",
  `bound_dense_cell_shares_past_63_bits`: the sealed dense cell's 36
  ticks, its single SET_ENERGY, the walk and stillness, hashes at 0 and
  32 to 35.
- row "T2 / liquids 7.4" (the mirror law), which lists
  `scenario_4_bubble_to_atmosphere`: a clause for the 23 SET_ENERGY
  edits and the one on the bubble's cell.
No row names `rest_trapped_gas_under_a_pool`,
`rest_water_laid_on_mercury_three_ways`,
`rest_refused_portion_is_built_at_every_tick`,
`rest_carried_portion_is_built_until_it_enters`,
`rest_fifth_substance_three_ways` or `pool_tail_waits_tick_after_tick`.
The ruling says "rows only; no other row changes"; adding six rows (and
choosing their sections) is not bringing rows to the tests, so I added
none. A ruling is needed: add rows, and under which sections.

### 5. Energy books of cell 152 across tick 6's apply (measured, nothing changed)

Probe `r2/bubble_books.gd.txt`, log `r2/bubble_books.log`. "Before" is
the twin after the tick's substeps (the apply's input), "after" the twin
after `run_tick`; the world's figures are at the tick's hash point.
- Tick 6, cell 152: the world's energy 4_063_519, its liquid share
  4_063_449 (the air's 52_427 holds the other 70); the world's liquid
  portions water 887_541 and steam 131_072. The merge's energy for the
  cell 4_063_448: slot 0 water [887_541, 4_063_269], slot 1 steam
  (KIND_GAS) [131_072, 179]. The twin before: water 4_063_269, bubble
  179, sum 4_063_448. SET_ENERGY [1, 4_063_449]. After: water 4_063_270
  (particles 26 +3, 27 -1, 29 -1, the rest unchanged), bubble 179, sum
  4_063_449 = the share. Balanced at both points: before, the twin's
  sum equals the merge's; after, it equals the world's liquid share, and
  the world's energy is that share plus the air's 70.
- Tick 7, cell 152 (the bubble gone, credited to cell 136): the world's
  energy 4_616_647, share 4_616_577 (air 52_428 holds 70); the merge one
  slot, water [1_008_400, 4_616_575]; the twin before 4_616_575, no gas
  particle; SET_ENERGY [1, 4_616_577]; after 4_616_577. Balanced.
- So here the edit on a cell holding a bubble moved no energy between
  the liquid and the bubble: the whole +1 went to the water. That is
  the floor coinciding (item 1): `_set_energy` overwrites every
  particle's energy in the cell by fine mass, so a bubble at a
  temperature other than the cell's would have energy moved into or out
  of it by such an edit.

### Gate (main tree, round 2)

- Import: exit 0, no error or warning (`task-A7d-logs/r2_gate_import.log`).
- Unit suite through `tests/godot_safe.sh`: Total 1027, Passed 1026,
  Failed 1, `twin_lone_tracer_pool_rests` (expected); "no script error";
  no analyzer warning (`task-A7d-logs/r2_gate_unit.log`).
- Integration runner: Total 11, Passed 1, Failed 0, Skipped 10; "no
  script error" (`task-A7d-logs/r2_gate_integration.log`).

### Files changed in round 2

- `tests/unit/test_liquid_scenarios.gd`: `BUBBLE_SET_ENERGIES` (new),
  scenario 4's energy paragraph, its pinned list, the SET_ENERGY checks
  and the message.
- `tests/unit/test_liquid_bridge_rest.gd`: the trapped-gas break line.
- `tests/unit/test_liquid_pool.gd`: the pool tail's break line.
- `tests/COVERAGE.md`: three rows (item 4).

### Concerns (round 2)

- Six of the nine tests have no row in `tests/COVERAGE.md`; none added
  (item 4). A ruling is needed.
- The trapped-gas test catches the trap half of its clause (n1, n3) but
  no single-statement change of the "no way out, the gas stays" half
  (n2 is equivalent here); moving gas out of a no-exit blob takes two
  statements.
- `_set_energy` re-partitions a bubble's energy with the cell's liquid.
  In scenario 4 it lands on 179 again only because the floors match at
  equal temperature (item 5).

### Scratch and processes (round 2)

The scratch copy `a7d2` was removed. One background run (the first
scenario 4 run, which stopped at a debugger break because the runner
called the test with no argument) was stopped with TaskStop on its own
task id `bve0an5ka`. No other process was signalled, and no Godot
process is left running.
