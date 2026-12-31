# The sand marks spike: per-cell marks for the powder pass, built and measured

Run on 2026-12-31 from 01:37 by one measuring seat, in the scratch folder
`/private/tmp/claude-501/s/920716249564/scratchpad/sand-marks-spike/` (below, `S/`).
Nothing in the repository was written. Every Godot run was under `timeout` or the
wrapper's limit with stdin from `/dev/null`; every `-d` run went through the
scratch tree's `tests/godot_safe.sh`; no process was signalled.

**This machine was shared with other agents' Godot runs throughout (one-minute
load 4 to 14).** Every timing below is indicative; each table gives the load and
the spread, and says which differences exceed the spread.

## 0. The answer in short

- **What was built.** Two forms of one idea, each result-identical:
  - **the split form** (`S/diffs/cell-marks.diff`, tree `S/tree-cand`): `ChunkSleep.mark_cell(cell)` also sets a per-cell byte; a new `ChunkSleep.mark_gas_or_energy(cell)` marks the chunk only; the 22 call sites of the gas and heat writers (which write only gas-owned slots, energy and the rise carry) call the new one; the powder pass keeps a per-cell verdict "no powder portion of this cell can move toward any of its three targets" and passes such a cell by;
  - **the first form** (`S/diffs/cell-marks-v1.diff`, tree `S/tree-cand1`): the same, with every writer still calling `mark_cell` (no call site changed).
- **Identity.** Both forms: the sixteen state hashes equal `h_base.txt`, the gas probe's and the sand block probe's `stroke` and `pour` lines equal the base's with timings out, and the unit suite passes with 0 WARNING lines (section 4). Verifying runs (each cell passed by is walked again as before) found no wrong verdict in 35.4 million cells passed by, over nine scenes and both forms.
- **What it saves** (section 5; load 4 to 13, figures indicative): the awake 12-row block's tick 12.55 to 10.87 ms in the split form (paired median -2.34 ms, -18.6 %, lower in 7 of 8 rounds), its powder pass 4.01 to 2.07 ms (-52 %, 8 of 8); the awake 30-row block's tick 32.9 to 26.4 ms (-18 %, 3 of 3), its powder pass 12.7 to 4.8 ms (-62 %, 3 of 3). The first form saves about half of that at 12 rows (tick -10 %, powder -30 %) and a third at 30 (powder -23 %, tick within the noise).
- **What it costs** (section 5): the moving tick 25.67 against 25.61 ms (paired median +0.07 ms, +0.3 %, lower in 3 of 8 rounds: no difference the noise lets me see; in-process A/B +0.3 %); `layered_moving`, `rest` and the idle pool likewise within the noise. Two bytes a cell; about 110 lines of code; one more `# In place:` line.
- **Do writers owe anything new?** For the first form, no: every writer of a word the verdict reads already calls `mark_cell` with that exact cell (section 3), so the per-cell mark is taken inside `mark_cell`; the only tightening is in the wording of the existing duty, from "marks its cell's chunk" to "marks its cell". But the first form loses about half the saving at 12 rows and two thirds at 30, in the very scene it is for, because the gas writers' marks (about 530 cells a tick in the awake 12-row block, 1 807 in the 30-row one) clear the pile's verdicts at every tick's first substep. The split form keeps the saving and puts one new duty on the 22 gas and heat call sites: they may use the lighter mark only after writing gas, energy or the rise carry alone.
- **A forgotten mark is silent today** (section 6): with the bridge's build marking its cells' chunks only, all sixteen hashes, every probe line and all 1158 unit tests stayed green; a new differential scene (ash floating on the moving pool) catches it at tick 7.

**Verdict** (section 9): build the split form as a rule with a switch, a count, a soak scene and a differential with a mutation per writer, plus a static guard on the 22 lighter-mark sites; the owner is asked to accept the stricter reading of the marking duty and the new duty on the gas and heat writers, both silent to today's tests when broken.

## 1. What the candidate is

### The base

`S/tree-base` is `git archive 0a534e6` with spike 3's `combined.diff` applied as it stood (it applied with no context adjusted: since spike 3 `src/` changed only in `gas_field.gd` and `liquid_bridge.gd`, which the diff does not touch) and L1 taken out by hand (its switch `links_in_place`, its call in `_list_links` and its function `_list_pile_links`; L1 lived in `gas_pass.gd` alone and separated cleanly). The base's diff against the head is `S/diffs/base-eight.diff` (P8, S1, H2, P6, A3, G2, H1, P9; 208 lines added, 10 removed, five files of `src/cells`).

Base against the head (`S/logs/check-tree-base.out`):
- the sixteen hash lines equal `tests/perf/passes/spike-1/hashes/h_base.txt` (`cmp`, `S/logs/h_tree-base.txt`);
- the gas probe's, the `stroke`'s and the `pour`'s lines with the timings out are byte-equal to spike 3's start tree's (`check-start-*.norm` in spike 3's `logs.tar.xz`), so equal to the merged code's;
- unit suite: `Total: 1154  Passed: 1154  Failed: 0`, 0 WARNING, 0 SCRIPT ERROR, "godot_safe: no script error (Godot's exit status 0)" (`S/logs/check-tree-base-unit.log`).

