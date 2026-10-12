# Bubble spike: gas as particles in the liquid solver

**Date:** 2026-10-11. **Branch:** `experiment/blocky-grid`. **Status:** concluded, code is throwaway.

## Question

Can bubbles emerge from the existing PIC/FLIP liquid solver with no bubble rule at all,
by spawning gas as particles with the gas's own density? Do they rise believably as a
single cell, as 3x3 and 5x5 clusters and as scattered fizz; do they get trapped under a
flat plate and slide out from under a tilted one; and does the pressure projection stay
stable at an 800:1 density contrast, or does it need a density floor?

## Probe

`spike/bubble_probe.tscn` (throwaway). 96x72 grid, the game's oval cauldron scaled down,
a water pool 38 cells deep at the centre (8 particles per cell), settled for 2 s. Steam
particles (density 0.0006, water is 1.0) are then injected and the run logs every 0.5 s
for 5 s: gas centroid, spread, highest gas particle, share above the surface, share under
the plate, water surface height, water particles thrown above the surface, max speed and
NaN count. `spike/bubble_solver.gd` subclasses the stock solver and only swaps the
cell-density shader for one with a higher floor when asked.

Run it: `godot --path . spike/bubble_probe.tscn` (keys 1-6 scenarios, C cycles the floor,
R restarts, SPACE pauses). Automated: `-- auto out=<dir> [only=plate] [floor=0]`.

Three floors on the per-cell density seen by the pressure projection: stock 0.0012 (air),
0.074 (mercury-to-water ratio) and 0.3.

## Results

Nothing is coded for bubbles. All motion below comes from the solver's existing
per-particle Archimedes term and its density-weighted pressure projection.

| Scenario, stock floor | Rise speed | First gas at surface | Spread of gas at 1 s (sd x, y) | Water lifted at burst |
|---|---|---|---|---|
| single cell (8 particles) | 16 cells/s, steady | 2.0 s | 0.1, 0.0 (still one cell) | none |
| 3x3 cluster | 20-28 cells/s | 1.5 s | 3.2, 3.8 | 5 cells |
| 5x5 cluster | 21-27 cells/s | 1.0 s | 4.3, 3.9 | 5 cells |
| fizz (20 single particles in a row) | 25-30 cells/s, all together | 1.5 s | 11.5, 1.3 (the row stays a row) | none |

- **Stability.** 20 runs, zero NaN. Water stayed a pool in every run. Max particle speed
  hit the solver's 100 cells/s cap twice for a single particle, otherwise 30-70.
- **Floors.** Not needed. The stock floor gave the tightest bubbles. Both higher floors
  stretched the single bubble into a vertical string of particles (sd y 3.5-13 by 1-2 s)
  and changed nothing else of value.
- **Cohesion.** A 3x3 cluster rises as one blob for about the first second (~15 cells),
  deforming into a cap, then sheds single-particle stragglers behind and around it. There
  is no surface tension in the solver, so a big bubble becomes a plume of cell-sized ones.
  At one colour per cell it reads as a bubble stream.
- **Splash.** A 3x3 or 5x5 burst throws the water surface up by 5 cells and a spray of
  water particles above it; a single bubble doesn't. Emergent, nothing coded.
- **Flat plate** (25 cells wide, 2 thick, gas released 5 cells below its centre): gas
  reaches the plate in 0.5 s and spreads along its underside into a thin layer. 90% still
  trapped at 2 s, 70% at 5 s; the loss is particles that drift along the face until they
  pass an edge.
- **Tilted plate** (same width, rising one row per two columns, gas released under the low
  end): gas hits the plate, then slides along the underside toward the high end at about
  2 cells/s, 86% still under it at 5 s and heading for the high edge. Trapped gas escaping
  at the high edge of a tilted body is emergent.
- **Above the surface** the steam particles kept rising to the ceiling: the solver sees
  air (0.0012) as denser than steam (0.0006). Physically right, and irrelevant here, since
  in the design a gas particle leaving the liquid is handed to the cell world's gas pass.

A first plate run used 9-cell plates with gas released one cell from an edge; the gas
simply went round the edge. The numbers above are from the wider plates.

Frames (yellow = cells holding gas particles, grey = plate): `img/bubble-*.png`.

## What this settles

- Mechanism 1 from the design discussion works: gas inside liquid is just another
  substance in the liquid solver, and rise, trapping, sliding and splashing emerge.
- No density cap in the projection; the stock solver is enough.
- What the design still owes: the handoff at the free surface (gas particle leaves the
  liquid, its quantity joins the gas pass), nucleation and dissolution as rate laws over
  solubility, and a per-particle amount so reactions can consume fractions of a cell.

## Approximations to keep in mind

- Bubble volume is fixed per particle; it does not shrink with depth or lid pressure.
  Quantity rides on the particle, volume does not follow it.
- Big bubbles do not stay whole. If a coherent large bubble ever matters, that is a
  surface-tension term in the solver, a generic physical rule rather than a bubble rule.
- Trapped pockets leak slowly along a face. Acceptable for a cauldron; worth re-checking
  once bodies are partial-coverage obstacles rather than whole-cell walls.
