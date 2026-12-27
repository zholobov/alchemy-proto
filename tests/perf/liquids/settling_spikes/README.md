# Settling spikes: the evidence for the settling redesign

These are the records behind `docs/superpowers/specs/2026-11-23-liquid-settling-design.md`: playtest report 1's probe and the four throwaway spikes that argued the design. They were moved here from the plan's git-ignored workspace (`.superpowers/sdd/2026-11-02-liquids-integer-solver/`), as plan Task 16b's study is kept in `../poured_pools/`, so they outlive that workspace. Nothing here is built into the tree, and no test runs it. The `.gdignore` keeps Godot from importing the folder. `playtest-1/pour_probe.gd` is a record of a probe, not a script of the project.

Every spike ran on the twin at `1eb324e` in one detached worktree, with no commits. Each law sat behind a switch in `src/liquids/liq_spike.gd`, and each spike's `tools/variants.sh` names its arms as sets of switches.

Each folder holds:
- `brief.md`: what the controller asked.
- `report.md`: what the spike found. The controller saved spikes 1 to 4's reports when the harness refused the agents' own writes, and each says so in its header.
- `spike.diff`: the worktree against `1eb324e`. It is cumulative, so spike 4's holds all four spikes.
- `logs/` and `tools/`.

## The order, and what each settled

- **`playtest-1/`: the problem.** A one-liquid mercury pour in the sandbox never settles and leaves empty cells near the floor. The root cause, in the plan's ledger on 2026-11-22: floor cells over a cell that the pressure relief cannot reach, and nothing bounding a cell's fill.
- **`spike-1/`: a settle stage.** Disjoint pairs of cells in four phases a substep, by strict descent of one potential (compression, then gravity potential). The best arm, V5:
  - 57 of 58 family scenes at rest, 38 sorted strictly;
  - the pours asleep 14 ticks after the stop;
  - but its far pairs are a teleport, blind to viscosity.
- **`spike-2/`: how the last half cell levels.**
  - A, far relocations at a viscosity pace: rests and sleeps. The owner rejected it as a teleport.
  - D, real flow alone: cannot sleep. A surface of whole particles always has a one-particle dip, and the pressure under it never stops pushing.
- **`spike-3/`: sharing amount between neighbours.** Chosen by the owner. Its winner W:
  - 57 of 58 at rest, 50 within 50 ticks, median wait 32;
  - the pours asleep 38 and 112 ticks after the stop at a dead band of 256 q, 20 and 30 at 1024 q;
  - sand and the bubble as before.
- **`spike-4/`: the sink rate through quiet liquid.**
  - Under W everything out of place moves 2 rows a substep (24 cells a tick, against 0.5 to 0.8 today), and an amount that fits no swap does not move at all.
  - A new candidate, the exchange with change, makes every scene sort strictly (58 of 58).
  - A pace by the two densities and the medium's viscosity gives speeds near today's.
  - The owner chose the paced arm, AX.

## Spikes 5 and 6: a settle stage shaped for the GPU (2026-12-24)

These two came after the design was built, at the owner's pause after the plan's Task 20b. The settle stage in the tree is a loop of up to 32 passes inside one invocation a pair, and it is the solver's cost on the device. On 2026-12-24 the owner relaxed the design's rest goal ("leftover motion too small to see") and asked whether that unlocks a form the GPU runs well. Both spikes ran at `079f573` in one detached worktree, with no commits. Nothing of them is in the tree.

