# Pass speed: the cell world's CPU passes made faster, every result unchanged

Date: 2026-12-28. Status: **built on 2026-12-28**, by the plan `docs/superpowers/plans/2026-12-28-pass-speed.md` on `feature/pass-speed`, its gates (section 7) green on the run of record, on `4cfd9c9` (`tests/perf/passes/REPORT.md`); merged into `experiment/blocky-grid` on 2026-12-28 (a fast-forward to `4b7826c`, after the final review, its fix wave and the suite on the merged tree: 1121 of 1121) and not pushed. Round 2 (section 9) is admitted in section 15; the owner confirmed its plan on 2026-12-28 ("yes to all four"). Approved by the owner on 2026-12-28 ("yes", then "to both": to the question whether the design is approved as written, and to the question whether W1 to W5 should be in the build of the playtest of 2027-01-03); builder-checked the same day before it was put to the owner, the check's findings written in (section 14).

It sits beside the core design (`2026-10-11-coarse-grid-core-design.md`, "core"), the exact arithmetic design (`2026-10-20-exact-arithmetic-design.md`, "exact") and the liquids design (`2026-11-02-liquids-design.md`, "liquids"), and changes no law of any of them: it changes how much of the world the passes walk to reach the results those laws already give. Its own numbers: the goals V1 to V4, the rules W1 to W5, the gates E1 to E5 and M1 to M3, the controller's calls C1 to C15, the risks 1 to 8.