### The data

Two `PackedByteArray`s of one byte a cell in `ChunkSleep` (`S/tree-cand/src/cells/chunk_sleep.gd`):
- `cell_marks` (line 70): 1 where `mark_cell` was called for the cell since the powder pass last took the marks;
- `powder_still` (line 77): the powder pass's verdict, 1 where the pass found that no powder portion of the cell has a positive speed factor toward the cell below, down-left or down-right, and no mark of the cell or of those three cells has been taken since.

Neither is state: nothing hashes or saves them, as with `neighbour_woken`.

### Where a mark is set and cleared

- Set: `mark_cell` (line 109) writes `cell_marks[cell] = 1` (line 113) beside the chunk's `changed`. In the split form `mark_gas_or_energy` (line 116) writes the chunk's `changed` alone.
- `mark_all` clears both arrays (lines 134 to 135): every verdict goes.
- Taken: `PowderPass._take_cell_marks` (`S/tree-cand/src/cells/powder_pass.gd` line 233), called at the end of `_find_holders` (lines 214 and 230), that is at the head of every substep whose walks will read a verdict (some chunk holds powder). For each marked cell it clears the verdicts of the cell and of the three cells whose targets it is (above, above-left, above-right) and clears the mark. With more marks than an eighth of the cells it clears every verdict at once (line 253). On another world or sleeper than last time it clears everything (line 245).
- The pass's own moves clear at once: `_mark` (lines 760 to 761) calls `_unstill` on the source and the destination, since a move must be seen later in the same substep.

Marks made while no chunk holds powder are kept until a substep that walks; marks of the pass's own moves are also taken at the next substep's head (a second, harmless clear).

### How the powder pass uses it

- The vertical phase (`_fall_column`, line 327) and the diagonal phase (`_roll_pair`, line 417) pass by a cell whose verdict is 1, after the checks they already make (empty, wall, fed) and before any slot is read.
- The verdict is formed in the diagonal phase only (lines 446 to 471): when the cell's slot loop moved nothing, every powder portion was found blocked toward below and toward this substep's partner; the pass then walks each portion toward the other diagonal (`_speed_walk`, or `_speed_factor` with P6 off) and sets the verdict when that is blocked too. One more speed walk a portion, once per verdict formed.
- The rest rule and the settle are unchanged.
- Switch: `PowderPass.cell_marks` (line 96), true by default. With it false nothing is taken or read; `mark_cell` still writes its byte.
- Spike instrument, not for a real build: `verify_still` (line 100) walks every cell passed by as before as well and counts a positive factor in `still_wrong` (`_verify`, line 474).

### The diffs

| Diff | What | Lines added / removed |
|---|---|---|
| `S/diffs/cell-marks.diff` | the split form against the base: `chunk_sleep.gd`, `powder_pass.gd`, the 22 call sites in `gas_pass.gd`, `gas_advection.gd`, `gas_pooling.gd`, `gas_displacement.gd`, `heat_pass.gd`, `liquid_bridge.gd`; one pinned marker in `tests/unit/test_static_guards.gd`; the scratch differential test `tests/unit/test_zz_cell_marks_spike.gd` | 263 / 23 (src 171 / 23) |
| `S/diffs/cell-marks-v1.diff` | the first form against the base: `chunk_sleep.gd`, `powder_pass.gd`, the same two test files | 234 / 1 (src 142 / 1) |
| `S/diffs/base-eight.diff` | the base against the head | 208 / 10 |
| `S/diffs/broken-bridge-build-marks.diff`, `S/diffs/broken-paint-mark.diff` | the two forgotten marks of section 6, against the split form | 3 / 3 and 1 / 1 |

Both candidate diffs apply cleanly to the base (`patch -p1 --dry-run` in `S/tree-base`).

## 2. What the verdict "this cell has nothing to do" depends on

Lines are the base's (`S/tree-base/src/cells/powder_pass.gd`). In both phases a cell does something only through `_advance` with a positive factor `f` (fall 264 to 268, roll 355 to 359). So "nothing to do in either phase, whatever the parity" is: for every powder portion of the cell, `f` is 0 toward below, down-left and down-right. That is the verdict. It reads:

| Word | Where read | Note |
|---|---|---|
| the chunk's `active` and W1's `_holds` | 243, 316 to 317 | the gate before any cell; the verdict is read only inside walked chunks |
| the cell's `count`, `mask` | 249 to 250, 329 to 330 | `mask` is written by `Vessel.build` alone, before the tick exists |
| the cell's slots: `owner`, `solvent`, `amount` (the powder test) and `substance` (its density) | 257, 261; 341, 346 | only which powder substances the cell holds matters; a slot's place does not |
| `fed[cell]` | 330 | a fed cell is skipped before the verdict is read; a cell is fed only by its own advance or by an arrival, which is a move |
| each target's `mask` | `_speed_walk` 448 | |
| each target's slots, except gas-owned ones: `owner`, `amount`, `substance`, `solvent` | `_speed_walk` 458 to 475: body coverage 463 (read before the solvent test), dissolved slots skipped 465, **gas-owned slots skipped 467**, room taken 469 to 470, liquid carrier 471 to 473, a lighter powder 474 | the same words through `_speed_factor` (415 to 440): `CellWorld.body_coverage`, `room`, `carrier_amount`, `liquid_density`, `room_taking_density`, `_lightest_powder_slot` |
| `props.density_q`, `props.phase` | 450, 470 to 471 | a row in use is not changed while a sleeper is live (CLAUDE.md, Conventions) |
| the substep's parity | 159 to 163 | which diagonal is the partner; the verdict covers both, so it does not depend on it |
| the order of units and of cells | 157 to 163 | free: a verdict is about the cells as they stand, and every write clears it in the same instant |

Not read by the fall or the roll: energy, gas amounts, the rise carry, the gas field (kinds, links, pressures), `settled`, `fall_carry` (read by `_find_holders` 203 and the rest rule 663, which are not passed by), the spawn requests. So the words a writer must mark are the cell's room-taking and body slots (`owner`, `substance`, `amount`, `solvent`, and `count` through them) and `mask`.

## 3. Who writes those words, and whether each marks that exact cell

Every place in `src/` that writes a slot word or `mask` of a cell (base lines):

| Writer | Writes | Marks |
|---|---|---|
| `PowderPass._move` (485), `_hand_off` (524), `_swap` (540), `_push_gas_back` (589), the compactions in the walks (267, 358) | powder and the gas it pushes | `_mark` (622): `mark_cell(src)` 626, `mark_cell(dst)` 627, exact; `_advance` 387 and `_rest` 665 mark `fall_carry` writes, not a verdict word |
| `HandoffPass` sediment rest: `world.move_owner` 244 | a slot's owner, a merge and compaction | `mark_cell(cell)` 246, exact |
| `HandoffPass._entrain` 351 | an eroded powder amount, compaction, `settled` | `mark_cell(cell)` 370, `mark_cell(taker)` 371, exact |
| `LiquidBridge.build` (692): step 1 `_drop_and_list` (1611) and `_drop_liquid` (1783), step 3's two direct entries and `_enter_slots` | liquid slots of every listed cell | `mark_cell(cell)` 877, 937, 946, exact, for every listed cell whose room-taking liquid portions or energy differ from before (`_changed`, 2177). Unmarked changes: a slot's place and dissolved slots, which the verdict does not read |
| `LiquidBridge._add_gas` 2159 | a gas portion | `mark_cell(cell)` 2169 (gas only) |
| `LiquidBridge._displace` 1852 and `CellTick._displace_blob_gas` 733, through `GasDisplacement.run` | gas-owned slots, compaction | `mark_cell(targets[k])` 143, `mark_cell(cell)` 146 |
| `CellTick._apply_paint` 495 | a painted portion | `mark_cell(cell)` 513, exact |
| `GasPass` `_move_fraction`, the flux loop, `_trap`, `_reset_sky` | gas-owned slots, energy, compaction | `mark_cell` 356 to 357, 446 to 447, 605, 669 |
| `GasAdvection` `_exchange` (via `_advance` 392 to 400), `_set_carry` 541 and its two in-place copies 247, 338 | gas-owned slots, energy, the rise carry, compaction | as listed; 400 marks the cell below without writing it (P5) |
| `GasPooling` deliveries and its in-place compaction (340 to 357, which moves non-gas slots to lower places) | gas-owned slots, energy, slot places | `mark_cell` 361, 451, 711, 721 |
| `HeatPass._apply` 434, `_burn` 458, `_relax` 493 to 497 | energy only | `mark_cell` 435, 459, 500 |
| `Vessel.build` 72 to 84 | `mask` | none needed: before the `CellTick` and its sleeper exist; the sleeper starts with `mark_all` |
| `CellsSandbox` 161 to 164 | air in every open cell | before `CellTick.new` (165) |
| `CellWorld.copy_from` 774 | everything | no caller in `src` |
| bodies (owners at and above `OWNER_BODY_BASE`) | | no writer in `src` today |

No writer in `src` marks coarsely: there is no `mark_all` call outside `ChunkSleep._init`, no hand-written `changed[...] = 1`, and no writer marks a neighbour instead of the cell it wrote.