- **`spike-5/`: a law of two bounded passes a phase, on the twin.** Per phase one thread a pair plans its transfers into order words, then one thread a particle carries out its own order; no pass loop, nothing valued against anything. The arm F9 (`LIQ_SPIKE=flat,change,both,paceup,paydue`):
  - keeps exact rest all the same: the family's 58 scenes asleep at a fixed point within 50 ticks, sorted and flat; books exact; order independent;
  - 3 770 steps a substep on the heaviest poured tick against the tree's 442 142 (a count from before Task 20b);
  - 112 of 114 gate lines (`report-2.md`); not K8 (two liquids sort later) and not K5 by its letter (a pit 537 q over a cell).
  - Part 2 (`brief-2.md`, `report-2.md`, `spike-2.diff`, `logs/P2_*`): it is not the tree's law at a lower price. Its rest is a fixed point of the tree's stage in 71 of 104 scenes; it rests or stands wrong where the tree does not in 6 of 45 hand-built fixtures, and the tree in 3 where it does not; the late sort is S5's quiet gate, and lifting the gate for the exchanges only (`loudx`) meets K8; the particle deficit is the size rule's mends.
- **`spike-6/`: the same law on the device.** Two new shaders in the worktree (`liq_flat_plan.glsl`, `liq_flat_apply.glsl`), 7 dispatches a phase.
  - The device equals the twin: 0 differing words over 985 stage runs an arm a driver, each run twice, and the whole scenes' hashes equal at every tick, on Vulkan and on Metal.
  - On the heavy substep the four settle phases take 1.5 to 1.8 ms where the tree's stage takes 29.8 ms. A tick of poured: mean 30 ms and longest 50 ms (21 ms and 51 ms with `loudx`), where the tree's has 96 ms and 349 ms; no call at or over 100 ms where the tree has 82 of 159.
  - The logs named `controller_*` are the controller's own retakes of the parity and of the times.

