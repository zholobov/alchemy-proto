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

## Re-running

The scripts in each `tools/` hard-code the worktree and workspace paths of the session that ran them. To re-run one:
1. Make a worktree at `1eb324e`.
2. Apply `spike-4/spike.diff`.
3. Point the scripts' `WT` and `W` at the new places.
4. Source `variants.sh` for the arms.

Every Godot run is headless, under `timeout` and with `< /dev/null`.