**The question that decides the cost.** Yes, the per-cell mark can be taken inside `ChunkSleep.mark_cell` (and `mark_all`) so that no writer owes a call it does not make today: every write of a word the verdict reads is followed, before the next powder pass, by `mark_cell` with that exact cell. The first form is that, and it is result-identical (section 4). Two things are new even so:
1. The duty's wording tightens. Exact sleeping asks that a write marks its cell's chunk, so a writer that wrote cell A and called `mark_cell(B)` with B in the same chunk satisfies it; with per-cell marks it would not. Every writer today calls it with the cell it wrote, so nothing changes in code; the convention's sentence would say "marks the cell" where it says "marks the chunk of each cell".
2. In the first form every mark counts, so the gas pass's marks in the pile (about 530 cells a tick in the awake 12-row block, `marks` in `S/logs/dev-v1-verify-stroke.log`) clear most verdicts at every tick's first substep; the saving is two substeps of three, less the verdicts' cost. To keep verdicts across ticks, the gas and heat writers must be told apart, which is the split form: 22 call sites in six files (`gas_pass.gd` 6, `gas_advection.gd` 6, `gas_pooling.gd` 4, `gas_displacement.gd` 2, `heat_pass.gd` 3, `liquid_bridge.gd` 1) call `mark_gas_or_energy` instead. Each of those owes something new: it may use the lighter mark only where it wrote nothing but gas-owned slots, energy and the rise carry (a slot's place by compaction included). A future change to one of those functions that writes a room-taking word must switch it back. Every other writer keeps `mark_cell` and owes nothing new.

## 4. Result identity

| Tree | 16 hashes against `h_base` | gas probe lines | sand `stroke` lines | sand `pour` lines | unit suite | logs |
|---|---|---|---|---|---|---|
| base | equal | equal to spike 3's start | equal to spike 3's start | equal to spike 3's start | 1154 / 1154, 0 WARNING | `check-tree-base*` |
| split form | equal | equal to base | equal to base | equal to base | 1159 / 1159, 0 WARNING, 0 SCRIPT ERROR, "no script error" (`final-tree-cand-unit.log`; with the five-scene differential test) | `check-tree-cand*` |
| first form | equal | equal to base | equal to base | equal to base | 1159 / 1159, the same (`final-tree-cand1-unit.log`) | `check-tree-cand1*` |

The verifying runs (the instrument on: every cell passed by walked again; any positive factor toward below or the partner counted and printed):

| Scene | split form: cells passed by and checked, wrong | first form | log |
|---|---|---|---|
| sand block `stroke`, 12 rows, to sleep | 7 022 326, 0 | 5 412 314, 0 | `dev-v2-verify-stroke.log`, `dev-v1-verify-stroke.log` |
| `pour` | 422 641, 0 | 413 186, 0 | `verify-tree-cand-pour.log`, `verify-tree-cand1-pour.log` |
| `events` (the whole block in one tick) | 6 615 132, 0 | 5 120 936, 0 | `verify-tree-cand*-events.log` |
| `bare` (empty pores) | 5 429 508, 0 | 4 262 184, 0 | `verify-tree-cand*-bare.log` |
| the differential test's five scenes (below) | 407 020, 0 | 331 307, 0 | `final-tree-cand-unit.log`, `final-tree-cand1-unit.log` |

The differential test (`S/scripts/test_zz_cell_marks_spike.gd`, copied into the scratch trees' `tests/unit/`): each scene built twice apart, the on tick with every rule on, `cell_marks` on and the instrument on, the off tick with every rule off and `cell_marks` off, run in pairs by `PassSpeedHelpers.run_pair` (state hashes, worlds, gas fields and the sleepers' flags after every tick); it asserts no difference, no wrong verdict and some cell passed by. Scenes: the soak's pour across chunks (to sleep, 38 ticks), the soak's sand into the moving pool (60), the soak's twin pour with sand (40, the twin solver), a 6-row block painted by blobs in a 32x24 vessel (to sleep, 330), and ash, lighter than water, painted over the moving pool (60). All five pass on the split form.

