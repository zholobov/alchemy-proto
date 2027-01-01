# Pass-speed round 3: the whole-branch review

Range `0a534e6..367828fa` (15 commits), branch `feature/pass-speed-round-3`, reviewed read-only on 2026-12-31.

Paths below are absolute. Two prefixes recur:

- the worktree: `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3`
- the workspace (git-ignored): `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/.superpowers/sdd/2026-12-31-pass-speed-round-3`

**The answer first.** No result of the simulation can change: I found no Critical issue. Each of W6 to W10 and F10 to F12 is exact by my own derivation from the code, and a hand-driven fuzz of 15 000 operations a variant agrees. Two Important issues stand, neither in `src`: one coverage row that is untrue of W10, and the timing gates' summary script, which can print "within the bound" over takes whose state hashes differ. **Ready to merge: with fixes.**

**How the review was made.** The product diff (five files under `src/cells`) was read whole, with the law functions it copies and the passes around it. The tests were read in passes: the new heat, gas, sleeper and helper tests whole or nearly so; the powder and soak diffs by their function lists, every removed line, and selected bodies. What was not read is listed under "Declined to judge".

**Runs of my own** (three Godot runs, one at a time, each through the scratch copy's own `tests/godot_safe.sh`, none in the worktree):

| Log | What it is | Result |
|---|---|---|
| `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/.superpowers/sdd/2026-12-31-pass-speed-round-3/logs/final-review/scratch-import.log` | import of the scratch copy of `367828fa` | exit 0 |
| `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/.superpowers/sdd/2026-12-31-pass-speed-round-3/logs/final-review/fuzz-1.log` | fuzz variants A and B | 2 run, 1 passed, 1 failed, no script error |
| `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/.superpowers/sdd/2026-12-31-pass-speed-round-3/logs/final-review/fuzz-2.log` | fuzz variants C to F | 4 run, 2 passed, 2 failed, no script error |

The fuzz is one scratch suite, kept as `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/.superpowers/sdd/2026-12-31-pass-speed-round-3/logs/final-review/fuzz-source.gd.txt` (variants A and B are `_run(0, 1, ...)` and `_run(1, 1, ...)` of that text). Two vessel ticks of 32 by 24 are driven by hand through one random sequence: whole ticks, a lone `begin_tick`, a lone heat, powder or gas run, a second gas run in a tick, steam, energy and sand written with their marks, `mark_all`, a gas or heat run handed a second sleeper, and calm stretches so the world sleeps. Behind every operation the two are compared by `PassSpeedHelpers.ticks_differ` (state hash, world, the gas field's arrays, the sleepers' flags) and by the sleepers' `ticks`. Six seeds of 2 500 operations a variant. The fuzz has no liquid solver, no burner and no reactions. The failures are expected ones and are explained below; they are not failures of the round.

| Variant | The two sides differ in | Sequence | Result |
|---|---|---|---|
| A | round 3's five switches | all operations | equal |
| B | all nine switches | all operations | differs in 3 seeds |
| C | `HeatPass.by_marks` (W4, round 1) alone | all operations | differs at B's steps with B's hashes |
| D | all nine switches | one sleeper only | equal |
| E | round 3's five switches | heat runs under a second sleeper, W10's chain kept | differs in 6 seeds |
| F | round 3's five switches | one sleeper, W10's chain kept | equal |

- **F is the strongest evidence for the round:** the chain never broke, W10 passed 1 460 480 cells by, W9 40 524 cells, W6 309 substeps, W7 84 substeps, W8 103 fills, and nothing differed.
- **B and C are W4's, not this round's.** A world driven with two sleepers gives writes marked on the one and read from the other. W4 differs from its off road there, as it has since round 1.
- **E is section 16.7's consequence, shown by a real writer.** A heat run handed a second sleeper marks that sleeper; the gas snapshot on the first then passes by a chunk heat wrote. Before the round a neighbour's mark had it refreshed. This is a write without its mark on the sleeper the reader is handed, which `CLAUDE.md` does not allow without `mark_all()`, and no `CellTick` does it (one sleeper is made, at `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/src/cells/cell_tick.gd:203`).

**Process notes.** No hook or permission refusal was met. No product file was mutated, in the worktree or in the scratch copy: the only file added to the scratch copy is the fuzz suite. One departure from the brief's letter: the fuzz suite's second edit was made with a Python heredoc, not the Edit tool (its later edits used the Edit tool). The worktree is clean behind the review (`git status --short` prints nothing), and no crash report is newer than 2026-12-28.

### Strengths

- **The plan's own guard for W10 was found not exact while it was built, and replaced** (ruling PS3-R10). The chain of looks is the right guard: I derived its invariant independently and it holds. A round that stops on its own brief is worth more than its figures.
- **Every record is kept with the switch on and off** (W9's record in `_relax`, W10's looks in `_look`), so a switch flipped mid-run cannot make a stale record look fresh. W9's record holds a copy of the list, so a caller's array grown in place is caught.
- **The timed doubles call the passes' own methods** (`_returns_at_head`, `_begin_substep`, `_start_chain`, `_look`, `_relax`), and `soak_timed_doubles_in_step` compares every new count.
- **The guard tests are built to be non-vacuous.** `heat_relax_by_marks_guard` uses an iron wall whose write moves no quantum by conduction, so its chunk can be quiet while the cell stands off target; each witness has a logged mutation that fails it.
- **F12's bench reaches states no tick makes** and says so; thirteen of its thirty mutations fail the bench alone, and the two that fail nothing carry proofs.
- **The equality gates cover the head.** `git diff 2821b2e8 HEAD -- src` is empty, so E4's logs on `2821b2e8` are logs of the head's product code; the suite of record (1179 of 1179, no warning, no script error) is on the text of `c7ed26f2`, and the head adds documents only.
- **The documents are honest about what is not held**: the `comment (no test)` coverage row, "Seen and not built", and the timing gates said to be unread.

### The rules and the forms, one by one

"Tried" below means traced through the code by hand, unless a run or a test is named.

**W6, the powder run returns at its head (`PowderPass._returns_at_head`). Verdict: exact.**
- *Invariant:* with no chunk active, a powder run writes nothing but the sorted spawn requests.
- *Why:* each of the four walks (`_fall_column`, `_roll_pair`, `_rest`, `_settle`) passes a chunk that is not active, and nothing in a run writes `active`. The sort is kept, and must be: liquid paint appends requests before the passes, and the gas pass returns early without sorting.
- *Tried:* a second world of another size handed at rest and then awake (the scratch is sized by the next walking run); the switch flipped between runs; lone powder runs in the fuzz.
- *Leans on:* `active` holding 0 or 1 only, as round 1's `_find_holders` already does.
- *Likely later breach:* a new walk in `run` that does not read `active`. `powder_head_return_exact` and the soak's `w6` pairs fail.

**W7, a substep with no holder passes its walks by (`PowderPass._begin_substep`). Verdict: exact.**
- *Invariant:* with every flag of `_holds` at 0, the fall, the roll and the rest rule write nothing and count nothing.
- *Why:* `_begin_substep` clears `_fed` and searches as before for every substep; under W1 each walk passes every chunk whose flag is 0. `_settle` reads the last substep's flags as before. With `pass_by_empty` off every flag is 1 and W7 never acts.
- *Likely later breach:* a statement added to the substep loop that must run in every substep. `powder_skip_unheld_exact` and the soak's `w7` pairs fail if it changes a result.

**W8, the quiet fill (`ChunkSleep.begin_tick`). Verdict: exact.**
- *Invariant:* with no chunk marked, the walk gives `active` 0 and `neighbour_woken` 0 everywhere and counts the tick; the fill writes the same.
- *Tried:* consecutive fills, a fill then a mark, `mark_all`, a second sleeper with the switch off beside one with it on (the fuzz compares both pairs of sleepers).
- *Leans on:* `changed` holding 0 or 1 only; the code's comment says so.
- *Likely later breach:* the walk gains an output the fill does not write. `chunk_sleep_quiet_fill_is_the_walk` fails only if `PassSpeedHelpers.sleepers_differ` is taught the new array; that is the one thing to remember.

**W9, the relaxation by marks (`HeatPass._relax`). Verdict: exact, under the writers' duty.**
- *Invariant:* a listed cell the rule passes by would have a step of 0.
- *Why (induction over relaxations):* a relaxation with the guard off weighs every cell. A cell passed by at tick T lies in a chunk neither active nor marked, so nothing wrote it between the relaxation at T-1 and now; that relaxation either weighed it and found a step of 0 (a step that is not 0 marks the chunk, which would be active now) or passed it by, by induction. A step of 0 writes the energy back unchanged and adds 0 to the ledgers.
- *Tried:* two `begin_tick`s; a second run in a tick (ticks equal, rule off, and the run behind it is sound); another sleeper, another world, another list, a list grown in place; the switch flipped; `mark_all`; duplicate cells in the list; a run of two cycles (`_relax` is called once a run).
- *Leans on:* the props rows (no clause; see parked item 4).
- *Likely later breach:* a clause dropped from the guard. `heat_relax_by_marks_guard` fails for each (logs `task-3/mut-2`, `mut-3`, `mut-4`, `mut-5`, `mut-8`).

**W10, the snapshot by marks (`GasPass._snapshot`, `_look`, `_start_chain`). Verdict: exact, under the writers' duty. This had the most time.**
- *Invariant, in my words:* while the chain stands, behind every look a cell's seven words are stale only if its chunk's `changed` is 1.
- *Why a chunk passed by is current:* it has `neighbour_woken` 1, so it was not marked between the last `begin_tick` but one and the last; it has `changed` 0, so not since. The look before this one was at this tick or the one before, and by the invariant every stale cell then lay in a chunk marked since; that mark, spent by the `begin_tick` between, made its chunk active by its own mark, which is never passed by.
- *Why the early return keeps the invariant:* no chunk active says the last `begin_tick` spent no mark, so nothing stale lies outside chunks marked this tick.
- *Base:* `refresh_all`, then `_start_chain`. So the rule can be on in a new pass's first snapshot, and soundly.
- *Tried:* a `begin_tick` with no look (ticks two on: broken); a second look in a tick; another sleeper; another world; a world handed A, B, A (a new field and a new chain each time, soundly); the switch flipped mid-run; `mark_all`; a tick that does not run (no `begin_tick`, no look); the timed double; a reference installed mid-run (a new pass, a new field, a new chain; a `ReferenceGasPass` never starts one); the fuzz's variant F.
- *The other premises:* a refresh reads and writes its own cell alone (checked in `GasField.refresh_cell` and `refresh_list`: no neighbour is read); `_active_cells` keeps its order and count on the passed-by path; `kinds_changed` is raised only where a kind differs, so a chunk passed by would not have raised it.
- *Writers:* I read the mark sites of the displacement, pooling, advection, heat, powder and the bridge's build. Each marks the cell it writes.
- *Ruling PS3-R10:* correct.
- *Likely later breach:* a new writer that does not mark its own chunk. It is caught only where a soak scene reaches it while that chunk is woken by a neighbour alone; this is W4's exposure, now for a second reader, and variant E shows what it looks like.

**F10, the clamp tested before the conductivities (`HeatPass._conduct_chunk`). Verdict: exact.**
- *Law copy:* the pair's flux, `(min(k, clamp) * diff) >> 22`. With conductivities not negative, `0 <= min(k, clamp) <= clamp`, so the flux is 0 wherever `(clamp * diff) >> 22` is. A pair put out sets no conductivity stamp, so a later pair of the same cell forms its conductivity itself.
- *64 bits:* `clamp <= cap_h / 4` and `diff <= (e_h << 22) / cap_h`, so the product is at most `(e_h << 22) / 4`, below a value the walk already forms.
- *Held by:* `heat_clamped_pairs_are_the_reference_pairs`, `heat_clamped_cell_let_through_is_the_reference`, `heat_clamped_pairs_count`, `substance_data_conductivities_not_negative`.

**F11, the rise's feeding test in the loop (`GasAdvection._rise_column`). Verdict: exact.**
- *Law copy:* `_feeding_slot` and `_lift`, compared statement for statement. `y == 0` is the law's test of no cell above, and the short-circuit keeps `kind[u]` unread on row 0; the band test with `lf > best_f` equals the law's `f > best_f` with `f` zeroed under the band; the first slot wins a tie as in the law.
- *Held by:* the widened `advection_walks_are_the_reference_walks`, `rise_origins`' count, `substance_data_densities_not_negative`.

**F12, the speed factor in one walk (`PowderPass._speed_walk`). Verdict: exact.**
- *Law copy:* `_speed_factor`, `_sinks`, `_lightest_powder_slot` and nine functions of `CellWorld`, compared one by one: the head test, body coverage whatever the solvent word, the skip as `is_room_taking`, the per-slot floored mass, the carrier's amount and raw mass, the lighter powder, and the rules in the law's order with the division behind `carrier >= LIQ_MIN_Q`.
- *The early reads* (`dens[sub]`, the density of every room-taking slot) change no value, given that every id a slot holds is a row of the table.
- *Held by:* `powder_speed_walk_is_the_speed_factor` on the bench, `powder_speed_walks_count`, `powder_walks_are_the_reference_walks`.
- *Likely later breach:* a change to one of the twelve law functions made on one side. The bench fails; for thirteen branches it is the only holder, which the design says.

### The Review Focus list

1. **"One tick ago" that is not (W9, W10).** Held by `heat_relax_by_marks_guard` (six witnesses), `heat_relaxed_cells_second_run_in_a_tick`, `gas_snap_by_marks_guard`, `gas_snap_passed_count`, `soak_loaded_mid_run`. One clause is untrue as written: "a world loaded mid-run ... makes the record say nothing" is not so for W10 (Important 1, Minor 3).
2. **A stale word that no hash shows (W10).** Held: `fields_differ` compares fourteen field arrays in every W10 test and behind every tick of `run_pair`; my fuzz compares them behind every operation.
3. **A count that keeps its name and loses its meaning (F10).** Held: `heat_clamped_pairs_count` pins `[clamped_pairs, conductivities_formed]` as `[4, 0]` and `[4, 3]`; the differential pins `[1, 16]`, `[2, 14]`, `[2, 32]`.
4. **A timed double that repeats a `run` and not its rule.** Held for the counts by `soak_timed_doubles_in_step` and `powder_substeps_count`. One gap, time only: a double that walks a substep `_begin_substep` refused is seen by no test (parked item 12, stands).
5. **A comparison made empty.** Held: `run_pair` stops on an off run whose `substeps_walked`, `quiet_begin` or `snap_passed` says a rule ran, and the named soak scenes assert `w6` to `w10` above 0.
6. **A scratch array or a record read before it was sized or written.** Held by `powder_head_return_exact`'s `second_world` and `powder_second_world_resizes`. No run of record or of mine met a script error.
7. **A state the law functions answer and no tick makes (F12).** Held by the bench's 32 targets for each of three powders; every state the plan's item names is among them.

### Triage of the parked list

| # | Item | Verdict | Reason and fix |
|---|---|---|---|
| 1 | `chunk_sleep_quiet_fill_is_the_walk` does not assert `quiet_begin` 0 behind a marked tick | STANDS | `chunk_sleep_quiet_begin_count` pins it (`[0, 3, 4]` behind the marked tick). |
| 2 | One long comment wrap in the soak suite | STANDS | Polish; mend only if the file is open. |
| 3 | `_relax` compares the list twice a call | STANDS | A statement change under `src` behind the equality gates, for a comparison of a few hundred integers. Not worth re-running the gates. |
| 4 | W9's guard has no clause on `props` | STANDS | W4 and W10 have none either; an identity clause would not see a row changed in place, and `CLAUDE.md` already puts both under `mark_all()`. |
| 5 | The `load` witness's count is not pinned | FIX in the wave | Minor 6. |
| 6 | The `two_begin_ticks` witness does not assert its staged flags | FIX in the wave | Minor 7. |
| 7 | Three ragged comment wraps | STANDS | Polish; mend only if the files are open. |
| 8 | The 64-bit argument in `heat_pass.gd`'s comment | FIX in the wave | Minor 10. Comment only. |
| 9 | `test_static_guards.gd`'s comment names the walk's conductivity, not its clamp | FIX in the wave | Minor 11. The round touched the file. |
| 10 | One 77-character comment line | STANDS | Forced by a test's name. |
| 11 | A failed take's hash is still compared | FIX in the wave | With Important 2, same lines. |
| 12 | The timed powder double walking a refused substep is seen by no test | STANDS | Time only; the coverage row says so honestly. A count in the double would be a new thing to keep. |
| 13 | The skip's markers name three functions of the five it stands for | STANDS | The docstring names all five, and the bench's dissolved-slot cases fail on a one-sided change. Two more marker lines would move the list's 172 in every document that quotes it. |
| 14 | `tests/COVERAGE.md` line 1247 untrue of W10 | MUST FIX before the merge | Important 1. |
| 15 | "only when no chunk of the world holds powder or a carry" | FIX in the wave | Minor 4. |
| 16 | "for the rest of that pass's life on that world" | FIX in the wave | Minor 5. It goes into `CLAUDE.md` by the suggested wording. |
| 17 | The design does not say W10 can be on from the first snapshot | FIX in the wave | With Important 1: the same sentence serves both. |
| 18 | Proofs pointed at in the git-ignored workspace | FIX in the wave | Minor 8. |
| 19 | The induction's three cases in one chain of sentences | STANDS | The text is true; I could follow it. Break it only if the paragraph is edited for item 17. |

### Issues

#### Critical (Must Fix)

None.

#### Important (Should Fix)

1. **A coverage row untrue of W10.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/tests/COVERAGE.md:1247`
   - *What is wrong:* the row says every rule that looks back one tick, W10's chain included, "is off for the first tick behind a load". W10's chain starts at the new pass's whole refresh, so the rule can be on in the first snapshot. In a `CellTick` that snapshot passes nothing by only because the new sleeper starts with every chunk marked. The row then names `gas_snap_by_marks_guard` as holding the claim, whose `load` witness stages the opposite: a new pass whose first snapshot passes chunk 1 by (its count is not pinned: Minor 6).
   - *Why it matters:* the row is what a later reader takes as the guarantee behind a load, and it names a test for a thing that is not so.
   - *Fix:* say for W9 "has no record, so the first relaxation weighs every listed cell", and for W10 "starts its chain at the whole refresh, so the rule may be on from the first snapshot, which in a `CellTick` passes nothing by because the new sleeper starts with every chunk marked". Name the `load` witness for what it shows. In the same file at line 1243, drop "not as 16.5's text gives its guard" (16.5 now gives the chain) and bring "PS3-R1 to PS3-R15" up to date. Add the same sentence to the design at line 396 (parked item 17).

2. **The timing summary can say "within the bound" over takes whose hashes differ.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/tests/perf/passes/gates/round-3/summarize.py.txt:249-269`
   - *What is wrong:* `STATE HASHES DIFFER` and `NO HASH` are printed below the verdict and are not among the reasons in `why`. A figure whose start and head takes ended in different states still gets "the ratio is within the bound".
   - *Why it matters:* the controller's runs of record are read from this script, and a differing hash between the trees is exactly the round's promise broken. The verdict line must not read green over it.
   - *Fix:* form the hash reading before `why`; append "state hashes differ between takes" and "a take printed no hash" to `why`. Leave a take that exited non-0 out of the hash comparison (parked item 11). Show it on a folder with one hash altered by hand, and that `logs/indicative/` still reads as it does. Do this before the runs of record.

#### Minor (Nice to Have)

3. **The plan's Review Focus item 1 carries the same load clause.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/docs/superpowers/plans/2026-12-31-pass-speed-round-3.md:57`. Its "As built" note covers the early return and not the load. Add one clause: for W10 a load starts a new chain on a whole refresh.
4. **W7's wording is slightly more than the code.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/docs/superpowers/specs/2026-12-28-pass-speed-design.md:400` and `:445`. With `head_return` off and no chunk active, `_find_holders` makes no search and W7 passes every substep by even where powder lies. Add "while some chunk is active".
5. **"For the rest of that pass's life on that world" is stronger than the code.** The same design at `:410`, `:435` and `:504`, and bullet (c) of `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/.superpowers/sdd/2026-12-31-pass-speed-round-3/claude-md-suggested-wording.md`. The chain starts again when the pass is next handed another world. Write what the code's comment says: "until `run` next refreshes a field whole".
6. **Pin the `load` witness's count.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/tests/unit/test_gas_pass.gd:2992` passes -1 for the count. By the staged flags (`neighbour_woken` `[0, 1, 0]`, 24 by 8) the rule's side passes chunk 1 by: 64 against 0. Pin it and change "may pass" to "passes" at `:2927`. I derived 64 and did not run it.
7. **Assert the `two_begin_ticks` witness's staged flags.** The same file at `:2932-2937`. The mutation log `task-4/mut-2-ticks-loosened.log` shows the witness is not vacuous today; the assertion keeps it so.
8. **Pointers into the git-ignored workspace.** The same design at `:384` and in 16.6, and `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/tests/COVERAGE.md:1243`, point at proofs and mutation logs under `.superpowers/sdd/`. Name the archive folder `docs/superpowers/sdd-records/2026-12-31-pass-speed-round-3/` once the records are moved.
9. **W10's comment does not name the premise that a refresh reads its own cell alone.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/src/cells/gas_pass.gd:252-276`. The premise is older than the round (`refresh_touched` leans on it) and true today. One sentence in the comment and in 16.5 would name it. Optional: a small test that refreshes one cell before and after every other cell is written and finds its seven words unchanged.
10. **The 64-bit argument for F10.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/src/cells/heat_pass.gd:268-270`. Replace the appeal to "a state the law bounds" with the direct bound given under F10 above. Comment only; show it by the comment-stripped text being byte-equal.
11. **An older comment in the static guards.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/tests/unit/test_static_guards.gd` names the walk's conductivity, not its clamp, among the places `mul_div` is written out (parked item 9).
12. **E4's "sixteen hash lines" hold thirteen hashes.** `/Users/zholobov/src/gd-alchemy-proto/.worktrees/round-3/tests/perf/passes/gates/round-3/e4.sh.txt` and the design at `:471`. The idle probe's three lines each match "tick " once in "a tick mean" with no number. The base file has the same form, so the diff is sound. Older than the round; say "sixteen lines, thirteen hashes" or leave it.

### The rulings

None of PS3-R1 to PS3-R17 is judged wrong.

- **PS3-R10** (the chain of looks) is right, and its cost is as said: a broken chain never mends on that world. In my fuzz's variants with lone `begin_tick`s the chain stood broken behind 14 883 of 15 000 operations, so a harness that drives the passes by hand gets little of W10. No `CellTick` breaks it.
- **PS3-R16** (the timing runs behind this review) has one consequence to keep in view: this review's "with fixes" is on exactness alone. A miss of M2 is, by the design's own words, looked into before the branch is offered.
- I read PS3-R1 to PS3-R17 as the ledger gives them (each cut at 900 characters) and the Task 4 and Task 5 ruling files whole.

### Declined to judge

- **The timing of the round** (M1, M2, M4, M5, the record's section 9): absent by PS3-R16; no figure was read, and none under this machine's load would be evidence.
- **The windowed GPU runs:** no stage's text changed, none was run.
- **Whether `LiquidBridge._changed` sees every change a build can make to a cell** (a dissolved portion, for one): older than the round and leaned on by W4 since round 1. I read it and found no case, and did not prove it.
- **Scenes with a liquid solver, a burner or reactions under hand-driven sequences:** my fuzz has none; the soak's pair scenes and E4 carry those.
- **Not read:** the added comments of `tests/unit/test_gas_advection.gd` in full; the bodies of the powder suite's diff past its first 260 lines and of the soak's past its first 330, beyond what is named above; `reports/task-*.md` and `task-N-review.md` in the workspace (I sampled the mutation logs of Tasks 1 to 4 and 9 in their place); `logs/indicative/` of the gates; `m2`, `m4` and `m5` beyond their heads and takes.
- **Minor 6's figure of 64** is derived, not run.

### Recommendations

- **Dispatch one small wave:** Important 1 and 2, Minors 3 to 8, and 10 and 11 if `src` comments may change behind the gates. It owes the gas, heat and soak suites, the static guards, and the whole suite once; it owes no hash run if `src` changes by comments alone and that is shown.
- **Fix Important 2 before the timing runs of record,** so their summary cannot read green wrongly.
- **Add one clause to 16.7 and to bullet (c) of the suggested `CLAUDE.md` wording:** a mark counts only on the sleeper the passes are handed. Variant E shows a heat run handed another sleeper leaving the gas field stale; variants B and C show W4 has had the same exposure since round 1. This is for the owner's record, not a defect of the round.
- **When `ChunkSleep.begin_tick`'s walk next gains an output,** extend `PassSpeedHelpers.sleepers_differ` in the same change; W8's test sees nothing it does not compare.
- **Keep the fuzz source** if a later round adds a rule that reads marks: variant F is a cheap check that took under three minutes.

### Assessment

**Ready to merge?** With fixes

**Reasoning:** No result can change: all five rules and three forms are exact by derivation, by the round's own tests and mutation logs, and by a 15 000-operation fuzz with every rule passing work by. The fixes are one untrue coverage row and the timing summary's verdict line, plus a small wave of wording and two test pins; none touches a statement under `src`.