The evidence is one throwaway spike on the sources of `40d9f59`, kept at `tests/perf/passes/spike-1/` (`README.md`, `report.md`, one diff a candidate under `diffs/`, the logs, and the controller's own runs under `controller-checks/`). A second spike, on what is left of the tick after this design's rules, was running when this was written; it bears on section 9 only.

**Milliseconds in this document come in two scales, and each figure says which.** "The record's" are the take of 2026-12-27 on `5eaa4ea` at machine load 8 (`tests/perf/liquids/REPORT.md`, the section "The tick's CPU side with liquid in the world"). "The spike's" were taken on 2026-12-28 while other projects' test runs held the machine at load 9 to 33, and run at about twice the record's for the same code (the same tick: 117 ms in the record, 250 in the spike). Between two trees taken in turn under the same load the **ratio** is the finding; counts (cells walked, chunks visited, pairs listed) do not depend on load at all.

## 1. Intent

A tick of the cell world runs every 100 ms on the main thread. With a poured pool moving, its CPU side costs 117.3 ms on average and 140.0 at its longest (the record's), before the liquid solver's own 17.9 to 40.8 ms on the device: the game cannot keep its period while liquid moves. Where the 117 go: gas 63.0 (the snapshot 13.5, links 3.4, advection 28.9, diffusion 9.4, the rest the trap and pooling), powder 20.4, the bridge's build 16.4, heat 12.4, the bridge's apply 4.4.

On 2026-12-28 the owner chose to make these passes faster in GDScript before any native code ("3-speed up passes"), and, asked whether the aim is a tick that fits its 100 ms or as fast as result-identical changes can take it, answered "as fast as possible".

Spike 1 counted what the passes do in that tick, and most of the walking does nothing. The powder pass walks every cell of 99 chunks three times in a world that holds no powder. Diffusion lists 8 901 pairs, 7 736 of them between two cells that each hold one portion of the same gas, and moves nothing. Advection processes 21 547 origin cells over its ten substeps to make 2.5 exchanges. Heat visits 99 chunks of which 41 move no quantum. One flag a chunk wakes every pass on that chunk and its eight neighbours, whatever changed there.

This design takes the four rules the spike proved and the one rewrite it measured, states what each leans on, and says how a tree that has them is held, tick for tick, to a tree that does not. Section 9 is the rule by which further speed-ups are admitted, because "as fast as possible" does not end with these five.

## 2. Goals, non-goals, anti-goals

- **V1 Every result unchanged.** For any world and any inputs, the state after every tick with the rules on equals the state with them off: the tick's `state_hash`, the world's, and every array of the gas field. Equal, not close.
- **V2 Faster where it was slow.** With a pool moving, the tick's CPU side is at most 60 percent of what it is at `40d9f59`, by the ratio of means over alternating takes (M1). The spike's combined tree measured 52 percent.
- **V3 Nothing slower.** The resting tick, a pour of sand and a puff of steam cost no more than at `40d9f59` (M2).
- **V4 Each rule is held by something that fails when the rule is broken** (the project's standing rule): a switch, a differential test, and a mutation check for each (section 7).

Non-goals, each named:

- **The 100 ms period as a promise.** Applied to the record's 117 ms the measured ratio gives about 60 ms for the CPU side, which is an expectation and not a measurement; with the solver's 18 to 41 ms a tick with liquid moving would then stand near its period. This design promises the ratio (V2), not the period.
- **The liquid solver's cost on the device.** Liquids plan Task 22c stays unbuilt by the owner's word of 2026-12-28 ("4-skip for now").
- **Native code.** The owner chose GDScript first.
- **The gas gates accepted unmet** (the 8 ms busy gate, 2026-10-20; the throughput gate G5, 2026-11-02). Their lines stay as they are; the gas probe will print whatever it measures.
- **The bridge's build and apply, pooling, links, the bodies' rebuild.** They are what is left after this design (section 9); spike 2 is measuring them.

Anti-goals:

- **Any change of a result.** No golden, no pinned figure and no `.tres` changes; a speed-up that would move one is not in this design and is not admitted by section 9 (section 10 lists the ones seen, for the owner).
- **A rule that puts a new duty on every future writer of the world for a small gain.** This is why the spike's candidate 2 is left out (section 3.2).
- **A rule proven only by "the probes' hashes were equal".** The probes hold no powder, no bodies, no burner and no reactions. Every rule has tests in the unit suite that fail when it is broken.
- **Cost added to the resting tick.**
- `@warning_ignore`, a float in the cell world's update path, C# or C++.

## 3. The approaches

### 3.1 How far to go

- **A. The proven set and stop.** Build the spike's candidates that passed. About half the tick's CPU side, known today; nothing more is looked for.
- **B. The proven set now, then rounds of measure-then-build under one admission rule** (section 9). Each further speed-up is first measured in a spike, must leave every result identical under the same oracle, and enters the plan with its invariant and its failing test. The work ends when a round's best candidate saves under 2 percent of the tick, or when what is left is work the laws ask for. **Chosen** (the controller's recommendation; it is what "as fast as possible" asks for under V1).
- **C. B, and rules that change results** (a band around the gas kind's closed rule, a heat threshold, fewer advection substeps: section 10). Not taken: they change what the player sees, each would need the owner's eyes on behaviour, and the playtest of 2027-01-03 should judge the game the laws now give. They are listed with what bounds them so the owner can open any of them.

Also considered and not taken: **splitting the sleeper's one flag into a flag a pass** (W4 is the one case the counts support; a general split has no measured gain behind it), and **spreading a tick's passes over several frames** (it changes when a frame sees a tick's result, not what a tick costs; it is a change of the frame loop, outside the cell world).

### 3.2 Which of the spike's six candidates

The spike's milliseconds, `moving` scene, each candidate alone against the untouched tree, mean of three alternating takes (`tests/perf/passes/spike-1/logs/timing-summary.md`):

| spike's candidate | its own part, ms | what it leans on | here |
|---|---|---|---|
| 1 powder passes by a chunk with no powder | powder 42.6 to 1.3 | the pass's own scratch and walk order | **W1** |
| 3 advection passes by a segment with no live cell | advection 61.6 to 21.9 | a column changes only by an exchange in it | **W2** |
| 3 diffusion tests a cached sole gas first | diffusion 18.9 to 5.2 | the field current where diffusion reads it, as today | **W3** |
| 4 heat passes by a chunk that was not itself marked | heat 26.2 to 21.0 | every write marks its chunk, as sleeping already requires | **W4** |
| 6 the snapshot's refresh as one loop, same statements | snapshot 28.1 to 13.3 (3.37 to 0.91 us a cell) | the field's laws written a second time | **W5** |
| 2 the snapshot refreshes only cells marked since the last one | snapshot 28.1 to 18.8 alone; **13.3 to 10.7 on top of candidate 6** | every write marks the very cell it writes | **left out** (C3) |
| 5 the bridge's build leaves an unchanged cell alone | not built: 102 of 2 377 cells are unchanged a tick, a bound of about 0.7 ms | | **left out** |

Candidate 2 is left out because of what it costs against what it adds. Today a write must mark some cell of its chunk; candidate 2 needs the written cell itself, from every writer the world has and will have (the unit suite already holds one caller that writes without marking, `gas_marking`), and it puts work into every one of about 6 000 marks a tick. On top of W5 it saves 2.6 of the spike's milliseconds, about 1 percent of the tick. The combined tree's 128.8 ms held it; without it the expectation is about 131 of 250.

## 4. What the owner decided

- 2026-12-28, 02:50: "3-speed up passes" (over a native-code spike and over leaving the tick as it is), and "4-skip for now" for Task 22c.
- 2026-12-28, about 03:35: "as fast as possible" (to the question in section 1).

- 2026-12-28, about 06:40: "yes" and "to both": the design is approved as written, and W1 to W5 are to be in the build the owner plays on 2027-01-03. The controller reads the second as the owner's word for merging `feature/pass-speed` into `experiment/blocky-grid`, locally and with nothing pushed, once this design's gates are green (section 7), and has told the owner so.

Everything else here is the controller's and is listed in section 13 for the owner's correction. The bar V1 was told to the owner on 2026-12-28 as the controller's call ("every change must leave every result identical") before the answer above.

## 5. The rules

Each rule has a **switch**: a boolean member of its pass, `true` by default, which a test sets `false` to get the walk as it is today. The off road is the same code without the rule's test, so it costs one read a chunk or a pair. Nothing a rule adds is state: none of it is hashed or saved, a loaded world starts with it rebuilt, and the design's state hash and save formats do not change.

### 5.1 W1 The powder pass passes by a chunk that holds no powder

At the start of each of the pass's three substeps a flag a chunk says whether the chunk holds powder: some slot of one of its cells is powder-owned, or some cell of it carries a fall carry that is not 0. A grain that moves into a chunk during the substep sets that chunk's flag. The vertical phase, the diagonal phase, the rest rule and the settle pass by an active chunk whose flag is 0, as they pass by a chunk that is not active.

*Why nothing moves.* A chunk with no powder-owned slot and no carry at a substep's start has nothing to fall, rest or settle, except grains that enter it during the substep. A move goes one row down, every walk goes bottom up and a unit owns its columns, so a grain enters only cells its phase has already walked; the entry sets the flag so the rest rule and the settle of that substep see the carry it brings. The pass's scratch (the moved and fed flags) is filled whole at the run's and the substep's start, so a chunk passed by leaves nothing stale. A slot that is powder-owned with no amount only makes the flag say "powder" where there is none, which is the old walk.

*How the flag is found* (measured: powder 42.6 to 1.3 ms with it, and the resting tick unchanged): the engine's search of the owners' array for the powder owner, jumping to the next cell at each find, and the engine's count of zeros in the carries with a walk of them only when one is not 0. No count kept by the world. (2026-12-28, the plan's ledger ruling PS-R21: the search is not made when no chunk is active. Gate M2 measured the resting tick again at a lower load, and the three searches a tick stood out of it: 0.746 to 0.829 ms in the bridge probe's `rest` scene, a ratio of 1.111 against the gate's 1.10. With no chunk active no walk of the pass reads a flag, so nothing else changes.)

*Switch:* `PowderPass.pass_by_empty`.

### 5.2 W2 Advection passes by a column segment with no live cell

A segment is one column's cells within one chunk row. When the columns are listed, a segment the listing walked is recorded, and it is recorded as live when one of its origin cells has a feeding slot. In each substep a listed segment that is not live is passed by; a segment that is processed starts the substep as not live, and becomes live again through a cell of it that has a feeding slot, or through an exchange, which makes the segments of its cell, of the cell above and of the cell below live. A segment the listing did not walk (its chunk was marked during the run) is processed whole, as today.

*Why nothing moves.* Within one advection run a column's cells change only by an exchange in that column, which writes and refreshes its cell and the one above. A cell's feeding slot reads the cell and the one above only. So a cell no exchange touched keeps the verdict the listing gave it, and the listing leaves every origin cell without a feeding slot at a carry of 0, which writes nothing when processed.

*Switch:* `GasPass.pass_by_dead`, which the gas pass hands to its advection at every run (the advection object is made inside the gas pass's first run, so a switch on it alone could not be off from the first tick).

### 5.3 W3 Diffusion tests the cached sole gas before listing a pair

The gas field keeps, for each cell, the substance of the cell's one gas-owned portion, or -1 when it holds none or several: `GasField.sole`, written by the refresh with the rest of the cell's figures, and equal by definition to what `GasPass._sole_gas` returns for the cell. Diffusion does not call its pair's listing when both cells' `sole` is the same substance.

*Why nothing moves.* The listing returns without listing anything for such a pair (it is its own early return, the one 7 736 of 8 901 pairs take); every early return of the listing lists nothing, so their order is free. The field is current for the cells diffusion reads exactly as it must already be for their `kind` and `perm`.

*Switch:* `GasPass.sole_first`.

### 5.4 W4 Heat passes by an active chunk that was not itself marked

Today the heat pass visits a chunk that is heat-active or active, and a chunk is active when it or one of its eight neighbours was marked. Under W4 it passes by a chunk that is not heat-active and is active **only because a neighbour was marked**: one that `begin_tick` made active without the chunk itself having been marked since the `begin_tick` before, and that nothing has marked since.

The sleeper says which chunks those are, and it is the only one that can: `begin_tick`, where it computes `active` from `changed`, also writes `ChunkSleep.neighbour_woken`, 1 where the chunk comes out active and its own `changed` was 0, and 0 everywhere else; `mark_all` clears it. The pass passes by a chunk when `heat_active` is 0 and `neighbour_woken` is 1, in a run that began with no chunk marked since `begin_tick` (the second correction below; this section first read the chunk's own `changed` live). `mark_cell` does not change, so a mark costs what it costs today. An `active` flag set by hand is never passed by: a test that steps the sleeper and then writes `active` itself (the helper `half_awake`, which `heat_visits_transport_active` uses) leaves `neighbour_woken` at 0, so its chunk is visited as today. (A `heat_active` or a `changed` cleared by hand on a chunk whose cells were written is a write with its mark taken away, which neither this rule nor exact sleeping can hold.)

The rule applies only when this run makes one conduction cycle and every chunk was last visited by a run of one cycle. The flux of a pair divides by the number of cycles, so "no pair of this chunk moved a quantum the last time it was visited" says nothing about a run with another number. The sleeper keeps the record (`ChunkSleep.heat_cycles`, 0 before any run and after `mark_all`): a run of more than one cycle writes its number of cycles there; a run of one cycle writes 1 when it visited every chunk, as the first run after `mark_all` does; any other run leaves the record as it was. The rule is on for a run of one cycle that finds 1; with any other history the pass visits as today. Only tests set more than one cycle.

(Corrected on 2026-12-28, during the build; ledger ruling PS-R15. This section first had the sleeper record the cycles of the run that last wrote `heat_active`, whatever that run visited. A run of two cycles, then a run of one cycle that visits nothing, then a run of one cycle would have found 1 and passed by a chunk whose pairs were last weighed at two cycles, where today's pass visits it and may move a quantum. The game never changes its cycles, so no playable state was at stake; the plan's test `heat_cycles_record_outlives_idle_run` holds the corrected record, and the mutation that puts the first wording back fails it.)

(Corrected a second time on 2026-12-28, during the build; ledger ruling PS-R16. As first built, the rule was exact only where every `begin_tick` is followed by one heat run with no mark between: the tick's own flow, where `CellTick.run_tick` calls the two side by side and nothing else calls `begin_tick`. A caller outside that flow could part the rule on from the rule off in two ways, both shown by a probe of the build: a mark made after `begin_tick` in a sleeping chunk beside a chunk woken by a neighbour alone, whose pair across the border only the passed-by chunk would have weighed; and a `begin_tick` with no heat run behind it, which spends a mark the heat pass never saw. Two guards close both. The rule is off for a run that begins with any chunk marked since `begin_tick`, which is why the walk no longer reads the chunk's own `changed`. And the sleeper keeps its `ticks` at the last heat run (`ChunkSleep.heat_ticks`): a run that finds more than one `begin_tick` since then clears the record of the cycles above, so the rule stays off until a run of one cycle has again visited every chunk. With the two, the rule leans only on what exact sleeping already requires, that every write marks its own cell's chunk; under today's pass a write marked in a neighbouring chunk alone would still have been visited, so the rule is the stricter reader of that contract. In the tick's flow neither guard fires, and the measured counts stand.)

(The spike measured the same rule in another form, a counter written at every mark. Inside the tick's flow the two pass by the same chunks, since nothing marks between `begin_tick` and the heat pass; outside it, where a test sets the flags by hand, this form visits at least what the spike's did. The build confirms the first by the probe's own line: 67.3 chunks visited on average and 68 at most in `moving`, where the untouched tree visits 99.6; and 42 of 60 in the idle probe's marked pool.)

*Why nothing moves.* A chunk that is not heat-active and that nothing marked since the last heat run began holds pairs whose cells have not changed since the run that last weighed them, a run of one cycle like this one (the record above), in which no pair of the chunk moved a quantum (a pair that moves keeps both its chunks heat-active, and the pass's flux application marks the cells it changes), so none moves now. A pair it shares with a visited chunk is exchanged by that chunk: the walk's own rule for a pair across a chunk border, read through the new predicate, lists the pair from whichever side is visited, and with one cycle the predicate gives one answer for a chunk throughout the walk (the pass's own marks come after it). It leans on every write of a slot or of energy marking its chunk, which exact sleeping (exact, P5) already requires of every writer, and on the table of properties not changing during a world's life, which exact sleeping leans on too.

*Switch:* `HeatPass.by_marks`.

### 5.5 W5 The gas field's refresh in one loop

`GasField.refresh_list(world, props, cells, n)` refreshes the first `n` cells of a list with the statements of `refresh_cell` in one loop: the world's and the table's arrays read through locals taken once; the mass, the thermal mass, the kind, the density and the permeability written in place, where `refresh_cell` calls a function for each; the thermal mass's walk of the slots folded into the one walk; `sole` (W3) written in the same walk. The snapshot lists the cells it refreshes (those of the chunks that are active or changed, as today) and hands the list over.

`refresh_cell` stays, with its text, for its other callers (advection's two calls, the touched cells' refresh, and `refresh_all`, which a new world and many tests go through), and writes `sole` too. The field's per-cell law functions (`tau_of`, `capacity_of` and the kind, density and permeability functions beside them) stay as the law's text.

*Why nothing moves.* The statements are the same. That is held by test, not by reading: section 7's E2 compares the list form with `refresh_cell` and with the law functions, word for word, on a world that holds every kind and every owner.

*No switch:* the two forms are compared directly.

### 5.6 What the rules give, measured

The spike's combined tree (W1 to W5 and candidate 2), `moving`, mean of three alternating takes and their range: the whole tick 250.0 (218.4 to 267.9) to 128.8 (111.7 to 137.5) ms; gas 135.0 to 59.1; powder 42.6 to 1.3; heat 26.2 to 20.5; the build, untouched, 35.4 and 36.8. `layered_moving`: 256.9 to 136.5. Every state hash of the bridge probe's five scenes and of the idle probe's rows equal to the untouched tree's; the unit suite 1 077 of 1 077 with no script error, in each candidate's tree and in the combined one.

Where powder falls and gas moves, which the spike's probes do not hold, the controller ran the gas probe of record on both trees, twelve rounds in turn (`controller-checks/gas_side_summary.txt`): every line equal once the milliseconds and the timing gates are taken out; the pour's first tick 52.2 to 31.7 ms (median, whole tick), the puff's first tick 115.0 to 27.6, the resting tick 1.230 to 1.203.

## 6. Numbers

No constant of any law changes and none is added. The figures this design is held to are section 7's.

## 7. Acceptance

### 7.1 Equality, in the unit suite

- **E1 The differential soak.** A set of scenes is run twice from the same start, once with every switch on and once with every switch off, and after every tick the two ticks' `state_hash` are equal and the two gas fields are equal array for array (`sole` included, against `_sole_gas`). The set holds, between its scenes: powder falling across chunk borders in both unit orders; a pool moving under the stub solver's laid readbacks (the bridge probe's `moving` and `layered_moving` layings); powder falling into that pool; a puff of gas and a front of air sinking through steam across a chunk border; a burner under a vessel with liquid; paint events in the middle of a run; a scene that falls asleep and is woken. Each scene runs until it sleeps or for 60 ticks, whichever is first, and carries the vacuity guard the suite's sleeping tests carry: the run with the switches on must have passed by something (a count above 0 for each rule the scene is there for) while the world was still changing. (2026-12-28, after the build; the final review's Important 2, ledger ruling PS-R23: two clauses of this item are not what was built. `sole` is compared between the two runs, array for array, and is held to `_sole_gas` at the end of `GasPass.run` by `gas_field_exact_at_tick_end` (the plan's L8), not in the soak: after the gas pass the tick's handoffs and the bridge's apply write the world, and the field is brought current by the next snapshot. And not every scene runs until it sleeps or for 60 ticks: seven run 60 ticks whether they sleep or not (`soak_powder_across_chunks`, in both of its pairs, `soak_pool_moving`, `soak_layered_pool_moving`, `soak_powder_into_pool`, `soak_puff_and_sinking_front`, `soak_burner_under_liquid` and `soak_burner_under_moving_pool`, the tenth scene, added by the final review's fix wave); `soak_sleeps_and_wakes` runs until it sleeps, for at most 300 ticks, and then until it sleeps again or for 60; `soak_loaded_mid_run` runs 8 ticks and 12 more after the load; `soak_timed_doubles_in_step` runs 10 ticks, with every rule on in both of its runs.)
- **E2 Each rule's own tests**, each with a mutation check recorded in the task's report (the rule's safety clause removed, the test seen to fail, the run made through `tests/godot_safe.sh`):
  - W1: a grain that crosses from a chunk into a powder-free chunk below with a carry remainder, which that substep's rest rule must clear or keep, both unit orders; a stale carry in a powder-free cell, which the rest rule must still clear and mark; a grain that leaves a chunk in the tick's first substep so the chunk holds no powder at the second (risk 3).
  - W2: a sinking front that makes a feeding cell below an exchange within one substep and crosses into a chunk that was neither active nor marked, both unit orders.
  - W3: a pair where one cell gains a second gas portion between the snapshot and diffusion (by a link or an exchange), which must then be listed; `gas_field_exact_at_tick_end` extended to `sole`.
  - W4: a chunk woken only by its neighbour's mark beside a chunk whose border cell was written: the pair across the border is still exchanged, by the written chunk; the same scene with two conduction cycles a tick, where the rule is off; a run of two cycles followed by a run of one on the same sleeper, where the first run of one visits as today (a pair that moved nothing at half the rate moves at the full one); the same with a run of one cycle that visits nothing set between the two, where the record of two cycles outlives the idle run; a mark made after `begin_tick` in a sleeping chunk beside a neighbour-woken one, and a `begin_tick` with no heat run behind it, where the pass visits as today; `heat_visits_transport_active` and `heat_exact_sleeping` stay green unedited, and so does the helper `half_awake`.
  - W5: `refresh_list` against `refresh_cell` and against the law functions, every array, on a world holding a wall, a sky cell, a closed cell, a pile, body coverage, a dissolved portion, a gas-only cell, an empty cell and a cell at each side of each threshold of the kind rule.
- **E3 Counts.** Each rule keeps one count of its last run that a test can read, at the grain of a chunk, a segment or a pair, never a cell: chunks the powder pass walked, segments advection passed by, pairs diffusion did not hand to the listing, chunks heat visited. A test per rule pins the count in one small hand-derived scene (the powder pass walks 0 chunks of a world with no powder and all chunks awake; and so on). These are the tests that fail first.

### 7.2 Equality, by the probes

- **E4** `tests/perf/liquids/bridge_probe.gd -- --parts` prints, plain and timed, the state hashes it prints at `40d9f59`: `rest` -5445726393865922208, `moving` 3357900841158740455, `layered` -2226457793012063214, `layered_moving` 974940593262287895, `empty` 4583966146953827430; `tests/perf/liquids/idle_probe.gd -- --parts` prints -2122350584984973696 in its three rows; `tests/perf/gas_probe.gd` prints the lines it prints at `40d9f59` once the milliseconds and the timing gates are taken out. The timed doubles under `tests/perf/liquids/` are kept in step with the passes they mirror, which the bridge probe's own line holds ("the two state hashes are equal").
- **E5** The unit suite green with no warning and no script error; the headless integration runner at its norm (12 run, 1 passed, 0 failed, 11 skipped). No stage's text changes, so the windowed runs on the two drivers are not owed.

### 7.3 Measured

- **M1** On the machine of record, the branch's head against a scratch copy of `40d9f59`, the bridge probe's `moving` and `layered_moving` scenes taken in turn at least three times each with the load written beside each take: the ratio of the whole tick's means at most 0.60 in each scene. Heat's line reads 67.3 chunks visited on average and 68 at most in `moving`.
- **M2** By the same alternation: the bridge probe's `rest` scene and the idle probe's unmarked row no slower than at `40d9f59` (ratio of medians at most 1.10 over twelve takes, which is the takes' own spread); the gas probe's pour and puff ticks no slower, twelve rounds.
- **M3** The figures, each with its load, go into the record (`tests/perf/passes/REPORT.md`, new, with a pointer from the liquids report's section on the tick's CPU side), and `tests/COVERAGE.md` gets a row a rule and a row for the soak.

**When a measured gate misses.** The equality gates (E1 to E5) are the hard ones: a miss there stops the task. M1 and M2 are taken on a machine other projects load. If M1's ratio is over 0.60 after three alternating takes, twelve more are taken; if it is still over while the counts stand as designed (E3's tests green, heat's line at 67.3 and 68), the figures and their loads are recorded as they are and the miss is brought to the owner as a finding, not passed over and not waited out. A miss of M2 means a rule added cost where it should add none: the task is not done, and the probe's parts say where.

## 8. How it is built and measured

On `feature/pass-speed`, by a plan run task by task with a review a task, as the liquids plans were. **The plan of this design is W1 to W5 and nothing else**: a fixed list of tasks that ends with its own gates, record and coverage audit, so that the branch can be merged when they are green whatever section 9 later brings. One task a rule, in this order: W5 (the others read `sole` and the list), W3, W2, W1, W4; then the soak (E1), then the gates and the record (E4, E5, M1 to M3), then the coverage audit the project ends every plan with. Within a rule's task the order is: the count and its test, failing first (E3); the rule; the rule's own tests (E2), each mutation checked; the timed double brought in step. The plan does not wait for spike 2.

The merge into `experiment/blocky-grid` is the owner's to call, as every merge is; for W1 to W5 the owner called it on 2026-12-28 (section 4): before the playtest of 2027-01-03, once the gates are green. `project.godot` carries one line the owner's editor changed (`config/features`, "4.6" to "4.8") and is in no commit of this work: every task stages by path.

An equality test holds before the rule exists as well as after it, so it cannot fail first; the count's test is the one that does, and the mutation check is the equality test's proof that it can fail.

Every Godot run under `-d` goes through `tests/godot_safe.sh`. Milliseconds are taken as section 7.3 says, never from a single take.

## 9. Further speed-ups: the rule of admission

"As fast as possible" continues after W1 to W5. What is left of the spike's 137 ms in the combined tree's `moving` tick (one take at load 33, `spike-1/logs/time-r2-comb.log`): the bridge's build 38 to 40, advection 21.7, heat's pairs' walk 20.4, the snapshot 11.0 (of it the bodies' rebuild about 7), pooling 10.2, the bridge's apply 9.9, links 7.9, the touched cells' refresh 6.6, diffusion 5.0. Spike 2 is measuring these.

The rounds are not tasks of this design's plan (section 8). Each round is a short plan of its own under this design, written when its spike has reported: the admitted speed-ups as tasks, then that round's own gates (E4 and E5 again; M1's alternation against the head the round started from and against `40d9f59`; M2), its lines in the record, and its coverage audit. A round can start while an earlier one is unmerged, on the same branch.

A further speed-up is admitted into a round's plan by the controller, by a ruling in that plan's ledger and a dated section appended to this document, when all of these hold:

1. It was measured in a spike whose record is in the repository, and saves at least 2 percent of the whole tick in a moving scene, or its count shows the saving where the load hides it.
2. Every result is identical under section 7's probes (E4) and the unit suite in the spike's tree.
3. It comes with its invariant in words and the tests that fail when it is broken, and it is built under section 7's forms: a switch or a direct comparison, its own tests with mutation checks, a count, a place in the soak.
4. Where it writes a law's statements a second time, a test holds the two texts together on a world that reaches every branch of them.
5. It puts no duty on writers of the world beyond what exact sleeping already requires.

A candidate that fails 5, or that would change a result, goes to the owner with its measured bound and is not built without the owner's word. The rounds end when a round's best candidate saves under 2 percent of the tick, or when the spike shows that what is left is work the laws ask for; the last round's last task then writes what is left, and what it is made of, into the record.

## 10. Seen, and not in this design: speed-ups that would change results

For the owner. Each bound is the spike's milliseconds in `moving` (halve them for the record's scale), from `spike-1/report.md`, section 4.

- **A band around the gas kind's closed rule.** A full cell of the poured pool stands four quanta short of closed, so 476 cells change kind every tick, which forces the bodies' rebuild every tick. Bound: about 7 ms of rebuild and about 1 of the trap.
- **No heat pair under a temperature threshold.** 3 693 pairs a tick differ in temperature and move nothing, because the flux floors to no quantum. Bound: the pairs' walk, 18.7 ms.
- **Fewer advection substeps, or a tick's carry added at once.** 453 feeding cell-substeps a tick make 2.5 exchanges. Bound: 18.4 ms.

The controller's recommendation is to leave all three until after the playtest of 2027-01-03.

## 11. Risks

1. **The probes hold no powder, bodies, burner or reactions.** The hashes of E4 prove little about W1 and nothing about heat under a burner. The soak (E1) and each rule's tests (E2) carry that weight, which is why the soak's scenes are named.
2. **W4 removes a margin.** Today a write that forgot its mark is still seen by heat when a neighbouring chunk was marked. Under W4 it is not. Such a write is already a fault under exact sleeping, and the soak with the switches off is what would show one; none was seen in the spike (unit suite green, hashes equal).
3. **W1, a chunk that held powder earlier in the tick.** A chunk whose last grain leaves in the first substep has a flag of 0 at the second. What the rest rule and the settle would have done there must be nothing; the spike's hashes and the unit suite say so, and E2 names the test.
4. **W5 writes the field's laws a second time.** A later change to a law function that is not made in the list form would be a silent difference; E2's comparison on a world of every kind is what fails then.
5. **The measured form of W4 is not the form built** (a flag written by `begin_tick` in place of a counter at every mark). Inside the tick's flow they pass by the same chunks by section 5.4's argument, and M1's count of 67.3 and 68 is the check: a different count stops the task. Outside the flow (flags set by hand in tests) the form built visits more, never less.
6. **Measurement under load.** A single take can be off by a quarter. Gates are ratios of alternating takes, and counts where a count exists.
7. **The timed doubles drift from the passes.** They repeat each pass's `run` to time its parts; a rule added to a pass and not to its double makes the probe's parts lie. E4's equal-hash line holds the results; the task's review holds the parts.
8. **A later rule of section 9 leans on something this design removed.** The rules are independent of each other by construction (each has its own switch and its own count), and the soak runs them all at once and all off.

## 12. Left to the builder

- The names of the counts and of the scratch arrays; whether the powder flag's search is skipped when no chunk is active. Decided by the plan (L2 to L5): the switches `PowderPass.pass_by_empty`, `GasPass.pass_by_dead` (handed to `GasAdvection.pass_by_dead` at every run), `GasPass.sole_first` and `HeatPass.by_marks`; the counts `PowderPass.walked_chunks`, `GasAdvection.passed_segments`, `GasPass.same_sole_pairs` and `HeatPass.visited_chunks`, each counting what L3 says, and a fifth, `PowderPass.holder_searches`, the searches a run made; the scratch `PowderPass._holds`, `GasAdvection._seg_listed` and `_seg_live`, `GasPass._refresh_cells` and `_refresh_n`, and `HeatPass._rule_on`; the sleeper's `ChunkSleep.neighbour_woken`, `heat_cycles` and `heat_ticks`; the search is skipped when no chunk is active, and only then (L4 as amended by ledger ruling PS-R21, after gate M2's first run); W1's off road fills the flags with 1.
- The soak's scenes in detail (sizes, ticks, which helpers lay them), within E1's list, and where the suite's time allows more. Decided by the plan (L10): the nine scenes of `tests/unit/test_pass_speed_soak.gd` (ten since the final review's fix wave added `soak_burner_under_moving_pool`), each run until it sleeps or for 60 ticks (as built, for the ticks E1's dated note of 2026-12-28 gives scene by scene), among them a run loaded in its middle and one that holds the timed doubles to their passes.
- How the timed doubles are brought in step. Decided by the plan (L7): by shared methods; what a rule adds to a pass's `run` is a method that the pass's `run` and its double's `run` both call (`PowderPass._find_holders`, `HeatPass._enter` and `_leave`), so a double repeats calls and never a rule's text, and `soak_timed_doubles_in_step` holds the doubles' counts to the passes'.
- The layout of `tests/perf/passes/REPORT.md`. Decided by the plan (L11): Task 7's, in six sections (what was measured, where, how and when; equality; M1; M2; misses and findings; what is left of the tick), with the logs, the scripts as run and their summaries under `tests/perf/passes/gates/`.
- Whether `HeatPass._visits` stays static with the sleeper's arrays handed to it or becomes a method. Decided by the plan (L6): it is a method reading `_rule_on`, which the run sets once at its head; nothing outside the pass and its timed double calls it.

## 13. The controller's calls, for the owner's correction

- **C1** The bar is V1, every result identical; no golden and no pin moves.
- **C2** Approach B: the proven rules now, further ones by section 9.
- **C3** The spike's candidate 2 is left out: about 1 percent of the tick for a duty on every writer of the world.
- **C4** The spike's candidate 5 is left out: its count bounds it at about 0.7 ms.
- **C5** W4 is built as a flag the sleeper writes at `begin_tick` ("active only because a neighbour was marked"), not as the spike's counter at every mark: no cost at a mark, and a flag set by hand is never passed by, so no test of record is edited.
- **C6** `refresh_cell` keeps its text; only the snapshot moves to the list form in this design. The other callers are spike 2's question.
- **C7** Each rule has a switch in the product code, as the passes already carry `reverse_units` for their tests.
- **C8** V2's gate is a ratio of 0.60, not a number of milliseconds, because the machine is not quiet; no promise is made about the 100 ms period.
- **C9** Section 9: further speed-ups are admitted by the controller's ruling and a dated section here, with no new approval, as long as results are identical and no new duty falls on writers; anything else comes to the owner.
- **C10** The three result-changing ideas of section 10 wait for the owner, with the recommendation to leave them until after the playtest.
- **C11** The record of this work is `tests/perf/passes/`; the plan's ledger starts its own ruling numbers.
- **C12** The gas gates accepted unmet keep their lines whatever the probe now prints.
- **C13** This design's plan is W1 to W5 alone, with its own gates, record and audit; each further round is a short plan of its own (sections 8 and 9), and the first plan does not wait for spike 2.
- **C14** A change of heat's conduction cycles between two runs is inside V1: W4 is off for a run unless it makes one cycle and every chunk was last visited by a run of one cycle (section 5.4, as corrected on 2026-12-28).
- **C15** A miss of M1 on the loaded machine, with the counts as designed, is recorded and brought to the owner; a miss of M2 or of any equality gate stops the task (section 7.3).

## 14. The builder check (2026-12-28)

One fresh reviewer read this document as the engineer who would have to plan from it, checked its statements against the code, and returned seven questions and three statements that were wrong (its report: `tests/perf/passes/design-check/builder-check.md`). What it confirmed by reading: the tick's order (nothing marks between `begin_tick` and the heat pass); W1's, W2's and W3's statements about what each pass reads and writes; E4's hashes and E5's norms.

What it found, and what was done:

1. **W4's first form broke a test of record.** The draft had `begin_tick` copy `changed` into a `marked` array and said `heat_visits_transport_active` would stay green unedited. It would not: the helper `half_awake` steps the sleeper twice and then sets `active` by hand, so nothing is marked and the chunk the test expects visited would have been passed by. Section 5.4 now has the flag the other way round (`neighbour_woken`, written by `begin_tick` only where it knows the chunk was woken by a neighbour alone), so a flag set by hand is always visited and the test and its helper stay as they are. The draft's sentence that the two forms "visit the same chunks" is now said for the tick's flow only (section 5.4, risk 5, C5).
2. **What part of section 9 is this plan?** Settled: none of it (section 8, section 9, C13).
3. **Must W1 to W5 be in the build the owner plays on 2027-01-03?** The owner's to answer; asked with this document, and answered yes on 2026-12-28 (section 4). The plan ends with a branch whose gates are green, and the merge follows them.
4. **What follows a missed M1 or M2?** Settled in section 7.3 (C15).
5. **`project.godot`'s uncommitted line.** In no commit (section 8).
6. **A change of heat's cycles between ticks.** Inside V1; settled in section 5.4 by the sleeper's record of heat's cycles, with two tests in E2 (C14).
7. **Where W2's switch lives.** On the gas pass, handed on (section 5.2).

The third wrong statement was a caller left out of a list (`refresh_all` among `refresh_cell`'s callers), now named in section 5.5.

## 15. Round 2: the forms F1 to F9 (admitted 2026-12-28, built by 2026-12-30)

Appended on 2026-12-28 with the round's plan (`docs/superpowers/plans/2026-12-28-pass-speed-round-2.md`), under section 9: the controller's admission. The owner confirmed the plan on 2026-12-28 ("yes to all four"). The round's Tasks 1 to 9 built the nine forms on `feature/pass-speed`, Task 10 measured them, and Task 11 brought this section to what was built. **Every gate passed** (below; the record is `tests/perf/passes/REPORT.md`, section 7). The unit suite holds 1149 tests behind Task 11, one more than the plan's count since Task 4 (below, "The totals").

### What is admitted and built

Spike 2 (`tests/perf/passes/spike-2/report.md`) measured nine candidates on the tree round 1 left. Each is the same statements with fewer calls: inner functions written into the loop, arrays taken once into locals, a cheap test moved before a call. The only reorderings are of pure tests (a test that reads nothing the walk writes). All nine are admitted, by the controller's ruling in the round's ledger, and all nine are built. The spike's savings are given in `moving`, over its steady rounds, of a tick of 56.2 ms (the nine together: 27.5 ms; ratios of 0.46 to 0.51 against the spike's start tree and 0.25 against its base, the report's section 2).

| Form | What | Spike's saving (ms) | Diff | Built by |
|---|---|---|---|---|
| F1 | the bridge's build: step 3's two direct paths and the plain drop in their loops; the blob's test in one walk; `GasDisplacement.run` by arrays | 8.4 | `c1_bridge_build.diff` | Task 8 (`c8230cd`: the displacement and the blob), Task 9 (`662d407`: the entries and the drop) |
| F2 | advection's listing and rise in their loops; a cell whose upper neighbour rules a lift out is out before its slots are walked | 4.0 | `c2_advection_walks.diff` | Task 3 (`2fcfd09`, `0e7c8e5`) |
| F3 | heat's pairs' walk in one loop; a conductivity formed when a pair first needs it | 4.8 | `c3_heat_one_loop.diff` | Task 1 (`acd0d31`, `1b10f5b`) |
| F4 | links: a free cell calls the listing toward a pile alone (2.8); pooling: the surplus and the delivery in their loops (1.4) | 4.2 | `c4_links_and_pooling.diff` | Task 4 (links: `997425d`, `ca201cf`), Task 5 (pooling: `93714fb`, `1760515`, `a55d42a`) |
| F5 | the bridge's apply: the energy share and the mask's entry in their loops | 2.6 | `c5_bridge_apply.diff` | Task 7 (`cb16247`, `9a48c9f`) |
| F6 | the bodies' rebuild: the flood fill in its loop | 1.4 | `c6_bodies_flood_fill.diff` | Task 6 (`4be6bed`, `5c1508d`) |
| F7 | the touched cells' refresh by `refresh_list` | 2.0 | `c7_refresh_touched_list.diff` | Task 6 (`4be6bed`) |
| F8 | diffusion's walk: both cells' kind and the neighbour's chunk tested before the call | 1.0 | `c8_diffusion_walk.diff` | Task 4 (`997425d`, `ca201cf`) |
| F9 | powder's fall and roll in their loops | 3.7 of the powder pass, in a scene with powder in the moving pool | `c9_powder_one_loop.diff` | Task 2 (`eaecdec`, `bad397d`) |

Where each form stands in `src`: F1 in `LiquidBridge.build` and `LiquidBridge._drop_and_list` (`src/cells/liquid_bridge.gd`; the blob's test in `LiquidBridge._displace`) and in `GasDisplacement.run` with its new helper `GasDisplacement._neighbours_into` (`src/cells/gas_displacement.gd`); F2 in `GasAdvection`'s listing and rise (`src/cells/gas_advection.gd`); F3 in `HeatPass._conduct_chunk` (`src/cells/heat_pass.gd`); F4 in `GasPass._links` (`src/cells/gas_pass.gd`) and in `GasPooling._remove_surplus`, `GasPooling._distribute` and the new `GasPooling._deliver_fast` and `GasPooling._classify_and_collect` (`src/cells/gas_pooling.gd`); F5 in `LiquidBridge._form_set_energy` and `LiquidBridge._form_mask`, with the tables of `LiquidBridge._fine_tables`; F6 in `GasField.rebuild_bodies` and F7 in `GasField.refresh_touched`, which hands its list whole to `refresh_list` (`src/cells/gas_field.gd`); F8 in `GasPass._diffusion`; F9 in `PowderPass`'s fall and roll (`src/cells/powder_pass.gd`).

### Why, rule by rule (section 9)

1. **Measured in a spike in the repository, at least 2 percent of the tick in a moving scene.** Eight of the nine are above 2 percent of 56.2 ms (1.12 ms). Diffusion (F8) is at 1.8 percent in the spike's steady rounds and at 2.7 ms in its own check take; on round 1's head diffusion costs 3.7 ms of 64.9 (`tests/perf/passes/REPORT.md`, section 6). It is admitted on the check take and the head's figure. On the round's head its line reads 1.266 ms against 3.417 on the round's start in `moving` (the record's section 7.5). F9's figure is of a scene with powder in the pool; the gates' scenes hold little powder, so the record gives the powder pass's lines beside the gas probe's pour.
2. **Every result identical.** Spike 2's report gives each candidate and the nine together as equal under E4's hash lines and the unit suite in the spike's trees (its table and its section 2); the controller's check of five of them on `8b04830` found the same (`tests/perf/passes/spike-2/controller-checks/five-on-8b04830/README.txt`). On the round's head E4 and E5 hold again (below).
3. **Its invariant in words and the tests that fail when it is broken; built under section 7's forms.** The invariants are spike 2's section 3, one a candidate. The form taken is the direct comparison, not a switch (below).
4. **A law written a second time is held to the first.** Each form's differential test runs the product against its reference, which calls the law functions, on a world that reaches every branch of the statements written again, and each task's report holds a mutation for each branch of each law copy, each with the log of a named test failing under it, or a proof from the statements where no result can show it.
5. **No duty on writers.** No form caches anything across a walk: arrays are taken into locals inside one function, and the two tables F1 and F5 read (`thermal_mass_fine_of`'s product, split a substance, `_fine_hi` and `_fine_lo`) are formed again by `LiquidBridge._fine_tables` at the head of every walk that reads them, so no writer of the world or of the props table owes a form anything.

### The form taken

- **One form in `src`, no switch.** The old form of each walk is a reference class under `tests/unit/`: a subclass that overrides the walk with the text the round started from and holds the helpers that left `src` (`ReferenceHeatPass`, `ReferencePowderPass`, `ReferenceGasPass`, `ReferenceGasAdvection`, `ReferenceGasPooling`, `ReferenceGasField`, `ReferenceBridgeWalks`); `ReferenceGasDisplacement` holds the static displacement as it was and extends `RefCounted`. `PassSpeedHelpers.set_references` installs the heat, powder, gas and bridge references into a `CellTick` by assignment, as the timed doubles are installed; the others come with them: `ReferenceGasPass.run` makes a `ReferenceGasField`, a `ReferenceGasAdvection` and a `ReferenceGasPooling` on a new world, and `ReferenceBridgeWalks._displace` calls `ReferenceGasDisplacement`. The thirteen helpers nothing under `src` calls after the rewrite left `src` and live on in the references: `HeatPass._prep` and `_exchange`; `PowderPass._fall_cell` and `_roll_cell`; `GasAdvection._process_cell`, `_walks` and `_is_origin`; `GasPooling._classify` and `_collect_sides`; `GasField._scan_neighbour`; `LiquidBridge._enter_alone`; `GasDisplacement._is_exit` and `_open_neighbours`.
- **What holds each form.**
  - (a) **A differential test** of the product against its reference, twelve in all, named `*_is_the_reference*` or, where the test holds several walks, `*_are_the_reference_*`: `heat_walk_is_the_reference_walk` (F3), `powder_walks_are_the_reference_walks` (F9), `advection_walks_are_the_reference_walks` (F2), `gas_links_walk_is_the_reference_walk` (F4), `gas_diffusion_walk_is_the_reference_walk` (F8), `pooling_walks_are_the_reference_walks` (F4), `gas_field_rebuild_is_the_reference_rebuild` (F6), `gas_field_refresh_touched_is_the_reference` (F7), `bridge_apply_walks_are_the_reference_walks` (F5), `bridge_blob_is_the_reference_blob`, `displacement_run_is_the_reference_run` and `bridge_build_walks_are_the_reference_walks` (F1). Beside them, `advection_feeding_slot_is_as_it_was` holds `GasAdvection._feeding_slot`, which stays in `src` and gained an early return, against its text as it was, and `gas_diffusion_one_way_pair` holds each mark and touch of diffusion's apply loop alone (below, "The totals").
  - (b) **A count on the product** that only the form's in-line text increments, pinned in a test at a value derived from the scene, and 0 on a reference (`PassSpeedHelpers.fast_counts`): `HeatPass.conductivities_formed` (`heat_conductivities_formed_count`); `PowderPass.fall_walks` and `roll_walks`, with `settle_walks` and round 1's `walked_chunks` a count over all four of W1's walks (`powder_walks_count`); `GasAdvection.unwalked_origins` (`advection_unwalked_origins_count`); `GasPass.link_calls` and `diffusion_calls` (`gas_link_calls_count`, `gas_diffusion_calls_count`); `GasPooling.fast_deliveries` (`pooling_fast_deliveries_count`); `GasField.flood_cells` and `list_refreshed` (`gas_field_form_counts`); `LiquidBridge.shares_in_place` (`bridge_shares_in_place_count`); `LiquidBridge.blob_tested` (`bridge_blob_tested_count`), `entered_alone`, `entered_open` and `dropped_in_place` (`bridge_build_paths_count`). The displacement by arrays has no count of its own, and `blob_tested` says nothing of it: the build calls `GasDisplacement.run` behind the blob's walk, on the blob the walk lists when it is not empty, and the paint calls it too (`CellTick._displace_blob_gas`, with `keep_pore_gas` true); `displacement_run_is_the_reference_run` holds it, with `keep_pore_gas` false and true, and the soak's reference third tick holds it on the bridge's road alone (`ReferenceBridgeWalks._displace` calls `ReferenceGasDisplacement.run`, while the paint calls the product's `run` in the reference tick too). Each count is asserted above 0 in a soak scene where it is above 0.
  - (c) **The soak.** Ten of the twelve scenes of `tests/unit/test_pass_speed_soak.gd` run a pair with a third tick whose passes and bridge are the references (`_was`, `_was_clean`) and compare it with the product after every tick by the tick's hash, the world's hash, the gas fields and the sleepers' flags; the run stops if a count of the reference tick is not 0. The two other scenes have no reference third tick: `soak_timed_doubles_in_step` runs no pair and holds the timed doubles' counts against the passes' after every tick, and `soak_reference_tick_is_the_references`, the guard that the third tick is made of the references and not of the product, runs a pair whose third tick is a product tick, to show that the run stops on it. The scene on the twin solver is `soak_twin_pour`.
  - (d) **Gate E4's hashes.**
- **A marker on every law copy.** A line `# In place: ...` stands above each place a form repeats a law function's statements, one line for every function written in at that place, the nested ones included (a test in place that repeats a helper's first return carries the helper's line above the nested function's). It has two forms: `# In place: <Class>.<function>` where the function stands in `src`, and words where the statements are those of a helper that left `src` and now stand in more than one place (`# In place: the chunk test (active or marked)`, `# In place: the origin test (free or pile)`, `# In place: the exit's test`), or where the plan gave the words (`# In place: the neighbour's scan (right)` and its three siblings, `# In place: the entry into an empty cell`). The static guard `guard_in_place_copies_listed` (`tests/unit/test_static_guards.gd`) pins the 152 marker lines of the 25 scripts of `src/cells` as `file: text`: the forms' and those of four places outside the forms that repeat law text (the gas field's two refresh walks, `GasField.refresh_cell` and `GasField.refresh_list`, `LiquidBridge._drop_liquid`'s whole-cell drop and the condition at the head of the build's two direct entries), each named with its holder in the guard's comment. A marked place names every law function written in there; a function it calls gets no line. A change to such a law function is made in the function and in each copy; the copy's holder fails until both are changed (a form's differential, or for a place outside the forms the test or tests the guard's comment names). For the condition at the head of the build's two direct entries that is shown for the changes tried: `_take`'s test widened to an open cell on any one of the four sides of a sky cell (`rest_direct_entries_beside_a_sky_cell_three_ways`, added by the plan 2026-12-30-entry-condition-beside-sky after `_take`'s test widened to the cell left of a sky cell had failed no test: its logs `logs/task-1/mutation-<side>.log`), `_enter_overflow`'s test changed to enter an overflow entry in the cell on any one of the four sides of its own and `_enter_escaped`'s to enter an escaped entry in the cell left of or above its own, each when that cell's first merge slot names a key (`rest_direct_entries_beside_an_entered_cell_three_ways`, added by the plan 2026-12-31-entry-terms-hygiene after the controller's runs had shown four of those six changes caught only by where the crowd's stream laid its cells, the controller's `logs/controller/test_liquid_bridge_rest-<change>.log` of that plan: the new test's logs `logs/task-2/mutation-<change>.log`), and the other changes of the two tests the guard's comment names; an escaped entry entered right of or below its own cell ends in the build's closing assertion instead, and the guard's comment says so. A change that acts only in a cell no scene of the rest suite lays still fails no test of that suite while the condition is left, and there the marker alone tells of the copy.
- **The bridge has two references.** `ReferenceLiquidBridge` (the bridge before the liquids plan's Task 22b) stays, with the rest suite; `ReferenceBridgeWalks` is the bridge of this round's start and is what the soak's third tick runs.
- **Two tests named code that moved.** `rest_direct_paths_write_the_worlds_own_words` called `_enter_alone` by name; it now drives the entries and the plain drop through whole builds and keeps every comparison with `CellWorld`'s own functions. `guard_liquid_portions_entered_by_the_build_alone` named `_enter_alone`'s body as one of two places that write the liquid owner; it now finds the two direct entries in the body of `build`, through `own_a`, the local the build's loop writes the owner array by.

### What differs from the plan

- **The totals.** Task 4's review asked for a holder of each mark of diffusion's apply loop, which no scene of the plan's held alone; `gas_diffusion_one_way_pair` is that holder, and by the controller's ruling a holder is never taken out to keep a brief's total. From Task 4 on every total stands one above the plan's: 1148 at Task 10's gate E5 (the plan's 1147), 1149 behind Task 11.
- **The markers' two forms**, above. The plan named markers of the form `<Class>.<function>` alone; by the controller's ruling a helper that left `src` is named in words, never by a class under `tests/`, and only where its statements now stand in more than one place (where they stand once, that place is the law's home and carries no marker).
- **The counts** are the plan's, by its names (above). F1's displacement by arrays has none of its own: `displacement_run_is_the_reference_run` holds it; `blob_tested` counts the cells of the blob's walk, behind which the build calls the run, and says nothing of whether the run was called (above, (b)).
- **States outside the design that the differentials lay on purpose.** The plan promises every result identical, so the differentials hold the forms on states the types admit as well as on the states a tick reaches; where a branch is reached only on a state no tick makes, the scene lays that state by hand and says so where it lays it, with the mutation rows it holds:
  - the apply's bench (`tests/unit/bridge_walks.gd`, Task 7): cells written with no mark (`U_BELOW`, `U_LEFT`, `U_ABOVE`, `U_RIGHT`) and liquid outside the build's list (`C_STRAY`); on the states a tick reaches each such row is equivalent, since every write marks its chunk and only a build adds a liquid-owned portion;
  - the displacement's run and the blob's bench (`tests/unit/test_gas_displacement.gd`, `tests/unit/bridge_blob_walks.gd`, Task 8): a cell listed twice and a predicate whose answer changes within a run, dissolved sand (`C_DISSOLVED`), gas slots of no amount (`C_ZERO`, `C_LAST_ZERO`) and a wall holding a portion (`C_WALL`);
  - the build's bench (`tests/unit/bridge_build_walks.gd`, Task 9; its header's "States outside the design" gives each state and why no tick reaches it): solvent words other than -1 (`[dissolved]`, `[stale]`, `[dangling]`), a portion of amount 0 (`[zero]`), merge slots of amount 0, named twice or out of order (`[nil]`, `[twice]`, `[order]`), among others. On them the first entry's join and the second entry's join and compaction are taken, branches no state of a tick reaches; they are kept and held because the plan promises identity on every state the types admit. Whether to narrow that promise to the states a tick reaches is carried to the owner.
- **No windowed run was owed:** no stage's text changed in the round.

### The gates

Measured on 2026-12-30 on the head `662d407` against the round's start `4b7826c` and the base `40d9f59` (`tests/perf/passes/REPORT.md`, section 7.1; the logs and scripts under `tests/perf/passes/gates/round-2/`). **Every gate passed.**

| Gate | Bound | Figure | Source |
|---|---|---|---|
| E4, the bridge and idle probes | the 16 hash lines equal to `tests/perf/passes/spike-1/hashes/h_base.txt` | equal (`diff` exit 0, no line) | `round-2/logs/e4-hashes.diff.txt`; section 7.2 |
| E4, the gas probe | the normalised lines equal to the base's | 34 lines each, equal (`diff` exit 0) | `round-2/logs/e4-gas.diff.txt`; section 7.2 |
| E5, the unit suite | every test passes | `Total: 1148  Passed: 1148  Failed: 0` (the plan's 1147 and one, above) | `round-2/logs/e5-whole-suite-summary.txt`; section 7.2 |
| E5, the headless integration runner | 12 run, 1 passed, 0 failed, 11 skipped | `Total: 12  Passed: 1  Failed: 0  Skipped: 11` | `round-2/logs/e5-integration-headless.log`; section 7.2 |
| M1, `moving` | head/start at most 0.60, head/base at most 0.35 | medians 114.376 (base), 59.383 (start), 31.188 (head) ms: **0.5252** and **0.2727** | `round-2/logs/summary-m1.txt`; section 7.3 |
| M1, `layered_moving` | the same | medians 119.030, 61.198, 30.764 ms: **0.5027** and **0.2585** | the same |
| M2, bridge `rest` | head/start at most 1.10 | medians 1.200 (start), 1.161 (head) ms: **0.9683** | `round-2/logs/summary-m2.txt`; section 7.4 |
| M2, idle, unmarked | the same | 1.102, 0.990 ms: **0.8988** | the same |
| M2, gas pour, tick 1 | the same | 34.377, 24.024 ms: **0.6988** | the same |
| M2, gas puff, tick 1 | the same | 32.004, 20.379 ms: **0.6368** | the same |

M1 is the ratio of medians of six alternating rounds, the trees' order rotated every round; M2 of twelve rounds, the trees' order alternated. Each form's own line before and after, in `moving` (`round-2/logs/summary-parts-moving.txt`; section 7.5): the build 15.627 to 7.657 ms (F1), advection 9.095 to 5.202 (F2), heat's pairs' walk 8.331 to 3.782 (F3), links 3.397 to 0.631 and pooling 3.952 to 2.655 (F4), the apply 4.148 to 1.622 (F5), the snapshot 6.257 to 5.107 (F6), the touched cells' refresh 2.683 to 0.752 (F7), diffusion 3.417 to 1.266 (F8); the powder pass's lines move by 0.03 ms or less either way, the moving scenes holding no powder (F9). What is left of the head's moving tick and what it is made of is the record's section 7.6 (the whole tick's mean 33.540 ms; gas 52.5 percent, the bridge's build 24.6 percent). Whether the rounds end (section 9): neither condition holds; whether a further round is made is the controller's and the owner's to decide.

### What is not admitted

- **Anything that changes a result** (section 10: a band around the gas kind's closed rule, a heat threshold, fewer advection substeps; and pooling's trigger): these wait for the owner.
- **Spike 2's section 4 items that were not built** (a cached listing for advection, the displacement's moves in place): not measured, so rule 1 does not admit them.
- **The spike's `_drop_plain`** and its shortcut in `_drop_liquid`: the drop's law would stand three times; the build's loop holds the plain drop (`LiquidBridge._drop_and_list`) and `LiquidBridge._drop_liquid` keeps its text for every other cell.
- **Round 1's two carried candidates** (the powder pass returning at its head when no chunk is active; `_find_holders`' carry walk during a pour) and **the second half of one text for `refresh_list`** (`refresh_cell` as a list of one): none was measured in a spike. The record's section 7.6 names them as left.
