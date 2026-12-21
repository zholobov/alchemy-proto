# Task A7, diagnosis 2: six tests whose sequence of events the laws moved, and three notes

Seat: diagnosis only. No file under `src/`, `tests/` or `docs/` was
edited; no git command that writes was run. Every copy lived under
`/private/tmp/claude-501/s/920716249564/scratchpad/a7diag2/`. Scripts and
logs are kept in `task-A7-diag2-logs/` beside this report (named below as
`logs/...`).

Trees: `wt` a copy of the working tree; `wti` the same with diag 1's
passive instrumentation (`task-A7-diag1-logs/instrumentation_wtb.diff`:
every store of a motion word logged with the stage that made it, the
Jacobi flips, and a counter beside each mend join, merge join and halve;
nothing changes a value). The snapshot trees are `git archive` exports:
`84ef44e` (HEAD), `65e9fc6`, `43c6e87`, `f2d2e90`, `1ef7c17`.

## 0. Each tree's own tests (measured)

Every tree's own copy of the tests of the items, through the wrapper
(`logs/runner.gd`, logs `logs/own_*_<tree>.log`, every run "no script
error"):

| test | 84ef44e | 65e9fc6 | 43c6e87 | f2d2e90 | 1ef7c17 | wt |
|---|---|---|---|---|---|---|
| rest_water_laid_on_mercury_three_ways | PASS | FAIL | FAIL | FAIL | FAIL | FAIL |
| rest_refused_portion_is_built_at_every_tick | PASS | FAIL | FAIL | FAIL | FAIL | FAIL |
| rest_carried_portion_is_built_until_it_enters | PASS | FAIL | FAIL | FAIL | FAIL | FAIL |
| rest_fifth_substance_three_ways | PASS | FAIL | FAIL | FAIL | FAIL | FAIL |
| pool_tail_waits_tick_after_tick | PASS | FAIL | FAIL | FAIL | FAIL | FAIL |
| scenario_4_bubble_to_atmosphere | PASS | FAIL | FAIL | FAIL | FAIL | FAIL |
| tick_light_pile_under_water_rises | PASS | FAIL | FAIL | FAIL | FAIL | PASS (re-pinned) |
| inputs_spigot_held_on_in_the_cauldron | PASS | FAIL | FAIL | FAIL | FAIL | PASS (re-pinned) |

So every test passes on HEAD on its old words (the brief's "confirm for
each"). The snapshot trees carry HEAD's test texts for these files, so
their FAILs are against HEAD's words; what each tree does is in the
items. For items 2 to 5 the failing figures are the same on every tree
from `65e9fc6` to the working tree, figure for figure; item 1's row
changes once more at `f2d2e90`, item 6's count at `43c6e87` and `f2d2e90`.

A copy of the working tree with the settle stage switched off (`wt_ns`:
the one line `LiqSettle.run(s, settle_flags, settle_tally)` in
`_run_substep` replaced by `pass`, `logs/wt_ns.diff`), the same tests
(`logs/ns_rest.log`, `logs/ns_scen.log`, `logs/ns_pool.log`, no script
error):

- `rest_refused_portion_is_built_at_every_tick`: **PASS** (denied `[1, 13, 4, 4, 4, 4, 4, 4]`, handed 262 144);
- `rest_carried_portion_is_built_until_it_enters`: **PASS** (`[3, 15, 6, 6, 6, 6, 6, 25, 25, 25]`);
- `rest_fifth_substance_three_ways`: **PASS** (`[1, 29, 29, 13, 13, 13]`, the five portions, the message);
- `scenario_4_bubble_to_atmosphere`: fails on its hash pin alone: **SET_ENERGY 0**, everything else as claimed;
- `pool_tail_waits_tick_after_tick`: the same failure as on the working tree (no substep runs in it);
- `rest_water_laid_on_mercury_three_ways`: another failure again (`[1, 9, 25, 16, 0 x 7, 1, 25, 16, 0 x 28]`: with neither the stage nor the density correction the water layer does not run out at all and rests at tick 14; peak 0).

So for items 2, 3, 4 and 6 the settle stage is the whole difference; for
item 5 it is not involved.

## Item 2. `rest_refused_portion_is_built_at_every_tick`

**Answer.** The walk at tick 0's apply halves the water (262 144, alone
in its cell: the split clause in force, `count < SPLIT_BELOW` and amount
above `SPAWN_AMOUNT_Q`; HEAD does the same), and in tick 1's substeps the
settle stage moves one half whole into the empty floor cell beside it,
(3, 6) = 51 (a horizontal move, S7 candidate 1, on the gravity term of
S6: the level law of 6.10). Cell 51 has slots, so from tick 1 that half
enters the world as liquid beside the cell's air, while the other half is
refused in cell 50 at every tick as before (hence handed 131 072). The
half in cell 51 is colder than the cell (the scene lays the water at
energy 1 000 000 for 262 144, under water's ambient 1 200 128), the heat
pass warms it at every tick, and the apply sends a SET_ENERGY on cell 51
at every tick: clause 4 (bit 8), the readback built anew behind that edit
(bit 1), the chunk marked by the heat pass (bit 16), with clause 3 (bit 4)
still true: 29. First tree: `65e9fc6`.

### Runs (measured)

`logs/d_rest.gd` (the test's own `_full_cell(FAST, false)`, ticked as
`run_alike` ticks the fast run), on `wti` and on HEAD; logs
`logs/d2_refused_wti.log`, `logs/d2_refused_head.log` (no script error):

```
wti  TICK 0: denied 1  | apply: mend 0 merge 0 split 1 | live 2  cell 50: [0: water 131072 e 500000], [1: water 131072 e 500000]
wti  TICK 1: denied 13 | substeps run 2, stores {LiqSettle:w0: 1}            cell 50: [1: 131072]  cell 51 (3,6): [0: 131072]
            sent SET_ENERGY cell 51 [513796], the merge's energy 500000; handed {water: 131072}
wti  TICK 2..7: denied 29 | no substep | SET_ENERGY cell 51 every tick: 525181, 535064, 543635, 551053, 557458, 562978
            world 51: [air 1068249 -> 974345, water 131072], energy 515002 -> 564183
HEAD TICK 0..7: denied 1, 13, then 4 x 6; both halves in cell 50 throughout; handed {water: 262144}; no edit sent
```

The one store of tick 1's substeps is the settle stage's store of
particle 0's `pos_x` (word 0): a whole move across the face, no share.
With the stage switched off (`wt_ns`) the test passes (section 0).

### Inferred

- The move is the law as the design writes it: in a horizontal pair of
  one class, cell a holding 262 144 and b nothing, moving a particle of
  131 072 lowers `grav2` (`262144^2` against `2 * 131072^2`), compression
  0 on both sides; 6.10's "a whole particle of amount `m` crosses from the
  fuller cell when `m < |F_a - F_b|`". Under the laws before the stage a
  drop at rest on a floor never moved sideways (no pressure on an `AIR`
  cell).
- The SET_ENERGY is the bridge's rule (`LiquidBridge._form_set_energy`,
  liquids 7.4 step 1: a cell's liquid share differing from the merge's
  energy) applied to a cell whose energy the heat pass changes: the cold
  water in an air cell beside the iron-laden cell 50. It would stop when
  the cell reaches equilibrium; within the 8 ticks it does not.
- Nothing here is outside a law's clause.

### (d) What the test pins, and the scene

It pins clause 3 alone: "Break: rest behind a build that logged" (the
mutant that drops clause 3 makes the fast run rest at a tick whose build
would have logged). On the tree, bit 4 is still set at every tick from 1,
but never alone: bits 1, 8 and 16 also deny, so the mutant that drops
clause 3 makes the same builds and the scene no longer tells it apart.
The scene loses its isolation because the refused water no longer stays
whole in one cell. The smallest change that keeps it whole: no open cell
beside cell 50 at its level. Run on a scratch copy of the working tree,
not made in the test (`logs/d_walled.gd`, the test's own `_full_cell` and
`run_alike`, with cells 49 and 51 made iron walls by the suite's own
`_wall_up` before the first tick; `logs/d_walled_refused.log`): the three
runs alike, denied `[1, 13, 4, 4, 4, 4, 4, 4]`, `[8, 0, 0]`, handed
{water: 262 144} and the two lines: every figure of the claim. (Laying
the water as one particle at or under `SPAWN_AMOUNT_Q` would also keep it
in place, by 6.10's lone particle, but changes the handed figure; not
run.)

## Item 3. `rest_carried_portion_is_built_until_it_enters`

**Answer.** The same scene as item 2 with escaped steam, and the same
mechanism: the split at tick 0, the settle stage's move of one half into
cell 51 at tick 1, and from then a SET_ENERGY on cell 51 at every tick.
So ticks 2 to 6 are denied 31 = 2 | 4 (the claim) | 1 | 8 | 16 (the
moved half's edit, the readback built anew behind it, the heat pass's
marks), and tick 7 is denied 25 = 1 | 8 | 16, which holds the claim that
neither clause 2 nor 3 denies tick 7. The rows [steam, water, carried]
are [131 072, 262 144, 0] as claimed. First tree: `65e9fc6`.

### Runs (measured)

`logs/d_rest.gd carried` on `wti` and HEAD (`logs/d3_carried_wti.log`,
`logs/d3_carried_head.log`, no script error): wti tick 0 split 1 at the
apply; tick 1 the substeps' one store `LiqSettle:w0`, cell 51 then holds
particle 0 (131 072); ticks 1 to 5 SET_ENERGY on cell 51 (513 796, 525 181,
535 064, 543 635, 551 053 against the merge's 500 000, 513 796, ...); after
`_free_two` tick 6 SET_ENERGY on cells 50 and 51, and from tick 7 on both
cells every tick. HEAD: denied `[3, 15, 6, 6, 6, 6, 6, 25, 25, 25]`, both
halves in cell 50, no edit before tick 6. With the stage off the test
passes (section 0).

### Inferred and (d)

The same as item 2: the move is the level law, the edits are the
bridge's SET_ENERGY rule on a cell the heat pass changes. The test pins
clause 2 ("Break: rest while a row is carried"): bit 2 is still set at
ticks 2 to 6, but not alone with bit 4, so the mutant that drops clause 2
no longer changes which builds are made. The change of scene of item 2 (cells 49 and 51 walled, run on a copy,
`logs/d_walled_carried.log`) gives back the claim: the three runs alike,
denied `[3, 15, 6, 6, 6, 6, 6, 25, 25, 25]`, steam 131 072 and water
262 144 in the world at the end, nothing carried.

## Item 4. `rest_fifth_substance_three_ways`

**Answer.** The five particles (sand, ash, water, gravel, mercury, 65 536
each) are stacked in one floor cell of the ring room with empty floor
cells beside it. In tick 1's substeps the settle stage moves four of them
whole into the neighbouring floor cells (four `pos_x` stores), and one
more at tick 2; the lighter keys go, the mercury, the densest, stays. The
sediment moved onto a dry floor is then rested by the handoff pass (the
apply sends REMOVEs of sand in cell 49 and gravel in 52 at tick 1, ash at
tick 2), the water stands alone in cell 50. From tick 1 the cell holds
two keys, so no merge holds a fifth and the message is never said; from
tick 2 it holds mercury alone. First tree: `65e9fc6`.

### Runs (measured)

`logs/d_rest.gd five` on `wti` (`logs/d4_five_wti.log`):

```
TICK 0: denied 1, "cell 51 holds a fifth substance", SET_ENERGY cell 51
TICK 1: denied 29 | substeps 2, stores {LiqSettle:w0: 4} | sent REMOVE cell 49 [sand], SET_ENERGY cell 50, REMOVE cell 52 [gravel]
        cell 50: [water 65536]  cell 51: [ash 65536, mercury 65536]
TICK 2: denied 25 | substeps 2, stores {LiqSettle:w0: 1} | sent REMOVE cell 52 [ash]
        cell 50: [water]  cell 51: [mercury]
TICK 3: 25, TICK 4: 16, TICK 5: 0 (rested); no message after tick 0
```

With the stage off the test passes (section 0).

### Inferred

- The moves are S7's whole moves valued by S6's gravity term: a
  particle of a lighter class lies over the denser ones in the stack
  (`b_k > 0`), and crossing into an empty cell at the same floor lowers
  its potential (and lifts nothing); the densest has `b = 0` and stays.
  This is 6.10's levelling with classes; no clause outside the laws.
- The rests are the handoff pass's sediment rest on a dry floor (the
  bridge's REMOVE), unchanged law.

### (d)

The test pins the overflow entry's place in the walk ("Break: enter an
overflow entry before the cell's slots, or not at all") and the bit
FIFTH stands on (13 from tick 3: said, stirred, built anew). On the tree
the fifth key exists only at tick 0's build; the message is said once
(tick 0's messages, which the test does not read: it reads the last
tick's), and from tick 1 there is no overflow entry, so the walk's
overflow path is exercised by one build only and the clause row is
another. The smallest change that keeps five keys in one cell: no open
cell at the stack's level beside it. Run on a copy, not made in the test
(`logs/d_walled.gd five`: cells 50 and 52 made iron walls by `_wall_up`;
`logs/d_walled_five.log`): the three runs alike, denied
`[1, 29, 29, 13, 13, 13]` (FIFTH), the five portions
`[2, 65536, 3, 65536, 4, 65536, 7, 65536, 8, 65536]` and the fifth key's
line in the last tick's messages (the [density, carrier mass] figure was
not read by this driver).

## Item 5. `pool_tail_waits_tick_after_tick`

**Answer.** No substep runs in this test; everything happens in the
boundary walk. The scene lays 256 particles of `DROP` = 2 000 q, every one
a sliver (under `SIZE_MIN_Q` = 16 384). At tick 0's apply the size rule's
mend (design 6.11, `LiqMergeSplit._mend`) joins every sliver of a cell to
its partners, 240 joins, one particle left per cell: 240 slots free. So
at tick 1 every waiting entry is sure of a slot and taken, and from then
each paint is taken in its own tick (and mended into cell 0's particle).
The merge above `MERGE_ABOVE` that the test's words rely on (one pair of
cell 0's seventeen a tick) never acts: the mend has already left cell 0
one particle. First tree: `65e9fc6` (the size rule at every apply).

### Runs (measured)

`logs/d_pool.gd` (the test's `_open_tick`, `_lay` and paint events with
the particles' amount and the paints as arguments, `L.tick_booked`, the
test's row), on `wti` (counts of mend joins, merge joins and halves per
apply) and HEAD:

```
wti, drop 2000 (the test): logs/d5_pool_wti_2000.log
TICK 0 row [512000, 11000, [[0, 4000], [15, 7000]], 0, 0, 0] | apply: mend 240 merge 0 split 0 | live 16 free 240
TICK 1 row [512000, 15001, [], 0, 0, 1]                      | mend 3   | live 16 free 240
TICK 2 row [527001, 4002, [], 0, 3, 0]                        | mend 1
... TICK 5 row [539010, 0, [], 0, 1, 0]; books []
HEAD, drop 2000: logs/d5_pool_head_2000.log: the test's eight rows exactly, live 255 free 1 at every apply from tick 0 to 5
```

### The earlier seat's proposal, run (measured)

The same driver on `wti`, the particles laid at `SIZE_MIN_Q` = 16 384
(`logs/d5_pool_wti_16384.log`) and, second, the paints raised to 16 384 +
k as well (`logs/d5_pool_wti_16384_big.log`):

```
drop 16384, paints 4000 + k and 7000 (the proposal as worded):
TICK 0 [4194304, 11000, [[0, 4000], [15, 7000]], 0, 0, 0]   | merge 1        | live 255 free 1
TICK 1 [4194304, 15001, [[0, 4001], [15, 7000]], 1, 0, 1]   | mend 1         | live 255 free 1
TICK 2 [4198304, 15003, [[0, 4002], [15, 7000]], 1, 1, 1]   | mend 1
TICK 3 [4202305, 15005, [[0, 4003], [15, 7000]], 1, 1, 1]   | mend 1
TICK 4 [4206307, 15007, [[0, 4004], [15, 7000]], 1, 1, 1]   | mend 1
TICK 5 [4210310, 11004, [[15, 7000]], 1, 1, 1]               | mend 1
TICK 6 [4214314, 7000, [], 0, 1, 1]                          | mend 1
TICK 7 [4221314, 0, [], 0, 1, 0]; books []
drop 16384, paints 16384 + k and 16384:
TICK 0..7: the same shape, | merge 1 | at every apply from tick 0 to 5, live 256 free 0 from tick 6; books []
```

So yes: with the particles at `SIZE_MIN_Q` the tail waits tick after tick
and is taken one entry a tick through tick 6, the rows having the test's
shape exactly (the world's water offset by 256 x 16 384 - 512 000 =
3 682 304, the handed, waiting, `waiting_first`, `spawns_taken` and
message columns equal to the test's). But as worded (paints of 4 000 + k,
slivers themselves) the slot of each tick from tick 1 is freed by the
**mend** joining the spawned sliver into a cell-0 particle at its own
boundary, not by "every apply's merge joins one pair of cell 0's
seventeen" (the merge acts once, at tick 0). With the paints at 16 384 + k
the mechanism is the test's words: the merge joins one pair at every apply
from tick 0 to 5.

### Inferred and (d)

The test pins the canonical order of the waiting tail ("Break: hand again
only the entries behind the count when the count is waiting_first, or let
a newer request overtake the count"). On the tree no entry waits past
tick 1, so neither break is exercised. The mend is the size rule as
6.11 writes it (a sliver joins a partner of its key in its cell, whatever
the count); nothing outside a clause. The change of scene: particles laid
at `SIZE_MIN_Q` or above (both runs above); to keep the test's words
about the merge, the paints at `SIZE_MIN_Q` or above as well.

## Item 6. `scenario_4_bubble_to_atmosphere`

**Answer.** The edits are the bridge's own SET_ENERGY rule acting on
cells the settle stage made mixed. When the bubble is painted into the
full well, the well holds a cell of water and an eighth of steam, a cell
over a cell; in tick 4's substeps the settle stage relieves it by S6's
compression term: a water particle of the well moves up whole into
(8, 9), floor-row particles move up into the air row over the pool, row
8, and shares spread that water along row 8 and level row 9 (178 + 4
stores of the stage in that tick alone). From then the pool's top cells
are mixed: row 8's cells (7 to 10, 8) hold films of water (33 000 to
39 000 q) beside their air, and row 9's cells hold a little under a cell
of water and, the build leaving them room, the world's gas up to its
capacity (52 427). For a cell that holds liquid and gas the apply's
figure is the liquid's floored share of the cell's energy
(`CellWorld.liquid_energy_share`), which differs from the merge's energy
by 1 to 6 quanta, so `LiquidBridge._form_set_energy` (liquids 7.4 step 1,
7.3) sends an edit on it. No edit comes from a mend or a split (none at
any apply of ticks 3 to 9) and none from the bubble itself. Every one is
an edit the rule requires; none is one it should not make. First tree:
`65e9fc6` (20 edits; 22 on `43c6e87`, 23 from `f2d2e90`).

### Runs (measured)

`logs/d_bubble.gd` (the test's `calm_pool(16)` and paint, ticked as the
test ticks; for each SET_ENERGY sent, its cell, figure, the merge's
energy, the world's portions there and the twin's particles after the
apply; the settle stage's stores of the substeps before each tick), on
`wti` (`logs/d6_bubble_wti.log`), `65e9fc6` and HEAD
(`logs/d6_bubble_65e9fc6.log`, `logs/d6_bubble_head.log`):

```
wti TICK 4: settle stores: particle 56 (the well's) pos_y 671744 -> 638975 (into (8, 9)); 17, 24, 33, 41 pos_y 606208 -> 573439
            (row 9 into row 8); then amount stores (shares) on the floor row and on 17, 24, 33, 41; apply: mend 0 merge 0 split 0
  SET_ENERGY cell 135 (7,8) figure 177749, merge 177754 (-5); world [air 1009726, water 38826]; twin [17: water 38826]
  SET_ENERGY cell 136 (8,8)  -5; 137 (9,8) -4; 138 (10,8) -4      (films beside air)
  SET_ENERGY cell 149 (5,9) figure 4778351, merge 4778353 (-2); world [water 1043736, air 52428]
  SET_ENERGY cells 150 to 155 (6..11, 9): -2, -1, -2, -2, -2, -2    (a little under a cell, with air)
TICK 5: none.  TICK 6: cells 135, 136, 152, 153, 154, 168 (the well, [water 917504, air 131072]).
TICK 7: cells 135, 136, 138, 151, 152, 154.   (ticks 3 to 7: 23 in all)
65e9fc6: the same cells and figures at tick 4; HEAD: no SET_ENERGY at any tick.
```

The edit of tick 6 on cell 152 falls on the bubble's cell: the twin's
SET_ENERGY partitions the figure among all the cell's particles by fine
thermal mass (`LiqApply._set_energy`), the steam's share among them, and
the steam's word came out 179 again (the twin after the apply:
`[64, steam, 131072, 179]`); its credit at tick 7 is
`[7, 136, steam, 131072, 179]` as claimed.

With the settle stage off (`wt_ns`) the test counts SET_ENERGY 0 and fails
on its hash pin alone (section 0).

### Inferred

- The lift is the compression term of S6 (an excess passes toward the
  lower pressure, up under an open surface), the shares S10 and the level
  law: the design's own derivation of how a cell over a cell is relieved
  now that stage 7's correction is gone (6.1). Under HEAD the bubble rose
  through cells that stayed exactly full of water, every cell of the
  column "alone" (liquid only), whose figure is the cell's whole energy,
  equal to the merge's: the test's derivation.
- The differences are the floor of the share (`energy_share`: the
  liquid's fine mass over the cell's) and whatever the heat pass moved
  between the cell's air and water; this run did not separate the two.
  Both are cell-world laws the rule reads; the rule sends the edit
  wherever the figure differs, which is what keeps the books exact (they
  hold at all 34 points).
- The bubble keeping 179 through the edit of tick 6 is the partition's
  rounding, not a guarantee: a SET_ENERGY on the bubble's cell re-forms
  its energy from the figure. That it came out 179 was measured once.

### (d)

The test pins the bubble's path and that it carries the trap's energy to
the surface unchanged ("Break: trap the steam without its energy share,
convert the bubble under the surface, or drop the escaped entry's energy
at the credit"). All three still hold on the tree (the paint's log, the
trap, the cells, the carried figures, the credit, the end, the books).
Only the derived "no SET_ENERGY" is gone, because its premise (the pool's
cells stay full and liquid-only while the bubble passes) no longer holds:
the bubble's volume now displaces water up into the air row. No change of
scene keeps a full pool full when an eighth of steam is added to it; the
claim is a derivation from the laws before the stage.

## Item 1. `rest_water_laid_on_mercury_three_ways`

**Answer.** On the tree the water never enters a cell that holds
mercury: no stage stores a water particle's position into a mercury cell
in any substep of the 42 ticks, so no cell holds two liquids at any hash
point. Under HEAD the run-out over the mercury was carried by the grid:
stage 14 (advection with the projected field) took water particles a few
hundred quanta down across the face into full mercury cells 44 times, and
stage 13b's Archimedes push on liquids lifted them back; three such cells
stood at tick 32's hash point. On the tree the run-out is the settle
stage's: shares (amount stores, about 240 a tick) level the uneven layer
on top of the mercury from tick 11 to 22, with a little advection in
ticks 11 to 14; the solver's last substeps are in tick 23. Then three
ticks of SET_ENERGY edits of 1 to 3 quanta on row 8's water cells (cells
of water beside air, as in item 6) deny 25, clause 5 alone denies ticks
27 to 35 (the world's gas still moving beside the liquid), and from tick
36 the build is the identity: no build, so the test's "a build at every
other tick" and "16 alone from tick 38" fail. First tree: `65e9fc6`
(row `..., 25 x 17, 16 x 4, 25, 25, 16, 16, 0 x 5`, `[30, 12, 0]`); from
`f2d2e90` (S21, S22, S24) the row the A7b seat saw,
`[1, 9, 25, 16, 0 x 7, 1, 25 x 15, 16 x 9, 0 x 6]`, `[29, 13, 0]`.

### Runs (measured)

1. Tick by tick, `logs/d_rest.gd mercury` on `wti` and HEAD
   (`logs/d1_merc_wti.log`, `logs/d1_merc_head.log`). Per tick: denied,
   substeps run before the tick, cells with two liquids' portions (the
   test's `_two_keyed`):

```
HEAD: t11..t37 builds made, 12 substeps a tick to tick 36, 7 at 37, none from 38; denied 16 from 38 to 41;
      two-liquid cells: 1 at t16, 1 at t22, 1 at t30, 2 at t31, 3 at t32, else 0
wti : t11 d1, t12..t26 d25, t27..t35 d16, t36..t41 d0 (rested); substeps 12 a tick t11..t22, 10 at t23, none from t24;
      two-liquid cells 0 at every tick
wti stores by stage: t11..t14 settle shares (178 to 240 amount stores), advection 9 to 36; t15..t22 settle shares alone
      (240, 236, 224, 204, 124 ...), t23 none; splits at the applies of t11..t13 (18, 6, 2)
wti sent: t23 SET_ENERGY on cells 131, 132, 135, 137, 139, 140, 141 (row 8) of -2..+4 quanta; t24 five; t25 three; t26 none
```

2. Substep by substep, `logs/d_mix.gd` (every store of a water particle's
   position word that lands it in a cell holding mercury, with the stage
   that made it; every cell with water and mercury at a substep's end), on
   `wti` and on an instrumented HEAD (`t_84i`, diag 1's `instrument.py`):
   `logs/d1_mix2_wti.log`: **0 dips, 0 mixed (cell, substep) pairs** in 42
   ticks; `logs/d1_mix2_head.log`: 44 dips, 86 mixed pairs, e.g.

```
DIP tick 14 substep 3: ["LiqAdvect", 62, y 589672 -> 589848, cell 154, mercury there 1048576]
MIXED tick 16 substep 1 cell 154: water [47, 68], stores LiqG2p vel_y 2422 -> 1684, LiqBuoyancy vel_y 1684 -> -1349, LiqAdvect y 591233 -> 591122
MIXED tick 21 substep 7 cell 139 (11,8): four water particles in a cell of row 8 that holds mercury (mercury lifted at the pool's edge)
```

3. With the settle stage off (`wt_ns`): peak 0 too, but the water does not
   run out at all (rests at tick 14), so that run separates nothing.

### Inferred

- The two-liquid cells of HEAD were a transient of HEAD's flow (the
  field pushing water across a face into a full denser cell, 13b pushing
  it out) and of mercury displaced up at the edge. Under the laws in
  force the water is moved over a full mercury cell by the stage alone,
  which moves a particle down only where it fits (S16) and never sorts
  water under mercury (its gravity term rises), and 13b no longer acts on
  liquids (6.1). Which of the package's changes of `65e9fc6` keeps the
  grid's field from carrying water across the face (the correction's
  removal, 13b on gas alone, the fit test, or the field simply staying
  at rest while the stage levels) I did not isolate: I measured only that
  no stage makes such a store.
- The tail of the row is the cell world's: the clause-5-alone ticks are
  the world's gas moving beside the liquid, as at HEAD, ending at tick 35
  instead of outlasting the run.
- Nothing seen here is outside a law's clause.

### (d)

The test pins the walks through two liquids ("Break: drop or enter a
cell's second liquid portion otherwise than its first") and, by replay,
when the build rests. The paints, the run-out and the rest are still
exercised three ways alike, and clause 5 alone still denies a run of
ticks (27 to 35); but no cell ever holds a second liquid's portion, so the
break is no longer exercised. The smallest change of scene that gives it
back: the floor row's mercury at half a cell, so that the water layer
fills the upper half of the same cells. Run on a copy, not made
(`logs/d_merc_var.gd`, the test's `run_alike` and its note, the floor
cells' mercury at 4 eighths, the well's whole; `logs/d1_mercvar_wti_4.log`):
the three runs alike at every point, **7 cells holding two liquids from
tick 11 to the end**, denied `[1, 9, 25, 16, 0 x 7, 1, 25 x 17, 16, 0 x 12]`,
`[23, 19, 0]`. (The same driver at 8 eighths reproduces the test's row on
the tree, `logs/d1_mercvar_wti_8.log`, which checks the driver.)

## Note 7. `scenario_2_water_poured_on_mercury` (`test_liquid_settle_scenes.gd`, untracked, the working tree only): the stream particle that leaves by the sky

**Answer.** The particle that leaves is a stream particle (43 691 q,
index 42) that fell from the nozzle at up to 173 644 POS_ONE a tick,
went **through** the mercury by advection into the well's bottom cell
(8, 10), and was then thrown back up by **stage 12, the grid-to-particle
transfer (G2P)**: from tick 10 to tick 12 substep 7 every store of its
`vel_y` is G2P's, from +15 661 to −187 845, the largest upward speed
of the run, in cells (8, 10), (8, 9) and (8, 7). From tick 12 substep 8
it is in free flight (advection's gravity alone, +3 276 a substep),
reaches the sky row (8, 0) at tick 16 substep 10, and tick 17's build
books it gone by the sky (R76). The first tree on which any particle
leaves is **`1ef7c17`** (+S25); on `43c6e87` a particle reaches row 1 and
falls back; on `84ef44e`, `65e9fc6` and `f2d2e90` none passes row 2.

### Runs (measured)

Driver `logs/d_pour.gd`: `SettlingScenes.build("a1")` (the scene's
builder in every tree: the mercury floor of `_floor(t, MERCURY, ONE)` and
the spigot at (8, 2), aimed down at 65 536, on at tick 3, off at tick
13), ticked as `tick_run` does (`run_tick`, then the tick's substeps one
by one); it prints the water the bridge books as gone by the sky, and
each water particle above row 2 (or one named, or one moving up faster
than 20 000) after each substep, with the stage tag of every store of
its position and velocity (diag 1's instrumentation, on `wti` only).

114 ticks on every tree (`logs/d7_pour114_<tree>.log`, no script error):

| tree | water gone by the sky | particle-substeps in rows 0 and 1 |
|---|---|---|
| 84ef44e | 0 | 0 |
| 65e9fc6 | 0 | 0 |
| 43c6e87 | 0 | 10 (particle 72, tick 16 sub 6 to tick 17 sub 3, in (8, 1), turns at y 127 650 and falls) |
| f2d2e90 | 0 | 0 |
| 1ef7c17 | 43 691 at tick 17 (energy 200 032) | 49 |
| wti (working tree) | 43 691 at tick 17 (energy 200 032) | 49 |

`1ef7c17` and the working tree give the same lines. The largest upward
speed of any water particle per tick (`logs/d7_up_f2d2e90.log`,
`logs/d7_up_1ef7c17.log`, `logs/d7_pour3_wti.log`): `f2d2e90` −71 226,
−71 836, −116 847, −155 112, −163 165, −117 657 at ticks 7 to 12;
`1ef7c17` −50 356, −67 590, −121 682, −153 539, −171 950, **−188 099** at
ticks 7 to 12.

Particle 42 on the working tree (`logs/d7_follow42_wti.log`,
`logs/d7_pour2_wti.log`; every store tagged):
- ticks 4 to 6: falling in column 8 under advection alone (vel_y +75 364 at
  tick 4 to +173 644 at tick 6 sub 6);
- tick 7: enters (8, 8) and (8, 9), the mercury's top row; G2P cuts vel_y
  to +49 888 (sub 6), +10 127 (tick 8 sub 0); advection still carries it
  down: (8, 10) at tick 8 sub 6, y 712 255 at tick 10 sub 0 (0.87 of the
  way down the well's bottom cell); no `LiqSettle` store at any substep;
- ticks 10 to 12: G2P alone turns and drives it up: vel_y −4 934 (tick 10
  sub 0), −51 634 (tick 11 sub 0), −100 323 (tick 11 sub 11), −132 124
  (tick 12 sub 0), −187 845 (tick 12 sub 7, cell (8, 7));
- tick 12 sub 8 to tick 16: only `LiqAdvect` stores, vel_y rising by
  3 276 a substep (−184 569, ..., −20 769 at tick 16 sub 10, in (8, 0));
- tick 17: the build books 43 691 of water gone by the sky.

### Inferred

- The throw is the pressure solve's doing, carried to the particle by
  G2P: a water particle inside mercury, a fluid of 13.5 times its
  density, is pushed up by the variable-density pressure gradient
  (stage 13b is off for liquids since the settling design, so nothing else
  does it; the settle stage made no store on it). The clause is the
  liquids design's pressure projection with `inv_rho` per face (6.1 stages
  8 to 12), with S24 and S25 of amendment 1 setting the face densities. It
  is traceable to those clauses; there is no drag law that would cap a
  light particle's rise through a dense liquid.
- Why `1ef7c17` first: the per-tick top speeds part from `f2d2e90`'s at
  tick 7 and are larger from tick 11 (−171 950 against −163 165, then
  −188 099 against −117 657); S25 (stratified slab density) is the one
  change between the two trees. I did not isolate which face of S25's
  slab gives the extra speed.
- The entry is the other half: advection carried a particle falling at
  2.6 cells a tick through a cell of mercury into the cell below it. The
  settle stage's fit test does not bound advection, and nothing in the
  laws stops a fast particle entering a denser liquid's cells; the same
  scene with the stream off (item 1's laid layer) puts no water into
  mercury at all on the working tree.

## Note 8. `tick_light_pile_under_water_rises`: the 64 512 q of ash powder under water in the well (4, 6)

**Answer.** The **powder pass's diagonal phase** moves it, at tick 2: the
ash that rested as powder on the left ledge (3, 5) at tick 1 (handoff
rest, RISE_RESTS' first row) rolls down-right into the well cell (4, 6),
whose cell below is the floor, exactly the room the cell then had,
1 048 576 − (262 144 ash afloat + 721 920 water) = **64 512**. Ash is not
denser than water, so it stays powder there ("a cell like any other", the
powder pass's rule, R55 and R63), and the cell is settled from tick 3. By
the laws it is at rest: the lift (R62) asks only the cell **above**,
(4, 5), and that cell's liquid never counts (its water is 66 560 at tick
2, under LIQ_MIN_Q, then 4 104, then 0), and no law lets a cell's own
liquid lift the powder in it. First tree: **`65e9fc6`**; HEAD has no
powder at all at the end.

### Runs (measured)

Driver `logs/d_pile.gd` with two spies that subclass the passes and
print the cells around the well before and after `PowderPass.run` and
`HandoffPass.run` (`logs/spy_powder.gd`, `logs/spy_handoff.gd`); the
scene is the test's `_rise_scene`, ticked as `_watch` does. Working tree
(`logs/d8_pile_wt.log`):

- tick 0: the handoff lifts the whole pile (request `[44, ash, 2, ONE]`);
- tick 1: handoff rest: 524 288 of ash at rest in (3, 5) goes to powder;
- **tick 2, powder pass**: before, (3, 5) `ashP 524 288`, (4, 6) `ashL
  262 144, watL 721 920`; after, (3, 5) `ashP 459 776`, (4, 6) `ashL
  262 144, watL 721 920, ashP 64 512`;
- tick 3: the twin's readback fills (4, 6) with liquid to ONE beside the
  powder: `ashP 64 512, ashL 289 785, watL 758 791`, a room-taking sum of
  1 113 088 = ONE + 64 512; the powder pass marks (4, 6) settled;
- tick 5 on: (4, 6) `ashP 64 512, ashL 41 413, watL 1 007 163`
  (again ONE + 64 512), (4, 5) `ashL 93 372` and no water; nothing changes
  through tick 15. This is RISE_END's row for (4, 6).

Per tree, 32 ticks (`logs/d8_pile_<tree>.log`): on `84ef44e` the powder
pass changes nothing after tick 0 and at tick 31 the well holds `ashL
524 288, watL 524 288` and no powder. On `65e9fc6`, `43c6e87`, `f2d2e90`
and `1ef7c17` the same tick-2 move, the same 64 512 (the room is the same
on all four), and the powder stays in (4, 6) settled to tick 31; the
afloat ash and the water beside it differ by tree.

### Inferred

- The move is traceable: core 6.1's diagonal roll with the room rule, and
  the powder pass's "a powder no denser stays powder, the cell being to it
  a cell like any other (its room, else the full-cell rule)".
- At rest by the laws: the handoff pass's lift (R62) is offered by the
  neighbour above alone, and a neighbour counts only with carrier_amount
  at least LIQ_MIN_Q (R57); (4, 5) never has that after tick 1. Erosion
  needs a counting neighbour too. The design's S11 (the dead band, no
  share under SHARE_MIN_Q) is the settle stage's and does not bear on
  powder, which the twin does not hold.
- Not traceable to a clause: a light powder lying **under** the liquid of
  its own cell, which by the draft law (R56: "a liquid floats only what
  it can carry"; the cell's 1 007 163 of water carries it many times over)
  would float, is left where it is because R62 reads the cell above only.
  The laws as written allow it; I found no clause that says a cell's own
  liquid should lift it, nor one that says it should not.
- Also not traced to a clause: the cell holds ONE + 64 512 of room-taking
  matter at every hash point from tick 3. The powder is under
  POWDER_SOLID_Q, so the mask leaves the cell open and the twin fills it
  to ONE of liquid without knowing of the powder (the bridge's mask rule,
  `_form_mask`). No law bounds a cell's fill (R65's item), so it is
  allowed, but it is not a rest a law chose.

### (d)

The test's words (re-pinned in the working tree) already say this end:
"64_512 that the powder pass slid from the left ledge into the well, where
it lies under the water". Its Break lines are about the lift from above,
the cell below lifting in place of the cell above, and resting a floating
portion; the tree still does each thing they pin.

## Note 9. `inputs_spigot_held_on_in_the_cauldron`: what cut the spigot at tick 25 on HEAD, and why it is never cut now

**Answer.** On HEAD the cut is **R74's room clause** in
`CellTick._spigot_of_tick`, `max(0, min(rate_q, world.room(nozzle) -
_requested(nozzle)))`: at tick 25's hash point the nozzle cell (4, 2)
holds **1 247 888** of water, so `world.room` is 0 (the pool room was
615 slots, not the bound). It filled from **below**: at tick 24's end
nine particles of 95 948 to 126 883 q are in it moving **up** (vel_y
−11 998 to −21 061), out of a column heaped over a cell (cell (4, 3) at
1 594 852 at tick 22, the test's old peak), while the vessel held 16.0
cells of its twenty. From **`65e9fc6`** no cell holds more than 1.18
cells (1 180 244, (2, 3), tick 22, in the first 30 ticks; 1 077 475 on the
working tree over 72), the nozzle cell stays under ONE at every hash
point, and the room never reaches 0 (its least on the working tree
over 72 ticks is 313, at tick 69).

### Runs (measured)

Driver `logs/d_spigot.gd`: the test's `_held_on(RATE_WORD_MAX, ...)` run,
printing at each hash point the rate handed, `_room_left(20)`,
`world.room(20)`, `bridge.pool_room()`, the running total and the
room-taking fill of the cells x 1 to 6 of rows 1 to 6; and the twin's
particles in the nozzle cell after the substeps of named ticks.

- `84ef44e` (`logs/d9_spigot_84ef44e.log`): handed = room_left = world.room
  at every tick; the step through tick 16, 616 809 at 17; 20 846 at 23,
  116 318 at 24, **0 at 25, 26, 27**, 160 985 at 28, 0 at 29. Nozzle cell
  fill at tick 25 1 247 888, at 26 1 299 733; (4, 3) at 22 1 594 852, (2, 3)
  1 382 802 at 16. The nozzle cell's particles after tick 24's substeps:
  19, of which 172, 174 to 177, 179 to 182 (95 948 to 126 883 q) have
  vel_y −11 998 to −21 061; after tick 25's, 12, near still. Pool room
  615 to 630 throughout. Books ok.
- `65e9fc6` (`logs/d9_spigot_65e9fc6.log`, 30 ticks): the step through
  tick 11, 616 821 at 12; from tick 22 small figures, never 0 (226 804,
  531 786, 162 167, 38 782, 55 661, 11 205, 128 796, 33 770 at ticks 22 to
  29); the largest fill 1 180 244 in (2, 3) at tick 22; the nozzle cell's
  largest fill at a hash point 1 009 794 (tick 25).
- Working tree (`logs/d9_spigot_wt.log`, 72 ticks): total 16 813 865, the
  test's figure; no 0; least figures 313 (tick 69), 1 912 (48), 2 088
  (30), 2 650 (42).
- The settle stage switched off on the working tree (`wt_ns`,
  `logs/d9_spigot_wt_ns.log`, 30 ticks): no 0 either, but with neither the
  stage nor stage 7's correction the column heaps far more (cell (4, 3) at
  2 726 065 at tick 22, (2, 3) at 2 434 889) and the run delivers
  19 527 478 by tick 29. That copy is not HEAD and gives no clean
  counterfactual.

### Inferred

- HEAD's cut traces to R74 (the spigot delivers into room) with the room
  taken by water pushed **up** into the nozzle cell from an over-full
  column below. No law bounds a cell's fill (R65's item), and under HEAD's
  laws (stage 7's density correction, 13b's push) the stream's column
  heaped to 1.5 cells while the side cells were not full.
- From `65e9fc6` the settle stage's compression term (S6: compression
  first) moves particles out of over-full cells, so the pool levels near
  a cell per cell and nothing pushes the nozzle cell over ONE. I showed
  this by the fills, not by a clean switch: the one switch I ran (`wt_ns`)
  also lacks stage 7 and heaps more, and also never cuts the spigot, so
  the absence of a cut is not by itself the settle stage's.
- The spigot is now never cut because its nozzle cell is never full at a
  hash point; the figures handed from tick 20 are small (tens of
  thousands) because the nozzle cell stays nearly full of the stream's
  own water, which leaves it slowly. Traceable to R74 and S6 as above;
  nothing found that is not.

## What was not established

- Item 1: which change of the `65e9fc6` package stops the field carrying
  water across the water/mercury face (the dips go from 44 to 0).
- Note 7: which face or term of S25 gives the larger upward speed in the
  mercury on `1ef7c17`.
- Note 9: a clean counterfactual for the settle stage alone (a copy of
  HEAD with the stage added and stage 7 kept was not built).

## Scratch, logs and processes

- Scripts, the `wt_ns` diff and every log named above are in
  `task-A7-diag2-logs/`. Runs that the wrapper called INVALID were rerun
  and are not used (`d2_refused_wti` first run: the tree was not imported;
  `d1_mix2` first run: a parse error in my driver).
- Every Godot run went through `tests/godot_safe.sh` with a time limit; at
  most two at once; none is left running.
- The scratch directory was removed at the end.
- Processes stopped: none.