My first design was identical on its first run in both forms. The first full suite of each failed two static guards and nothing else (1152 of 1154, `S/logs/check-tree-cand-unit.log` of 01:50 was overwritten; the lines are quoted here from the run): `guard_liquids_hold_no_static_state` (the instrument read an environment variable in `src/cells`; now set by the callers) and `guard_in_place_copies_listed` (the verdict's loop carries one more `# In place: CellWorld.is_powder`, now pinned: 153 markers where there were 152).

## 5. What it saves and what it costs in time

### How it was taken

- **One world a process, the trees in turn.** `S/scripts/rounds.sh`: in each round base, the split form (`cand`) and the first form (`cand1`) one after the other, each running the bridge probe (`--only=rest,moving,layered_moving`), the idle probe, and the sand block copy's `stroke` (12 rows) and `pour`; eight rounds from 02:18 to 02:34 (`S/logs/time-r<r>-<tree>-{bridge,idle}.log`, `S/logs/sand-time-r<r>-<tree>-{stroke,pour}.log`). The 30-row `stroke` (`S/scripts/rounds30.sh`): three rounds of base and the split form in turn, one of the first form, 02:37 to 03:13 (`S/logs/sand-time-r<r>-<tree>-stroke30.log`); each run took 4 to 7 minutes, under its ten-minute limit.
- **Summaries:** `S/scripts/timesum2.py` (medians, ranges, loads: `S/logs/timesum-all.txt`) and `S/scripts/paired.py` (each candidate's run against the base run of the same round, a minute apart: `S/logs/paired-all.txt`).
- **The load** (one-minute average at the head of each run) was 3.8 to 13.7 over the rounds; the per-round loads are in `timesum-all.txt` beside each figure. Because of it the ranges are wide (the moving tick ran 23.5 to 43.5 ms). I call a difference **larger than the spread** when the candidate came out on the same side of the base in every round (in all eight, or all three), and give the count otherwise. The medians of the paired differences are the figures I would quote.
- **In-process A/B** as a check that load cannot fake (spike 3's `bench_ab.gd` with the switch `CM` added, `S/logs/bench-ab-*.log`): in each candidate tree, A with the cell marks off and B with them on, the eight base candidates on in both, the two worlds ticked in turn in one process, their state hashes compared after every tick. It cannot show the cost of `mark_cell`'s byte, which both members pay.

### The figures (ms; median over the rounds, the range in brackets)

| Scene, part | Base | Split form | Paired difference, split | First form | Paired difference, first |
|---|---|---|---|---|---|
| `stroke` 12 rows, awake (1 553 ticks), **tick** | 12.549 (11.393..17.723) | 10.873 (9.787..15.586) | **-2.340 (-18.6 %)**, lower in 7 of 8 | 11.384 (10.478..17.439) | -1.298 (-10.3 %), lower in 7 of 8 |
| the same, **powder pass** | 4.010 (3.644..5.856) | 2.074 (1.878..2.945) | **-2.072 (-51.7 %)**, lower in 8 of 8 | 2.931 (2.675..4.453) | -1.196 (-29.8 %), lower in 7 of 8 |
| `stroke` 12 rows, paint (34 ticks), tick | 13.052 (11.671..18.570) | 12.480 (11.260..41.853) | -1.189 (-9.1 %), lower in 6 of 8 | 12.123 (11.385..14.470) | -0.970 (-7.4 %), lower in 6 of 8 |
| the same, powder pass | 2.573 (2.281..3.471) | 1.684 (1.520..5.980) | -0.952 (-37.0 %), lower in 7 of 8 | 2.051 (1.912..2.391) | -0.540 (-21.0 %), lower in 8 of 8 |
| `stroke` 30 rows, awake (9 213 ticks), **tick** | 32.886 (32.336..38.765) | 26.353 (25.388..27.110) | **-5.983 (-18.2 %)**, lower in 3 of 3 | 33.574 (one round) | +0.69, within the base's range |
| the same, **powder pass** | 12.667 (12.592..14.806) | 4.806 (4.670..4.989) | **-7.786 (-61.5 %)**, lower in 3 of 3 | 9.806 (one round) | -2.86 (-22.6 %) |
| `stroke` 30 rows, paint (121 ticks), tick / powder | 26.508 / 7.427 | 21.346 / 3.136 | -6.163 / -4.603, lower in 3 of 3 | 26.919 / 5.872 (one round) | |
| `pour`, awake (41 ticks), tick / powder | 9.456 / 3.142 | 7.998 / 1.928 | -1.167 (-12.3 %) / -1.173 (-37.3 %), lower in 8 of 8 both | 8.568 / 2.096 | -1.014 / -1.120, lower in 6 and 8 of 8 |
| `pour`, paint (80 ticks), tick / powder | 13.301 / 3.308 | 12.717 / 2.940 | -0.468 (-3.5 %), 5 of 8 / -0.360 (-10.9 %), 8 of 8 | 13.674 / 3.171 | -0.123, 4 of 8 / -0.227, 5 of 8 |
| **`moving`, tick** | 25.671 (23.493..32.794) | 25.607 (23.570..30.648) | **+0.066 (+0.3 %)**, lower in 3 of 8 | 25.400 (23.222..43.454) | -0.430 (-1.7 %), lower in 5 of 8 |
| `moving`, powder pass | 0.052 | 0.055 | -0.001, 4 of 8 | 0.056 | +0.001, 3 of 8 |
| `layered_moving`, tick | 25.838 (23.503..43.550) | 24.792 (23.860..45.729) | +0.023, lower in 4 of 8 | 25.517 | -0.300, 4 of 8 |
| `rest`, tick | 0.103 (0.092..0.124) | 0.102 (0.092..0.133) | +0.001, lower in 3 of 8 | 0.101 | -0.001, 4 of 8 |
| idle pool, chunks marked, tick | 5.272 (4.792..15.830) | 5.330 (4.957..6.605) | -0.117, lower in 6 of 8 | 5.104 | -0.157, 5 of 8 |
| idle pool, no chunk marked, tick | 0.062 (0.056..0.072) | 0.065 (0.057..0.139) | +0.001, lower in 3 of 8 | 0.060 | -0.001, 5 of 8 |

Loads of the eight rounds (base / split / first, at the head of the bridge probe): 6.3/6.9/5.8, 4.9/4.2/7.9, 8.3/11.9/11.6, 5.7/5.7/5.5, 5.2/5.2/4.1, 4.1/4.0/4.0, 4.7/6.0/7.4, 8.4/10.4/11.1. Of the 30-row rounds (base / split): 12.8/10.9, 9.4/7.4, 8.6/5.7; the first form's one run 13.0.

**Larger than the spread** (the same side in every round): the powder pass's saving in the awake 12-row block (split form 8 of 8), in the 30-row block (3 of 3, both phases), in the `pour`'s awake and paint ticks (8 of 8); the whole tick's saving in the 30-row block (3 of 3; the split form's runs met lower loads than base's in all three rounds, so its whole-tick figure carries some of the load; the powder pass's 7.8 ms does not, and the gas pass, which the candidate does not touch, read 1.1 ms higher in the split form's runs) and in the `pour`'s awake ticks (8 of 8). The 12-row awake tick is lower in 7 of 8 (the exception is round 2, loads 4.7 against 4.1, where base read lower by 4.2 ms: the same round's gas part, which the candidate does not touch, moved by 4.1 ms). **Within the spread**: everything in `moving`, `layered_moving`, `rest` and the idle pool, in both forms: the candidate does not make the moving tick measurably slower (paired median +0.07 ms of 25.7, lower in 3 of 8, higher in 5; the minima 23.49 against 23.57).

The in-process A/B, which load cannot part (`S/logs/bench-ab-*.log`, load 11.4 to 12.8, every one "state hashes equal after N of N ticks"):

| Scene | Split form, A to B | First form, A to B |
|---|---|---|
| `stroke`, 600 ticks (34 paint, then awake) | powder 4 825.8 to 2 420.8 us (-49.8 %), tick 17 938.8 to 15 532.0 (-13.4 %) | powder 4 866.9 to 3 653.9 (-24.9 %), tick 18 140.5 to 16 919.1 (-6.7 %) |
| `pour`, 600 ticks | powder -20.7 %, tick -5.9 % | powder -18.8 %, tick -5.2 % |
| `moving`, 100 after 20 | tick 30 381 to 30 460 us (+0.3 %), powder 60.4 to 60.7 | tick 30 767 to 30 655 (-0.4 %) |

**What is left of the awake 12-row tick's powder pass** in the split form, about 2.1 ms: the walks still visit every cell of the pile's chunks (now one byte read where a slot loop and two or three speed walks were), `_find_holders`' search, the rest rule's walk of the carries and the settle's walk, none of which this idea touches. In the split form no mark is taken in the awake block at all (`marks 0.0` a tick in `SUMMARY awake`, `S/logs/sand-time-r*-cand-stroke.log`) and 795 verdicts stand from tick 100 to tick 1 002 (`S/logs/dev-v2-verify-stroke.log`, `DEBUG` lines). In the first form about 530 cells a tick are marked at 12 rows (`S/logs/dev-v1-verify-stroke.log`) and 1 807 at 30 rows (`SUMMARY awake` of `sand-time-r1-cand1-stroke30.log`). At 12 rows each mark clears four verdicts, most of the pile's; at 30 rows the marks pass the take's limit of an eighth of the cells and every verdict is cleared at once. Either way the pile is walked whole at each tick's first substep and passed by in the second and third alone, which is why the first form keeps about half the split form's saving at 12 rows and about a third at 30.

The block stays awake exactly as long as before in both forms (1 553 and 9 213 ticks): this idea makes each awake tick cheaper and changes nothing a player sees.

## 6. What happens when a writer forgets its mark

Two forgotten marks were built on purpose, each in its own copy of the split form, each a writer that still marks its cell's chunk (so exact sleeping and rules W1 to W4 are untouched) but no longer the cell. Both copies carried the differential test of section 4 in its first four scenes; the ash scene was written after the first copy's suite had run, to find a scene that catches it.

**1. The bridge's build** (`S/tree-broken`, `S/diffs/broken-bridge-build-marks.diff`): its three marks (`liquid_bridge.gd` 877, 937, 946) call `mark_gas_or_energy`. A powder resting on liquid keeps a verdict when the liquid under it drains.
- Sixteen hashes: equal. Gas probe, `stroke`, `pour`: equal (`S/logs/check-tree-broken.out`).
- Unit suite: 1158 of 1158, 0 WARNING, the wrapper's "no script error" (`S/logs/check-tree-broken-unit.log`). **Nothing in the repository's suite, the probes or the hashes sees it**: no existing scene holds a powder lighter than its liquid while the liquid moves, and a sand grain over liquid sinks rather than rests.
- The new scene `marks_ash_on_moving_pool` (ash, density 0.5, painted over the soak's moving pool) fails: "got diff_tick 7 (state_hash 3889298705739870500 against 2573996485563500598) after 8 ticks, still_checked 2831, still_wrong 2" (`S/logs/difftest-tree-broken.log`). On the split form the same scene passes with 112 254 cells checked and 0 wrong (`S/logs/difftest-tree-cand.log`). What a player would see: floating powder hanging in the air where the water under it went.

**2. The paint** (`S/tree-broken2`, `S/diffs/broken-paint-mark.diff`): `CellTick._apply_paint`'s mark (`cell_tick.gd` 513) calls `mark_gas_or_energy`. A cell above a still pile keeps its verdict when sand is painted into it.
- Sixteen hashes: equal (no painting in the bridge and idle probes). Gas probe, `pour`: equal. **`stroke`: lines differ from tick 1** (`S/logs/check-tree-broken2.out`; the sand block probe paints into cells next to still ones).
- Unit suite 1152 of 1159 (`S/logs/check-tree-broken2-unit.log`): four existing tests fail, `soak_powder_across_chunks` (its reference third tick parts at tick 12), `soak_sleeps_and_wakes`, `soak_twin_pour` (on against off parts at tick 4) and `bridge_apply_walks_are_the_reference_walks` (three differences); and three of the new scenes, `marks_across_chunks` (36 wrong verdicts), `marks_twin_pour` (24), `marks_sand_block` (4).

**What already holds the duty.** The soak's third tick and the bridge's reference walks run the reference powder pass (`tests/unit/reference_powder_pass.gd`), which overrides the walks and reads no verdict, so any stale verdict in a scene they run shows as a difference: they caught the paint. They hold nothing in a scene they do not run: no existing scene puts a resting powder next to a liquid that moves, so the bridge's marks are held by nothing today. Rule W1's and W4's tests do not help: the chunk marks are intact in both copies.

**What would hold it in the repository**, in the design's section 9 forms:
- a switch (`PowderPass.cell_marks`) in `PassSpeedHelpers.set_rules`, so the soak's on/off pairs compare it, and a count (cells passed by, as `still_checked` here) asserted above 0 per scene;
- a differential, as the spike's test: verdict-level (the instrument walks every cell passed by and counts a wrong verdict, which catches a stale verdict before it changes a result) and result-level, over a scene per writer that writes next to still powder: the paint, the powder's own moves, the bridge's build (the ash scene), the handoff pass's sediment rest and erosion, and, for the split form, every gas and heat writer beside a pile (the sand block scene covers the links, advection, pooling, displacement and heat). Each scene with its mutation: that writer's mark coarsened, the scene must fail, as shown for the bridge and the paint;
- for the split form, a static guard in the manner of `test_static_guards.gd`: the 22 functions that call `mark_gas_or_energy` write no `owner`, `solvent`, `substance` or `mask` and add or move no portion under another owner than gas. A differential cannot hold that duty alone, because it holds only the scenes it runs.

## 7. How it stands with exact sleeping and with rules W1 to W4

- **It refines the chunk marks, and replaces nothing.** The powder pass still passes by chunks that are not active (exact sleeping) or hold no powder (W1) first; a verdict is read only for a cell of a walked chunk. `mark_cell` and `mark_gas_or_energy` both set the chunk's `changed`, so `begin_tick`, `active`, `neighbour_woken` and everything that reads them (W4, and the base's G2 and H2) see exactly the marks they saw: the differential test compares the sleepers' four flags and two counts after every tick, and the sixteen hashes are equal.
- **A chunk that sleeps keeps its verdicts.** Nothing is cleared when a chunk falls asleep and nothing is rebuilt when it wakes: a write that wakes it marks the written cell too, and the first substep that walks takes that mark before reading any verdict, so only the cells next to the write are walked again. Marks made while no chunk holds powder wait in `cell_marks`.
- `mark_all` clears every verdict and mark, as it clears `neighbour_woken`; a new sleeper starts that way. A verdict formed on another world or sleeper is cleared at the first take.
- **W1 to W4 are unchanged**: W1's flags still gate chunks; W2 and W3 (gas) and W4 (heat) read nothing new. The split form changes only which of the two calls a gas or heat writer makes, and both set the same chunk flag.
- **What it does widen.** Today a writer that marks the wrong cell of the right chunk breaks nothing. With per-cell marks it leaves a verdict stale, and (section 6) the existing tests would not see it unless a soak scene happens to put still powder there.

## 8. The cost in code

- **Lines**, split form (`S/diffs/cell-marks.diff`): `chunk_sleep.gd` 9 lines of code and 17 of comment; `powder_pass.gd` 98 of code and 25 of comment, of which about 20 of code are the spike's instrument (`verify_still`, `still_checked`, `still_wrong`, `_verify` and its two calls), which a real build would drop or move into the test; 22 one-word call-site changes in six files. First form: `chunk_sleep.gd` 7 and 12, `powder_pass.gd` the same, no call site.
- **Law text repeated:** one, the powder test `CellWorld.is_powder` written in place in the verdict's loop, marked `# In place: CellWorld.is_powder` and pinned in `guard_in_place_copies_listed` (153 markers). The verdict calls `_speed_walk` / `_speed_factor` and copies no speed law. `_take_cell_marks` repeats `_unstill`'s four clears, which is not law.
- **Memory:** two bytes a cell (`cell_marks`, `powder_still`), 13 824 bytes for the 96 by 72 world.
- **The cost where everything is awake:** one byte written in every `mark_cell` (about 2 275 cells a tick in `moving`, 99 ticks, the same in both forms within 8 percent: `count_marks.gd`, section 5's notes); nothing in the powder pass when no chunk holds powder (the marks are taken only by a substep that walks). Where powder moves, each verdict formed costs one more speed walk a portion and each take a pass over the marks; the `pour`, whose grains move for 105 ticks, came out faster, not slower (section 5).
- **What a real build adds** (section 6): the switch in `set_rules`, a count, a soak scene, the differential with its mutation per writer, for the split form the static guard, and the convention's sentence in CLAUDE.md ("marks the chunk of each cell it writes" becomes "marks each cell it writes", and for the split form which writers may use the lighter mark).

## 9. Verdict

Build it, in the split form, as a rule in the design's sense (a switch on by default, a count, a soak scene and a differential with a mutation per writer), and only with the tests section 6 names, because today nothing would notice a writer that gets it wrong. Built here it is result-identical everywhere I could look (sixteen hashes, every probe line at 12 and 30 rows, the suite, eight rounds of probe lines, about 20 million cells passed by and walked again with no wrong verdict), it cuts the powder pass of an awake still pile by a half to two thirds (12 rows: 4.0 to 2.1 ms; 30 rows: 12.7 to 4.8 ms) and takes 18 percent off its whole tick, and it costs nothing I can measure where liquid moves, at rest or in the idle pool; two bytes a cell and about 110 lines of code. The first form, which asks nothing new of any writer's code, is the safe half: it keeps about half the saving at 12 rows and a third at 30, because the gas moving through the pile marks its cells every tick. What the owner is being asked to accept is a duty, not a risk to results today: (1) the existing rule is read more strictly, "every write calls `mark_cell` with the cell it wrote", not merely a cell of its chunk, which every writer in `src` already does; (2) for the split form, the 22 gas and heat call sites take a lighter mark and with it the obligation that those functions write nothing but gas, energy and the rise carry, held by a static guard and a differential; (3) a mistake in either is silent to the hashes, the probes and today's suite unless a scene puts still powder beside the writer (shown for the bridge's build), so the build must add those scenes. And it does not make the block sleep sooner: the 1 553 and 9 213 awake ticks stay, each about a fifth cheaper.

## 10. What I did not get to

- The differential test is a scratch file. It has no mutation per writer beyond the two built (the bridge's build, the paint), no scene for the handoff pass's sediment rest and erosion beside resting powder, and no burner under a pile; the static guard for the split form's 22 sites was described, not written.
- The first form's unit suite ran with the five-scene differential (section 4), but its 30-row figure is one round at load 13, and its paint-phase numbers at 30 rows are that one run.
- Counted cells passed by a tick in the timing runs: not counted (a counter in the hot path would cost what it measures); the verifying runs count them instead.
- No windowed run, no GPU solver: every figure is headless, with the bridge probe's stub solver and the twin in the differential's twin pour.
- The remaining 2.1 ms of the awake 12-row powder pass (the visits of passed-by cells, the holders' search, the rest rule's and the settle's walks) was not split further. A chunk-row test "every cell of it passed by" would take the visits off; not built.
- I did not measure the cost of a `mark_cell` call alone; it shows only as no measurable difference in `moving` (about 2 275 marked cells a tick, `S/scripts/count_marks.gd`).

## 11. Method and the rules kept

- Trees: `S/tree-base`, `S/tree-cand` (split form), `S/tree-cand1` (first form), `S/tree-broken` and `S/tree-broken2` (section 6), each `git archive 0a534e6` plus the diffs named, each imported once with status 0 (`S/logs/import-*.log`).
- Equality: `S/scripts/check.sh` (the sixteen hash lines by `cmp` against `h_base.txt`; the gas probe and the sand block copy's `stroke` and `pour` with timings out by spike 3's `norm.py`, compared with the base tree's; the unit suite through the tree's own wrapper with `GODOT_SAFE_TIMEOUT=900`). Besides: the timing rounds' own hash lines (five a run: `rest`, `moving`, `layered_moving` and the two idle pools) are identical in all 24 runs of the three trees, and their `stroke` and `pour` lines with timings out are identical in all 24 runs of each and equal to the base check's; the six 30-row runs of base and the split form and the first form's one print identical lines (md5 `d0dd2497...`).
- The sand block probe is spike 3's (`S/scripts/sand_block_probe.gd`, outside the trees), with three additions: a `marks` key in `SUMMARY`, a `POWDER verify` line, `--verify` and `--debug-still`; its own lines are unchanged.
- Shell, Python and GDScript files: `S/scripts/` (`check.sh`, `import.sh`, `rounds.sh`, `rounds30.sh`, `queue.sh`, `bench.sh`, `timesum2.py`, `paired.py`, `count_marks.gd`, `test_zz_cell_marks_spike.gd`, and spike 3's `bench_ab.gd`, `norm.py`, `powder_parts.gd`, `displace_tick.gd` with their paths changed).
- No process was signalled; every Godot run had `timeout` or the wrapper's limit and stdin from `/dev/null`; every `-d` run went through `tests/godot_safe.sh` (no wrapper run was INVALID or STOPPED); scripts were written in one command and run in another; nothing was written outside `S/`. The checkout's `git status` now shows changes in seven tracked files and an untracked `logs/final-fix/` (created 03:09), all another session's work; none is mine. No new Godot crash report since 2026-12-28 in `~/Library/Logs/DiagnosticReports`. No `@warning_ignore`, no `.tres` changed. Nothing the hook or the permission system refused.