To re-run either: a worktree at `079f573`, then `spike-6/spike.diff` (it is cumulative and holds spike 5's change).

## Spike 7: is anything worse or unrealistic under the flat law? (2026-12-24 and 25)

The owner chose the flat law with `loudx` (the arm FX) and asked first for a spike to "confirm we are not making any behavior worse or unrealistic". The same worktree at `079f573`, no commits, nothing in the tree. Four parts, one agent at a time, then the controller's own runs.

- **Part 1 (`brief.md`, `report.md`, `spike.diff`, `logs/tables/`, `pictures/`): the comparison.** A harness that judges the tree's law (R0) against FX on what the renderer draws (the end state, stillness, times, the course of the motion against the scene's own scatter, physical sense), over 126 scenes and 45 fixtures on the twin. FX is the same or better in most; worse in a short list: stranded film on ledges, a lone cell of oil that never rises, sealed wells one cell wide that trade places, some later times.
- **Part 2 (`brief-2.md`, `report-2.md`, `spike-2.diff`, `logs/tables2/`): the cures.**
  - The film and the lone oil cell are spike 5's bead. `lone` (the boundary's size rule divides a liquid particle alone of its key in its cell) with `ride` (a remainder with no receiver and no stayer passes with a crosser) leaves 1 stranded drawn cell over the family for FX's 34 and the tree's 25 (33 with the tree's inputs a tick later), and raises the lone oil cell at the tree's ticks. `ride` meets a failed assertion in 1 of 40 gas-pocket fixtures, not traced there.
  - The wells: part 1's "never rest" was the fixture tool running without the tick boundary. With it, as the game runs, FX rests four of five, sorted at 16 to 37 ticks for the tree's 5. `loudway` (in a loud pair a particle moving against the way of an exchange takes no part) brings them to 7 to 18.
  - New: under `loudx` a pool of two liquids can go on moving by its own exchanges (a3:5 sorted from tick 52, and from 128 with its inputs a tick later; the tree 43 and 34; the flat law without `loudx` 42 and 35). Not traced there.
  - Nothing was folded in: the judging rule fixed in the brief (no scene later by more than 10 ticks, one run an arm) is failed by a law against itself with its inputs a tick later.
- **Part 3 (`brief-3.md`, `report-3.md`, `spike-3.diff`, `logs/tables3/`): the traces, and the changes judged with two samples a scene (`tools/judge2.py`).**
  - The motion `loudx` feeds, traced on a3:5: a loud pair's exchange delivers the denser liquid into a lower cell that has room, to a particle standing high in it; the substep's own motion throws it back up, and S5 forbids the loud pair to fill the room. `loudfall` (a loud vertical pair of two classes or more under a cell typed FLUID asks its single transfers with gravity, as a quiet pair does) ends it and keeps K8. Its price as built: the twin stops in 4 of 40 gas-pocket fixtures for the tree's 2 and FX's 0 (a pocket's gas counts as a second class); `loudfall` kept to liquids was not built there.
  - `ride`'s assertion is the tree's own open bound in the pressure stages (B4), not the delivery: the tree itself stops in 2 of the 40 pockets.
  - By the rule as fixed nothing was folded in (each change fails a point to the letter). The arm carried through the comparison is LU = FX + `loudfall` + `lone` + `loudway`: against the tree nothing later or worse on a drawn measure in the 85 scenes it ran, 1 and 0 stranded drawn cells for the tree's 25 and 33, 9.5 % more counted steps than FX. Its list of what is still later or worse is in `report-3.md` section 1 (14 rows; the full-width vessel first).
  - One Godot run of this part aborted the engine (02:46, the gates over a 2.9 GB log of stray trace prints, read whole by the probe's gate reader); `tools/gates7.sh` now refuses a log above 200 MB.
- **Part 4 (`brief-4.md`, `report-4.md`, `handback-4.md`, `spike-4.diff`, `logs/tables4/`): the candidate, and two more switches.**
  - `liqfall` is `loudfall` kept to liquids (a pocket's gas no longer counts as a second class). The candidate is LV = FX + `liqfall` + `lone` + `loudway`: over its 130 scenes nothing later on a drawn time than the tree, 1 and 0 stranded drawn cells for the tree's 25 and 33, 6 802 counted steps on poured tick 57 for FX's 6 209.
  - What stands on screen under LV: a deep pool of one liquid goes on moving after a pour (the vessel's picture still 11.8 s after the stop for the tree's 3.1 s). Traced on one state run under both laws: the tree's stage passes whole particles through faces and seats each at rest, the flat law's shares take no motion out.
  - `seatshare` (a share that arrives sets its receiver's speed on that axis as a crosser's is set: the deep bowl then stops as the tree's does) and `rounds4` (a fourth round of an exchange: a lone cell of oil under water rises as under the tree) were built behind switches and run on part of the ring only.
  - Not done: the candidate on the device (every device figure is FX's, spike 6).
- **The controller's runs after part 4 (`logs/controller/part4/`, the section of that name in `logs/controller/README.md`): LZ = LV + `rounds4` + `seatshare` over the whole ring in two samples, and what no part had compared.**
  - The ring: against the tree nothing later on a drawn time in 130 scenes, 13 sooner, 2 and 3 stranded drawn cells for 27 and 36; the 53 fixtures and the bare scenes nothing drawn worse; books exact, no script error, one hash whatever the thread order.
  - The full-width vessel with five samples an arm (two at first, three more in `part4/ctl13/`): the body moves about a second longer (motion 0 from 3.7 to 4.8 s after the stop for the tree's 2.8 to 3.5 s); the pale top layer goes undrawn cell by cell until 7.2 to 13.9 s (median 11.3) for the tree's 3.1 to 17.3 s (median 6.1): longer as a rule, not "later" by the judging rule, the tree's own slowest sample being slower than any of LZ's. Spray where a bubble surfaces is the tree's own: four of its five samples have a burst, one of LZ's five. **New: a trail of pale cells under the stream while it pours into a deep pool**, six to eight cells in every tick for the tree's under one (the two bowls only; no ring scene has it).
  - The deep column run to its rest: still at 14.2 s for the tree's 12.0 s, with a cleaner end.
  - The gas pockets, never before compared on what is drawn, run 100 ticks: each flat arm stops in 1 of 40 on the tree's open bound (the tree in 2), so part 4's "none" holds for 20 ticks only; 2 of 40 never go quiet under LZ (the tree: none); bubbles left at the end 23 for 19.
- `logs/controller/` holds the controller's own re-runs of a sample of each part's rows on an independent copy, and the full-width vessel under R0, FX and FX with `lone`.

To re-run: a worktree at `079f573`, then the latest `spike-N.diff` of `spike-7/` (each is the whole change against `079f573` and holds the earlier ones); `tools/compare_arm.sh <arm> <LIQ_SPIKE or -> <job ...>` runs one arm, `tools/verdict.py` judges two.

## Spike 8: the candidate's five cures on the device (2026-12-26)

Task F1 of amendment 3's plan (`docs/superpowers/plans/2026-12-26-liquid-settling-amendment-3.md`): LZ's five cures (`rounds4`, `seatshare`, `loudway`, `liqfall`, `lone`) ported into spike 6's shaders and `liq_merge_split.glsl` in a scratch worktree at `079f573` (`spike-8/spike.diff`, cumulative over spike 7's `spike-4.diff`), each held to the twin, and K11 timed. Nothing of it is in the tree.

- **Parity.** One cure at a time, each followed by a parity run: 0 differing words each time. With all five on 200 states (the added `pour2` states at ticks 140 and 150 and three `rise:Oil` substeps that take a fourth round): 0 words over 1 000 stage runs on Vulkan and on Metal; S33 through the boundary on 9 hand states (each of its five conditions refused once, each path of the flight test taken) and Task 17's 488 cases: 0 words on both. Every count of the cures is above 0 over the states. The five whole scenes (poured, fill, wash, laid, the oil-and-water pour) equal the twin at every tick on both drivers and end on spike 7's reference hashes. Each of five mutants turns the check red.
- **K11: met on both drivers.** LZ's four settle phases on poured tick 57 (the middle of three takes): 1.98 ms on Vulkan (1.43 ms at a load of 5 on the text after the review's round, which cleared the apply's op word behind its last use), 1.66 ms on Metal, for the gate's 3.0 and spike 6's FX at 1.55 and 1.57. A call of twelve substeps in poured, wash and fill: none at or over 100 ms on either driver (the longest 52.5 to 67.6 ms; the tree's law has 83 and 87 on poured). Every run but one was taken at a load of 26 to 42 from other projects (the Metal T1 retake at 7; its first take, under a load of 31, read 3.16 ms and is kept).
- Notes: a function named `divides` does not compile on Metal (`metal::divides`, as R301 found); spike 6's parity tool counted a missing device state as 0 words (the spike-8 copy prints `FLAT MISSING`, 0 in every green run that carries the line; the earlier runs show no missing state in their per-state lines).

## The flat law in the tree (2026-12-26)

**The flat law, spike 7's LZ, is the tree's settle law on the twin from Task F6's commit `2e12d47`** (amendment 3 of the design, `docs/superpowers/specs/2026-12-26-liquid-settling-amendment-3-design.md`): written as the tree's own classes, not behind switches, and held to the spike's end hashes by gate H9 (`GATE H9: PASS (214 scenes, 0 differ, 0 missing)`, `tests/perf/liquids/settling/logs/amendment3/h9/`). The device runs the first law until the plan's Tasks F8 and F9. The settling probe's record under the flat law is the section "Amendment 3 (2026-12-26): the flat law" of `tests/perf/liquids/settling/REPORT.md`.

Amended 2026-12-27 (Task F10): the device runs the flat law from Task F9's commit `969507b` (its two stages `liq_settle_plan` and `liq_settle_apply`; `liq_settle.glsl` left): the windowed runner 11 run, 11 passed on Vulkan and on Metal, and K11 met on both drivers, the settle stage 1.45 ms on Vulkan and 1.40 ms on Metal for 3.0 (`tests/perf/liquids/settling/logs/device/taskF9.md`).

## Re-running

The scripts in each `tools/` hard-code the worktree and workspace paths of the session that ran them. To re-run one of spikes 1 to 4:
1. Make a worktree at `1eb324e`.
2. Apply `spike-4/spike.diff`.
3. Point the scripts' `WT` and `W` at the new places.
4. Source `variants.sh` for the arms.

Every Godot run is headless, under `timeout` and with `< /dev/null`.
