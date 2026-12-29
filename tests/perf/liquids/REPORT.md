# Twin probes: measured facts (liquids design 10, probes 1 and 2)

Date: 2026-11-08 (the section of the 96x72 scenarios on the device and the G6 probe of
plan Task 22a is of 2026-11-11, and the last section, a device that fails a wait, of
2026-11-12 and 2026-11-15; each has its own environment table); the reruns with
stage 13b, with its support rule, with its medium rule and with the mass rule (plan
Task 9b and its three fix rounds, 2026-11-09), and the
disturbed-pool probe of Task 9c (probe 2b, `settle_probe.gd`, 2026-11-09), and the
reruns of both under rulings R25 (plan Task 9d) and R26 (plan Task 9e, 2026-11-09), and
under ruling R27 with its fallback (the fix round of 2026-11-09), are recorded under their
own headings at the end, and after them the poured pools of plan Task 16b (2026-11-11),
whose record is the folder `poured_pools/`. Scope: the integer twin solver (`src/liquids/twin`)
on a 16x16 pool of the test fixture's water, measured by `tests/perf/liquids/twin_probe.gd`
through `tests/perf/liquids/probe_twin_solver.gd` (`TwinProbeSolver`,
`LiquidTwinSolver` with the three builder's constants as knobs, proven equal to
the base at the constants in force by the first GATE). Plan Task 9. Numbers only;
the chosen values and their reasons are at the end. Nothing in `src/liquids`
changed for the measurement; the three constants' comments in
`src/liquids/liquid_constants.gd` carry the figures.

## Environment

| Item | Value |
| --- | --- |
| Godot | 4.6.2.stable.official (71f334935), `Engine.get_version_info().string` = `4.6.2-stable (official)` |
| Build | `OS.is_debug_build()` = true (the editor binary) |
| CPU / OS | Apple M5 Max, arm64, macOS 27.2.0 (Darwin 27.2.0) |
| Constants in force | `JACOBI_ITERATIONS` 40, `REST_SPEED_Q` 655, `DENSITY_STIFFNESS_Q` 32_768, `P_SETTLE_Q` 1, `GRAVITY_SUBSTEP_Q` 3276 |
| Substances | the unit fixture `CellTestHelpers.make_props`: water density_q 1_048_576 (inv_rho 65_536), steam 629 (inv_rho 109_251_950), mercury 14_155_776 (inv_rho 4854); water viscosity_q 314_572, mercury 157_286 |

Command (about 70 s under `-d`, 45 s without; every GATE prints its figure beside
the verdict and the script quits 0 whatever they say):

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd
```

The run below is under `-d`: no WARNING and no SCRIPT ERROR line; no assert fired
(the gradient's int32 guard among them, which the Task 5 review asked the probe to
watch at the steam-to-mercury contrast).

## The scene

A 16x16 `LiquidState` with the wall ring as the obstacle mask (`LiquidTestHelpers.state`),
water in columns 1 to 14 and rows 4 to 14 (the surface row 4, the bottom row 14, eleven
rows), eight particles of `SPAWN_AMOUNT_Q` = 131_072 per cell at the sub-cell centres of a
2x4 sub-lattice (x offsets `POS_ONE / 4` and `3 * POS_ONE / 4`, y offsets `POS_ONE / 8`,
`3 / 8`, `5 / 8`, `7 / 8`), velocity 0, carries 0, at `CellWorld.ambient_energy_of`
(600_064 for water): 1232 particles, every cell's `fill_all` exactly `FRAC_ONE` and
`TYPE_FLUID`, `fill_all` total 161_480_704. Section (a) replaces the first slot (the
upper-left sub-centre) of the bottom centre cell (8, 14) by a steam particle (KIND_GAS)
and that of the top centre cell (8, 4) by a mercury particle, each of `SPAWN_AMOUNT_Q`
at its own ambient energy (the plan's probe 1); the ungated design-10 variant fills all
eight slots of those two cells with steam and mercury. Section (c) gives the cell (8, 9)
twelve particles on a 3x4 sub-lattice (x offsets `POS_ONE / 6`, `POS_ONE / 2`,
`5 * POS_ONE / 6`), `fill_all` `3 * FRAC_ONE / 2`.

The hand-set hydrostatic `p` of (b) and (c): `p = GRAVITY_SUBSTEP_Q * (rows of water at or
above the cell)`, 3276 in the surface row 4 up to 36_036 in the bottom row 14, 0
elsewhere. It is the fixed point the solve should hold: water's `inv_rho` is 2^16, so
every kept v face loses exactly `((p_here - p_there) * 2^16) >> 16 = 3276`, the quantum
stage 6 added, the u faces lose 0 (p is uniform along a row), and every Jacobi equation is
met exactly (an interior cell's four neighbours average to its own p; the bottom row's
three give `(3p - 3276 + 3276) / 3 = p`; the surface row's AIR neighbour at p = 0 gives
`(3 * 3276 + 3276) / 4 = 3276`), so the first substep stores nothing and the flag is clear.
(The plan's wording "3276 * (rows below it)" reads inverted; the direction above is the
one the settle test of `test_liquid_pressure.gd` pins, [3276, 6552] for an upper and a
lower cell.)

## Output

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Task 9) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash -322543921321443709 in 2002 ms, probe hash -322543921321443709 in 2126 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 100 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy      0, blended   -322, escaped 0), mercury rows     4 (first: vy   6812, blended   6812), max |p|  40748, residual   425, fill_all drift 0, max |face|   5116, verdict 1, 984 ms
substep  20: steam rows    14 (first: vy      0, blended     63, escaped 0), mercury rows     4 (first: vy  13223, blended  13223), max |p|  36955, residual   130, fill_all drift 0, max |face|  10704, verdict 1, 1943 ms
substep  30: steam rows    14 (first: vy      0, blended    -66, escaped 0), mercury rows     4 (first: vy  15291, blended  15291), max |p|  36984, residual    45, fill_all drift 0, max |face|  11175, verdict 1, 2750 ms
substep  40: steam rows    14 (first: vy      0, blended    -29, escaped 0), mercury rows     4 (first: vy  14260, blended  14260), max |p|  36731, residual   109, fill_all drift 0, max |face|  10602, verdict 1, 3527 ms
substep  50: steam rows    14 (first: vy      0, blended    -35, escaped 0), mercury rows     4 (first: vy  10125, blended  10125), max |p|  36794, residual    76, fill_all drift 0, max |face|   6909, verdict 1, 4276 ms
substep  60: steam rows    14 (first: vy      0, blended    -37, escaped 0), mercury rows     5 (first: vy  18746, blended  18746), max |p|  36692, residual   109, fill_all drift 0, max |face|   8935, verdict 1, 5006 ms
substep  70: steam rows    14 (first: vy      0, blended    -56, escaped 0), mercury rows     5 (first: vy  13617, blended  13617), max |p|  36367, residual    57, fill_all drift 0, max |face|  14892, verdict 1, 5732 ms
substep  80: steam rows    14 (first: vy      0, blended    -58, escaped 0), mercury rows     5 (first: vy  13038, blended  13038), max |p|  37267, residual    73, fill_all drift 0, max |face|   6021, verdict 1, 6451 ms
substep  90: steam rows    14 (first: vy      0, blended    -84, escaped 0), mercury rows     5 (first: vy  10538, blended  10538), max |p|  36464, residual    81, fill_all drift 0, max |face|   5649, verdict 1, 7175 ms
substep 100: steam rows    14 (first: vy      0, blended    -58, escaped 0), mercury rows     5 (first: vy   9474, blended   9474), max |p|  36604, residual    71, fill_all drift 0, max |face|   4878, verdict 1, 7898 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 14 (substep 0), 0 of 1 escaped, mercury row 4 -> max 5 (substep 57), max |p| over the run 50907, max residual 908, fill_all drift 0, substeps run 100, skipped 0, 7898 ms
GATE steam reaches row 4 within 100 substeps at JACOBI_ITERATIONS 40: FAIL (min row 14 at substep 0)
GATE mercury reaches row 14 within 100 substeps at JACOBI_ITERATIONS 40: FAIL (max row 5 at substep 57)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 100 substeps from p = 0, JACOBI_ITERATIONS 80, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy      0, blended    -55, escaped 0), mercury rows     4 (first: vy   8439, blended   8439), max |p|  34080, residual    48, fill_all drift 0, max |face|   6781, verdict 1, 951 ms
substep  20: steam rows    14 (first: vy      0, blended    -41, escaped 0), mercury rows     4 (first: vy  12538, blended  12538), max |p|  36534, residual    22, fill_all drift 0, max |face|   9717, verdict 1, 1878 ms
substep  30: steam rows    14 (first: vy      0, blended    -51, escaped 0), mercury rows     4 (first: vy  13888, blended  13888), max |p|  36575, residual     4, fill_all drift 0, max |face|  10067, verdict 1, 2795 ms
substep  40: steam rows    14 (first: vy      0, blended    -56, escaped 0), mercury rows     4 (first: vy  14553, blended  14553), max |p|  36399, residual    12, fill_all drift 0, max |face|  10308, verdict 1, 3712 ms
substep  50: steam rows    14 (first: vy      0, blended    -52, escaped 0), mercury rows     4 (first: vy   9768, blended   9768), max |p|  37421, residual    16, fill_all drift 0, max |face|   7017, verdict 1, 4625 ms
substep  60: steam rows    14 (first: vy      0, blended    -52, escaped 0), mercury rows     4 (first: vy  19322, blended  16046), max |p|  35907, residual    13, fill_all drift 0, max |face|   5168, verdict 1, 5561 ms
substep  70: steam rows    14 (first: vy      0, blended    -41, escaped 0), mercury rows     5 (first: vy  14972, blended  14972), max |p|  36842, residual    26, fill_all drift 0, max |face|  12519, verdict 1, 6510 ms
substep  80: steam rows    14 (first: vy      0, blended    -48, escaped 0), mercury rows     5 (first: vy  13877, blended  13877), max |p|  37499, residual    49, fill_all drift 0, max |face|   5438, verdict 1, 7425 ms
substep  90: steam rows    14 (first: vy      0, blended    -86, escaped 0), mercury rows     5 (first: vy  12295, blended  12295), max |p|  36194, residual    69, fill_all drift 0, max |face|   5488, verdict 1, 8371 ms
substep 100: steam rows    14 (first: vy      0, blended    -58, escaped 0), mercury rows     5 (first: vy   9658, blended   9658), max |p|  36471, residual    32, fill_all drift 0, max |face|   4550, verdict 1, 9308 ms
RESULT (a) plan at JACOBI_ITERATIONS 80, REST_SPEED_Q 655: steam row 14 -> min 14 (substep 0), 0 of 1 escaped, mercury row 4 -> max 5 (substep 61), max |p| over the run 46928, max residual 536, fill_all drift 0, substeps run 100, skipped 0, 9308 ms
GATE steam reaches row 4 within 100 substeps at JACOBI_ITERATIONS 80: FAIL (min row 14 at substep 0)
GATE mercury reaches row 14 within 100 substeps at JACOBI_ITERATIONS 80: FAIL (max row 5 at substep 61)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 100 substeps from p = 0, JACOBI_ITERATIONS 40, the rest rule off ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy   -654, blended   -654, escaped 0), mercury rows     4 (first: vy   6955, blended   6955), max |p|  40183, residual   428, fill_all drift 0, max |face|   5279, verdict 1, 722 ms
substep  20: steam rows    14 (first: vy   -496, blended   -496, escaped 0), mercury rows     4 (first: vy  13821, blended  13821), max |p|  39844, residual   154, fill_all drift 0, max |face|  11257, verdict 1, 1470 ms
substep  30: steam rows    14 (first: vy   -643, blended   -643, escaped 0), mercury rows     4 (first: vy  17211, blended  17211), max |p|  34960, residual    38, fill_all drift 0, max |face|  13223, verdict 1, 2209 ms
substep  40: steam rows    14 (first: vy   -770, blended   -770, escaped 0), mercury rows     4 (first: vy  15312, blended  15312), max |p|  36825, residual    72, fill_all drift 0, max |face|  11926, verdict 1, 2944 ms
substep  50: steam rows    14 (first: vy   -749, blended   -749, escaped 0), mercury rows     4 (first: vy  22852, blended  19576), max |p|  37009, residual    37, fill_all drift 0, max |face|   5896, verdict 1, 3713 ms
substep  60: steam rows    14 (first: vy   -729, blended   -729, escaped 0), mercury rows     5 (first: vy  17338, blended  17338), max |p|  37458, residual   145, fill_all drift 0, max |face|   8399, verdict 1, 4430 ms
substep  70: steam rows    14 (first: vy   -801, blended   -801, escaped 0), mercury rows     5 (first: vy  13284, blended  13284), max |p|  37341, residual   145, fill_all drift 0, max |face|  14561, verdict 1, 5169 ms
substep  80: steam rows    14 (first: vy   -827, blended   -827, escaped 0), mercury rows     5 (first: vy  14455, blended  14455), max |p|  35785, residual   133, fill_all drift 0, max |face|   7065, verdict 1, 5909 ms
substep  90: steam rows    14 (first: vy   -770, blended   -770, escaped 0), mercury rows     5 (first: vy  10896, blended  10896), max |p|  41351, residual   131, fill_all drift 0, max |face|   6248, verdict 1, 6665 ms
substep 100: steam rows    14 (first: vy   -691, blended   -691, escaped 0), mercury rows     5 (first: vy  10896, blended  10896), max |p|  37739, residual   308, fill_all drift 0, max |face|   6978, verdict 1, 7378 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, the rest rule off: steam row 14 -> min 14 (substep 0), 0 of 1 escaped, mercury row 4 -> max 5 (substep 51), max |p| over the run 51030, max residual 907, fill_all drift 0, substeps run 100, skipped 0, 7378 ms
ungated: steam reached row 4 no, mercury reached row 14 no
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 100 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows   4-5 (first: vy  19109, blended  19109), max |p|  72249, residual  1507, fill_all drift -1048576, max |face|  18990, verdict 1, 723 ms
substep  20: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows   4-5 (first: vy  29089, blended  29089), max |p|  26616, residual   402, fill_all drift -1048576, max |face|  22529, verdict 1, 1447 ms
substep  30: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows     5 (first: vy  43759, blended  40483), max |p|  36713, residual   238, fill_all drift -1048576, max |face|  23720, verdict 1, 2177 ms
substep  40: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows     5 (first: vy  38693, blended  38693), max |p|  36581, residual   136, fill_all drift -1048576, max |face|  22686, verdict 1, 2901 ms
substep  50: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows   5-6 (first: vy  35877, blended  35877), max |p|  42071, residual   489, fill_all drift -1048576, max |face|  23758, verdict 1, 3633 ms
substep  60: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows     6 (first: vy  32165, blended  32165), max |p|  35258, residual   170, fill_all drift -1048576, max |face|  22757, verdict 1, 4372 ms
substep  70: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows     6 (first: vy  25694, blended  25694), max |p|  40384, residual  1151, fill_all drift -1048576, max |face|  18848, verdict 1, 5102 ms
substep  80: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows   6-7 (first: vy  28896, blended  25620), max |p|  38830, residual   820, fill_all drift -1048576, max |face|  20759, verdict 1, 5818 ms
substep  90: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows   6-7 (first: vy  31753, blended  31753), max |p|  35931, residual   471, fill_all drift -1048576, max |face|  21748, verdict 1, 6559 ms
substep 100: steam rows    14 (first: vy    564, blended    564, escaped 8), mercury rows   7-8 (first: vy  38858, blended  38858), max |p|  42656, residual  1271, fill_all drift -1048576, max |face|  42685, verdict 1, 7308 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 14 (substep 0), 8 of 8 escaped, mercury row 4 -> max 8 (substep 100), max |p| over the run 133871, max residual 7226, fill_all drift -1048576, substeps run 100, skipped 0, 7308 ms
ungated: steam reached row 4 no, mercury reached row 14 no
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 73 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 67 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 74 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 72 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 73 ms
REST_SPEED_Q  164 from p = 0: rests at substep 47, max |face| 13, max |p| 35959, residual 7, displaced 1176 particles (farthest 1922 quanta), cells over/under full 0/0, 3413 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 31, max |p| 35861, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 3047 ms
REST_SPEED_Q  655 from p = 0: rests at substep 31, max |face| 26, max |p| 36192, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 2297 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 2098 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 2019 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6602 (hand-set   6552, over by 50), v above -24, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -24, fill_all 1048576
  row  7: p  13198 (hand-set  13104, over by 94), v above -20, fill_all 1048576
  row  8: p  16491 (hand-set  16380, over by 111), v above -17, fill_all 1048576
  row  9: p  19781 (hand-set  19656, over by 125), v above -14, fill_all 1048576
  row 10: p  23068 (hand-set  22932, over by 136), v above -11, fill_all 1048576
  row 11: p  26352 (hand-set  26208, over by 144), v above -8, fill_all 1048576
  row 12: p  29634 (hand-set  29484, over by 150), v above -6, fill_all 1048576
  row 13: p  32914 (hand-set  32760, over by 154), v above -4, fill_all 1048576
  row 14: p  36192 (hand-set  36036, over by 156), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1751 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39485, residual 29, max |face| 5197, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38617, residual 64, max |face| 5718, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37667, residual 66, max |face| 5987, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36769, residual 79, max |face| 6049, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36087, residual 117, max |face| 5109, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35676, residual 53, max |face| 4929, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35574, residual 7, max |face| 4769, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35560, residual 96, max |face| 5519, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35874, residual 100, max |face| 5236, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35902, residual 161, max |face| 5173, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1826 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 356, max |face| 17720, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40979, residual 468, max |face| 13872, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33816, residual 993, max |face| 16430, verdict 1
  substep 10:  7 particles, fill_all 917504, max |p| 32114, residual 515, max |face| 14147, verdict 1
  substep 12:  7 particles, fill_all 917504, max |p| 36584, residual 422, max |face| 13537, verdict 1
  substep 14:  9 particles, fill_all 1048576, max |p| 35361, residual 513, max |face| 13704, verdict 1
  substep 16:  9 particles, fill_all 1179648, max |p| 31868, residual 583, max |face| 5436, verdict 1
  substep 18:  8 particles, fill_all 1048576, max |p| 31203, residual 423, max |face| 5126, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 35130, residual 460, max |face| 6778, verdict 1
  substep 22:  8 particles, fill_all 1179648, max |p| 36930, residual 91, max |face| 4640, verdict 1
  substep 24:  8 particles, fill_all 786432, max |p| 39075, residual 641, max |face| 16717, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 6, 8 at substep 24, 1913 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 8] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

Column glossary: `vy` is the particle's stored velocity after stage 13 (POS_ONE per
tick, positive downward); `blended` the velocity stage 13 formed for it before the rest
rule; `max |p|` after stage 8 (water-velocity quanta; the hand-set bottom row is 36_036);
`residual` the largest |outflow - target| over the FLUID cells after the gradient, target
the density correction of an overfilled cell (the divergence the solve did not remove);
`max |face|` after stage 12, the field the particles sample; `verdict` the changed flag
(1 moving, 0 at rest).

## RESULT lines

```
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 14 (substep 0), 0 of 1 escaped, mercury row 4 -> max 5 (substep 57), max |p| over the run 50907, max residual 908, fill_all drift 0, substeps run 100, skipped 0, 7898 ms
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 8] at substep 24
```

## GATE verdicts

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps | PASS | hashes equal (-322543921321443709), particle buffers, p, flags and counters equal |
| (a) steam reaches row 4 within 100 substeps at JACOBI_ITERATIONS 40 | FAIL | min row 14 at substep 0 |
| (a) mercury reaches row 14 within 100 substeps at JACOBI_ITERATIONS 40 | FAIL | max row 5 at substep 57 |
| (a) steam reaches row 4 within 100 substeps at JACOBI_ITERATIONS 80 (the brief's rerun) | FAIL | min row 14 at substep 0 |
| (a) mercury reaches row 14 within 100 substeps at JACOBI_ITERATIONS 80 (the brief's rerun) | FAIL | max row 5 at substep 61 |
| (b) pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p | PASS | 1 substep |
| (c) overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32_768 | PASS | substep 20 |

## What the figures say

### (a) The solve is sound; the projection alone does not sort a one-in-eight tracer

- The solve: from p = 0 the Jacobi climbs across the first substeps (max |p| 50_907 at
  the peak of the cold-start transient, when the pool drops onto the floor and the
  density correction pushes back; 36_000 to 37_500 afterwards against the hydrostatic
  36_036); the residual after the gradient is 45 to 130 quanta from substep 20 on at 40
  sweeps and 4 to 69 at 80. No overflow, no bias, no stall: max |p| stays two orders of
  magnitude under the B4 bound (12_738_240) and the `fill_all` total never drifts.
  80 sweeps cost 1.2x the substep (9308 against 7898 ms per 100 substeps under `-d`)
  and change neither verdict nor any row.
- The steam tracer: its cell holds seven waters and one steam, `rho` 917_582 against
  water's 1_048_576 (12.5 percent lighter), `inv_rho` 74_892. The variable-density solve
  gives that mixed cell a lift of 29 to 86 velocity quanta per substep (the `blended`
  column: the velocity stage 13 forms before the rest rule), which the rest rule at 655
  zeroes every substep, so the particle never moves and its row stays 14 for the whole
  run. With the rest rule off the lift accumulates to a terminal upward velocity of 650
  to 830 quanta per tick (0.01 cells per tick, the viscosity's damping balancing the
  lift), which would need about 1000 ticks for ten rows. A particle has no velocity of
  its own relative to its cell in PIC/FLIP: the eight particles of a cell sample one
  field, so the lift the solve gives the light cell moves the seven waters with the
  steam and nothing sorts them.
- The mercury tracer: its cell is 2.56 times water's density (`rho` 2_686_976, `inv_rho`
  25_575); the heavy parcel sinks at 10_000 to 19_000 quanta per tick (0.15 to 0.3 cells
  per tick) and reaches row 5 at substep 57; ten rows would take about 50 ticks (600
  substeps).
- Design 10's own formulation (a whole steam cell and a whole mercury cell, ungated):
  the steam cell's eight particles convert in the first substep, wherever the cell is,
  because the free-surface rule of 7.5 reads the bubble's own cell's `fill_liquid`,
  which is 0 for a cell of pure gas (the `fill_all` drift reads -1_048_576 from substep
  1 and the escaped sums hold the amount, so the books stay closed, but the gas is
  credited to the atmosphere from the bottom of the pool). The mercury cell sinks at
  19_000 to 44_000 quanta per tick (0.3 to 0.67 cells per tick) and reaches rows 7 to 8
  by substep 100, about 20 ticks for ten rows. The steam-to-mercury contrast itself
  (the first substep's solve with `inv_rho` 109_251_950 beside 65_536) tripped no
  guard: max |p| 133_871 over the run, the residual 7226 at the transient's peak.

Both (a) gates fail at 40 and at 80, so by the brief's step 2 the fallback of design
6.6 is on the table: the Archimedes stage (plan Task 9b), `g * (1 - rho_ambient /
rho_self)` on the particle. For the record, by hand: the steam tracer in its mixed
cell would take `3276 - mul_div(3276, 917_582, 629)` = -4_775_... per substep, far past
the cap, so it would rise at `VEL_CAP_Q` (a cell in 1.2 substeps) and reach row 4 in
about 12 substeps; the mercury tracer `3276 * (1 - 2_686_976 / 14_155_776)` = 2654 per
substep downward, ten rows in about 77 substeps from rest. Whether a stage that
gathers steam particles into one cell then meets the pure-gas-cell conversion above is
a question for that task.

### (b) Rest is reachable; the rest rule absorbs the settle rule's residual

- From the hand-set hydrostatic p the first substep stores nothing at every candidate:
  the flag clears at substep 1, the faces read 0, no particle moves (the fixed point
  the header derives is exact on the twin).
- From p = 0 (the cold start of a freshly built pool) the pool rests at substep 47, 41,
  31, 29 and 27 for `REST_SPEED_Q` 164, 328, 655, 1311 and 2621: under three ticks at
  655. The transient lets the pool settle onto the floor by up to 1601 quanta (2.4
  percent of a cell at 655; 1060 of the 1232 particles move) before the pressure
  catches up; at rest no cell is over- or under-full.
- The resting state at 655: p is 26 to 156 quanta above the hand-set value, the slope
  3300 per row at the surface easing to 3278 at the bottom, so the v faces of the centre
  column carry -26 to -2 (an upward imbalance of at most 26 quanta per substep, 0.8
  percent of the gravity quantum). This is the stopping rule's doing: `P_SETTLE_Q` 1
  holds every cell whose next write is within one quantum, which admits a family of
  near-solutions, and over eleven rows the one-quantum slack per cell accumulates into a
  slope error of up to 26 quanta per face (the Task 5 note's "2 quanta under" was the
  two-cell column's share of the same effect). The particles sample that imbalance as
  their velocity from rest, 26 at most, and the rest rule at 655 zeroes it with a 25x
  margin; at 164 the margin is 6x. The slack grows with the column: a 72-row cauldron
  would carry roughly 2.4 quanta per row, about 170 per face, still under 655 but
  marginal at 164, which argues against the two lowest candidates.
- The residual of the solve at rest is 4 to 7 quanta at every candidate.

### (c) The correction at 32_768 spreads the overfilled cell within the window

- 8192: the push is about 1200 quanta per tick on the faces, 100 position quanta per
  substep, and no particle leaves the cell within 24 substeps (it holds 12 throughout).
- 32_768: faces of 3800 to 6000, the cell loses its first particle at substep 14 and
  holds under 9 at substep 20, 9 at substep 24 (one particle re-enters); max |p| within
  10 percent of the hydrostatic (39_680 peak).
- 131_072: faces of 13_000 to 17_700 (a quarter of a cell per tick), under 9 at
  substep 6 but overshooting, the count swinging 12, 8, 7, 9, 8, 9, 8 with `fill_all`
  down to 786_432 at substep 24 and max |p| peaking at 46_765.

## The chosen values

| Constant | Value | Why |
| --- | --- | --- |
| `JACOBI_ITERATIONS` | 40 (unchanged) | The solve converges at 40 (residual 45 to 130 after the transient, max |p| within 4 percent of the hydrostatic, no overflow at the steam-to-mercury contrast); 80 lowers the residual to 4 to 69 at 1.2x the substep's cost and changes no row and no verdict, so (a)'s failure is not the Jacobi's. |
| `REST_SPEED_Q` | 655 (unchanged) | Rest at substep 1 from the hand-set p and 31 from the cold start; the resting imbalance of 26 quanta per face is absorbed with a 25x margin, and the margin a full cauldron needs (about 170 per face) rules out 164 and 328; 1311 and 2621 rest two to four substeps sooner but would zero real flows of 2 to 4 percent of a cell per tick. |
| `DENSITY_STIFFNESS_Q` | 32_768 (unchanged) | The one candidate that spreads the overfilled cell within the window (substep 20 of 24) without the overshoot of 131_072; 8192 never spreads it. |

## Facts established

1. `TwinProbeSolver` at the constants in force is `LiquidTwinSolver` bit for bit over 20 substeps of the tracer scene (hash -322543921321443709).
2. The integer solve at 40 sweeps holds the eleven-row pool within 4 percent of the hydrostatic pressure with a residual under 130 quanta after the cold-start transient; at the steam-to-mercury contrast (a pure steam cell beside water) max |p| reaches 133_871 and no guard fires.
3. A one-in-eight steam tracer does not rise under the projection alone: the rest rule at 655 zeroes its cell's lift of 29 to 86 quanta per substep, and without the rule the cell creeps at 0.01 cells per tick. A one-in-eight mercury tracer sinks one row in 100 substeps; a whole mercury cell four.
4. A cell of pure steam converts through stage 15 in the substep it exists, wherever it is, since its own `fill_liquid` is 0.
5. The pool rests at substep 1 from the hand-set hydrostatic p and at substep 31 from p = 0 at `REST_SPEED_Q` 655 (47 to 27 across the candidates), with a resting gravity imbalance of at most 26 quanta per face, the stopping rule's one-quantum slack accumulated over eleven rows.
6. `DENSITY_STIFFNESS_Q` 32_768 spreads a cell of twelve under nine at substep 20; 8192 does not within 24; 131_072 does at substep 6 with an overshoot to 6.

## Rerun with the Archimedes stage (plan Task 9b, 2026-11-09)

Both gates of section (a) above failed at 40 and at 80 sweeps, so the controller ruled
the fallback of design 6.6 in (R20): stage 13b, `LiqBuoyancy`, run by the driver right
after `LiqG2p` and before `LiqAdvect`, adds `div_oriented_i64(GRAVITY_SUBSTEP_Q *
(rho_self - rho_cell), max(rho_cell, rho_self))` to `vel_y` of every live particle in a
FLUID cell, then the cap (the net Archimedes force per unit of the heavier phase's mass,
`|a| <= g`; the PIC fraction of the stage 13 blend, 1 / 20 per substep, is the drag,
so the relative speed settles near 20 a, a cell per tick at a = g). With it the ruling
R19 on stage 15 (from fact 4 above): a gas particle converts only when its own cell's
`fill_liquid` is under `LIQ_MIN_Q` and the cell directly above it is no obstacle and
under `LIQ_MIN_Q` of liquid too, the top row counting the sky as open. The probe is
amended for the rerun: `PROBE_SUBSTEPS` 240 (two seconds of simulated time; a terminal
speed near a cell per tick needs about ten ticks for the ten rows), the gates reworded
to "within 240 substeps", and `TwinProbeSolver` restates the stage in its substep (its
first GATE proves it equal to the base with the stage in). Sections (b) and (c) are
unchanged: a pool of one liquid gets a term of 0, and their figures below are the first
run's to the quantum (the timings differ).

Command (about 55 s under `-d`; no WARNING and no SCRIPT ERROR line, no assert fired):

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd
```

### Output

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash 5835107654387253896 in 897 ms, probe hash 5835107654387253896 in 892 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    13 (first: vy -23753, blended -20480, escaped 0), mercury rows     4 (first: vy  28790, blended  26136), max |p|  41200, residual   429, fill_all drift 0, max |face|   3624, verdict 1, 448 ms
substep  20: steam rows    13 (first: vy -38341, blended -35068, escaped 0), mercury rows     4 (first: vy  45347, blended  42693), max |p|  36553, residual    74, fill_all drift 0, max |face|   2028, verdict 1, 892 ms
substep  30: steam rows    12 (first: vy -47943, blended -44670, escaped 0), mercury rows     5 (first: vy  46632, blended  43936), max |p|  38820, residual     7, fill_all drift 0, max |face|   4930, verdict 1, 1335 ms
substep  40: steam rows    12 (first: vy -51922, blended -48649, escaped 0), mercury rows     6 (first: vy  49509, blended  46813), max |p|  38469, residual    19, fill_all drift 0, max |face|   4578, verdict 1, 1780 ms
substep  50: steam rows    11 (first: vy -52105, blended -48832, escaped 0), mercury rows     6 (first: vy  53398, blended  50702), max |p|  38097, residual    11, fill_all drift 0, max |face|   5901, verdict 1, 2225 ms
substep  60: steam rows    10 (first: vy -55586, blended -52313, escaped 0), mercury rows     7 (first: vy  51512, blended  48816), max |p|  37490, residual    16, fill_all drift 0, max |face|   4362, verdict 1, 2670 ms
substep  70: steam rows    10 (first: vy -56343, blended -53070, escaped 0), mercury rows     8 (first: vy  51268, blended  48572), max |p|  36807, residual    46, fill_all drift 0, max |face|   4952, verdict 1, 3117 ms
substep  80: steam rows     9 (first: vy -55742, blended -52469, escaped 0), mercury rows     8 (first: vy  53837, blended  51141), max |p|  36984, residual    40, fill_all drift 0, max |face|   4710, verdict 1, 3564 ms
substep  90: steam rows     8 (first: vy -57208, blended -53935, escaped 0), mercury rows     9 (first: vy  55498, blended  52802), max |p|  36643, residual    48, fill_all drift 0, max |face|   4635, verdict 1, 4012 ms
substep 100: steam rows     8 (first: vy -55480, blended -52207, escaped 0), mercury rows    10 (first: vy  54210, blended  51514), max |p|  36348, residual    51, fill_all drift 0, max |face|   3497, verdict 1, 4459 ms
substep 110: steam rows     7 (first: vy -59824, blended -56551, escaped 0), mercury rows    10 (first: vy  56857, blended  54161), max |p|  36473, residual    16, fill_all drift 0, max |face|   4458, verdict 1, 4906 ms
substep 120: steam rows     6 (first: vy -59588, blended -56315, escaped 0), mercury rows    11 (first: vy  55205, blended  52509), max |p|  36830, residual    54, fill_all drift 0, max |face|   3982, verdict 1, 5358 ms
substep 130: steam rows     5 (first: vy -58739, blended -55466, escaped 0), mercury rows    12 (first: vy  53225, blended  50529), max |p|  37193, residual    46, fill_all drift 0, max |face|   4324, verdict 1, 5804 ms
substep 140: steam rows     5 (first: vy -61479, blended -58206, escaped 0), mercury rows    12 (first: vy  56622, blended  53926), max |p|  37203, residual    38, fill_all drift 0, max |face|   4152, verdict 1, 6252 ms
substep 150: steam rows     4 (first: vy -64229, blended -60956, escaped 0), mercury rows    13 (first: vy  55989, blended  53293), max |p|  38794, residual   127, fill_all drift 0, max |face|   4464, verdict 1, 6701 ms
substep 160: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy  54848, blended  52194), max |p|  36098, residual    74, fill_all drift -131072, max |face|   5634, verdict 1, 7152 ms
substep 170: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended  54673), max |p|  35417, residual    94, fill_all drift -131072, max |face|   3388, verdict 1, 7601 ms
substep 180: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36565, residual    41, fill_all drift -131072, max |face|   4326, verdict 1, 8050 ms
substep 190: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  40347, residual    72, fill_all drift -131072, max |face|   6056, verdict 1, 8500 ms
substep 200: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  40475, residual   321, fill_all drift -131072, max |face|   5173, verdict 1, 8954 ms
substep 210: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36328, residual   192, fill_all drift -131072, max |face|   9308, verdict 1, 9406 ms
substep 220: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  42292, residual    99, fill_all drift -131072, max |face|   6897, verdict 1, 9860 ms
substep 230: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  38544, residual   825, fill_all drift -131072, max |face|   6198, verdict 1, 10314 ms
substep 240: steam rows     3 (first: vy -66498, blended -66498, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  33991, residual  1047, fill_all drift -131072, max |face|  18528, verdict 1, 10771 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 3 (substep 154), 1 of 1 escaped, mercury row 4 -> max 14 (substep 156), max |p| over the run 60318, max residual 1458, fill_all drift -131072, substeps run 240, skipped 0, 10771 ms
GATE steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40: PASS (min row 3 at substep 154)
GATE mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40: PASS (max row 14 at substep 156)
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy -23724, blended -20458, escaped 0), mercury rows   4-5 (first: vy  20649, blended  20649), max |p|  86467, residual  2135, fill_all drift 0, max |face|  21602, verdict 1, 455 ms
substep  20: steam rows 13-14 (first: vy -32007, blended -28734, escaped 0), mercury rows   4-5 (first: vy  29171, blended  29171), max |p|  15753, residual   944, fill_all drift 0, max |face|  21882, verdict 1, 910 ms
substep  30: steam rows 13-14 (first: vy -44187, blended -40915, escaped 0), mercury rows     5 (first: vy  43094, blended  39818), max |p|  34624, residual   636, fill_all drift 0, max |face|  15220, verdict 1, 1366 ms
substep  40: steam rows 12-13 (first: vy -47852, blended -44579, escaped 0), mercury rows   5-6 (first: vy  48059, blended  47048), max |p|  42117, residual   139, fill_all drift 0, max |face|  19995, verdict 1, 1820 ms
substep  50: steam rows 12-13 (first: vy -47735, blended -44465, escaped 0), mercury rows   6-7 (first: vy  42432, blended  41674), max |p|  39760, residual   321, fill_all drift 0, max |face|  26520, verdict 1, 2280 ms
substep  60: steam rows 11-12 (first: vy -54246, blended -50973, escaped 0), mercury rows   6-8 (first: vy  38254, blended  38254), max |p|  38857, residual   288, fill_all drift 0, max |face|  23775, verdict 1, 2737 ms
substep  70: steam rows 10-12 (first: vy -192973, blended -189700, escaped 0), mercury rows   6-8 (first: vy  20797, blended  19786), max |p|  91237, residual  2838, fill_all drift 0, max |face|  60552, verdict 1, 3198 ms
substep  80: steam rows  8-12 (first: vy -94958, blended -91685, escaped 0), mercury rows   7-9 (first: vy  30812, blended  30812), max |p|  44223, residual   402, fill_all drift 0, max |face|  23365, verdict 1, 3662 ms
substep  90: steam rows  7-11 (first: vy -67457, blended -64184, escaped 0), mercury rows  7-10 (first: vy  39041, blended  38030), max |p| 127378, residual 14641, fill_all drift 0, max |face| 131290, verdict 1, 4127 ms
substep 100: steam rows   5-8 (first: vy -63859, blended -60586, escaped 0), mercury rows  8-11 (first: vy  26608, blended  25790), max |p|  67266, residual  4338, fill_all drift 0, max |face|  40739, verdict 1, 4590 ms
substep 110: steam rows   4-7 (first: vy -67888, blended -64615, escaped 0), mercury rows  8-12 (first: vy  29043, blended  29043), max |p|  30885, residual  1267, fill_all drift 0, max |face|  35831, verdict 1, 5062 ms
substep 120: steam rows   3-6 (first: vy -67096, blended -63823, escaped 0), mercury rows  8-13 (first: vy  18186, blended  18186), max |p|  54556, residual  1151, fill_all drift 0, max |face|  24313, verdict 1, 5532 ms
substep 130: steam rows   2-5 (first: vy -58595, blended -55322, escaped 0), mercury rows  9-13 (first: vy  30529, blended  29316), max |p|  33660, residual  1153, fill_all drift 0, max |face|  38744, verdict 1, 5997 ms
substep 140: steam rows   2-4 (first: vy -71619, blended -68346, escaped 0), mercury rows  9-14 (first: vy  31443, blended  30685), max |p|  38065, residual   531, fill_all drift 0, max |face|  40161, verdict 1, 6477 ms
substep 150: steam rows   1-4 (first: vy -70463, blended -70463, escaped 1), mercury rows 10-14 (first: vy  27132, blended  26121), max |p|  42160, residual   551, fill_all drift -131072, max |face|  36399, verdict 1, 6959 ms
substep 160: steam rows   1-3 (first: vy -70463, blended -70463, escaped 1), mercury rows 10-14 (first: vy  31219, blended  30786), max |p|  41695, residual   656, fill_all drift -131072, max |face|  26956, verdict 1, 7442 ms
substep 170: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 10-14 (first: vy  25034, blended  25034), max |p|  36565, residual  1829, fill_all drift -131072, max |face|  16030, verdict 1, 7928 ms
substep 180: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 11-14 (first: vy  21963, blended  20585), max |p|  34857, residual  1483, fill_all drift -131072, max |face|  44078, verdict 1, 8411 ms
substep 190: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 11-14 (first: vy  29601, blended  29168), max |p|  36461, residual  2051, fill_all drift -131072, max |face|  19923, verdict 1, 8897 ms
substep 200: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 11-14 (first: vy  26633, blended  26200), max |p|  45216, residual  3322, fill_all drift -131072, max |face|  17752, verdict 1, 9379 ms
substep 210: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 12-14 (first: vy  28847, blended  27469), max |p|  48305, residual  1561, fill_all drift -131072, max |face|  18115, verdict 1, 9860 ms
substep 220: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 12-14 (first: vy  40589, blended  39578), max |p|  22475, residual   906, fill_all drift -131072, max |face|  26996, verdict 1, 10345 ms
substep 230: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 13-14 (first: vy  25801, blended  24285), max |p|  70468, residual  2986, fill_all drift -131072, max |face|  15759, verdict 1, 10829 ms
substep 240: steam rows   1-2 (first: vy -70463, blended -70463, escaped 1), mercury rows 13-14 (first: vy  28491, blended  28058), max |p|  42825, residual  1486, fill_all drift -131072, max |face|  19989, verdict 1, 11312 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 1 (substep 141), 1 of 8 escaped, mercury row 4 -> max 14 (substep 131), max |p| over the run 369454, max residual 63335517, fill_all drift -131072, substeps run 240, skipped 0, 11312 ms
ungated: steam reached row 4 yes, mercury reached row 14 yes
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 46 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 46 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 48 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 48 ms
REST_SPEED_Q  164 from p = 0: rests at substep 47, max |face| 13, max |p| 35959, residual 7, displaced 1176 particles (farthest 1922 quanta), cells over/under full 0/0, 2208 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 31, max |p| 35861, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 1903 ms
REST_SPEED_Q  655 from p = 0: rests at substep 31, max |face| 26, max |p| 36192, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 1454 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 1351 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 1263 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6602 (hand-set   6552, over by 50), v above -24, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -24, fill_all 1048576
  row  7: p  13198 (hand-set  13104, over by 94), v above -20, fill_all 1048576
  row  8: p  16491 (hand-set  16380, over by 111), v above -17, fill_all 1048576
  row  9: p  19781 (hand-set  19656, over by 125), v above -14, fill_all 1048576
  row 10: p  23068 (hand-set  22932, over by 136), v above -11, fill_all 1048576
  row 11: p  26352 (hand-set  26208, over by 144), v above -8, fill_all 1048576
  row 12: p  29634 (hand-set  29484, over by 150), v above -6, fill_all 1048576
  row 13: p  32914 (hand-set  32760, over by 154), v above -4, fill_all 1048576
  row 14: p  36192 (hand-set  36036, over by 156), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1127 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39485, residual 29, max |face| 5197, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38617, residual 64, max |face| 5718, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37667, residual 66, max |face| 5987, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36769, residual 79, max |face| 6049, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36087, residual 117, max |face| 5109, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35676, residual 53, max |face| 4929, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35574, residual 7, max |face| 4769, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35560, residual 96, max |face| 5519, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35874, residual 100, max |face| 5236, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35902, residual 161, max |face| 5173, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1138 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 356, max |face| 17720, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40979, residual 468, max |face| 13872, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33816, residual 993, max |face| 16430, verdict 1
  substep 10:  7 particles, fill_all 917504, max |p| 32114, residual 515, max |face| 14147, verdict 1
  substep 12:  7 particles, fill_all 917504, max |p| 36584, residual 422, max |face| 13537, verdict 1
  substep 14:  9 particles, fill_all 1048576, max |p| 35361, residual 513, max |face| 13704, verdict 1
  substep 16:  9 particles, fill_all 1179648, max |p| 31868, residual 583, max |face| 5436, verdict 1
  substep 18:  8 particles, fill_all 1048576, max |p| 31203, residual 423, max |face| 5126, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 35130, residual 460, max |face| 6778, verdict 1
  substep 22:  8 particles, fill_all 1179648, max |p| 36930, residual 91, max |face| 4640, verdict 1
  substep 24:  8 particles, fill_all 786432, max |p| 39075, residual 641, max |face| 16717, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 6, 8 at substep 24, 1117 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 8] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps (stage 13b in both) | PASS | hashes equal (5835107654387253896) |
| (a) steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | min row 3 at substep 154 (row 4 at substep 150; converted above the surface at 154) |
| (a) mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | max row 14 at substep 156 |
| (b) pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p | PASS | 1 substep (unchanged) |
| (c) overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32_768 | PASS | substep 20 (unchanged) |

Both (a) gates pass at the constants in force, so the reruns at 80 and with the rest rule
off did not run (the probe runs them on a FAIL only).

### What the figures say

- The steam tracer (one of eight in its cell, `rho_cell` 917_582, the term -3273 per
  substep): row 13 by substep 10, 12 by 30, 11 by 50, 10 by 60, 9 by 80, 8 by 90, 7 by
  110, 6 by 120, 5 by 130, 4 by 150, and at substep 154 it is in row 3, above the
  surface, where stage 15 converts it (its own cell and the cell above hold no liquid):
  `escaped 1`, the `fill_all` total down by its 131_072, which the escaped sums hold
  (the books close). Its velocity (the `vy` column, the stored value after stage 13b)
  climbs from -23_753 at substep 10 to -47_943 at 30 and settles between -52_000 and
  -64_000 quanta per tick from substep 40 on, against the terminal 20 * 3273 = 65_460
  the drag argument predicts (0.8 to 1.0 cells per tick); the `blended` column, stage
  13's value before the term, trails it by one term, 3273. Ten rows in 150 substeps,
  12.5 ticks.
- The mercury tracer (`rho_cell` 2_686_976, the term +2654 per substep): row 5 by
  substep 30, 6 by 40, 7 by 60, 8 by 70, 9 by 90, 10 by 100, 11 by 120, 12 by 130, 13 by
  150, 14 at 156. Its velocity climbs from 28_790 at substep 10 to 45_347 at 20 and
  holds between 49_000 and 57_000 from substep 40 on, against the terminal 20 * 2654 =
  53_080 (the parcel drags its cell down a little, so it reads slightly above). On the
  floor from substep 170 its `vy` reads 0: stage 14's wall test zeroes a blocked step,
  and from substep 180 the blended value is 0 too, the column at rest around it. Ten
  rows in 156 substeps, 13 ticks.
- The solve with the stage: max |p| 60_318 at the cold-start transient (50_907 before)
  and 34_000 to 42_000 afterwards against the hydrostatic 36_036; the residual after
  the gradient at most 1458 (908 before), 7 to 130 in the quiet stretch, rising to
  300 to 1000 after substep 200 as the pool, stirred by two particles sorting through
  it and a bubble leaving it, sloshes (max |face| 18_528 at substep 240); no guard
  fired; the `fill_all` drift is exactly the converted bubble's amount.
- Design 10's whole-cell variant (ungated; a steam cell of eight particles at the
  bottom centre and a mercury cell at the top centre): the steam cell gets no term
  (its `rho` is its own 629, a cell of one substance) and rises by the projection
  alone, whose lift on a cell 1667 times lighter than water is far past the cap, so
  its particles climb at up to the cap (`vy` -192_973 at substep 70) and throw water
  up with them: a scratch diagnostic of the same scene counts 6 water particles above
  the surface row 4 at substep 40, 67 at 80, 116 at 140 and 155 at 240, the highest
  in row 1. Under ruling R19 the cell no longer converts in place (the first run's
  fact 4): its particles spread over three to four rows as they rise (rows 10 to 12 at
  substep 70, 5 to 8 at 100, 1 to 4 at 150), one converts in row 2 around substep 150,
  and the other seven end in row 1, the row under the ring, where the obstacle above
  holds them as bubbles (four of them beside exactly `LIQ_MIN_Q` of splashed water in
  column 14): `1 of 8 escaped` at substep 240. This is the closed box of the fixture,
  whose ceiling is a wall; a vessel's top row is sky and counts as open. The mercury
  cell sinks to rows 13 to 14 by substep 230 (`max row 14` at substep 131 for its
  fastest particle). The contrast itself tripped no guard: max |p| 369_454 over the run
  (B4's bound is 12_738_240) and a residual of 63_335_517 at one substep, the faces of
  the pure steam cell after the gradient (`inv_rho` 109_251_950), which the particles
  then sample and the cap bounds.

### Facts established by the rerun

7. With stage 13b in the driver a one-in-eight steam particle rises ten rows in 150
   substeps and converts above the surface at 154, a one-in-eight mercury particle sinks
   ten rows in 156 substeps; their relative speeds settle near the drag argument's 20 a
   (55_000 to 64_000 quanta per tick upward, 49_000 to 57_000 downward).
8. The stage leaves a pool of one liquid alone: sections (b) and (c) reproduce the first
   run to the quantum, and `twin_pool_rests`' pinned hash stands.
9. A whole cell of one gas gets no term and rises by the projection at the cap, throwing
   water above the surface; under R19 its bubbles stay bubbles under an obstacle, so in
   a closed box with a wall ceiling they collect in the top row instead of converting.

## Rerun with the support rule (ruling R22, Task 9b fix round 1, 2026-11-09)

The first review of the stage found that a mixed cell never rests: the term is re-added
every substep and, where the particle cannot move, stored and zeroed again by stage 14's
wall test, two stores per substep that keep the changed flag set; the rerun above shows
it on the mercury tracer, which reads `vy 0, blended 0` from substep 180 while 13b adds
+2654 each substep, `verdict 1` throughout. Ruling R22 amends R20: the term is the buoyant
push toward `dest`, the cell below a sinking particle or above a rising one, and a packed
layer supports it: the term is 0 and nothing is stored when `dest` is off the grid or an
obstacle, or full (`fill_all >= FRAC_ONE`) and not lighter than the particle for a sinking
term (`rho[dest] >= rho_self`) or not heavier for a rising one (`rho[dest] <= rho_self`).
The probe is unchanged; the rerun is under `-d` as before (about 55 s; no WARNING, no
SCRIPT ERROR, no assert). Sections (b) and (c) are the first run's to the quantum again.

Command:

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd
```

### Output

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash -111161564512506042 in 875 ms, probe hash -111161564512506042 in 867 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    13 (first: vy -22004, blended -18731, escaped 0), mercury rows     4 (first: vy  28788, blended  26134), max |p|  41048, residual   433, fill_all drift 0, max |face|   3624, verdict 1, 435 ms
substep  20: steam rows    13 (first: vy -36410, blended -33137, escaped 0), mercury rows     4 (first: vy  45343, blended  42689), max |p|  36601, residual    77, fill_all drift 0, max |face|   2032, verdict 1, 869 ms
substep  30: steam rows    13 (first: vy -45755, blended -42482, escaped 0), mercury rows     5 (first: vy  46717, blended  44021), max |p|  37320, residual    74, fill_all drift 0, max |face|   4847, verdict 1, 1300 ms
substep  40: steam rows    12 (first: vy -50796, blended -47523, escaped 0), mercury rows     6 (first: vy  49785, blended  47089), max |p|  38190, residual    24, fill_all drift 0, max |face|   4384, verdict 1, 1731 ms
substep  50: steam rows    11 (first: vy -51130, blended -47857, escaped 0), mercury rows     6 (first: vy  50896, blended  48200), max |p|  38359, residual    19, fill_all drift 0, max |face|   5507, verdict 1, 2162 ms
substep  60: steam rows    11 (first: vy -54270, blended -50997, escaped 0), mercury rows     7 (first: vy  49253, blended  46557), max |p|  37847, residual    17, fill_all drift 0, max |face|   3519, verdict 1, 2593 ms
substep  70: steam rows    10 (first: vy -54342, blended -51069, escaped 0), mercury rows     7 (first: vy  49081, blended  46385), max |p|  37998, residual    29, fill_all drift 0, max |face|   4529, verdict 1, 3024 ms
substep  80: steam rows     9 (first: vy -52737, blended -49464, escaped 0), mercury rows     8 (first: vy  48089, blended  45393), max |p|  37015, residual     7, fill_all drift 0, max |face|   3956, verdict 1, 3456 ms
substep  90: steam rows     9 (first: vy -58329, blended -55054, escaped 0), mercury rows     9 (first: vy  49828, blended  47074), max |p|  37449, residual    20, fill_all drift 0, max |face|   3844, verdict 1, 3886 ms
substep 100: steam rows     8 (first: vy -56992, blended -53719, escaped 0), mercury rows     9 (first: vy  52979, blended  50283), max |p|  37566, residual    19, fill_all drift 0, max |face|   4737, verdict 1, 4319 ms
substep 110: steam rows     7 (first: vy -56876, blended -53603, escaped 0), mercury rows    10 (first: vy  51183, blended  48529), max |p|  36869, residual    41, fill_all drift 0, max |face|   5376, verdict 1, 4751 ms
substep 120: steam rows     6 (first: vy -56800, blended -53527, escaped 0), mercury rows    11 (first: vy  50650, blended  47954), max |p|  36599, residual    27, fill_all drift 0, max |face|   3917, verdict 1, 5184 ms
substep 130: steam rows     6 (first: vy -59827, blended -56554, escaped 0), mercury rows    11 (first: vy  51981, blended  49285), max |p|  38203, residual    16, fill_all drift 0, max |face|   3400, verdict 1, 5619 ms
substep 140: steam rows     5 (first: vy -62626, blended -59353, escaped 0), mercury rows    12 (first: vy  49088, blended  46392), max |p|  39560, residual    72, fill_all drift 0, max |face|   5986, verdict 1, 6055 ms
substep 150: steam rows     4 (first: vy -66157, blended -62884, escaped 0), mercury rows    13 (first: vy  48801, blended  46147), max |p|  40279, residual   121, fill_all drift 0, max |face|   7889, verdict 1, 6493 ms
substep 160: steam rows     3 (first: vy -58109, blended -61385, escaped 0), mercury rows    13 (first: vy  49944, blended  47290), max |p|  36580, residual    44, fill_all drift 0, max |face|   5173, verdict 1, 6930 ms
substep 170: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy  37594, blended  37594), max |p|  36432, residual   115, fill_all drift -131072, max |face|   5991, verdict 1, 7366 ms
substep 180: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy  23764, blended  23764), max |p|  36742, residual    76, fill_all drift -131072, max |face|   5664, verdict 1, 7802 ms
substep 190: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy  14749, blended  14749), max |p|  38590, residual   120, fill_all drift -131072, max |face|   5449, verdict 1, 8237 ms
substep 200: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  41196, residual    97, fill_all drift -131072, max |face|   5827, verdict 1, 8672 ms
substep 210: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36141, residual   159, fill_all drift -131072, max |face|   6229, verdict 1, 9109 ms
substep 220: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37281, residual   162, fill_all drift -131072, max |face|   6722, verdict 1, 9547 ms
substep 230: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  40867, residual   183, fill_all drift -131072, max |face|   3400, verdict 1, 9985 ms
substep 240: steam rows     3 (first: vy -51557, blended -51557, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36583, residual   130, fill_all drift -131072, max |face|   5927, verdict 1, 10422 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 3 (substep 157), 1 of 1 escaped, mercury row 4 -> max 14 (substep 165), max |p| over the run 50523, max residual 907, fill_all drift -131072, substeps run 240, skipped 0, 10422 ms
GATE steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40: PASS (min row 3 at substep 157)
GATE mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40: PASS (max row 14 at substep 165)
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy -23240, blended -19974, escaped 0), mercury rows   4-5 (first: vy  20648, blended  20648), max |p|  86393, residual  2164, fill_all drift 0, max |face|  21602, verdict 1, 442 ms
substep  20: steam rows 10-13 (first: vy -165712, blended -162439, escaped 0), mercury rows   4-5 (first: vy  30056, blended  30056), max |p|  14973, residual  3907, fill_all drift 0, max |face|  23934, verdict 1, 883 ms
substep  30: steam rows  8-12 (first: vy -94951, blended -91678, escaped 0), mercury rows   4-5 (first: vy  40201, blended  36925), max |p|  84360, residual   626, fill_all drift 0, max |face|  16406, verdict 1, 1322 ms
substep  40: steam rows  6-12 (first: vy -76488, blended -73215, escaped 0), mercury rows   5-6 (first: vy  42851, blended  42093), max |p|  27581, residual  1250, fill_all drift 0, max |face|  14502, verdict 1, 1761 ms
substep  50: steam rows  5-11 (first: vy -78800, blended -75527, escaped 0), mercury rows   5-6 (first: vy  33513, blended  32755), max |p|  31006, residual  1491, fill_all drift 0, max |face|  18016, verdict 1, 2204 ms
substep  60: steam rows  4-10 (first: vy -78293, blended -75020, escaped 0), mercury rows   6-7 (first: vy  31993, blended  31993), max |p|  37083, residual  1044, fill_all drift 0, max |face|  22192, verdict 1, 2650 ms
substep  70: steam rows   3-9 (first: vy -67203, blended -63930, escaped 0), mercury rows   6-8 (first: vy  29336, blended  29336), max |p|  42432, residual   274, fill_all drift 0, max |face|  18821, verdict 1, 3095 ms
substep  80: steam rows   2-8 (first: vy -74298, blended -77574, escaped 2), mercury rows   6-8 (first: vy  33937, blended  32421), max |p|  40615, residual   381, fill_all drift -262144, max |face|  21926, verdict 1, 3542 ms
substep  90: steam rows   2-8 (first: vy -58118, blended -54845, escaped 6), mercury rows   7-9 (first: vy  45689, blended  44931), max |p|  38388, residual   670, fill_all drift -655360, max |face|  28672, verdict 1, 3990 ms
substep 100: steam rows   2-7 (first: vy -58118, blended -58118, escaped 6), mercury rows  7-10 (first: vy  37815, blended  37057), max |p|  45415, residual  1364, fill_all drift -786432, max |face|  28007, verdict 1, 4437 ms
substep 110: steam rows   2-6 (first: vy -58118, blended -58118, escaped 6), mercury rows  8-11 (first: vy  33110, blended  33110), max |p|  44495, residual   202, fill_all drift -786432, max |face|  24284, verdict 1, 4886 ms
substep 120: steam rows   2-5 (first: vy -58118, blended -58118, escaped 6), mercury rows  8-11 (first: vy  30084, blended  28062), max |p|  54462, residual  1346, fill_all drift -786432, max |face|  22742, verdict 1, 5334 ms
substep 130: steam rows   2-4 (first: vy -58118, blended -58118, escaped 6), mercury rows  9-12 (first: vy  48626, blended  47615), max |p|  45522, residual  1054, fill_all drift -786432, max |face|  30055, verdict 1, 5783 ms
substep 140: steam rows   2-3 (first: vy -58118, blended -58118, escaped 6), mercury rows 10-13 (first: vy  43652, blended  43046), max |p|  42490, residual   918, fill_all drift -786432, max |face|  31770, verdict 1, 6231 ms
substep 150: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 10-14 (first: vy  34668, blended  34668), max |p|  41390, residual   176, fill_all drift -1048576, max |face|  24087, verdict 1, 6683 ms
substep 160: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 10-14 (first: vy  29922, blended  29417), max |p|  44253, residual   259, fill_all drift -1048576, max |face|  23398, verdict 1, 7134 ms
substep 170: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 11-14 (first: vy  41077, blended  40644), max |p|  47809, residual   891, fill_all drift -1048576, max |face|  27646, verdict 1, 7585 ms
substep 180: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 11-14 (first: vy  34400, blended  33534), max |p|  37828, residual   209, fill_all drift -1048576, max |face|  24103, verdict 1, 8037 ms
substep 190: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 12-14 (first: vy  35426, blended  34668), max |p|  55219, residual  1184, fill_all drift -1048576, max |face|  24170, verdict 1, 8489 ms
substep 200: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 12-14 (first: vy  32833, blended  31822), max |p|  38170, residual   644, fill_all drift -1048576, max |face|  18569, verdict 1, 8942 ms
substep 210: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 13-14 (first: vy  20931, blended  19298), max |p|  71495, residual  1506, fill_all drift -1048576, max |face|  11859, verdict 1, 9397 ms
substep 220: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 13-14 (first: vy  26220, blended  25462), max |p|  47932, residual   369, fill_all drift -1048576, max |face|  17497, verdict 1, 9854 ms
substep 230: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows 13-14 (first: vy  24323, blended  23818), max |p|  48465, residual   338, fill_all drift -1048576, max |face|  15254, verdict 1, 10313 ms
substep 240: steam rows   2-3 (first: vy -58118, blended -58118, escaped 8), mercury rows    14 (first: vy  16740, blended  16740), max |p|  44255, residual  4045, fill_all drift -1048576, max |face|  38157, verdict 1, 10773 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 75), 8 of 8 escaped, mercury row 4 -> max 14 (substep 146), max |p| over the run 277369, max residual 3783497, fill_all drift -1048576, substeps run 240, skipped 0, 10773 ms
ungated: steam reached row 4 yes, mercury reached row 14 yes
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 43 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 43 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 43 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 43 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 43 ms
REST_SPEED_Q  164 from p = 0: rests at substep 47, max |face| 13, max |p| 35959, residual 7, displaced 1176 particles (farthest 1922 quanta), cells over/under full 0/0, 2066 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 31, max |p| 35861, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 1796 ms
REST_SPEED_Q  655 from p = 0: rests at substep 31, max |face| 26, max |p| 36192, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 1364 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 1271 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 1184 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6602 (hand-set   6552, over by 50), v above -24, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -24, fill_all 1048576
  row  7: p  13198 (hand-set  13104, over by 94), v above -20, fill_all 1048576
  row  8: p  16491 (hand-set  16380, over by 111), v above -17, fill_all 1048576
  row  9: p  19781 (hand-set  19656, over by 125), v above -14, fill_all 1048576
  row 10: p  23068 (hand-set  22932, over by 136), v above -11, fill_all 1048576
  row 11: p  26352 (hand-set  26208, over by 144), v above -8, fill_all 1048576
  row 12: p  29634 (hand-set  29484, over by 150), v above -6, fill_all 1048576
  row 13: p  32914 (hand-set  32760, over by 154), v above -4, fill_all 1048576
  row 14: p  36192 (hand-set  36036, over by 156), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1053 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39485, residual 29, max |face| 5197, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38617, residual 64, max |face| 5718, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37667, residual 66, max |face| 5987, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36769, residual 79, max |face| 6049, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36087, residual 117, max |face| 5109, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35676, residual 53, max |face| 4929, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35574, residual 7, max |face| 4769, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35560, residual 96, max |face| 5519, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35874, residual 100, max |face| 5236, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35902, residual 161, max |face| 5173, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1063 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 356, max |face| 17720, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40979, residual 468, max |face| 13872, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33816, residual 993, max |face| 16430, verdict 1
  substep 10:  7 particles, fill_all 917504, max |p| 32114, residual 515, max |face| 14147, verdict 1
  substep 12:  7 particles, fill_all 917504, max |p| 36584, residual 422, max |face| 13537, verdict 1
  substep 14:  9 particles, fill_all 1048576, max |p| 35361, residual 513, max |face| 13704, verdict 1
  substep 16:  9 particles, fill_all 1179648, max |p| 31868, residual 583, max |face| 5436, verdict 1
  substep 18:  8 particles, fill_all 1048576, max |p| 31203, residual 423, max |face| 5126, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 35130, residual 460, max |face| 6778, verdict 1
  substep 22:  8 particles, fill_all 1179648, max |p| 36930, residual 91, max |face| 4640, verdict 1
  substep 24:  8 particles, fill_all 786432, max |p| 39075, residual 641, max |face| 16717, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 6, 8 at substep 24, 1074 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 8] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps (the rule in both) | PASS | hashes equal (-111161564512506042) |
| (a) steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | min row 3 at substep 157 (row 4 at substep 150; converted above the surface at 157) |
| (a) mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | max row 14 at substep 165 |
| (b) pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p | PASS | 1 substep (unchanged) |
| (c) overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32_768 | PASS | substep 20 (unchanged) |

### What the figures say

- The tracers under the rule: the steam particle's `dest` above is always full water,
  heavier than it, so its term applies as before, -3273, while the waters of its cell
  push toward the floor or full water and are supported, where before they took +409:
  row 13 by substep 10, 12 by 40, 11 by 50, 10 by 70, 9 by 80, 8 by 100, 7 by 110, 6 by
  120, 5 by 140, 4 by 150, converted in row 3 at 157 (three substeps later than without
  the rule); its velocity settles between -51_000 and -60_000 quanta per tick from
  substep 40. The mercury's `dest` below is full water, lighter, so its term applies,
  +2654, until the floor: row 5 by 30, 6 by 40, 7 by 60, 8 by 80, 9 by 90, 10 by 110, 11
  by 120, 12 by 140, 13 by 150, 14 at 165 (nine substeps later: the waters it passes no
  longer take -1997 and rise around it). On the floor its `dest` is the ring, the term 0
  and nothing stored: its `vy` decays through the PIC pull from 37_594 at substep 170 to
  23_764 at 180 and 14_749 at 190 and reads 0 from 200 (the rest rule), where without the
  rule it read 0 with the term re-added each substep.
- The pool's verdict stays 1 to substep 240 all the same: max |face| 3400 to 6700 and
  the residual 97 to 183 from substep 170 on, the pool as a whole still moving. A scratch
  diagnostic of the same scene run on (in the session's scratchpad, not the tree) finds
  the flag does not clear within 720 substeps: the mercury's `vy` is 0 from substep 200,
  but the FLUID cells under FRAC_ONE grow from 2 at substep 40 to 62 by 480 and 64 to 67
  after, with faces at 1500 to 6000 and spikes (19_625 at 440, 14_392 at 680) when a
  cell reaches nine or more particles; the mercury's cell holds 5 to 9 particles in
  turn. The reading of the figures: a lone heavy particle makes its cell a mixed cell
  whose waters are supported only while the cell above is full; whenever the churn
  leaves that cell under-full, their rising term (-1997) applies again and pumps water
  upward, which the density correction and the hydrostatics answer, a cycle the rest
  rule cannot absorb. A horizontally uniform interface rests: the layered pool of
  `twin_layered_pool_rests` (four waters over four mercury particles in every cell of
  its interface row on the 8x12 column) rests at substep 7 from the cold start, the
  first substep moving it and 126 particles displaced at rest, where without the rule
  it never rested within 240; a lone tracer on the floor does not. Not tuned; for the
  controller.
- Design 10's whole-cell variant under the rule: the steam cell's particles still get
  no term and rise by the projection at the cap (rows 10 to 13 at substep 20, `vy`
  -165_712), throwing water above the surface (the geyser diagnostic counts 7 water
  particles above row 4 at substep 20, 78 at 80 and 156 at 240, the highest in row 2),
  but this time all eight convert in rows 2 to 3 between substeps 75 and 150 (`8 of 8
  escaped`, the `fill_all` drift -1_048_576 held by the escaped sums), none reaching the
  ceiling; the mercury cell sinks to row 14 by substep 146. max |p| 277_369 and a
  residual of 3_783_497 on the steam cell's faces; no guard fired.

### Facts established by the rerun

10. Under R22 the tracers still sort: steam row 14 to row 4 in 150 substeps (converted at
    157), mercury row 4 to row 14 in 165; the mercury's velocity on the floor decays to 0
    by substep 200 with nothing stored by the stage.
11. The layered pool rests under R22 (substep 7 from the cold start on the 8x12 column),
    where under R20 it never did within 240 substeps.
12. The one-tracer pool does not rest within 720 substeps even with the stage silent on
    the floor: a lone heavy particle's cell is supported only while the cell above is
    full, and the churn re-arms its waters' term; the pool loosens to 60-odd under-full
    FLUID cells.

## Rerun with the medium rule (ruling R23, Task 9b fix round 2, 2026-11-09)

The second review judged the churn of the rerun above a defect of the formula: the
cell's mean `rho`, inflated by one heavy particle, gave the waters around a sinking
tracer a term of their own (-1997 in a cell of seven waters and a mercury particle),
which the support rule silenced only while the cell above was full, and a cell of one
gas read stage 3's floors. Ruling R23 measures a particle's buoyancy against its cell's
majority substance by amount: `rho_amb = density_q[dominant[cell]]`, `dominant` the id
with the largest of the per-substance amount sums stage 2 now accumulates
(`cell_sub_amount`), the lower id on a tie, 0 for an empty cell; the term is
`div_oriented_i64(GRAVITY_SUBSTEP_Q * (rho_self - rho_amb), max(rho_self, rho_amb))`,
exactly 0 for every particle of the majority (a pure cell at any fill included), and
R22's support compares the destination's majority density. The probe is unchanged; the
rerun is under `-d` as before (about 55 s; no WARNING, no SCRIPT ERROR, no assert).
Sections (b) and (c) are the first run's to the quantum again.

Command:

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd < /dev/null
```

### Output

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash 2914396816773366233 in 887 ms, probe hash 2914396816773366233 in 906 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    13 (first: vy -21934, blended -18660, escaped 0), mercury rows     4 (first: vy  30076, blended  27043), max |p|  41998, residual   431, fill_all drift 0, max |face|   7652, verdict 1, 455 ms
substep  20: steam rows    13 (first: vy -34994, blended -31720, escaped 0), mercury rows     4 (first: vy  46861, blended  43828), max |p|  38089, residual   113, fill_all drift 0, max |face|  11232, verdict 1, 908 ms
substep  30: steam rows    13 (first: vy -45474, blended -42200, escaped 0), mercury rows     5 (first: vy  50582, blended  47549), max |p|  37464, residual    48, fill_all drift 0, max |face|   5842, verdict 1, 1356 ms
substep  40: steam rows    12 (first: vy -48978, blended -45704, escaped 0), mercury rows     6 (first: vy  53752, blended  50719), max |p|  37362, residual    43, fill_all drift 0, max |face|   6126, verdict 1, 1805 ms
substep  50: steam rows    11 (first: vy -49792, blended -46518, escaped 0), mercury rows     6 (first: vy  56232, blended  53199), max |p|  37883, residual    15, fill_all drift 0, max |face|   6988, verdict 1, 2253 ms
substep  60: steam rows    11 (first: vy -53323, blended -50049, escaped 0), mercury rows     7 (first: vy  56577, blended  53544), max |p|  37478, residual   167, fill_all drift 0, max |face|   6717, verdict 1, 2700 ms
substep  70: steam rows    10 (first: vy -53415, blended -50141, escaped 0), mercury rows     8 (first: vy  58877, blended  55844), max |p|  36470, residual   112, fill_all drift 0, max |face|   8526, verdict 1, 3144 ms
substep  80: steam rows     9 (first: vy -52074, blended -48800, escaped 0), mercury rows     9 (first: vy  55830, blended  52797), max |p|  37382, residual   162, fill_all drift 0, max |face|   8912, verdict 1, 3585 ms
substep  90: steam rows     9 (first: vy -54536, blended -51262, escaped 0), mercury rows     9 (first: vy  57677, blended  54644), max |p|  36355, residual    20, fill_all drift 0, max |face|   4645, verdict 1, 4025 ms
substep 100: steam rows     8 (first: vy -54120, blended -50846, escaped 0), mercury rows    10 (first: vy  55256, blended  52223), max |p|  38230, residual   247, fill_all drift 0, max |face|   5411, verdict 1, 4465 ms
substep 110: steam rows     7 (first: vy -57725, blended -54451, escaped 0), mercury rows    11 (first: vy  56215, blended  53182), max |p|  38287, residual   122, fill_all drift 0, max |face|   4486, verdict 1, 4909 ms
substep 120: steam rows     6 (first: vy -59623, blended -56349, escaped 0), mercury rows    11 (first: vy  58185, blended  55152), max |p|  36804, residual   133, fill_all drift 0, max |face|   6698, verdict 1, 5350 ms
substep 130: steam rows     6 (first: vy -63815, blended -60541, escaped 0), mercury rows    12 (first: vy  58691, blended  55658), max |p|  42109, residual   145, fill_all drift 0, max |face|  10119, verdict 1, 5790 ms
substep 140: steam rows     5 (first: vy -60855, blended -57581, escaped 0), mercury rows    13 (first: vy  55683, blended  52650), max |p|  38212, residual    86, fill_all drift 0, max |face|   6948, verdict 1, 6235 ms
substep 150: steam rows     4 (first: vy -64356, blended -61082, escaped 0), mercury rows    14 (first: vy  52932, blended  52932), max |p|  40893, residual   170, fill_all drift 0, max |face|   8338, verdict 1, 6679 ms
substep 160: steam rows     3 (first: vy -66322, blended -63048, escaped 0), mercury rows    14 (first: vy  32508, blended  32508), max |p|  37492, residual   182, fill_all drift 0, max |face|  11290, verdict 1, 7123 ms
substep 170: steam rows     2 (first: vy -55516, blended -52242, escaped 1), mercury rows    14 (first: vy  19921, blended  19921), max |p|  36437, residual    70, fill_all drift 0, max |face|  25575, verdict 1, 7566 ms
substep 180: steam rows     2 (first: vy -55516, blended -55516, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  39860, residual    99, fill_all drift -131072, max |face|   6242, verdict 1, 8009 ms
substep 190: steam rows     2 (first: vy -55516, blended -55516, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37493, residual   129, fill_all drift -131072, max |face|   7602, verdict 1, 8453 ms
substep 200: steam rows     2 (first: vy -55516, blended -55516, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37810, residual   107, fill_all drift -131072, max |face|   8657, verdict 1, 8899 ms
substep 210: steam rows     2 (first: vy -55516, blended -55516, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  38098, residual    68, fill_all drift -131072, max |face|   6703, verdict 1, 9343 ms
substep 220: steam rows     2 (first: vy -55516, blended -55516, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  38402, residual    32, fill_all drift -131072, max |face|   5665, verdict 1, 9791 ms
substep 230: steam rows     2 (first: vy -55516, blended -55516, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  40410, residual    74, fill_all drift -131072, max |face|   4886, verdict 1, 10249 ms
substep 240: steam rows     2 (first: vy -55516, blended -55516, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  38839, residual   177, fill_all drift -131072, max |face|   7544, verdict 1, 10700 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 170), 1 of 1 escaped, mercury row 4 -> max 14 (substep 149), max |p| over the run 50951, max residual 913, fill_all drift -131072, substeps run 240, skipped 0, 10700 ms
GATE steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40: PASS (min row 2 at substep 170)
GATE mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40: PASS (max row 14 at substep 149)
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy -14892, blended -14892, escaped 0), mercury rows   4-5 (first: vy  20648, blended  20648), max |p|  86560, residual  2111, fill_all drift 0, max |face|  21603, verdict 1, 447 ms
substep  20: steam rows 10-13 (first: vy -170050, blended -166776, escaped 0), mercury rows   4-5 (first: vy  29943, blended  29943), max |p|  18486, residual  4423, fill_all drift 0, max |face|  23717, verdict 1, 894 ms
substep  30: steam rows  8-13 (first: vy -101712, blended -98438, escaped 0), mercury rows   4-6 (first: vy  40155, blended  36879), max |p|  85450, residual  1195, fill_all drift 0, max |face|  22776, verdict 1, 1340 ms
substep  40: steam rows  6-12 (first: vy -76289, blended -73015, escaped 0), mercury rows   5-6 (first: vy  43450, blended  43450), max |p|  32256, residual   904, fill_all drift 0, max |face|  21085, verdict 1, 1786 ms
substep  50: steam rows  5-11 (first: vy -82589, blended -79315, escaped 0), mercury rows   5-7 (first: vy  32693, blended  32693), max |p|  36662, residual   569, fill_all drift 0, max |face|  20713, verdict 1, 2235 ms
substep  60: steam rows  4-10 (first: vy -71932, blended -68658, escaped 0), mercury rows   6-8 (first: vy  28019, blended  28019), max |p|  37478, residual  1101, fill_all drift 0, max |face|  20594, verdict 1, 2686 ms
substep  70: steam rows   3-9 (first: vy -64800, blended -61526, escaped 0), mercury rows   6-9 (first: vy  28802, blended  28802), max |p|  40786, residual  1370, fill_all drift 0, max |face|  16674, verdict 1, 3139 ms
substep  80: steam rows   2-9 (first: vy -67229, blended -63955, escaped 1), mercury rows   7-9 (first: vy  26502, blended  26502), max |p|  42944, residual   710, fill_all drift -131072, max |face|  19744, verdict 1, 3592 ms
substep  90: steam rows   2-8 (first: vy -60153, blended -56879, escaped 5), mercury rows  7-10 (first: vy  24409, blended  24409), max |p|  36754, residual   925, fill_all drift -655360, max |face|  22541, verdict 1, 4048 ms
substep 100: steam rows   2-7 (first: vy -57960, blended -57960, escaped 6), mercury rows  7-11 (first: vy  24350, blended  24350), max |p|  47554, residual   661, fill_all drift -786432, max |face|  21034, verdict 1, 4515 ms
substep 110: steam rows   2-6 (first: vy -57960, blended -57960, escaped 6), mercury rows  8-12 (first: vy  46610, blended  46610), max |p|  44230, residual  1362, fill_all drift -786432, max |face|  30230, verdict 1, 4987 ms
substep 120: steam rows   2-5 (first: vy -57960, blended -57960, escaped 6), mercury rows  8-13 (first: vy  41090, blended  41090), max |p|  30686, residual   276, fill_all drift -786432, max |face|  24144, verdict 1, 5454 ms
substep 130: steam rows   2-4 (first: vy -57960, blended -57960, escaped 6), mercury rows  9-13 (first: vy  49934, blended  49934), max |p|  46091, residual  1266, fill_all drift -786432, max |face|  33589, verdict 1, 5916 ms
substep 140: steam rows   2-3 (first: vy -57960, blended -57960, escaped 6), mercury rows  9-14 (first: vy  59263, blended  56230), max |p|  52322, residual   529, fill_all drift -786432, max |face|  35989, verdict 1, 6375 ms
substep 150: steam rows   2-3 (first: vy -57960, blended -57960, escaped 6), mercury rows 10-14 (first: vy  50444, blended  50444), max |p|  38026, residual   756, fill_all drift -786432, max |face|  31106, verdict 1, 6832 ms
substep 160: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 11-14 (first: vy  43412, blended  43412), max |p|  45548, residual   179, fill_all drift -1048576, max |face|  29108, verdict 1, 7291 ms
substep 170: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 11-14 (first: vy  35791, blended  35791), max |p|  48217, residual   253, fill_all drift -1048576, max |face|  23777, verdict 1, 7750 ms
substep 180: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 12-14 (first: vy  29479, blended  29479), max |p|  51923, residual   974, fill_all drift -1048576, max |face|  21749, verdict 1, 8209 ms
substep 190: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 12-14 (first: vy  26624, blended  26624), max |p|  41413, residual   485, fill_all drift -1048576, max |face|  19452, verdict 1, 8671 ms
substep 200: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 12-14 (first: vy  24672, blended  24672), max |p|  41397, residual   736, fill_all drift -1048576, max |face|  17846, verdict 1, 9128 ms
substep 210: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 13-14 (first: vy  35715, blended  32682), max |p|  91428, residual  2537, fill_all drift -1048576, max |face|  22333, verdict 1, 9589 ms
substep 220: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 13-14 (first: vy  28152, blended  28152), max |p|  47656, residual  1308, fill_all drift -1048576, max |face|  18499, verdict 1, 10058 ms
substep 230: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows 13-14 (first: vy  16858, blended  16858), max |p|  43648, residual   429, fill_all drift -1048576, max |face|  14853, verdict 1, 10532 ms
substep 240: steam rows     2 (first: vy -57960, blended -57960, escaped 8), mercury rows    14 (first: vy   5392, blended   5392), max |p|  71078, residual  1891, fill_all drift -1048576, max |face|  12025, verdict 1, 11000 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 74), 8 of 8 escaped, mercury row 4 -> max 14 (substep 133), max |p| over the run 281259, max residual 4148666, fill_all drift -1048576, substeps run 240, skipped 0, 11000 ms
ungated: steam reached row 4 yes, mercury reached row 14 yes
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 44 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 44 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 44 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 44 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 44 ms
REST_SPEED_Q  164 from p = 0: rests at substep 47, max |face| 13, max |p| 35959, residual 7, displaced 1176 particles (farthest 1922 quanta), cells over/under full 0/0, 2090 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 31, max |p| 35861, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 1822 ms
REST_SPEED_Q  655 from p = 0: rests at substep 31, max |face| 26, max |p| 36192, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 1388 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 1285 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 1194 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6602 (hand-set   6552, over by 50), v above -24, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -24, fill_all 1048576
  row  7: p  13198 (hand-set  13104, over by 94), v above -20, fill_all 1048576
  row  8: p  16491 (hand-set  16380, over by 111), v above -17, fill_all 1048576
  row  9: p  19781 (hand-set  19656, over by 125), v above -14, fill_all 1048576
  row 10: p  23068 (hand-set  22932, over by 136), v above -11, fill_all 1048576
  row 11: p  26352 (hand-set  26208, over by 144), v above -8, fill_all 1048576
  row 12: p  29634 (hand-set  29484, over by 150), v above -6, fill_all 1048576
  row 13: p  32914 (hand-set  32760, over by 154), v above -4, fill_all 1048576
  row 14: p  36192 (hand-set  36036, over by 156), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1064 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39485, residual 29, max |face| 5197, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38617, residual 64, max |face| 5718, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37667, residual 66, max |face| 5987, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36769, residual 79, max |face| 6049, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36087, residual 117, max |face| 5109, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35676, residual 53, max |face| 4929, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35574, residual 7, max |face| 4769, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35560, residual 96, max |face| 5519, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35874, residual 100, max |face| 5236, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35902, residual 161, max |face| 5173, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1123 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 356, max |face| 17720, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40979, residual 468, max |face| 13872, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33816, residual 993, max |face| 16430, verdict 1
  substep 10:  7 particles, fill_all 917504, max |p| 32114, residual 515, max |face| 14147, verdict 1
  substep 12:  7 particles, fill_all 917504, max |p| 36584, residual 422, max |face| 13537, verdict 1
  substep 14:  9 particles, fill_all 1048576, max |p| 35361, residual 513, max |face| 13704, verdict 1
  substep 16:  9 particles, fill_all 1179648, max |p| 31868, residual 583, max |face| 5436, verdict 1
  substep 18:  8 particles, fill_all 1048576, max |p| 31203, residual 423, max |face| 5126, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 35130, residual 460, max |face| 6778, verdict 1
  substep 22:  8 particles, fill_all 1179648, max |p| 36930, residual 91, max |face| 4640, verdict 1
  substep 24:  8 particles, fill_all 786432, max |p| 39075, residual 641, max |face| 16717, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 6, 8 at substep 24, 1143 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 8] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps (the medium rule in both) | PASS | hashes equal (2914396816773366233) |
| (a) steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | min row 2 at substep 170 (row 4 at substep 150, row 3 at 160; converted in row 2 by 170) |
| (a) mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | max row 14 at substep 149 |
| (b) pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p | PASS | 1 substep (unchanged) |
| (c) overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32_768 | PASS | substep 20 (unchanged) |

### What the figures say

- The tracers under the medium rule: the steam's term is -3274 against water (the
  mean gave -3273) and no water takes a term anywhere: row 13 by substep 10, 12 by 40,
  11 by 50, 10 by 70, 9 by 80, 8 by 100, 7 by 110, 6 by 120, 5 by 140, 4 by 150, 3 by
  160, where it is still a bubble among the water the two tracers' passage heaves
  (max |face| 11_290 at 160 and 25_575 at 170), and it converts in row 2 by 170; its
  velocity climbs from -21_934 at substep 10 to -45_474 at 30 and holds between
  -49_000 and -64_000 quanta per tick from 40 on, against the terminal 20 * 3274 =
  65_480 of the drag argument. The mercury's term is +3033 against water (the mean
  gave +2654): row 5 by 30, 6 by 40, 7 by 60, 8 by 70, 9 by 80, 10 by 100, 11 by 110,
  12 by 130, 13 by 140, 14 at 149, sixteen substeps sooner than under the support rule
  alone (165) and seven sooner than under the stage's first form (156); its velocity
  30_076 at 10, 50_582 at 30, 53_000 to 58_900 from 40 on against the terminal 20 *
  3033 = 60_660; on the floor its push toward the ring is supported, nothing is stored,
  and its `vy` decays through the PIC pull from 32_508 at 160 and 19_921 at 170 to 0
  from 180.
- The pool's verdict stays 1 to substep 240 and the RESULT line names no asleep
  substep: max |face| 4886 to 8657 from 180 on, the pool as a whole still moving. The
  scratch diagnostics on the suite's 8x12 column (not in the tree) say what moves it.
  The lone-tracer scene of `twin_mercury_sinks` run on: the mercury is on the floor
  from substep 120 with `vy` 0 from 160, no water takes a term, and the flag does not
  clear within 1200 substeps; the pool loosens (FLUID cells 42 at the start, 48 from
  substep 520; 26 to 30 of them under FRAC_ONE; 45 particles above the original surface
  row at the end) and the faces hold at 1900 to 2900 quanta from substep 520 on, a
  steady motion rather than a decay. Two controls with the mercury placed on the floor
  from the start: with its own density the flag does not clear within 600 substeps
  (max |face| 867 to 7109, the mercury's cell at `rho` 2_686_976, `inv_rho` 25_575);
  with mercury's `density_q` overwritten by water's in the state's table, so that the
  projection sees one density while stage 13b gives 0 in both cases, the flag clears at
  substep 18, the pure pool's figure (`twin_pool_rests`). So the mover is the
  projection of 6.3, which weighs the mixed cell by its mean `rho`: a cell 2.5 times
  denser than its neighbours at one level has no hydrostatic solution (the pressure
  gradient cannot balance gravity on both sides of its walls at once), and the solve
  drives a circulation around it that the rest rule never absorbs. The stage stores
  nothing in any of these runs; it is not the driver. The layered pool, whose interface
  row is horizontally uniform, rests at substep 7 as before, its replay unchanged. Not
  tuned; for the controller: the projection's density for a mixed cell is the question
  that follows.
- Design 10's whole-cell variant under the medium rule: the steam cell's particles get
  no term (their cell's majority is steam) and rise by the projection at the cap (rows
  10 to 13 at substep 20, `vy` -170_050); all eight convert in rows 2 to 3 (one by
  substep 80, six by 150, eight by 240; the `fill_all` drift -1_048_576 in the escaped
  sums); the mercury cell's fastest particle reaches row 14 at substep 133 and all of
  it sits in row 14 at 240 (`vy` 5392). max |p| 281_259 and a residual of 4_148_666 on
  the steam cell's faces; no guard fired.

### Facts established by the rerun

13. Under R23 the tracers sort faster: steam row 14 to row 4 in 150 substeps
    (converted by 170), mercury row 4 to row 14 in 149, with the terms -3274 and +3033
    against water where the mean gave -3273 and +2654; no particle of a cell's majority
    stores anything.
14. The layered pool's replay is unchanged under R23 (rest at substep 7): in its
    interface row nothing was stored under either rule.
15. The one-tracer pool does not rest under any of the stage's three forms, within 240
    substeps on the 16x16 pool or 1200 on the 8x12 column, and with the mercury on the
    floor from the start it does not rest within 600; with mercury's density set to
    water's it rests at 18. The projection's mean density of the mixed cell is the
    driver, not the stage.

## Rerun with the mass rule (ruling R24, Task 9b fix round 3, 2026-11-09)

The third review took the controls of the rerun above as decisive: the pressure solve
weighed the cell holding a lone heavy particle by its mean `rho` and had no fixed point.
Ruling R24 completes the support physics on the mass side: the mass a particle loads its
cell with is its own density only while the fluid carries its excess weight; a particle
the support rule holds, and every particle of the cell's majority substance, contributes
`amount * density_q[dominant[cell]]`, the medium's density, an unsupported minority
`amount * density_q[own]`. The derivation splits: stage 3 keeps the faces, the fills and
`dominant`, a per-particle stage 3b (`LiqMass`) sums the mass with
`LiqBuoyancy.rests_in_medium` (the one predicate both stages read), and a per-cell stage
3c (`LiqDensity`) derives `mass`, `rho`, `inv_rho` and the type as stage 3 did. The
probe is unchanged but for the two stages in its knobbed solver; the rerun is under `-d`
as before (about 60 s; no WARNING, no SCRIPT ERROR, no assert). Sections (b) and (c) are
the first run's to the quantum again.

Command:

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd < /dev/null
```

### Output

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash 2914396816773366233 in 1024 ms, probe hash 2914396816773366233 in 1016 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    13 (first: vy -21934, blended -18660, escaped 0), mercury rows     4 (first: vy  30076, blended  27043), max |p|  41998, residual   431, fill_all drift 0, max |face|   7652, verdict 1, 519 ms
substep  20: steam rows    13 (first: vy -34994, blended -31720, escaped 0), mercury rows     4 (first: vy  46861, blended  43828), max |p|  38089, residual   113, fill_all drift 0, max |face|  11232, verdict 1, 1027 ms
substep  30: steam rows    13 (first: vy -45474, blended -42200, escaped 0), mercury rows     5 (first: vy  50582, blended  47549), max |p|  37464, residual    48, fill_all drift 0, max |face|   5842, verdict 1, 1531 ms
substep  40: steam rows    12 (first: vy -48978, blended -45704, escaped 0), mercury rows     6 (first: vy  53752, blended  50719), max |p|  37362, residual    43, fill_all drift 0, max |face|   6126, verdict 1, 2046 ms
substep  50: steam rows    11 (first: vy -49792, blended -46518, escaped 0), mercury rows     6 (first: vy  56232, blended  53199), max |p|  37883, residual    15, fill_all drift 0, max |face|   6988, verdict 1, 2548 ms
substep  60: steam rows    11 (first: vy -53323, blended -50049, escaped 0), mercury rows     7 (first: vy  56577, blended  53544), max |p|  37478, residual   167, fill_all drift 0, max |face|   6717, verdict 1, 3062 ms
substep  70: steam rows    10 (first: vy -53415, blended -50141, escaped 0), mercury rows     8 (first: vy  58877, blended  55844), max |p|  36470, residual   112, fill_all drift 0, max |face|   8526, verdict 1, 3575 ms
substep  80: steam rows     9 (first: vy -52074, blended -48800, escaped 0), mercury rows     9 (first: vy  55830, blended  52797), max |p|  37382, residual   162, fill_all drift 0, max |face|   8912, verdict 1, 4089 ms
substep  90: steam rows     9 (first: vy -54536, blended -51262, escaped 0), mercury rows     9 (first: vy  57677, blended  54644), max |p|  36355, residual    20, fill_all drift 0, max |face|   4645, verdict 1, 4597 ms
substep 100: steam rows     8 (first: vy -54120, blended -50846, escaped 0), mercury rows    10 (first: vy  55256, blended  52223), max |p|  38230, residual   247, fill_all drift 0, max |face|   5411, verdict 1, 5100 ms
substep 110: steam rows     7 (first: vy -57725, blended -54451, escaped 0), mercury rows    11 (first: vy  56215, blended  53182), max |p|  38287, residual   122, fill_all drift 0, max |face|   4486, verdict 1, 5594 ms
substep 120: steam rows     6 (first: vy -59623, blended -56349, escaped 0), mercury rows    11 (first: vy  58185, blended  55152), max |p|  36804, residual   133, fill_all drift 0, max |face|   6698, verdict 1, 6089 ms
substep 130: steam rows     6 (first: vy -63815, blended -60541, escaped 0), mercury rows    12 (first: vy  58691, blended  55658), max |p|  42109, residual   145, fill_all drift 0, max |face|  10119, verdict 1, 6582 ms
substep 140: steam rows     5 (first: vy -60855, blended -57581, escaped 0), mercury rows    13 (first: vy  55683, blended  52650), max |p|  38212, residual    86, fill_all drift 0, max |face|   6948, verdict 1, 7078 ms
substep 150: steam rows     4 (first: vy -64358, blended -61084, escaped 0), mercury rows    14 (first: vy  52588, blended  52588), max |p|  40580, residual   118, fill_all drift 0, max |face|   8339, verdict 1, 7572 ms
substep 160: steam rows     3 (first: vy -66317, blended -63043, escaped 0), mercury rows    14 (first: vy  31206, blended  31206), max |p|  36999, residual   184, fill_all drift 0, max |face|  11287, verdict 1, 8071 ms
substep 170: steam rows     2 (first: vy -55406, blended -52132, escaped 1), mercury rows    14 (first: vy  18783, blended  18783), max |p|  36047, residual    71, fill_all drift 0, max |face|  25428, verdict 1, 8571 ms
substep 180: steam rows     2 (first: vy -55406, blended -55406, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37220, residual    77, fill_all drift -131072, max |face|   6155, verdict 1, 9072 ms
substep 190: steam rows     2 (first: vy -55406, blended -55406, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37718, residual    72, fill_all drift -131072, max |face|   5484, verdict 1, 9569 ms
substep 200: steam rows     2 (first: vy -55406, blended -55406, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37848, residual    93, fill_all drift -131072, max |face|   6172, verdict 1, 10068 ms
substep 210: steam rows     2 (first: vy -55406, blended -55406, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37054, residual    58, fill_all drift -131072, max |face|   7521, verdict 1, 10567 ms
substep 220: steam rows     2 (first: vy -55406, blended -55406, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37758, residual    78, fill_all drift -131072, max |face|   7951, verdict 1, 11065 ms
substep 230: steam rows     2 (first: vy -55406, blended -55406, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37950, residual    96, fill_all drift -131072, max |face|   8143, verdict 1, 11565 ms
substep 240: steam rows     2 (first: vy -55406, blended -55406, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37166, residual    42, fill_all drift -131072, max |face|   7356, verdict 1, 12066 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 170), 1 of 1 escaped, mercury row 4 -> max 14 (substep 149), max |p| over the run 50951, max residual 913, fill_all drift -131072, substeps run 240, skipped 0, 12066 ms
GATE steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40: PASS (min row 2 at substep 170)
GATE mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40: PASS (max row 14 at substep 149)
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy  -8911, blended  -5637, escaped 0), mercury rows   4-5 (first: vy  26116, blended  26116), max |p| 179589, residual  7154, fill_all drift 0, max |face|  25738, verdict 1, 500 ms
substep  20: steam rows 11-12 (first: vy -242089, blended -238815, escaped 0), mercury rows   4-5 (first: vy  16988, blended  16988), max |p|  99445, residual  5588, fill_all drift 0, max |face|  43286, verdict 1, 1000 ms
substep  30: steam rows   8-9 (first: vy -111460, blended -108186, escaped 0), mercury rows   4-5 (first: vy  36200, blended  36200), max |p|  36719, residual  1824, fill_all drift 0, max |face|  44335, verdict 1, 1497 ms
substep  40: steam rows   6-7 (first: vy -105484, blended -102210, escaped 0), mercury rows   5-6 (first: vy  41639, blended  41639), max |p| 111495, residual  5703, fill_all drift 0, max |face|  27067, verdict 1, 1995 ms
substep  50: steam rows   5-6 (first: vy -83564, blended -80290, escaped 0), mercury rows   5-7 (first: vy  43857, blended  43857), max |p|  43032, residual  1089, fill_all drift 0, max |face|  29836, verdict 1, 2498 ms
substep  60: steam rows   4-5 (first: vy -87417, blended -84143, escaped 0), mercury rows   6-8 (first: vy  33068, blended  33068), max |p|  38170, residual  1043, fill_all drift 0, max |face|  22783, verdict 1, 3004 ms
substep  70: steam rows   3-4 (first: vy -77759, blended -74485, escaped 0), mercury rows   6-9 (first: vy  35799, blended  35799), max |p|  40928, residual   398, fill_all drift 0, max |face|  23671, verdict 1, 3511 ms
substep  80: steam rows   2-3 (first: vy -76200, blended -72926, escaped 3), mercury rows  7-10 (first: vy  36592, blended  36592), max |p|  34955, residual   187, fill_all drift -262144, max |face|  24985, verdict 1, 4018 ms
substep  90: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows  7-11 (first: vy  50359, blended  47326), max |p|  48428, residual   331, fill_all drift -1048576, max |face|  28906, verdict 1, 4526 ms
substep 100: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows  8-12 (first: vy  73700, blended  73700), max |p|  49490, residual  1196, fill_all drift -1048576, max |face|  42557, verdict 1, 5032 ms
substep 110: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows  9-13 (first: vy  56071, blended  53038), max |p|  27296, residual   735, fill_all drift -1048576, max |face|  46117, verdict 1, 5540 ms
substep 120: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows 10-13 (first: vy  71773, blended  68740), max |p|  51077, residual   644, fill_all drift -1048576, max |face|  37984, verdict 1, 6051 ms
substep 130: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows 11-14 (first: vy  66186, blended  63153), max |p|  39224, residual  1027, fill_all drift -1048576, max |face|  44506, verdict 1, 6562 ms
substep 140: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows 12-14 (first: vy  67312, blended  64279), max |p|  45719, residual  1134, fill_all drift -1048576, max |face|  36067, verdict 1, 7073 ms
substep 150: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows 12-14 (first: vy  53081, blended  53081), max |p|  58393, residual  1547, fill_all drift -1048576, max |face|  32392, verdict 1, 7597 ms
substep 160: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows 13-14 (first: vy  55956, blended  52923), max |p|  42456, residual  1513, fill_all drift -1048576, max |face|  33310, verdict 1, 8105 ms
substep 170: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy  44840, blended  44840), max |p|  42929, residual  2084, fill_all drift -1048576, max |face|  22176, verdict 1, 8615 ms
substep 180: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy  27551, blended  27551), max |p|  47450, residual  1289, fill_all drift -1048576, max |face|  15019, verdict 1, 9126 ms
substep 190: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy  16323, blended  16323), max |p|  41884, residual   397, fill_all drift -1048576, max |face|  12467, verdict 1, 9638 ms
substep 200: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy   9856, blended   9856), max |p|  42001, residual  1202, fill_all drift -1048576, max |face|   9066, verdict 1, 10181 ms
substep 210: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  37190, residual  1459, fill_all drift -1048576, max |face|  26011, verdict 1, 10736 ms
substep 220: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  42721, residual  1674, fill_all drift -1048576, max |face|   9845, verdict 1, 11275 ms
substep 230: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  58396, residual  1934, fill_all drift -1048576, max |face|   6376, verdict 1, 11791 ms
substep 240: steam rows     2 (first: vy -67758, blended -67758, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  45550, residual  1412, fill_all drift -1048576, max |face|   9880, verdict 1, 12325 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 71), 8 of 8 escaped, mercury row 4 -> max 14 (substep 121), max |p| over the run 277903, max residual 8191408, fill_all drift -1048576, substeps run 240, skipped 0, 12326 ms
ungated: steam reached row 4 yes, mercury reached row 14 yes
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 48 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 51 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 50 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 50 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 48 ms
REST_SPEED_Q  164 from p = 0: rests at substep 47, max |face| 13, max |p| 35959, residual 7, displaced 1176 particles (farthest 1922 quanta), cells over/under full 0/0, 2392 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 31, max |p| 35861, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 2260 ms
REST_SPEED_Q  655 from p = 0: rests at substep 31, max |face| 26, max |p| 36192, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 1799 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 1513 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 1401 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6602 (hand-set   6552, over by 50), v above -24, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -24, fill_all 1048576
  row  7: p  13198 (hand-set  13104, over by 94), v above -20, fill_all 1048576
  row  8: p  16491 (hand-set  16380, over by 111), v above -17, fill_all 1048576
  row  9: p  19781 (hand-set  19656, over by 125), v above -14, fill_all 1048576
  row 10: p  23068 (hand-set  22932, over by 136), v above -11, fill_all 1048576
  row 11: p  26352 (hand-set  26208, over by 144), v above -8, fill_all 1048576
  row 12: p  29634 (hand-set  29484, over by 150), v above -6, fill_all 1048576
  row 13: p  32914 (hand-set  32760, over by 154), v above -4, fill_all 1048576
  row 14: p  36192 (hand-set  36036, over by 156), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1255 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39485, residual 29, max |face| 5197, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38617, residual 64, max |face| 5718, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37667, residual 66, max |face| 5987, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36769, residual 79, max |face| 6049, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36087, residual 117, max |face| 5109, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35676, residual 53, max |face| 4929, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35574, residual 7, max |face| 4769, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35560, residual 96, max |face| 5519, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35874, residual 100, max |face| 5236, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35902, residual 161, max |face| 5173, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1261 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 356, max |face| 17720, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40979, residual 468, max |face| 13872, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33816, residual 993, max |face| 16430, verdict 1
  substep 10:  7 particles, fill_all 917504, max |p| 32114, residual 515, max |face| 14147, verdict 1
  substep 12:  7 particles, fill_all 917504, max |p| 36584, residual 422, max |face| 13537, verdict 1
  substep 14:  9 particles, fill_all 1048576, max |p| 35361, residual 513, max |face| 13704, verdict 1
  substep 16:  9 particles, fill_all 1179648, max |p| 31868, residual 583, max |face| 5436, verdict 1
  substep 18:  8 particles, fill_all 1048576, max |p| 31203, residual 423, max |face| 5126, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 35130, residual 460, max |face| 6778, verdict 1
  substep 22:  8 particles, fill_all 1179648, max |p| 36930, residual 91, max |face| 4640, verdict 1
  substep 24:  8 particles, fill_all 786432, max |p| 39075, residual 641, max |face| 16717, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 6, 8 at substep 24, 1266 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 8] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps (stages 3b and 3c in both) | PASS | hashes equal (2914396816773366233) |
| (a) steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | min row 2 at substep 170 (row 4 at 150; converted in row 2 by 170) |
| (a) mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | max row 14 at substep 149 |
| (b) pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p | PASS | 1 substep (unchanged) |
| (c) overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32_768 | PASS | substep 20 (unchanged) |

### What the figures say

- The tracers: the rows and velocities are the medium rule's to the quantum through
  substep 140 (a tracer on its way is an unsupported minority at its own density and
  every water its cell's majority, so stage 3b sums what stage 2 summed): the mercury
  reaches row 14 at 149 and the steam row 4 at 150, converting in row 2 by 170. On the
  floor the mercury is supported and its cell, seven waters and the drop, loads water's
  density: its `vy` decays to 0 by substep 180 and its cell reads as the water around
  it. The replays of `twin_bubble_rises` and `twin_mercury_sinks` are unchanged for the
  same reason; `twin_layered_pool_rests` moved (its interface row's supported mercury
  weighs as water; rest at substep 8, hash 5598777137693291749).
- The pool's verdict stays 1 to substep 240 (max |face| 5484 to 8143 from 180 on) and
  the RESULT line names no asleep substep. The controls on the suite's 8x12 column (the
  scratch scripts of the round before, rerun): with the mercury placed on the floor from
  the start and its own density, the flag now clears at substep 18, the pure pool's
  figure, where under the medium rule it did not clear within 600; so the mechanism of
  R24 holds, a drop at rest on the floor weighs as the water around it and the
  projection rests. The lone-tracer scene itself (`twin_mercury_sinks` run on) still does
  not rest within 1200 substeps, and the figures say why: on its way down the tracer's
  cell holds nine particles (substeps 40 to 120) and the density correction pumps water
  up ahead of it, so the pool loosens (FLUID cells 42 at the start, 44 to 47 after; 6
  under FRAC_ONE at substep 40, 13 to 22 from 160 on; 5 particles above the original
  surface row at 40, 20 at 160, 15 to 28 after), and the loosened free surface simmers at
  faces of 1400 to 7000 quanta for the rest of the run, the mercury at `vy` 0 from 160
  in a cell of eight that reads as water. The stage is silent and the mass is the
  medium's in all of this: what remains is the settling of a disturbed free surface,
  the solver's, not the stage's. Not tuned; for the controller.
- Design 10's whole-cell variant: all eight steam particles convert (min row 2 at
  substep 71, 8 of 8 escaped), the mercury cell reaches row 14 at 121; max |p| 277_903
  and a residual of 8_191_408 on the steam cell's faces; no guard fired.

### Facts established by the rerun

16. Under R24 a pool with a mercury drop on its floor rests from the cold start at
    substep 18, the pure pool's figure, where under the mean and the medium rules it
    never did: the drop's cell weighs as water.
17. The tracers sort as under the medium rule (mercury row 14 at 149, steam row 4 at 150)
    and their replays are unchanged; the layered pool's replay moved (rest 8).
18. The one-tracer pool still does not rest within 240 substeps on the 16x16 pool or
    1200 on the 8x12 column: the passage loosens the pool and its free surface simmers
    with the stage silent and the drop's cell reading as water.

## Probe 2b: a disturbed pool's settling (settle_probe.gd, 2026-11-09)

Plan Task 9c, the controller's addition after Task 9b. Probe 2 above tested rest from a
calm start only (the pool rests at substep 1 from the hand-set p and at 31 from p = 0,
the figures the constants' comments cite). Task 9b's rerun then found that the pool a
sinking tracer leaves behind does not rest within 1200 substeps (facts 15 and 18), with
the Archimedes stage silent. The design promises rest from a disturbed start (section 1:
"once the spigot stops, the pool calms over a few seconds and ends flat"; section 9
scenario 1: every particle velocity 0 and the solver asleep within 50 ticks of the spigot
stopping), the GPU port transcribes the twin, and 6.4 names the fallback (liquids never
sleep, the user told), so this probe measures whether a disturbed pool settles, at the
constants in force and over the design's knobs, and diagnoses what keeps it moving.
Nothing in `src/liquids` changed for it and no law or constant is changed by it: the task
reports.

### Method

`tests/perf/liquids/settle_probe.gd` on `TwinProbeSolver` (the knobbed solver of probes 1
and 2; the probe's first GATE proves it equal to `LiquidTwinSolver` over 20 substeps of
scene A at the constants in force, with the water's `viscosity_q` scaled by 1 in the
substance table the probe builds, so the scaled table at x1 is the base's and the
viscosity is a knob on data, design 6.5, not on a law). The pool is the one above (16x16,
water in columns 1 to 14 and rows 4 to 14, eight particles of `SPAWN_AMOUNT_Q` per cell
at the sub-cell centres, velocity 0, 1232 particles) from the hand-set hydrostatic p, the
calm start, with the skip enabled, run one substep at a time with the boundary's `apply`
at each tick's first substep. Three scenes:

- A, the splash: one water particle of `SPAWN_AMOUNT_Q` at rest at (8.50, 1.50), two
  and a half cells over the surface, falling in (1233 particles, one more than the 154
  cells hold at eight).
- B, the short pour: the spigot at the same point aimed straight down at `POS_ONE` per
  tick, `rate_q` `FRAC_ONE / 2`, on for tick 0 and off from tick 1 (the event of design
  6.7 through `apply`): twelve particles of 43_690 or 43_691, a third of `SPAWN_AMOUNT_Q`
  each, half a cell of water in all.
- C, the sink: Task 9b's lone mercury tracer, a mercury particle of `SPAWN_AMOUNT_Q` in
  the first slot of the top centre cell (8, 4) in place of the water (1232 particles,
  exactly the cells' capacity), from the hand-set p where 9b ran it from p = 0.

Per scene, to 1200 substeps (ten seconds) with the figures every 20: max |u| and max |v|
over the kept faces after stage 12 (the field the particles sample), max |vel| over the
live particles, the particles above the original surface row 4, the particles in cells
typed AIR by that substep's stage 3c, the FLUID cells with the counts over and under
`FRAC_ONE`, max |p|, the residual of the solve, the changed verdict and
`substeps_skipped`; for C the tracer's row and vy, its cell's particle count and the
density stage 3c loaded it with, whether `LiqBuoyancy.rests_in_medium` holds for it, the
substep it reached the floor and how often the predicate has flipped since (the
re-review's first control: `supported` is a hard threshold on `fill_all[dest]`). GATE per
scene: rest (the verdict clear and every particle velocity 0) within 600 substeps, five
seconds; a resting scene then confirms the fixed point (a tick skipped whole, then a
skip-off tick holding the hash). Every scene prints its surface profile (the top FLUID
row per column, that cell's fill, the particles above it) and the bottom row's p per
column (the re-review's second control: under R24 a supported minority's excess weight
leaves the pressure field); a scene that does not rest adds its centre column and a
20-substep trace of its highest and its fastest particle (the cell each starts the
substep in with its type, fill and top and bottom faces, vy before, blended and after,
vx, y). Then the knob sweep on A and B: `REST_SPEED_Q` in {655, 1311, 2621, 5242}, the
water's viscosity at x1, x3 and x10 (300_000, 900_000 and 3_000_000 ppm; the explicit
diffusion's bound of a quarter per substep admits a `viscosity_q` up to `3 * FRAC_ONE` =
3_145_728, which x10's 3_145_720 just meets), `DENSITY_STIFFNESS_Q` in {8192, 32_768},
each of the 48 combinations to 600 substeps.

A substep of this pool costs about 50 ms on the twin under `-d` (the check: 20 substeps
in 1290 ms), so the three scenes take 3.5 minutes and the 48 sweep runs would take up to
24 minutes serially; GDScript threads give no speedup (a first version ran the jobs on 18
`Thread`s: 69 ms per substep in aggregate, the VM serialising them, the figures
identical), so the probe takes its part from the user arguments after `--` and the parts
ran as nine parallel processes, each under its own `timeout 900`, with the unit suite as
a tenth: 3 minutes 32 seconds of wall time in all (11:19:52 to 11:23:24), no WARNING, no
SCRIPT ERROR, no assert, the suite 365 of 365. The figures of a part do not depend on the
others (each run is a fresh solver), and the smoke run (`-- quick`) was checked equal
with and without `-d` and with the threads. The outputs below are the nine probe
processes' verbatim, the Godot banner and the trailing "Loaded 19 substances" line
dropped, and the sweep parts' repeated header lines (the Godot, pool and scenes lines,
identical to the scenes part's) dropped as well.

Commands (2026-11-09):

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/settle_probe.gd -- scenes < /dev/null
timeout 900 godot --path . --headless -d --script tests/perf/liquids/settle_probe.gd -- sweep A 655 < /dev/null
  (and sweep A 1311, A 2621, A 5242, B 655, B 1311, B 2621, B 5242, the nine in parallel)
timeout 900 godot --path . --headless -d --script tests/unit/run_unit_tests.gd < /dev/null
```

### Output: the scenes

```
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part scenes ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell, the hand-set hydrostatic p; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1, FLIP 19/20, VISC_RATE_DEN 12; water viscosity_q 314572, mercury 157286
scenes: A one water particle of 131072 at rest at (8.50, 1.50) falling in; B the spigot at that point aimed (0, 65536) at rate_q 524288 for 1 tick, then off; C a mercury particle of 131072 in the first slot of cell (8, 4); REST_WINDOW 600, RUN_LIMIT 1200, SWEEP_LIMIT 600, PRINT_EVERY 20, the skip on
--- check: TwinProbeSolver with the probe's table at x1 against LiquidTwinSolver, 20 substeps of A ---
base hash 4005508189369602743 in 1290 ms, probe hash 4005508189369602743 in 1290 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver with the x1 table matches LiquidTwinSolver over 20 substeps of A: PASS (hashes equal)
--- A, the splash: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 0, max |v| 0, max |vel| 65520, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 0), max |p| 36036, residual 0, verdict 1, skipped 0, 1316 ms
substep   40: max |u| 1610, max |v| 3692, max |vel| 83688, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 1, under 0), max |p| 36490, residual 20, verdict 1, skipped 0, 2635 ms
substep   60: max |u| 653, max |v| 1640, max |vel| 22685, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36094, residual 7, verdict 1, skipped 0, 3948 ms
substep   80: max |u| 679, max |v| 2263, max |vel| 4700, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36093, residual 7, verdict 1, skipped 0, 5262 ms
substep  100: max |u| 1080, max |v| 3016, max |vel| 3784, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 2, under 3), max |p| 36053, residual 7, verdict 1, skipped 0, 6579 ms
substep  120: max |u| 1231, max |v| 3323, max |vel| 5746, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 3, under 4), max |p| 36279, residual 43, verdict 1, skipped 0, 7904 ms
substep  140: max |u| 1284, max |v| 2557, max |vel| 5990, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 2, under 4), max |p| 36224, residual 20, verdict 1, skipped 0, 9245 ms
substep  160: max |u| 2047, max |v| 2698, max |vel| 5843, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 2, under 3), max |p| 36149, residual 56, verdict 1, skipped 0, 10585 ms
substep  180: max |u| 1504, max |v| 1457, max |vel| 5226, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 2, under 1), max |p| 36037, residual 36, verdict 1, skipped 0, 11922 ms
substep  200: max |u| 1272, max |v| 2015, max |vel| 4702, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 3, under 2), max |p| 36041, residual 35, verdict 1, skipped 0, 13259 ms
substep  220: max |u| 1062, max |v| 1373, max |vel| 4936, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 2, under 1), max |p| 36078, residual 32, verdict 1, skipped 0, 14579 ms
substep  240: max |u| 1154, max |v| 1910, max |vel| 4007, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 1, under 4), max |p| 36176, residual 19, verdict 1, skipped 0, 15906 ms
substep  260: max |u| 1385, max |v| 1441, max |vel| 3822, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 2, under 4), max |p| 36065, residual 32, verdict 1, skipped 0, 17224 ms
substep  280: max |u| 1147, max |v| 1976, max |vel| 4247, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 2, under 3), max |p| 36139, residual 7, verdict 1, skipped 0, 18559 ms
substep  300: max |u| 1061, max |v| 2304, max |vel| 5421, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 2, under 3), max |p| 36097, residual 8, verdict 1, skipped 0, 19887 ms
substep  320: max |u| 1218, max |v| 837, max |vel| 3577, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 2), max |p| 36033, residual 29, verdict 1, skipped 0, 21207 ms
substep  340: max |u| 473, max |v| 688, max |vel| 4173, above row 4: 5, in AIR cells 5, FLUID cells 154 (over 0, under 5), max |p| 36174, residual 44, verdict 1, skipped 0, 22522 ms
substep  360: max |u| 1537, max |v| 1013, max |vel| 4377, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 2, under 1), max |p| 36026, residual 45, verdict 1, skipped 0, 23830 ms
substep  380: max |u| 1000, max |v| 958, max |vel| 3805, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 1, under 3), max |p| 36130, residual 14, verdict 1, skipped 0, 25138 ms
substep  400: max |u| 1304, max |v| 1534, max |vel| 4338, above row 4: 5, in AIR cells 0, FLUID cells 155 (over 1, under 6), max |p| 36234, residual 16, verdict 1, skipped 0, 26456 ms
substep  420: max |u| 1184, max |v| 2313, max |vel| 4396, above row 4: 8, in AIR cells 4, FLUID cells 155 (over 2, under 8), max |p| 36280, residual 52, verdict 1, skipped 0, 27756 ms
substep  440: max |u| 1984, max |v| 2914, max |vel| 16729, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 2, under 4), max |p| 36334, residual 22, verdict 1, skipped 0, 29043 ms
substep  460: max |u| 1648, max |v| 2267, max |vel| 7120, above row 4: 9, in AIR cells 5, FLUID cells 155 (over 4, under 6), max |p| 36460, residual 36, verdict 1, skipped 0, 30330 ms
substep  480: max |u| 1675, max |v| 1521, max |vel| 8910, above row 4: 5, in AIR cells 5, FLUID cells 154 (over 2, under 5), max |p| 36271, residual 18, verdict 1, skipped 0, 31632 ms
substep  500: max |u| 1651, max |v| 2837, max |vel| 4696, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 2, under 4), max |p| 36325, residual 21, verdict 1, skipped 0, 32915 ms
substep  520: max |u| 1470, max |v| 2043, max |vel| 4750, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 3, under 2), max |p| 36022, residual 42, verdict 1, skipped 0, 34197 ms
substep  540: max |u| 1160, max |v| 1264, max |vel| 7565, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 2, under 3), max |p| 36128, residual 53, verdict 1, skipped 0, 35484 ms
substep  560: max |u| 1366, max |v| 1515, max |vel| 4300, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 2, under 5), max |p| 36199, residual 28, verdict 1, skipped 0, 36761 ms
substep  580: max |u| 1508, max |v| 1995, max |vel| 4297, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 2, under 2), max |p| 36072, residual 37, verdict 1, skipped 0, 38032 ms
substep  600: max |u| 1336, max |v| 1314, max |vel| 6234, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 1, under 3), max |p| 36139, residual 26, verdict 1, skipped 0, 39306 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 112, 100, 100, 100, 100, 87, 100, 75, 87, 100, 100, 100], particles above it [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0]
substep  620: max |u| 1259, max |v| 3466, max |vel| 5736, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 4, under 6), max |p| 36370, residual 42, verdict 1, skipped 0, 40588 ms
substep  640: max |u| 1212, max |v| 2318, max |vel| 5397, above row 4: 8, in AIR cells 8, FLUID cells 154 (over 4, under 5), max |p| 36215, residual 49, verdict 1, skipped 0, 41866 ms
substep  660: max |u| 1087, max |v| 1784, max |vel| 4589, above row 4: 5, in AIR cells 5, FLUID cells 154 (over 3, under 4), max |p| 36233, residual 23, verdict 1, skipped 0, 43121 ms
substep  680: max |u| 980, max |v| 2840, max |vel| 5953, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 2, under 1), max |p| 36165, residual 29, verdict 1, skipped 0, 44369 ms
substep  700: max |u| 820, max |v| 1240, max |vel| 8933, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 2), max |p| 36169, residual 14, verdict 1, skipped 0, 45620 ms
substep  720: max |u| 506, max |v| 852, max |vel| 7964, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 0, under 8), max |p| 36473, residual 84, verdict 1, skipped 0, 46863 ms
substep  740: max |u| 1844, max |v| 3663, max |vel| 8099, above row 4: 12, in AIR cells 12, FLUID cells 154 (over 1, under 6), max |p| 36319, residual 43, verdict 1, skipped 0, 48128 ms
substep  760: max |u| 878, max |v| 1634, max |vel| 4468, above row 4: 12, in AIR cells 12, FLUID cells 154 (over 1, under 7), max |p| 36376, residual 43, verdict 1, skipped 0, 49379 ms
substep  780: max |u| 1088, max |v| 2195, max |vel| 6126, above row 4: 10, in AIR cells 10, FLUID cells 154 (over 2, under 7), max |p| 36295, residual 29, verdict 1, skipped 0, 50623 ms
substep  800: max |u| 926, max |v| 2826, max |vel| 6742, above row 4: 8, in AIR cells 3, FLUID cells 155 (over 2, under 9), max |p| 36313, residual 19, verdict 1, skipped 0, 51856 ms
substep  820: max |u| 1393, max |v| 1252, max |vel| 5829, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 1, under 8), max |p| 36421, residual 75, verdict 1, skipped 0, 53081 ms
substep  840: max |u| 1216, max |v| 1846, max |vel| 5172, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 1, under 3), max |p| 36150, residual 35, verdict 1, skipped 0, 54301 ms
substep  860: max |u| 1733, max |v| 2536, max |vel| 5386, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 2, under 3), max |p| 36119, residual 13, verdict 1, skipped 0, 55523 ms
substep  880: max |u| 1125, max |v| 1331, max |vel| 4235, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 1, under 3), max |p| 36084, residual 36, verdict 1, skipped 0, 56734 ms
substep  900: max |u| 1520, max |v| 1714, max |vel| 4028, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 3, under 3), max |p| 36224, residual 58, verdict 1, skipped 0, 57964 ms
substep  920: max |u| 841, max |v| 2373, max |vel| 5466, above row 4: 8, in AIR cells 8, FLUID cells 154 (over 3, under 6), max |p| 36233, residual 29, verdict 1, skipped 0, 59246 ms
substep  940: max |u| 1090, max |v| 1914, max |vel| 6322, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 1, under 10), max |p| 36326, residual 50, verdict 1, skipped 0, 60504 ms
substep  960: max |u| 1814, max |v| 3209, max |vel| 7249, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 1, under 5), max |p| 36334, residual 59, verdict 1, skipped 0, 61808 ms
substep  980: max |u| 1108, max |v| 2496, max |vel| 5379, above row 4: 12, in AIR cells 12, FLUID cells 154 (over 3, under 7), max |p| 36261, residual 41, verdict 1, skipped 0, 63337 ms
substep 1000: max |u| 1480, max |v| 1523, max |vel| 4769, above row 4: 11, in AIR cells 11, FLUID cells 154 (over 3, under 8), max |p| 36354, residual 50, verdict 1, skipped 0, 65121 ms
substep 1020: max |u| 989, max |v| 2166, max |vel| 5440, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 2, under 4), max |p| 36361, residual 80, verdict 1, skipped 0, 66688 ms
substep 1040: max |u| 304, max |v| 402, max |vel| 6623, above row 4: 5, in AIR cells 5, FLUID cells 154 (over 0, under 6), max |p| 36282, residual 25, verdict 1, skipped 0, 68146 ms
substep 1060: max |u| 1168, max |v| 940, max |vel| 6871, above row 4: 9, in AIR cells 9, FLUID cells 154 (over 1, under 9), max |p| 36523, residual 66, verdict 1, skipped 0, 69722 ms
substep 1080: max |u| 1177, max |v| 2242, max |vel| 7861, above row 4: 14, in AIR cells 8, FLUID cells 155 (over 3, under 9), max |p| 36797, residual 77, verdict 1, skipped 0, 71368 ms
substep 1100: max |u| 1195, max |v| 1714, max |vel| 5735, above row 4: 13, in AIR cells 9, FLUID cells 155 (over 1, under 8), max |p| 36383, residual 32, verdict 1, skipped 0, 72695 ms
substep 1120: max |u| 1400, max |v| 2324, max |vel| 6136, above row 4: 19, in AIR cells 11, FLUID cells 156 (over 4, under 10), max |p| 36616, residual 42, verdict 1, skipped 0, 73891 ms
substep 1140: max |u| 1167, max |v| 2401, max |vel| 19943, above row 4: 13, in AIR cells 9, FLUID cells 155 (over 1, under 12), max |p| 36523, residual 33, verdict 1, skipped 0, 75081 ms
substep 1160: max |u| 2453, max |v| 2545, max |vel| 21113, above row 4: 15, in AIR cells 15, FLUID cells 154 (over 2, under 10), max |p| 36984, residual 28, verdict 1, skipped 0, 76268 ms
substep 1180: max |u| 1573, max |v| 1936, max |vel| 12212, above row 4: 12, in AIR cells 12, FLUID cells 154 (over 2, under 7), max |p| 36467, residual 47, verdict 1, skipped 0, 77455 ms
substep 1200: max |u| 247, max |v| 615, max |vel| 4291, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 0, under 5), max |p| 36270, residual 39, verdict 1, skipped 0, 78642 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 75, 100, 100, 87, 100, 100, 87, 100, 100, 100, 75, 100, 87], particles above it [0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1, 0]
bottom row 14 p per column 1 to 14 [36270, 36268, 36268, 36263, 36260, 36253, 36247, 36237, 36230, 36220, 36209, 36202, 36195, 36192] (hand-set 36036)
centre column 8, rows 1 to 14 (type, fill percent, p against the hand-set p, v face above, particles):
  row  1: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  2: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  3: AIR   fill  12%, p      0 (hand-set      0, over by     0), v above      0, 1 particles
  row  4: FLUID fill  87%, p   3343 (hand-set   3276, over by    67), v above   -208, 7 particles
  row  5: FLUID fill 100%, p   6642 (hand-set   6552, over by    90), v above    -22, 8 particles
  row  6: FLUID fill 100%, p   9926 (hand-set   9828, over by    98), v above     -8, 8 particles
  row  7: FLUID fill 100%, p  13220 (hand-set  13104, over by   116), v above    -18, 8 particles
  row  8: FLUID fill 100%, p  16513 (hand-set  16380, over by   133), v above    -17, 8 particles
  row  9: FLUID fill 100%, p  19812 (hand-set  19656, over by   156), v above    -23, 8 particles
  row 10: FLUID fill 100%, p  23103 (hand-set  22932, over by   171), v above    -15, 8 particles
  row 11: FLUID fill 100%, p  26394 (hand-set  26208, over by   186), v above    -15, 8 particles
  row 12: FLUID fill 100%, p  29677 (hand-set  29484, over by   193), v above     -7, 8 particles
  row 13: FLUID fill 100%, p  32960 (hand-set  32760, over by   200), v above     -7, 8 particles
  row 14: FLUID fill 100%, p  36237 (hand-set  36036, over by   201), v above     -1, 8 particles
trace of 20 substeps from substep 1200: the highest particle 99 (row 3) and the fastest 77 (|vy| 4291):
  substep 1201 highest: from cell (13,  3) AIR   fill  12% faces top      0 bottom   -301, vy  -2721 -> in the air   ->    555, vx   -743 ->   -743, y 3.99 -> 3.99 | cells over 2, in AIR 6
  substep 1201 fastest: from cell (10,  4) FLUID fill 100% faces top   -259 bottom   -104, vy  -4291 -> blended  -4166 ->  -4166, vx   -207 ->   -180, y 4.11 -> 4.11 | cells over 2, in AIR 6
  substep 1202 highest: from cell (13,  3) AIR   fill  12% faces top      0 bottom   -180, vy    555 -> in the air   ->   3831, vx   -743 ->   -743, y 3.99 -> 4.00 | cells over 1, in AIR 4
  substep 1202 fastest: from cell (10,  4) FLUID fill 100% faces top   -311 bottom   -133, vy  -4166 -> blended  -4062 ->  -4062, vx   -180 ->   -173, y 4.11 -> 4.10 | cells over 1, in AIR 4
  substep 1203 highest: from cell (13,  4) FLUID fill 100% faces top    -48 bottom     52, vy   3831 -> blended   3365 ->   3365, vx   -743 ->   -700, y 4.00 -> 4.00 | cells over 0, in AIR 3
  substep 1203 fastest: from cell (10,  4) FLUID fill 100% faces top   -319 bottom   -153, vy  -4062 -> blended  -3911 ->  -3911, vx   -173 ->   -158, y 4.10 -> 4.10 | cells over 0, in AIR 3
  substep 1204 highest: from cell (13,  4) FLUID fill 100% faces top    -44 bottom     28, vy   3365 -> blended   3005 ->   3005, vx   -700 ->   -661, y 4.00 -> 4.01 | cells over 0, in AIR 1
  substep 1204 fastest: from cell (10,  4) FLUID fill  87% faces top   -356 bottom   -169, vy  -3911 -> blended  -3718 ->  -3718, vx   -158 ->   -147, y 4.10 -> 4.09 | cells over 0, in AIR 1
  substep 1205 highest: from cell (13,  4) FLUID fill 100% faces top    -65 bottom     -2, vy   3005 -> blended   2733 ->   2733, vx   -661 ->   -626, y 4.01 -> 4.01 | cells over 0, in AIR 2
  substep 1205 fastest: from cell (10,  4) FLUID fill 100% faces top   -186 bottom   -134, vy  -3718 -> blended  -3622 ->  -3622, vx   -147 ->   -123, y 4.09 -> 4.09 | cells over 0, in AIR 2
  substep 1206 highest: from cell (13,  4) FLUID fill 100% faces top    -40 bottom     -5, vy   2733 -> blended   2524 ->   2524, vx   -626 ->   -597, y 4.01 -> 4.01 | cells over 1, in AIR 4
  substep 1206 fastest: from cell (10,  4) FLUID fill 100% faces top   -172 bottom   -137, vy  -3622 -> blended  -3484 ->  -3484, vx   -123 ->    -89, y 4.09 -> 4.08 | cells over 1, in AIR 4
  substep 1207 highest: from cell (13,  4) FLUID fill 100% faces top    -41 bottom     -9, vy   2524 -> blended   2343 ->   2343, vx   -597 ->   -567, y 4.01 -> 4.02 | cells over 1, in AIR 3
  substep 1207 fastest: from cell (10,  4) FLUID fill 100% faces top   -170 bottom   -138, vy  -3484 -> blended  -3342 ->  -3342, vx    -89 ->    -61, y 4.08 -> 4.08 | cells over 1, in AIR 3
  substep 1208 highest: from cell (13,  4) FLUID fill 100% faces top    -14 bottom    -12, vy   2343 -> blended   2220 ->   2220, vx   -567 ->   -525, y 4.02 -> 4.02 | cells over 1, in AIR 5
  substep 1208 fastest: from cell (10,  4) FLUID fill 100% faces top   -157 bottom   -135, vy  -3342 -> blended  -3184 ->  -3184, vx    -61 ->    -29, y 4.08 -> 4.08 | cells over 1, in AIR 5
  substep 1209 highest: from cell (13,  4) FLUID fill 100% faces top    -80 bottom     -2, vy   2220 -> blended   2049 ->   2049, vx   -525 ->   -465, y 4.02 -> 4.02 | cells over 0, in AIR 5
  substep 1209 fastest: from cell (10,  4) FLUID fill 100% faces top   -214 bottom   -112, vy  -3184 -> blended  -3141 ->  -3141, vx    -29 ->    -86, y 4.08 -> 4.07 | cells over 0, in AIR 5
  substep 1210 highest: from cell (13,  4) FLUID fill 100% faces top    -77 bottom    -11, vy   2049 -> blended   1903 ->   1903, vx   -465 ->   -415, y 4.02 -> 4.02 | cells over 0, in AIR 1
  substep 1210 fastest: from cell (10,  4) FLUID fill 100% faces top   -216 bottom   -121, vy  -3141 -> blended  -3052 ->  -3052, vx    -86 ->   -121, y 4.07 -> 4.07 | cells over 0, in AIR 1
  substep 1211 highest: from cell (13,  4) FLUID fill 100% faces top    -57 bottom     26, vy   1903 -> blended   1626 ->   1626, vx   -415 ->   -424, y 4.02 -> 4.03 | cells over 1, in AIR 4
  substep 1211 fastest: from cell (10,  4) FLUID fill 100% faces top   -219 bottom   -125, vy  -3052 -> blended  -2960 ->  -2960, vx   -121 ->   -150, y 4.07 -> 4.06 | cells over 1, in AIR 4
  substep 1212 highest: from cell (13,  4) FLUID fill 100% faces top    -59 bottom     10, vy   1626 -> blended   1399 ->   1399, vx   -424 ->   -432, y 4.03 -> 4.03 | cells over 0, in AIR 3
  substep 1212 fastest: from cell (10,  4) FLUID fill 100% faces top   -248 bottom   -139, vy  -2960 -> blended  -2837 ->  -2837, vx   -150 ->   -172, y 4.06 -> 4.06 | cells over 0, in AIR 3
  substep 1213 highest: from cell (13,  4) FLUID fill 100% faces top    -61 bottom      1, vy   1399 -> blended   1212 ->   1212, vx   -432 ->   -437, y 4.03 -> 4.03 | cells over 0, in AIR 3
  substep 1213 fastest: from cell (10,  4) FLUID fill 100% faces top   -233 bottom   -131, vy  -2837 -> blended  -2708 ->  -2708, vx   -172 ->   -188, y 4.06 -> 4.06 | cells over 0, in AIR 3
  substep 1214 highest: from cell (13,  4) FLUID fill 100% faces top    -61 bottom     -3, vy   1212 -> blended   1058 ->   1058, vx   -437 ->   -439, y 4.03 -> 4.03 | cells over 0, in AIR 2
  substep 1214 fastest: from cell (10,  4) FLUID fill 100% faces top   -220 bottom   -125, vy  -2708 -> blended  -2579 ->  -2579, vx   -188 ->   -198, y 4.06 -> 4.05 | cells over 0, in AIR 2
  substep 1215 highest: from cell (13,  4) FLUID fill 100% faces top    -61 bottom     -6, vy   1058 -> blended    930 ->    930, vx   -439 ->   -439, y 4.03 -> 4.03 | cells over 0, in AIR 0
  substep 1215 fastest: from cell (10,  4) FLUID fill 100% faces top   -210 bottom   -119, vy  -2579 -> blended  -2455 ->  -2455, vx   -198 ->   -203, y 4.05 -> 4.05 | cells over 0, in AIR 0
  substep 1216 highest: from cell (13,  4) FLUID fill 100% faces top    -62 bottom    -10, vy    930 -> blended    823 ->    823, vx   -439 ->   -436, y 4.03 -> 4.03 | cells over 1, in AIR 2
  substep 1216 fastest: from cell (10,  4) FLUID fill 100% faces top   -203 bottom   -116, vy  -2455 -> blended  -2336 ->  -2336, vx   -203 ->   -204, y 4.05 -> 4.05 | cells over 1, in AIR 2
  substep 1217 highest: from cell (13,  4) FLUID fill 100% faces top    -64 bottom    -13, vy    823 -> blended    731 ->    731, vx   -436 ->   -430, y 4.03 -> 4.03 | cells over 1, in AIR 2
  substep 1217 fastest: from cell (10,  4) FLUID fill 100% faces top   -196 bottom   -113, vy  -2336 -> blended  -2224 ->  -2224, vx   -204 ->   -204, y 4.05 -> 4.05 | cells over 1, in AIR 2
  substep 1218 highest: from cell (13,  4) FLUID fill 100% faces top    -59 bottom    -20, vy    731 -> blended    685 ->    685, vx   -430 ->   -415, y 4.03 -> 4.03 | cells over 0, in AIR 3
  substep 1218 fastest: from cell (10,  4) FLUID fill 100% faces top   -170 bottom    -99, vy  -2224 -> blended  -2100 ->  -2100, vx   -204 ->   -205, y 4.05 -> 4.04 | cells over 0, in AIR 3
  substep 1219 highest: from cell (13,  4) FLUID fill 100% faces top    -53 bottom    -15, vy    685 -> blended    645 ->      0, vx   -415 ->      0, y 4.03 -> 4.03 | cells over 0, in AIR 3
  substep 1219 fastest: from cell (10,  4) FLUID fill 100% faces top   -156 bottom    -87, vy  -2100 -> blended  -1979 ->  -1979, vx   -205 ->   -202, y 4.04 -> 4.04 | cells over 0, in AIR 3
  substep 1220 highest: from cell (13,  4) FLUID fill 100% faces top    -58 bottom    -29, vy      0 -> blended     29 ->      0, vx      0 ->      0, y 4.03 -> 4.03 | cells over 1, in AIR 2
  substep 1220 fastest: from cell (10,  4) FLUID fill 100% faces top   -145 bottom    -87, vy  -1979 -> blended  -1855 ->  -1855, vx   -202 ->   -187, y 4.04 -> 4.04 | cells over 1, in AIR 2
GATE A, the splash rests within 600 substeps at the constants in force: FAIL (no rest within 1200 substeps; at 600: max |u| 1336, max |v| 1314, max |vel| 6234, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 1, under 3), max |p| 36139, residual 26, verdict 1, skipped 0; at 1200: max |u| 247, max |v| 615, max |vel| 4291, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 0, under 5), max |p| 36270, residual 39, verdict 1, skipped 0)
--- B, the short pour: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 11365, max |v| 30896, max |vel| 131056, above row 4: 11, in AIR cells 11, FLUID cells 154 (over 0, under 0), max |p| 36975, residual 74, verdict 1, skipped 0, 1169 ms
substep   40: max |u| 9845, max |v| 40766, max |vel| 116315, above row 4: 14, in AIR cells 14, FLUID cells 153 (over 8, under 7), max |p| 39527, residual 90, verdict 1, skipped 0, 2345 ms
substep   60: max |u| 9934, max |v| 25873, max |vel| 51039, above row 4: 17, in AIR cells 19, FLUID cells 155 (over 8, under 17), max |p| 36335, residual 180, verdict 1, skipped 0, 3514 ms
substep   80: max |u| 8529, max |v| 17669, max |vel| 23789, above row 4: 20, in AIR cells 16, FLUID cells 156 (over 15, under 20), max |p| 37270, residual 512, verdict 1, skipped 0, 4683 ms
substep  100: max |u| 2314, max |v| 6176, max |vel| 24737, above row 4: 19, in AIR cells 10, FLUID cells 156 (over 11, under 16), max |p| 34740, residual 85, verdict 1, skipped 0, 5855 ms
substep  120: max |u| 2463, max |v| 4625, max |vel| 28145, above row 4: 27, in AIR cells 12, FLUID cells 158 (over 9, under 24), max |p| 36332, residual 507, verdict 1, skipped 0, 7049 ms
substep  140: max |u| 2651, max |v| 3906, max |vel| 24642, above row 4: 41, in AIR cells 11, FLUID cells 161 (over 5, under 31), max |p| 36834, residual 22, verdict 1, skipped 0, 8239 ms
substep  160: max |u| 3248, max |v| 5999, max |vel| 20424, above row 4: 41, in AIR cells 9, FLUID cells 160 (over 9, under 31), max |p| 37584, residual 53, verdict 1, skipped 0, 9427 ms
substep  180: max |u| 2950, max |v| 5297, max |vel| 22601, above row 4: 46, in AIR cells 9, FLUID cells 161 (over 5, under 35), max |p| 37077, residual 68, verdict 1, skipped 0, 10610 ms
substep  200: max |u| 3758, max |v| 5080, max |vel| 27901, above row 4: 46, in AIR cells 10, FLUID cells 161 (over 3, under 32), max |p| 36776, residual 269, verdict 1, skipped 0, 11739 ms
substep  220: max |u| 7216, max |v| 6781, max |vel| 24732, above row 4: 47, in AIR cells 8, FLUID cells 162 (over 3, under 33), max |p| 37257, residual 79, verdict 1, skipped 0, 12855 ms
substep  240: max |u| 5936, max |v| 8042, max |vel| 17136, above row 4: 48, in AIR cells 14, FLUID cells 161 (over 5, under 34), max |p| 36710, residual 172, verdict 1, skipped 0, 13989 ms
substep  260: max |u| 5327, max |v| 4749, max |vel| 12905, above row 4: 52, in AIR cells 15, FLUID cells 159 (over 4, under 29), max |p| 36546, residual 100, verdict 1, skipped 0, 15100 ms
substep  280: max |u| 3588, max |v| 4373, max |vel| 26023, above row 4: 53, in AIR cells 9, FLUID cells 162 (over 3, under 37), max |p| 37665, residual 66, verdict 1, skipped 0, 16216 ms
substep  300: max |u| 6878, max |v| 7185, max |vel| 17696, above row 4: 44, in AIR cells 16, FLUID cells 160 (over 4, under 33), max |p| 37020, residual 242, verdict 1, skipped 0, 17320 ms
substep  320: max |u| 5173, max |v| 3020, max |vel| 16776, above row 4: 38, in AIR cells 7, FLUID cells 160 (over 4, under 31), max |p| 36855, residual 247, verdict 1, skipped 0, 18412 ms
substep  340: max |u| 5583, max |v| 8912, max |vel| 27716, above row 4: 53, in AIR cells 16, FLUID cells 161 (over 3, under 39), max |p| 37213, residual 87, verdict 1, skipped 0, 19502 ms
substep  360: max |u| 3662, max |v| 5111, max |vel| 15970, above row 4: 54, in AIR cells 11, FLUID cells 161 (over 3, under 38), max |p| 37036, residual 49, verdict 1, skipped 0, 20625 ms
substep  380: max |u| 5672, max |v| 8333, max |vel| 31532, above row 4: 53, in AIR cells 16, FLUID cells 160 (over 5, under 37), max |p| 37422, residual 228, verdict 1, skipped 0, 21744 ms
substep  400: max |u| 6359, max |v| 5881, max |vel| 32500, above row 4: 51, in AIR cells 11, FLUID cells 162 (over 5, under 40), max |p| 37801, residual 78, verdict 1, skipped 0, 22857 ms
substep  420: max |u| 2622, max |v| 3093, max |vel| 20392, above row 4: 55, in AIR cells 8, FLUID cells 164 (over 1, under 43), max |p| 37035, residual 40, verdict 1, skipped 0, 23955 ms
substep  440: max |u| 5524, max |v| 7167, max |vel| 22499, above row 4: 58, in AIR cells 12, FLUID cells 162 (over 3, under 36), max |p| 37596, residual 144, verdict 1, skipped 0, 25071 ms
substep  460: max |u| 5087, max |v| 8592, max |vel| 26440, above row 4: 48, in AIR cells 10, FLUID cells 162 (over 3, under 40), max |p| 37633, residual 79, verdict 1, skipped 0, 26168 ms
substep  480: max |u| 5704, max |v| 4818, max |vel| 29154, above row 4: 51, in AIR cells 14, FLUID cells 161 (over 4, under 38), max |p| 37870, residual 47, verdict 1, skipped 0, 27280 ms
substep  500: max |u| 7273, max |v| 8098, max |vel| 21175, above row 4: 58, in AIR cells 5, FLUID cells 164 (over 4, under 41), max |p| 37567, residual 94, verdict 1, skipped 0, 28375 ms
substep  520: max |u| 4755, max |v| 4789, max |vel| 11712, above row 4: 62, in AIR cells 9, FLUID cells 163 (over 5, under 41), max |p| 37784, residual 104, verdict 1, skipped 0, 29510 ms
substep  540: max |u| 5683, max |v| 5764, max |vel| 21012, above row 4: 62, in AIR cells 6, FLUID cells 165 (over 2, under 46), max |p| 38314, residual 79, verdict 1, skipped 0, 30606 ms
substep  560: max |u| 5462, max |v| 5719, max |vel| 25854, above row 4: 64, in AIR cells 11, FLUID cells 164 (over 1, under 45), max |p| 37559, residual 23, verdict 1, skipped 0, 31719 ms
substep  580: max |u| 5915, max |v| 4174, max |vel| 23328, above row 4: 63, in AIR cells 1, FLUID cells 166 (over 1, under 47), max |p| 37557, residual 190, verdict 1, skipped 0, 32830 ms
substep  600: max |u| 6008, max |v| 9779, max |vel| 16191, above row 4: 60, in AIR cells 9, FLUID cells 163 (over 2, under 42), max |p| 38315, residual 95, verdict 1, skipped 0, 33918 ms
surface: top FLUID row per column 1 to 14 [3, 3, 3, 4, 3, 4, 3, 4, 3, 4, 3, 3, 3, 3], its fill in percent [75, 50, 87, 100, 75, 87, 62, 137, 50, 100, 75, 62, 87, 62], particles above it [0, 0, 0, 2, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0]
substep  620: max |u| 4714, max |v| 5735, max |vel| 35532, above row 4: 54, in AIR cells 11, FLUID cells 163 (over 0, under 41), max |p| 37197, residual 20, verdict 1, skipped 0, 35025 ms
substep  640: max |u| 5440, max |v| 5860, max |vel| 28138, above row 4: 55, in AIR cells 12, FLUID cells 162 (over 2, under 41), max |p| 37674, residual 45, verdict 1, skipped 0, 36112 ms
substep  660: max |u| 5038, max |v| 7718, max |vel| 42070, above row 4: 57, in AIR cells 9, FLUID cells 162 (over 3, under 37), max |p| 37279, residual 82, verdict 1, skipped 0, 37202 ms
substep  680: max |u| 7398, max |v| 5998, max |vel| 13876, above row 4: 59, in AIR cells 6, FLUID cells 163 (over 2, under 40), max |p| 37326, residual 46, verdict 1, skipped 0, 38320 ms
substep  700: max |u| 10169, max |v| 5874, max |vel| 20418, above row 4: 68, in AIR cells 8, FLUID cells 165 (over 2, under 47), max |p| 38536, residual 24, verdict 1, skipped 0, 39429 ms
substep  720: max |u| 4713, max |v| 7255, max |vel| 14751, above row 4: 69, in AIR cells 5, FLUID cells 166 (over 3, under 47), max |p| 39454, residual 232, verdict 1, skipped 0, 40487 ms
substep  740: max |u| 4852, max |v| 3681, max |vel| 24602, above row 4: 64, in AIR cells 3, FLUID cells 165 (over 3, under 46), max |p| 37644, residual 98, verdict 1, skipped 0, 41547 ms
substep  760: max |u| 8413, max |v| 8158, max |vel| 14438, above row 4: 66, in AIR cells 6, FLUID cells 166 (over 3, under 48), max |p| 38130, residual 231, verdict 1, skipped 0, 42615 ms
substep  780: max |u| 4769, max |v| 4224, max |vel| 30650, above row 4: 60, in AIR cells 8, FLUID cells 164 (over 3, under 44), max |p| 37578, residual 113, verdict 1, skipped 0, 43667 ms
substep  800: max |u| 7372, max |v| 4569, max |vel| 20825, above row 4: 64, in AIR cells 10, FLUID cells 164 (over 2, under 43), max |p| 38225, residual 95, verdict 1, skipped 0, 44721 ms
substep  820: max |u| 3832, max |v| 4944, max |vel| 10893, above row 4: 64, in AIR cells 3, FLUID cells 167 (over 2, under 47), max |p| 38476, residual 111, verdict 1, skipped 0, 45777 ms
substep  840: max |u| 4422, max |v| 6045, max |vel| 18805, above row 4: 62, in AIR cells 6, FLUID cells 165 (over 2, under 46), max |p| 37857, residual 46, verdict 1, skipped 0, 46819 ms
substep  860: max |u| 4832, max |v| 5443, max |vel| 23742, above row 4: 67, in AIR cells 9, FLUID cells 165 (over 2, under 46), max |p| 38127, residual 35, verdict 1, skipped 0, 47891 ms
substep  880: max |u| 7521, max |v| 4734, max |vel| 20042, above row 4: 68, in AIR cells 3, FLUID cells 166 (over 2, under 47), max |p| 38307, residual 9, verdict 1, skipped 0, 48914 ms
substep  900: max |u| 10172, max |v| 6524, max |vel| 17979, above row 4: 66, in AIR cells 4, FLUID cells 166 (over 1, under 46), max |p| 38180, residual 60, verdict 1, skipped 0, 49958 ms
substep  920: max |u| 8295, max |v| 6359, max |vel| 26821, above row 4: 57, in AIR cells 12, FLUID cells 161 (over 4, under 40), max |p| 37140, residual 152, verdict 1, skipped 0, 50992 ms
substep  940: max |u| 5360, max |v| 5754, max |vel| 40526, above row 4: 55, in AIR cells 8, FLUID cells 162 (over 5, under 38), max |p| 38565, residual 97, verdict 1, skipped 0, 52057 ms
substep  960: max |u| 7693, max |v| 5931, max |vel| 14524, above row 4: 57, in AIR cells 10, FLUID cells 163 (over 4, under 39), max |p| 37511, residual 115, verdict 1, skipped 0, 53116 ms
substep  980: max |u| 6777, max |v| 6740, max |vel| 27421, above row 4: 63, in AIR cells 12, FLUID cells 163 (over 4, under 39), max |p| 37761, residual 179, verdict 1, skipped 0, 54170 ms
substep 1000: max |u| 6475, max |v| 4477, max |vel| 16173, above row 4: 63, in AIR cells 11, FLUID cells 163 (over 5, under 37), max |p| 37774, residual 130, verdict 1, skipped 0, 55229 ms
substep 1020: max |u| 5926, max |v| 5021, max |vel| 27881, above row 4: 66, in AIR cells 15, FLUID cells 162 (over 5, under 41), max |p| 37807, residual 71, verdict 1, skipped 0, 56324 ms
substep 1040: max |u| 6369, max |v| 8289, max |vel| 13036, above row 4: 68, in AIR cells 10, FLUID cells 164 (over 4, under 47), max |p| 37686, residual 51, verdict 1, skipped 0, 57372 ms
substep 1060: max |u| 7038, max |v| 11265, max |vel| 25520, above row 4: 72, in AIR cells 3, FLUID cells 167 (over 2, under 49), max |p| 39057, residual 83, verdict 1, skipped 0, 58403 ms
substep 1080: max |u| 4470, max |v| 2417, max |vel| 17745, above row 4: 78, in AIR cells 2, FLUID cells 167 (over 2, under 49), max |p| 38965, residual 11, verdict 1, skipped 0, 59450 ms
substep 1100: max |u| 5531, max |v| 2935, max |vel| 10643, above row 4: 75, in AIR cells 2, FLUID cells 167 (over 3, under 50), max |p| 39689, residual 102, verdict 1, skipped 0, 60489 ms
substep 1120: max |u| 5380, max |v| 6593, max |vel| 23081, above row 4: 73, in AIR cells 1, FLUID cells 167 (over 2, under 50), max |p| 38460, residual 59, verdict 1, skipped 0, 61545 ms
substep 1140: max |u| 10143, max |v| 9902, max |vel| 27465, above row 4: 77, in AIR cells 11, FLUID cells 165 (over 5, under 44), max |p| 38619, residual 433, verdict 1, skipped 0, 62596 ms
substep 1160: max |u| 3248, max |v| 5118, max |vel| 10472, above row 4: 75, in AIR cells 0, FLUID cells 168 (over 2, under 49), max |p| 39306, residual 51, verdict 1, skipped 0, 63638 ms
substep 1180: max |u| 4066, max |v| 4648, max |vel| 21182, above row 4: 73, in AIR cells 5, FLUID cells 166 (over 3, under 47), max |p| 38901, residual 116, verdict 1, skipped 0, 64690 ms
substep 1200: max |u| 5014, max |v| 4927, max |vel| 14699, above row 4: 75, in AIR cells 3, FLUID cells 167 (over 1, under 50), max |p| 38149, residual 317, verdict 1, skipped 0, 65733 ms
surface: top FLUID row per column 1 to 14 [3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 3, 3, 3, 3], its fill in percent [87, 87, 62, 50, 100, 75, 62, 62, 62, 87, 75, 62, 62, 62], particles above it [0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0, 0, 0]
bottom row 14 p per column 1 to 14 [38146, 38149, 38107, 38089, 38028, 37991, 37916, 37869, 37790, 37747, 37678, 37655, 37610, 37620] (hand-set 36036)
centre column 8, rows 1 to 14 (type, fill percent, p against the hand-set p, v face above, particles):
  row  1: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  2: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  3: FLUID fill  62%, p   3098 (hand-set      0, over by  3098), v above   4144, 5 particles
  row  4: FLUID fill  87%, p   7016 (hand-set   3276, over by  3740), v above   1741, 7 particles
  row  5: FLUID fill  54%, p  10135 (hand-set   6552, over by  3583), v above    318, 5 particles
  row  6: FLUID fill  62%, p  13181 (hand-set   9828, over by  3353), v above    189, 9 particles
  row  7: FLUID fill  87%, p  15998 (hand-set  13104, over by  2894), v above    109, 9 particles
  row  8: FLUID fill  75%, p  18990 (hand-set  16380, over by  2610), v above     29, 6 particles
  row  9: FLUID fill 100%, p  21938 (hand-set  19656, over by  2282), v above    265, 8 particles
  row 10: FLUID fill 100%, p  25039 (hand-set  22932, over by  2107), v above    182, 8 particles
  row 11: FLUID fill 100%, p  28151 (hand-set  26208, over by  1943), v above    160, 8 particles
  row 12: FLUID fill 100%, p  31371 (hand-set  29484, over by  1887), v above     60, 8 particles
  row 13: FLUID fill 100%, p  34590 (hand-set  32760, over by  1830), v above     54, 8 particles
  row 14: FLUID fill 100%, p  37869 (hand-set  36036, over by  1833), v above      0, 8 particles
trace of 20 substeps from substep 1200: the highest particle 31 (row 3) and the fastest 187 (|vy| 14699):
  substep 1201 highest: from cell ( 4,  3) FLUID fill  50% faces top  -1820 bottom   1426, vy  -3408 -> blended  -3687 ->  -3687, vx    987 ->   1023, y 3.61 -> 3.60 | cells over 1, in AIR 4
  substep 1201 fastest: from cell (11,  4) FLUID fill  75% faces top  -1079 bottom   -592, vy  14699 -> blended  12335 ->  12335, vx   1434 ->    878, y 4.11 -> 4.13 | cells over 1, in AIR 4
  substep 1202 highest: from cell ( 4,  3) FLUID fill  50% faces top  -3181 bottom   -939, vy  -3687 -> blended  -5127 ->  -5127, vx   1023 ->    536, y 3.60 -> 3.60 | cells over 2, in AIR 0
  substep 1202 fastest: from cell (11,  4) FLUID fill  75% faces top  -1360 bottom   -414, vy  12335 -> blended  11810 ->  11810, vx    878 ->   2625, y 4.13 -> 4.14 | cells over 2, in AIR 0
  substep 1203 highest: from cell ( 4,  3) FLUID fill  50% faces top  -2532 bottom   -326, vy  -5127 -> blended  -4957 ->  -4957, vx    536 ->    886, y 3.60 -> 3.59 | cells over 2, in AIR 3
  substep 1203 fastest: from cell (11,  4) FLUID fill  75% faces top  -1742 bottom   -913, vy  11810 -> blended   9982 ->   9982, vx   2625 ->   1753, y 4.14 -> 4.16 | cells over 2, in AIR 3
  substep 1204 highest: from cell ( 4,  3) FLUID fill  50% faces top   -831 bottom    967, vy  -4957 -> blended  -2416 ->  -2416, vx    886 ->     39, y 3.59 -> 3.59 | cells over 2, in AIR 10
  substep 1204 fastest: from cell (11,  4) FLUID fill  75% faces top  -1810 bottom   -933, vy   9982 -> blended   8542 ->   8542, vx   1753 ->   1079, y 4.16 -> 4.17 | cells over 2, in AIR 10
  substep 1205 highest: from cell ( 4,  3) FLUID fill  50% faces top    588 bottom   1332, vy  -2416 -> blended   -464 ->   -464, vx     39 ->  -1065, y 3.59 -> 3.59 | cells over 2, in AIR 9
  substep 1205 fastest: from cell (11,  4) FLUID fill  75% faces top  -1400 bottom   -398, vy   8542 -> blended   8691 ->   8691, vx   1079 ->   2154, y 4.17 -> 4.18 | cells over 2, in AIR 9
  substep 1206 highest: from cell ( 4,  3) AIR   fill  37% faces top      0 bottom   -643, vy   -464 -> in the air   ->   2812, vx  -1065 ->  -1065, y 3.59 -> 3.59 | cells over 1, in AIR 4
  substep 1206 fastest: from cell (11,  4) FLUID fill  75% faces top  -1209 bottom   -390, vy   8691 -> blended   8509 ->   8509, vx   2154 ->   2419, y 4.18 -> 4.19 | cells over 1, in AIR 4
  substep 1207 highest: from cell ( 4,  3) FLUID fill  50% faces top   -121 bottom   1509, vy   2812 -> blended   1671 ->   1671, vx  -1065 ->   -828, y 3.59 -> 3.59 | cells over 1, in AIR 0
  substep 1207 fastest: from cell (11,  4) FLUID fill  75% faces top  -1095 bottom   -352, vy   8509 -> blended   8128 ->   8128, vx   2419 ->   2388, y 4.19 -> 4.20 | cells over 1, in AIR 0
  substep 1208 highest: from cell ( 4,  3) FLUID fill  50% faces top   -185 bottom   1275, vy   1671 -> blended   1184 ->   1184, vx   -828 ->   -793, y 3.59 -> 3.59 | cells over 2, in AIR 0
  substep 1208 fastest: from cell (11,  4) FLUID fill  75% faces top  -1419 bottom   -168, vy   8128 -> blended   7200 ->   7200, vx   2388 ->   2861, y 4.20 -> 4.21 | cells over 2, in AIR 0
  substep 1209 highest: from cell ( 4,  3) FLUID fill  50% faces top   1424 bottom   2595, vy   1184 -> blended   3459 ->   3459, vx   -793 ->  -2095, y 3.59 -> 3.60 | cells over 3, in AIR 4
  substep 1209 fastest: from cell (11,  4) FLUID fill  62% faces top  -1562 bottom   -377, vy   7200 -> blended   6401 ->   6401, vx   2861 ->   2967, y 4.21 -> 4.22 | cells over 3, in AIR 4
  substep 1210 highest: from cell ( 4,  3) FLUID fill  50% faces top    448 bottom   1463, vy   3459 -> blended   1554 ->   1554, vx  -2095 ->  -1251, y 3.60 -> 3.60 | cells over 3, in AIR 0
  substep 1210 fastest: from cell (11,  4) FLUID fill  62% faces top  -1553 bottom   -435, vy   6401 -> blended   5778 ->   5778, vx   2967 ->   2918, y 4.22 -> 4.22 | cells over 3, in AIR 0
  substep 1211 highest: from cell ( 4,  3) FLUID fill  50% faces top    348 bottom   1255, vy   1554 -> blended   1093 ->   1093, vx  -1251 ->   -833, y 3.60 -> 3.60 | cells over 3, in AIR 6
  substep 1211 fastest: from cell (11,  4) FLUID fill  62% faces top   -892 bottom   -488, vy   5778 -> blended   5912 ->   5912, vx   2918 ->   1691, y 4.22 -> 4.23 | cells over 3, in AIR 6
  substep 1212 highest: from cell ( 4,  3) AIR   fill  37% faces top      0 bottom   -143, vy   1093 -> in the air   ->   4369, vx   -833 ->   -833, y 3.60 -> 3.61 | cells over 2, in AIR 8
  substep 1212 fastest: from cell (11,  4) FLUID fill  62% faces top     -4 bottom   -441, vy   5912 -> blended   6347 ->   6347, vx   1691 ->    362, y 4.23 -> 4.24 | cells over 2, in AIR 8
  substep 1213 highest: from cell ( 4,  3) AIR   fill  37% faces top      0 bottom     -4, vy   4369 -> in the air   ->   7645, vx   -833 ->   -833, y 3.61 -> 3.62 | cells over 2, in AIR 8
  substep 1213 fastest: from cell (11,  4) FLUID fill  62% faces top    369 bottom    153, vy   6347 -> blended   6383 ->   6383, vx    362 ->     89, y 4.24 -> 4.25 | cells over 2, in AIR 8
  substep 1214 highest: from cell ( 4,  3) AIR   fill  37% faces top      0 bottom   -239, vy   7645 -> in the air   ->  10921, vx   -833 ->   -833, y 3.62 -> 3.63 | cells over 1, in AIR 4
  substep 1214 fastest: from cell (11,  4) FLUID fill  50% faces top    -52 bottom    527, vy   6383 -> blended   5500 ->   5500, vx     89 ->   1819, y 4.25 -> 4.25 | cells over 1, in AIR 4
  substep 1215 highest: from cell ( 4,  3) FLUID fill  50% faces top   2627 bottom   2535, vy  10921 -> blended  10037 ->  10037, vx   -833 ->  -1812, y 3.63 -> 3.64 | cells over 1, in AIR 1
  substep 1215 fastest: from cell (11,  4) FLUID fill  50% faces top    -81 bottom    224, vy   5500 -> blended   5116 ->   5116, vx   1819 ->   1635, y 4.25 -> 4.26 | cells over 1, in AIR 1
  substep 1216 highest: from cell ( 4,  3) AIR   fill  37% faces top      0 bottom    605, vy  10037 -> in the air   ->  13313, vx  -1812 ->  -1812, y 3.64 -> 3.66 | cells over 1, in AIR 5
  substep 1216 fastest: from cell (11,  4) FLUID fill  50% faces top     55 bottom    186, vy   5116 -> blended   4951 ->   4951, vx   1635 ->   1101, y 4.26 -> 4.27 | cells over 1, in AIR 5
  substep 1217 highest: from cell ( 4,  3) AIR   fill  37% faces top      0 bottom    507, vy  13313 -> in the air   ->  16589, vx  -1812 ->  -1812, y 3.66 -> 3.68 | cells over 2, in AIR 8
  substep 1217 fastest: from cell (11,  4) FLUID fill  50% faces top    462 bottom    353, vy   4951 -> blended   5086 ->   5086, vx   1101 ->    195, y 4.27 -> 4.27 | cells over 2, in AIR 8
  substep 1218 highest: from cell ( 4,  3) AIR   fill  37% faces top      0 bottom    519, vy  16589 -> in the air   ->  19865, vx  -1812 ->  -1812, y 3.68 -> 3.71 | cells over 2, in AIR 13
  substep 1218 fastest: from cell (11,  4) FLUID fill  50% faces top   1007 bottom    520, vy   5086 -> blended   5302 ->   5302, vx    195 ->   -525, y 4.27 -> 4.28 | cells over 2, in AIR 13
  substep 1219 highest: from cell ( 4,  3) FLUID fill  50% faces top   7058 bottom   4119, vy  19865 -> blended  21178 ->  21178, vx  -1812 ->  -5884, y 3.71 -> 3.73 | cells over 1, in AIR 6
  substep 1219 fastest: from cell (11,  4) FLUID fill  50% faces top    822 bottom    697, vy   5302 -> blended   4820 ->   4820, vx   -525 ->    340, y 4.28 -> 4.29 | cells over 1, in AIR 6
  substep 1220 highest: from cell ( 3,  3) FLUID fill  62% faces top  11049 bottom  10420, vy  21178 -> blended  21724 ->  21724, vx  -5884 ->  -5090, y 3.73 -> 3.76 | cells over 1, in AIR 7
  substep 1220 fastest: from cell (11,  4) FLUID fill  50% faces top    742 bottom    476, vy   4820 -> blended   4485 ->   4485, vx    340 ->    146, y 4.29 -> 4.29 | cells over 1, in AIR 7
GATE B, the short pour rests within 600 substeps at the constants in force: FAIL (no rest within 1200 substeps; at 600: max |u| 6008, max |v| 9779, max |vel| 16191, above row 4: 60, in AIR cells 9, FLUID cells 163 (over 2, under 42), max |p| 38315, residual 95, verdict 1, skipped 0; at 1200: max |u| 5014, max |v| 4927, max |vel| 14699, above row 4: 75, in AIR cells 3, FLUID cells 167 (over 1, under 50), max |p| 38149, residual 317, verdict 1, skipped 0)
--- C, the sink: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 1911, max |v| 7676, max |vel| 44376, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 0, under 0), max |p| 36846, residual 10, verdict 1, skipped 0, mercury row 4 vy 44376, its cell 8 particles rho 2686976, supported false, landed at -1, support flips since 0, 1012 ms
substep   40: max |u| 2108, max |v| 3398, max |vel| 50545, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 3, under 3), max |p| 37027, residual 37, verdict 1, skipped 0, mercury row 6 vy 50545, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 2030 ms
substep   60: max |u| 1603, max |v| 2742, max |vel| 53519, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 2, under 6), max |p| 36943, residual 10, verdict 1, skipped 0, mercury row 7 vy 53519, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 3053 ms
substep   80: max |u| 2227, max |v| 4640, max |vel| 55496, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 6, under 6), max |p| 36996, residual 37, verdict 1, skipped 0, mercury row 8 vy 55496, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 4104 ms
substep  100: max |u| 2795, max |v| 2737, max |vel| 52784, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 3, under 6), max |p| 37048, residual 37, verdict 1, skipped 0, mercury row 10 vy 52784, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 5154 ms
substep  120: max |u| 1445, max |v| 3024, max |vel| 53918, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 4, under 8), max |p| 38467, residual 39, verdict 1, skipped 0, mercury row 11 vy 53918, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 6157 ms
substep  140: max |u| 1968, max |v| 4106, max |vel| 54545, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 6, under 9), max |p| 38072, residual 54, verdict 1, skipped 0, mercury row 12 vy 54545, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 7169 ms
substep  160: max |u| 1887, max |v| 3008, max |vel| 40544, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 4, under 12), max |p| 37814, residual 59, verdict 1, skipped 0, mercury row 14 vy 40544, its cell 9 particles rho 1048576, supported true, landed at 156, support flips since 0, 8180 ms
substep  180: max |u| 3593, max |v| 5662, max |vel| 14480, above row 4: 24, in AIR cells 9, FLUID cells 157 (over 10, under 26), max |p| 42287, residual 137, verdict 1, skipped 0, mercury row 14 vy 14441, its cell 9 particles rho 1048576, supported true, landed at 156, support flips since 0, 9204 ms
substep  200: max |u| 7484, max |v| 6939, max |vel| 16054, above row 4: 27, in AIR cells 11, FLUID cells 157 (over 9, under 30), max |p| 36716, residual 182, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 10234 ms
substep  220: max |u| 5920, max |v| 7420, max |vel| 16563, above row 4: 36, in AIR cells 12, FLUID cells 159 (over 14, under 34), max |p| 36753, residual 96, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 11260 ms
substep  240: max |u| 5707, max |v| 7038, max |vel| 33737, above row 4: 40, in AIR cells 13, FLUID cells 160 (over 9, under 38), max |p| 37574, residual 77, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 12287 ms
substep  260: max |u| 5033, max |v| 6551, max |vel| 20733, above row 4: 50, in AIR cells 5, FLUID cells 163 (over 8, under 43), max |p| 38059, residual 76, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 13330 ms
substep  280: max |u| 7235, max |v| 5511, max |vel| 24287, above row 4: 52, in AIR cells 9, FLUID cells 162 (over 4, under 46), max |p| 37653, residual 70, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 14376 ms
substep  300: max |u| 5894, max |v| 4026, max |vel| 24337, above row 4: 52, in AIR cells 18, FLUID cells 160 (over 3, under 41), max |p| 38057, residual 36, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 15390 ms
substep  320: max |u| 5418, max |v| 5658, max |vel| 17123, above row 4: 54, in AIR cells 10, FLUID cells 162 (over 4, under 43), max |p| 37936, residual 72, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 16411 ms
substep  340: max |u| 5376, max |v| 6764, max |vel| 20229, above row 4: 54, in AIR cells 6, FLUID cells 164 (over 6, under 46), max |p| 37986, residual 12, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 17457 ms
substep  360: max |u| 4293, max |v| 3583, max |vel| 18668, above row 4: 56, in AIR cells 6, FLUID cells 164 (over 3, under 46), max |p| 37744, residual 48, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 18491 ms
substep  380: max |u| 8232, max |v| 12254, max |vel| 18987, above row 4: 56, in AIR cells 14, FLUID cells 162 (over 5, under 44), max |p| 37236, residual 43, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 19520 ms
substep  400: max |u| 3730, max |v| 3264, max |vel| 24046, above row 4: 69, in AIR cells 8, FLUID cells 166 (over 1, under 53), max |p| 37855, residual 56, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 20562 ms
substep  420: max |u| 7127, max |v| 6361, max |vel| 25304, above row 4: 67, in AIR cells 6, FLUID cells 166 (over 1, under 53), max |p| 38565, residual 57, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 21600 ms
substep  440: max |u| 6790, max |v| 3848, max |vel| 10754, above row 4: 68, in AIR cells 2, FLUID cells 167 (over 1, under 54), max |p| 38156, residual 79, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 22643 ms
substep  460: max |u| 5196, max |v| 5220, max |vel| 11958, above row 4: 62, in AIR cells 11, FLUID cells 164 (over 3, under 49), max |p| 37375, residual 44, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 23698 ms
substep  480: max |u| 6418, max |v| 3418, max |vel| 13525, above row 4: 68, in AIR cells 4, FLUID cells 166 (over 0, under 53), max |p| 38588, residual 41, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 24732 ms
substep  500: max |u| 10847, max |v| 6742, max |vel| 19444, above row 4: 70, in AIR cells 10, FLUID cells 165 (over 1, under 50), max |p| 38177, residual 69, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 25778 ms
substep  520: max |u| 5236, max |v| 6185, max |vel| 14754, above row 4: 57, in AIR cells 7, FLUID cells 163 (over 2, under 48), max |p| 37714, residual 71, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 26822 ms
substep  540: max |u| 6829, max |v| 6835, max |vel| 21900, above row 4: 62, in AIR cells 14, FLUID cells 163 (over 2, under 49), max |p| 37768, residual 154, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 27870 ms
substep  560: max |u| 3879, max |v| 6275, max |vel| 22910, above row 4: 66, in AIR cells 5, FLUID cells 165 (over 1, under 49), max |p| 37768, residual 140, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 28914 ms
substep  580: max |u| 5725, max |v| 5117, max |vel| 19283, above row 4: 61, in AIR cells 14, FLUID cells 163 (over 5, under 46), max |p| 38561, residual 87, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 29956 ms
substep  600: max |u| 5353, max |v| 5849, max |vel| 20389, above row 4: 68, in AIR cells 6, FLUID cells 165 (over 1, under 51), max |p| 37625, residual 42, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 31001 ms
surface: top FLUID row per column 1 to 14 [3, 3, 3, 4, 3, 3, 3, 3, 3, 3, 3, 4, 3, 4], its fill in percent [62, 50, 62, 112, 75, 50, 75, 87, 100, 62, 62, 62, 87, 100], particles above it [0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 2, 0, 2]
substep  620: max |u| 5738, max |v| 4901, max |vel| 21743, above row 4: 64, in AIR cells 7, FLUID cells 164 (over 3, under 47), max |p| 38715, residual 89, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 32053 ms
substep  640: max |u| 6693, max |v| 8694, max |vel| 17493, above row 4: 70, in AIR cells 7, FLUID cells 165 (over 1, under 51), max |p| 37827, residual 63, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 33101 ms
substep  660: max |u| 6786, max |v| 5958, max |vel| 31592, above row 4: 57, in AIR cells 9, FLUID cells 164 (over 2, under 48), max |p| 38058, residual 27, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 34143 ms
substep  680: max |u| 7868, max |v| 7155, max |vel| 29973, above row 4: 55, in AIR cells 12, FLUID cells 162 (over 2, under 47), max |p| 36921, residual 97, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 35179 ms
substep  700: max |u| 4901, max |v| 6304, max |vel| 22145, above row 4: 55, in AIR cells 14, FLUID cells 161 (over 4, under 42), max |p| 38101, residual 182, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 36224 ms
substep  720: max |u| 5723, max |v| 5739, max |vel| 29420, above row 4: 63, in AIR cells 4, FLUID cells 165 (over 4, under 48), max |p| 37176, residual 52, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 37268 ms
substep  740: max |u| 4561, max |v| 5503, max |vel| 24527, above row 4: 69, in AIR cells 12, FLUID cells 164 (over 0, under 47), max |p| 38286, residual 68, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 38335 ms
substep  760: max |u| 2829, max |v| 3035, max |vel| 14764, above row 4: 70, in AIR cells 2, FLUID cells 167 (over 0, under 54), max |p| 39330, residual 44, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 39412 ms
substep  780: max |u| 3228, max |v| 4164, max |vel| 9905, above row 4: 75, in AIR cells 0, FLUID cells 168 (over 0, under 54), max |p| 38921, residual 13, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 40498 ms
substep  800: max |u| 3193, max |v| 1445, max |vel| 6101, above row 4: 72, in AIR cells 2, FLUID cells 167 (over 0, under 50), max |p| 39145, residual 34, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 41533 ms
substep  820: max |u| 4330, max |v| 4501, max |vel| 8899, above row 4: 71, in AIR cells 1, FLUID cells 167 (over 1, under 50), max |p| 39281, residual 72, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 42571 ms
substep  840: max |u| 10939, max |v| 7125, max |vel| 19527, above row 4: 61, in AIR cells 9, FLUID cells 165 (over 3, under 48), max |p| 37894, residual 94, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 43592 ms
substep  860: max |u| 7139, max |v| 5916, max |vel| 18895, above row 4: 69, in AIR cells 4, FLUID cells 166 (over 0, under 51), max |p| 37999, residual 87, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 44620 ms
substep  880: max |u| 3030, max |v| 4754, max |vel| 26359, above row 4: 66, in AIR cells 1, FLUID cells 166 (over 1, under 50), max |p| 38548, residual 30, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 45592 ms
substep  900: max |u| 5858, max |v| 4576, max |vel| 15753, above row 4: 67, in AIR cells 14, FLUID cells 164 (over 2, under 49), max |p| 38304, residual 44, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 46588 ms
substep  920: max |u| 7091, max |v| 5026, max |vel| 35149, above row 4: 59, in AIR cells 11, FLUID cells 164 (over 3, under 49), max |p| 37453, residual 127, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 47584 ms
substep  940: max |u| 4185, max |v| 3327, max |vel| 17862, above row 4: 54, in AIR cells 12, FLUID cells 162 (over 1, under 47), max |p| 37165, residual 75, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 48572 ms
substep  960: max |u| 6408, max |v| 8826, max |vel| 24227, above row 4: 57, in AIR cells 9, FLUID cells 163 (over 4, under 49), max |p| 37458, residual 97, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 49562 ms
substep  980: max |u| 5612, max |v| 4150, max |vel| 11988, above row 4: 65, in AIR cells 2, FLUID cells 166 (over 0, under 50), max |p| 37653, residual 17, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 50562 ms
substep 1000: max |u| 6284, max |v| 3261, max |vel| 23015, above row 4: 69, in AIR cells 3, FLUID cells 166 (over 1, under 50), max |p| 38253, residual 12, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 51555 ms
substep 1020: max |u| 8248, max |v| 7791, max |vel| 30953, above row 4: 68, in AIR cells 6, FLUID cells 165 (over 5, under 51), max |p| 38742, residual 89, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 52536 ms
substep 1040: max |u| 6065, max |v| 4117, max |vel| 14590, above row 4: 75, in AIR cells 3, FLUID cells 167 (over 0, under 53), max |p| 38536, residual 38, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 53509 ms
substep 1060: max |u| 10153, max |v| 8326, max |vel| 20110, above row 4: 68, in AIR cells 6, FLUID cells 165 (over 0, under 54), max |p| 37643, residual 49, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 54483 ms
substep 1080: max |u| 5517, max |v| 5749, max |vel| 24512, above row 4: 62, in AIR cells 6, FLUID cells 165 (over 2, under 52), max |p| 39516, residual 252, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 55474 ms
substep 1100: max |u| 4083, max |v| 4990, max |vel| 23414, above row 4: 58, in AIR cells 4, FLUID cells 164 (over 3, under 47), max |p| 37702, residual 142, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 56446 ms
substep 1120: max |u| 4515, max |v| 6372, max |vel| 24222, above row 4: 70, in AIR cells 5, FLUID cells 165 (over 4, under 54), max |p| 38249, residual 68, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 57416 ms
substep 1140: max |u| 3588, max |v| 7041, max |vel| 21718, above row 4: 66, in AIR cells 10, FLUID cells 164 (over 4, under 51), max |p| 38539, residual 137, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 58385 ms
substep 1160: max |u| 7733, max |v| 6883, max |vel| 23847, above row 4: 65, in AIR cells 6, FLUID cells 164 (over 3, under 50), max |p| 37370, residual 63, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 59354 ms
substep 1180: max |u| 6157, max |v| 6863, max |vel| 27877, above row 4: 65, in AIR cells 6, FLUID cells 164 (over 1, under 50), max |p| 37768, residual 93, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 60341 ms
substep 1200: max |u| 5312, max |v| 4634, max |vel| 12153, above row 4: 61, in AIR cells 5, FLUID cells 164 (over 1, under 51), max |p| 37622, residual 46, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0, 61324 ms
surface: top FLUID row per column 1 to 14 [3, 4, 4, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 4], its fill in percent [50, 100, 100, 75, 62, 62, 75, 87, 87, 62, 75, 75, 112, 87], particles above it [0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 1]
bottom row 14 p per column 1 to 14 [37092, 37109, 37152, 37199, 37263, 37323, 37390, 37446, 37502, 37543, 37578, 37603, 37614, 37622] (hand-set 36036)
centre column 8, rows 1 to 14 (type, fill percent, p against the hand-set p, v face above, particles):
  row  1: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  2: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  3: FLUID fill  87%, p   2094 (hand-set      0, over by  2094), v above   1488, 6 particles
  row  4: FLUID fill  62%, p   5261 (hand-set   3276, over by  1985), v above    734, 5 particles
  row  5: FLUID fill  87%, p   8469 (hand-set   6552, over by  1917), v above    303, 7 particles
  row  6: FLUID fill 100%, p  11469 (hand-set   9828, over by  1641), v above    321, 8 particles
  row  7: FLUID fill 100%, p  14595 (hand-set  13104, over by  1491), v above    150, 8 particles
  row  8: FLUID fill  87%, p  17793 (hand-set  16380, over by  1413), v above     77, 7 particles
  row  9: FLUID fill 100%, p  21048 (hand-set  19656, over by  1392), v above     22, 8 particles
  row 10: FLUID fill 100%, p  24314 (hand-set  22932, over by  1382), v above      9, 8 particles
  row 11: FLUID fill  87%, p  27601 (hand-set  26208, over by  1393), v above    -11, 7 particles
  row 12: FLUID fill 100%, p  30883 (hand-set  29484, over by  1399), v above     -6, 8 particles
  row 13: FLUID fill  87%, p  34171 (hand-set  32760, over by  1411), v above    -12, 7 particles
  row 14: FLUID fill  87%, p  37446 (hand-set  36036, over by  1410), v above      1, 7 particles
trace of 20 substeps from substep 1200: the highest particle 43 (row 3) and the fastest 27 (|vy| 12153):
  substep 1201 highest: from cell ( 5,  3) FLUID fill  62% faces top  -2582 bottom   -185, vy  -3133 -> blended  -2384 ->  -2384, vx  -6208 ->  -5646, y 3.62 -> 3.62 | cells over 2, in AIR 5
  substep 1201 fastest: from cell ( 5,  4) FLUID fill 100% faces top   -185 bottom    327, vy  12153 -> blended  12030 ->  12030, vx   1738 ->    968, y 4.13 -> 4.15 | cells over 2, in AIR 5
  substep 1202 highest: from cell ( 5,  3) FLUID fill  75% faces top   -925 bottom     45, vy  -2384 -> blended  -2125 ->  -2125, vx  -5646 ->  -4073, y 3.62 -> 3.62 | cells over 2, in AIR 10
  substep 1202 fastest: from cell ( 5,  4) FLUID fill 100% faces top     45 bottom    205, vy  12030 -> blended  11669 ->  11669, vx    968 ->    758, y 4.15 -> 4.16 | cells over 2, in AIR 10
  substep 1203 highest: from cell ( 5,  3) FLUID fill  75% faces top   -289 bottom     64, vy  -2125 -> blended  -2001 ->  -2001, vx  -4073 ->  -2916, y 3.62 -> 3.62 | cells over 1, in AIR 9
  substep 1203 fastest: from cell ( 5,  4) FLUID fill 100% faces top     64 bottom    226, vy  11669 -> blended  11175 ->  11175, vx    758 ->    529, y 4.16 -> 4.18 | cells over 1, in AIR 9
  substep 1204 highest: from cell ( 5,  3) FLUID fill  75% faces top    126 bottom      6, vy  -2001 -> blended  -1953 ->  -1953, vx  -2916 ->  -2042, y 3.62 -> 3.61 | cells over 1, in AIR 10
  substep 1204 fastest: from cell ( 5,  4) FLUID fill 100% faces top      6 bottom    228, vy  11175 -> blended  10602 ->  10602, vx    529 ->    325, y 4.18 -> 4.19 | cells over 1, in AIR 10
  substep 1205 highest: from cell ( 5,  3) FLUID fill  87% faces top    403 bottom    -70, vy  -1953 -> blended  -1940 ->  -1940, vx  -2042 ->  -1374, y 3.61 -> 3.61 | cells over 1, in AIR 14
  substep 1205 fastest: from cell ( 5,  4) FLUID fill  87% faces top    -70 bottom    202, vy  10602 -> blended  10032 ->  10032, vx    325 ->     92, y 4.19 -> 4.20 | cells over 1, in AIR 14
  substep 1206 highest: from cell ( 5,  3) FLUID fill 100% faces top   -734 bottom    195, vy  -1940 -> blended  -1638 ->  -1638, vx  -1374 ->  -3139, y 3.61 -> 3.61 | cells over 0, in AIR 12
  substep 1206 fastest: from cell ( 5,  4) FLUID fill  75% faces top    195 bottom    582, vy  10032 -> blended   9729 ->   9729, vx     92 ->  -1008, y 4.20 -> 4.21 | cells over 0, in AIR 12
  substep 1207 highest: from cell ( 5,  3) FLUID fill 100% faces top   -251 bottom    457, vy  -1638 -> blended  -1110 ->  -1110, vx  -3139 ->  -4010, y 3.61 -> 3.61 | cells over 0, in AIR 11
  substep 1207 fastest: from cell ( 5,  4) FLUID fill  75% faces top    457 bottom    598, vy   9729 -> blended   9350 ->   9350, vx  -1008 ->  -1554, y 4.21 -> 4.23 | cells over 0, in AIR 11
  substep 1208 highest: from cell ( 5,  3) FLUID fill 100% faces top    199 bottom    656, vy  -1110 -> blended   -548 ->   -548, vx  -4010 ->  -4439, y 3.61 -> 3.61 | cells over 0, in AIR 9
  substep 1208 fastest: from cell ( 5,  4) FLUID fill  75% faces top    656 bottom    594, vy   9350 -> blended   8929 ->   8929, vx  -1554 ->  -1917, y 4.23 -> 4.24 | cells over 0, in AIR 9
  substep 1209 highest: from cell ( 5,  3) FLUID fill 100% faces top    545 bottom    747, vy   -548 -> blended    -83 ->    -83, vx  -4439 ->  -4698, y 3.61 -> 3.61 | cells over 1, in AIR 6
  substep 1209 fastest: from cell ( 5,  4) FLUID fill  75% faces top    747 bottom    532, vy   8929 -> blended   8424 ->   8424, vx  -1917 ->  -2255, y 4.24 -> 4.25 | cells over 1, in AIR 6
  substep 1210 highest: from cell ( 5,  3) FLUID fill 100% faces top    641 bottom    542, vy    -83 -> blended    155 ->    155, vx  -4698 ->  -4764, y 3.61 -> 3.61 | cells over 2, in AIR 7
  substep 1210 fastest: from cell ( 5,  4) FLUID fill  75% faces top    542 bottom    135, vy   8424 -> blended   7545 ->   7545, vx  -2255 ->  -2479, y 4.25 -> 4.26 | cells over 2, in AIR 7
  substep 1211 highest: from cell ( 5,  3) FLUID fill 100% faces top   1047 bottom    653, vy    155 -> blended    667 ->    667, vx  -4764 ->  -4829, y 3.61 -> 3.61 | cells over 1, in AIR 11
  substep 1211 fastest: from cell ( 5,  4) FLUID fill  75% faces top    653 bottom    -28, vy   7545 -> blended   7079 ->   7079, vx  -2479 ->  -2902, y 4.26 -> 4.27 | cells over 1, in AIR 11
  substep 1212 highest: from cell ( 5,  3) FLUID fill 100% faces top   1551 bottom    820, vy    667 -> blended   1242 ->   1242, vx  -4829 ->  -4825, y 3.61 -> 3.61 | cells over 1, in AIR 12
  substep 1212 fastest: from cell ( 5,  4) FLUID fill  75% faces top    820 bottom    -43, vy   7079 -> blended   6718 ->   6718, vx  -2902 ->  -3234, y 4.27 -> 4.28 | cells over 1, in AIR 12
  substep 1213 highest: from cell ( 5,  3) FLUID fill 100% faces top   3203 bottom   2096, vy   1242 -> blended   3547 ->   3547, vx  -4825 ->  -3893, y 3.61 -> 3.61 | cells over 1, in AIR 13
  substep 1213 fastest: from cell ( 5,  4) FLUID fill  75% faces top   2096 bottom   -531, vy   6718 -> blended   6936 ->   6936, vx  -3234 ->  -2357, y 4.28 -> 4.28 | cells over 1, in AIR 13
  substep 1214 highest: from cell ( 5,  3) FLUID fill 100% faces top   2901 bottom   1482, vy   3547 -> blended   2965 ->   2965, vx  -3893 ->  -4455, y 3.61 -> 3.62 | cells over 1, in AIR 7
  substep 1214 fastest: from cell ( 5,  4) FLUID fill  75% faces top   1482 bottom    523, vy   6936 -> blended   6281 ->   6281, vx  -2357 ->  -3642, y 4.28 -> 4.29 | cells over 1, in AIR 7
  substep 1215 highest: from cell ( 5,  3) FLUID fill 100% faces top   3064 bottom   1356, vy   2965 -> blended   3014 ->   3014, vx  -4455 ->  -4665, y 3.62 -> 3.62 | cells over 2, in AIR 6
  substep 1215 fastest: from cell ( 5,  4) FLUID fill  75% faces top   1356 bottom    269, vy   6281 -> blended   5707 ->   5707, vx  -3642 ->  -4155, y 4.29 -> 4.30 | cells over 2, in AIR 6
  substep 1216 highest: from cell ( 5,  3) FLUID fill 100% faces top   3292 bottom   1347, vy   3014 -> blended   3319 ->   3319, vx  -4665 ->  -4737, y 3.62 -> 3.63 | cells over 2, in AIR 9
  substep 1216 fastest: from cell ( 5,  4) FLUID fill  75% faces top   1347 bottom    135, vy   5707 -> blended   5231 ->   5231, vx  -4155 ->  -4428, y 4.30 -> 4.31 | cells over 2, in AIR 9
  substep 1217 highest: from cell ( 5,  3) FLUID fill 100% faces top   3289 bottom   1599, vy   3319 -> blended   3731 ->   3731, vx  -4737 ->  -4544, y 3.63 -> 3.63 | cells over 2, in AIR 4
  substep 1217 fastest: from cell ( 5,  4) FLUID fill  75% faces top   1599 bottom    488, vy   5231 -> blended   5322 ->   5322, vx  -4428 ->  -4295, y 4.31 -> 4.31 | cells over 2, in AIR 4
  substep 1218 highest: from cell ( 5,  3) FLUID fill 100% faces top   4267 bottom   1828, vy   3731 -> blended   3824 ->   3824, vx  -4544 ->  -3462, y 3.63 -> 3.64 | cells over 2, in AIR 6
  substep 1218 fastest: from cell ( 5,  4) FLUID fill  75% faces top   1828 bottom    493, vy   5322 -> blended   5300 ->   5300, vx  -4295 ->  -4083, y 4.31 -> 4.32 | cells over 2, in AIR 6
  substep 1219 highest: from cell ( 5,  3) FLUID fill 100% faces top   4783 bottom   1887, vy   3824 -> blended   3880 ->   3880, vx  -3462 ->  -2810, y 3.64 -> 3.64 | cells over 2, in AIR 12
  substep 1219 fastest: from cell ( 5,  4) FLUID fill  75% faces top   1887 bottom    553, vy   5300 -> blended   5137 ->   5137, vx  -4083 ->  -4297, y 4.32 -> 4.33 | cells over 2, in AIR 12
  substep 1220 highest: from cell ( 5,  3) FLUID fill 100% faces top   5095 bottom   2019, vy   3880 -> blended   4026 ->   4026, vx  -2810 ->  -2352, y 3.64 -> 3.65 | cells over 0, in AIR 16
  substep 1220 fastest: from cell ( 5,  4) FLUID fill  75% faces top   2019 bottom    624, vy   5137 -> blended   5060 ->   5060, vx  -4297 ->  -4486, y 4.33 -> 4.33 | cells over 0, in AIR 16
GATE C, the sink rests within 600 substeps at the constants in force: FAIL (no rest within 1200 substeps; at 600: max |u| 5353, max |v| 5849, max |vel| 20389, above row 4: 68, in AIR cells 6, FLUID cells 165 (over 1, under 51), max |p| 37625, residual 42, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0; at 1200: max |u| 5312, max |v| 4634, max |vel| 12153, above row 4: 61, in AIR cells 5, FLUID cells 164 (over 1, under 51), max |p| 37622, residual 46, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 156, support flips since 0)
the gated scenes took 208990 ms of wall time
```

### Output: the sweep, eight parts

```
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep A 655 ===
--- the knob sweep on A, the splash: REST_SPEED_Q [655], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
A, the splash: REST_SPEED_Q  655, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: rests at substep 437 (max |u| 270, max |v| 515, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 3, under 1)), 28528 ms
A, the splash: REST_SPEED_Q  655, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 1336, max |v| 1314, max |vel| 6234, above 2, in AIR 2, FLUID cells 154 (over 1, under 3)), 38003 ms
A, the splash: REST_SPEED_Q  655, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: none within 600 (max |u| 229, max |v| 524, max |vel| 2603, above 0, in AIR 0, FLUID cells 154 (over 3, under 1)), 35982 ms
A, the splash: REST_SPEED_Q  655, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 1199, max |v| 1549, max |vel| 4487, above 8, in AIR 8, FLUID cells 154 (over 2, under 4)), 31485 ms
A, the splash: REST_SPEED_Q  655, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: none within 600 (max |u| 121, max |v| 276, max |vel| 835, above 0, in AIR 0, FLUID cells 154 (over 2, under 1)), 30443 ms
A, the splash: REST_SPEED_Q  655, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 22946, max |v| 23129, max |vel| 89033, above 5, in AIR 18, FLUID cells 75 (over 64, under 10)), 29359 ms
resting substep per combination, A, the splash (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
           655 |       437 |       none |      none |       none |       none |        none
the sweep on A, the splash took 193819 ms of wall time
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep A 1311 ===
--- the knob sweep on A, the splash: REST_SPEED_Q [1311], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
A, the splash: REST_SPEED_Q 1311, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: rests at substep 145 (max |u| 228, max |v| 255, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 9441 ms
A, the splash: REST_SPEED_Q 1311, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 874, max |v| 1488, max |vel| 2037, above 0, in AIR 0, FLUID cells 154 (over 2, under 1)), 38877 ms
A, the splash: REST_SPEED_Q 1311, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: rests at substep 209 (max |u| 195, max |v| 402, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 2, under 1)), 12884 ms
A, the splash: REST_SPEED_Q 1311, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: rests at substep 316 (max |u| 754, max |v| 1843, max |vel| 0, above 4, in AIR 0, FLUID cells 155 (over 2, under 4)), 21278 ms
A, the splash: REST_SPEED_Q 1311, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: rests at substep 110 (max |u| 101, max |v| 193, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 6344 ms
A, the splash: REST_SPEED_Q 1311, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 709, max |v| 985, max |vel| 3250, above 4, in AIR 0, FLUID cells 155 (over 2, under 3)), 32702 ms
resting substep per combination, A, the splash (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
          1311 |       145 |       none |       209 |        316 |        110 |        none
the sweep on A, the splash took 121545 ms of wall time
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep A 2621 ===
--- the knob sweep on A, the splash: REST_SPEED_Q [2621], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
A, the splash: REST_SPEED_Q 2621, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: rests at substep 88 (max |u| 224, max |v| 289, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 5685 ms
A, the splash: REST_SPEED_Q 2621, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: rests at substep 160 (max |u| 1074, max |v| 2126, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 3, under 1)), 10562 ms
A, the splash: REST_SPEED_Q 2621, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: rests at substep 89 (max |u| 346, max |v| 608, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 1)), 5791 ms
A, the splash: REST_SPEED_Q 2621, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: rests at substep 113 (max |u| 819, max |v| 1446, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 2, under 1)), 7337 ms
A, the splash: REST_SPEED_Q 2621, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: rests at substep 91 (max |u| 192, max |v| 277, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 1)), 5782 ms
A, the splash: REST_SPEED_Q 2621, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: rests at substep 143 (max |u| 774, max |v| 1138, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 1)), 9004 ms
resting substep per combination, A, the splash (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
          2621 |        88 |        160 |        89 |        113 |         91 |         143
the sweep on A, the splash took 44181 ms of wall time
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep A 5242 ===
--- the knob sweep on A, the splash: REST_SPEED_Q [5242], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
A, the splash: REST_SPEED_Q 5242, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: rests at substep 78 (max |u| 225, max |v| 307, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 5064 ms
A, the splash: REST_SPEED_Q 5242, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: rests at substep 71 (max |u| 900, max |v| 1175, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 4635 ms
A, the splash: REST_SPEED_Q 5242, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: rests at substep 76 (max |u| 175, max |v| 256, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 5027 ms
A, the splash: REST_SPEED_Q 5242, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: rests at substep 71 (max |u| 695, max |v| 968, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 4667 ms
A, the splash: REST_SPEED_Q 5242, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: rests at substep 77 (max |u| 103, max |v| 213, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 5070 ms
A, the splash: REST_SPEED_Q 5242, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: rests at substep 73 (max |u| 409, max |v| 802, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 1, under 0)), 4756 ms
resting substep per combination, A, the splash (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
          5242 |        78 |         71 |        76 |         71 |         77 |          73
the sweep on A, the splash took 29236 ms of wall time
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep B 655 ===
--- the knob sweep on B, the short pour: REST_SPEED_Q [655], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
B, the short pour: REST_SPEED_Q  655, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: none within 600 (max |u| 4481, max |v| 6268, max |vel| 12625, above 37, in AIR 14, FLUID cells 158 (over 9, under 28)), 39350 ms
B, the short pour: REST_SPEED_Q  655, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 6008, max |v| 9779, max |vel| 16191, above 60, in AIR 9, FLUID cells 163 (over 2, under 42)), 39766 ms
B, the short pour: REST_SPEED_Q  655, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: none within 600 (max |u| 2935, max |v| 4873, max |vel| 25115, above 29, in AIR 12, FLUID cells 157 (over 10, under 26)), 33506 ms
B, the short pour: REST_SPEED_Q  655, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 5826, max |v| 4723, max |vel| 26226, above 56, in AIR 7, FLUID cells 162 (over 2, under 37)), 31376 ms
B, the short pour: REST_SPEED_Q  655, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: none within 600 (max |u| 20193, max |v| 26098, max |vel| 76990, above 0, in AIR 33, FLUID cells 61 (over 44, under 13)), 29460 ms
B, the short pour: REST_SPEED_Q  655, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 22373, max |v| 19785, max |vel| 99626, above 12, in AIR 15, FLUID cells 63 (over 58, under 5)), 28429 ms
resting substep per combination, B, the short pour (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
           655 |      none |       none |      none |       none |       none |        none
the sweep on B, the short pour took 201905 ms of wall time
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep B 1311 ===
--- the knob sweep on B, the short pour: REST_SPEED_Q [1311], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
B, the short pour: REST_SPEED_Q 1311, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: rests at substep 510 (max |u| 1028, max |v| 2071, max |vel| 0, above 10, in AIR 0, FLUID cells 156 (over 8, under 11)), 33470 ms
B, the short pour: REST_SPEED_Q 1311, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 1525, max |v| 3459, max |vel| 16408, above 32, in AIR 13, FLUID cells 158 (over 3, under 22)), 39584 ms
B, the short pour: REST_SPEED_Q 1311, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: none within 600 (max |u| 2052, max |v| 2206, max |vel| 15219, above 18, in AIR 11, FLUID cells 155 (over 8, under 12)), 34168 ms
B, the short pour: REST_SPEED_Q 1311, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 1647, max |v| 3903, max |vel| 31927, above 25, in AIR 7, FLUID cells 158 (over 4, under 16)), 31582 ms
B, the short pour: REST_SPEED_Q 1311, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: rests at substep 462 (max |u| 869, max |v| 2580, max |vel| 0, above 9, in AIR 0, FLUID cells 154 (over 5, under 6)), 23396 ms
B, the short pour: REST_SPEED_Q 1311, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: none within 600 (max |u| 19048, max |v| 30032, max |vel| 106301, above 11, in AIR 31, FLUID cells 68 (over 65, under 3)), 29782 ms
resting substep per combination, B, the short pour (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
          1311 |       510 |       none |      none |       none |        462 |        none
the sweep on B, the short pour took 192001 ms of wall time
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep B 2621 ===
--- the knob sweep on B, the short pour: REST_SPEED_Q [2621], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
B, the short pour: REST_SPEED_Q 2621, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: rests at substep 201 (max |u| 584, max |v| 1145, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 7, under 4)), 13120 ms
B, the short pour: REST_SPEED_Q 2621, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: rests at substep 307 (max |u| 1949, max |v| 2639, max |vel| 0, above 21, in AIR 0, FLUID cells 158 (over 4, under 13)), 20065 ms
B, the short pour: REST_SPEED_Q 2621, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: rests at substep 181 (max |u| 306, max |v| 714, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 7, under 2)), 11470 ms
B, the short pour: REST_SPEED_Q 2621, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: rests at substep 282 (max |u| 1131, max |v| 2189, max |vel| 0, above 4, in AIR 0, FLUID cells 155 (over 6, under 4)), 17386 ms
B, the short pour: REST_SPEED_Q 2621, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: rests at substep 241 (max |u| 787, max |v| 2553, max |vel| 0, above 10, in AIR 0, FLUID cells 154 (over 3, under 3)), 16946 ms
B, the short pour: REST_SPEED_Q 2621, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: rests at substep 248 (max |u| 2277, max |v| 2863, max |vel| 0, above 11, in AIR 0, FLUID cells 154 (over 4, under 4)), 14314 ms
resting substep per combination, B, the short pour (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
          2621 |       201 |        307 |       181 |        282 |        241 |         248
the sweep on B, the short pour took 93320 ms of wall time
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part sweep B 5242 ===
--- the knob sweep on B, the short pour: REST_SPEED_Q [5242], the water's viscosity x[1, 3, 10], DENSITY_STIFFNESS_Q [8192, 32768], each combination to 600 substeps ---
B, the short pour: REST_SPEED_Q 5242, the water's viscosity x 1, DENSITY_STIFFNESS_Q   8192: rests at substep 164 (max |u| 562, max |v| 1151, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 6, under 2)), 10754 ms
B, the short pour: REST_SPEED_Q 5242, the water's viscosity x 1, DENSITY_STIFFNESS_Q  32768: rests at substep 304 (max |u| 1928, max |v| 4048, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 7, under 2)), 20030 ms
B, the short pour: REST_SPEED_Q 5242, the water's viscosity x 3, DENSITY_STIFFNESS_Q   8192: rests at substep 114 (max |u| 399, max |v| 770, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 5, under 2)), 7307 ms
B, the short pour: REST_SPEED_Q 5242, the water's viscosity x 3, DENSITY_STIFFNESS_Q  32768: rests at substep 202 (max |u| 1792, max |v| 3283, max |vel| 0, above 0, in AIR 0, FLUID cells 154 (over 4, under 1)), 12700 ms
B, the short pour: REST_SPEED_Q 5242, the water's viscosity x10, DENSITY_STIFFNESS_Q   8192: rests at substep 126 (max |u| 349, max |v| 1038, max |vel| 0, above 8, in AIR 0, FLUID cells 155 (over 3, under 2)), 7749 ms
B, the short pour: REST_SPEED_Q 5242, the water's viscosity x10, DENSITY_STIFFNESS_Q  32768: rests at substep 192 (max |u| 776, max |v| 936, max |vel| 0, above 9, in AIR 0, FLUID cells 155 (over 3, under 2)), 13640 ms
resting substep per combination, B, the short pour (none: no rest within 600):
  REST_SPEED_Q | x1 @ 8192 | x1 @ 32768 | x3 @ 8192 | x3 @ 32768 | x10 @ 8192 | x10 @ 32768
          5242 |       164 |        304 |       114 |        202 |        126 |         192
the sweep on B, the short pour took 72199 ms of wall time
```

### GATE verdicts

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver with the x1 table matches LiquidTwinSolver over 20 substeps of A | PASS | hashes equal (4005508189369602743) |
| A, the splash rests within 600 substeps at the constants in force | FAIL | no rest within 1200; at 600: max \|u\| 1336, max \|v\| 1314, max \|vel\| 6234, 2 particles above row 4 and 2 in AIR cells, 154 FLUID cells (1 over, 3 under), residual 26; at 1200: 247, 615, 4291, 4 above, 4 in AIR, 154 (0 over, 5 under), residual 39 |
| B, the short pour rests within 600 substeps at the constants in force | FAIL | at 600: 6008, 9779, 16_191, 60 above row 4, 9 in AIR, 163 FLUID cells (2 over, 42 under), residual 95; at 1200: 5014, 4927, 14_699, 75 above, 3 in AIR, 167 (1 over, 50 under), residual 317 |
| C, the sink rests within 600 substeps at the constants in force | FAIL | at 600: 5353, 5849, 20_389, 68 above row 4, 6 in AIR, 165 FLUID cells (1 over, 51 under), the tracer on the floor since 156 at vy 0 since 200, its cell reading 1_048_576, 0 support flips; at 1200: 5312, 4634, 12_153, 61 above, 5 in AIR, 164 (1 over, 51 under), 0 flips |

### The sweep: the resting substep per combination (none: no rest within 600)

A, the splash:

| REST_SPEED_Q | x1 @ 8192 | x1 @ 32_768 | x3 @ 8192 | x3 @ 32_768 | x10 @ 8192 | x10 @ 32_768 |
| --- | --- | --- | --- | --- | --- | --- |
| 655 | 437 | none | none | none | none | none (blown up) |
| 1311 | 145 | none | 209 | 316 | 110 | none |
| 2621 | 88 | 160 | 89 | 113 | 91 | 143 |
| 5242 | 78 | 71 | 76 | 71 | 77 | 73 |

B, the short pour:

| REST_SPEED_Q | x1 @ 8192 | x1 @ 32_768 | x3 @ 8192 | x3 @ 32_768 | x10 @ 8192 | x10 @ 32_768 |
| --- | --- | --- | --- | --- | --- | --- |
| 655 | none | none | none | none | none (blown up) | none (blown up) |
| 1311 | 510 | none | none | none | 462 | none (blown up) |
| 2621 | 201 | 307 | 181 | 282 | 241 | 248 |
| 5242 | 164 | 304 | 114 | 202 | 126 | 192 |

Every rest in the tables leaves over-full cells behind: A 1 to 3 (3 at 655 @ 8192, 1 at
every 5242 setting), B 3 to 8 (8 at 1311 @ 8192, 3 to 7 at 2621 and 5242), and B's rests
at 2621 and 5242 @ 32_768 and at x10 leave 4 to 21 particles above row 4 in a pool of 155
to 158 FLUID cells with 2 to 13 under-full. The resting faces read 100 to 4000 (the
correction's push, under the rest speed in force). "Blown up": at x10 the pool collapses
into itself within a few hundred substeps (A at 655 @ 32_768: 75 FLUID cells of which 64
over-full, max |vel| 89_033; B at 655: 61 and 63 cells with 44 and 58 over-full, max |vel|
76_990 and 99_626; B at 1311 @ 32_768: 68 cells, 65 over, 106_301): the coefficient
3_145_720 / 12_582_912 = 0.24999 per substep sits on the explicit scheme's stability
bound, where the face lattice's checkerboard mode is amplified by -1 and the wall-zero
and extrapolation stages, which rewrite faces between the viscosity's reads, tip it past
1; the x10 runs that rest do so (110 to 248 substeps) before the mode has grown. x10 is
not a usable setting; x3 (0.075 per substep) is.

### What the figures say

- A, the splash. The droplet free-falls at 3276 per substep (vy 65_520 at substep 20),
  enters the surface at about 1.8 cells per tick and plows into the pool (the fastest
  particle at 83_688 at substep 40, the cell under it at 112 percent); its velocity
  decays by the blend's PIC share (22_685 at 60, 4700 at 80) and by substep 100 the
  figures are at their floor and stay there for 1100 substeps: max |vel| 3500 to 9000
  with spikes to 16_729, 19_943 and 21_113 (substeps 440, 1140, 1160), faces of 250 to
  2450 (u) and 400 to 3700 (v), 0 to 19 particles above row 4 and 0 to 15 in AIR cells, 0
  to 4 cells over-full and 1 to 12 under, the verdict 1 at every substep. The surface row
  stays row 4 in every column (fills 75 to 112 percent) and the pool hardly inflates (154
  to 156 FLUID cells); down the centre column p is within 67 to 201 of the hand-set value
  and the resting rows' v faces read -1 to -23, probe 2's settle-rule slack. The trace
  from substep 1200: the highest particle (99, alone in the AIR cell (13, 3)) is on its
  way up at -2721, takes stage 14's gravity (+3276 per substep: 555, then 3831),
  re-enters the full cell (13, 4) at substep 1203, is blended to 3365 and decays 8 to 11
  percent per substep (3005, 2733, ..., 685, 645) until the rest rule zeroes it at 1219;
  meanwhile 0 to 6 other particles are in AIR cells and 0 to 2 cells over-full at every
  substep of the trace: the throw, fall and decay is handed from particle to particle.
  The fastest (77, in the full cell (10, 4)) moves up at -4291 and decays 4 percent per
  substep to -1855, climbing from 4.11 to 4.04.
- B, the short pour. The twelve pour particles fall at up to 131_056 (two cells per
  tick) and hit from substep 30 on (at 40: 8 over-full and 7 under-full cells, max |p|
  39_527; 60 to 80: 8 to 15 over, 17 to 20 under); by 100 the impact's velocities are
  down to 24_737 and they fall no further: 10_472 to 42_070 to substep 1200 with no
  trend, faces 2300 to 10_200 (u) and 2400 to 11_300 (v). The pool inflates: 154 FLUID
  cells at the start, 156 to 162 by substeps 100 to 300, 163 to 168 from 500 on, with 16
  to 50 under-full cells and 1 to 15 over; the particles above row 4 grow from 27 (120)
  to 41 to 58 (140 to 500) to 60 to 78 (520 to 1200): the surface has moved up one row,
  row 3 is FLUID in 13 of 14 columns at 1200 at 50 to 100 percent, and the floor's p
  reads 37_610 to 38_149 against 36_036, a row of water more. The trace: the highest
  particle (31) sits in (4, 3), a cell of four particles at 50 percent that flips to AIR
  at 37 percent and back to FLUID seven times in 20 substeps (1206, 1212 to 1214, 1216
  to 1218); in its AIR substeps the particle takes gravity (1093 to 4369 to 7645 to
  10_921; 10_037 to 13_313 to 16_589 to 19_865), in its FLUID substeps the blend (the
  cell's top face swinging from -1820 to 11_049), and it leaves at 21_724 downward into
  (3, 3) at 1220: four substeps of free fall put 13_000 quanta into one particle at a
  surface cell sitting on the FLUID threshold. The fastest (187, in (11, 4) at 75 percent
  emptying to 50) decays from 14_699 to 4485.
- C, the sink. The tracer sinks as in 9b (rows 4 to 14 in 156 substeps at 44_376 to
  55_496 per tick, its cell nine particles reading 2_504_931, the mean of eight waters
  and the mercury, unsupported on the way) and lands at 156: on the floor its cell reads
  water's 1_048_576 from the next line on (supported by the obstacle clause), its vy is 0
  from 200, and `rests_in_medium` never flips after the landing (0 flips to 1200): the
  re-review's first control is negative, the simmer does not feed on the support
  threshold (the drop is immune on the floor, and no water is ever a minority here). On
  the way down the pool loosens as 9b saw (2 to 6 cells over, 3 to 12 under, 0 to 6
  particles above row 4) and the landing is the big event: within 24 substeps of it 24
  particles are above row 4 (at 180, with max |p| 42_287, the run's highest, 10 cells
  over and 26 under: the drop's eighth of a cell and its momentum of 40_544 arriving at
  the floor are passed up the incompressible column to the surface at once), then 36,
  40, 50 to 56 (220 to 380) and 61 to 75 (400 to 1200); the pool inflates to 160 to 168
  FLUID cells with 41 to 54 under-full, row 3 FLUID in 10 to 11 of 14 columns at 50 to
  100 percent; max |vel| 10_000 to 35_000 and faces 1400 to 12_300 for a thousand
  substeps with no trend. The second control: the floor's p runs smoothly from 37_092
  (column 1) to 37_622 (column 14), the drop's column 8 at 37_446 between 37_390 and
  37_502: the drop's excess weight is absent from the pressure field as R24 intends (a
  drop weighed as mercury would add about 5118 there) and the slope is the tilted
  surface's; nothing in it bears on rest. The trace: the highest particle (43) in (5, 3),
  a row-3 FLUID cell filling from 62 to 100 percent, turns from -3133 (up) to +4026
  (down) as the cell's top face swings from -2582 to +5095; the fastest (27) in (5, 4)
  decays from 12_153 to 5060.

### Diagnosis: what keeps a disturbed surface simmering

A pump with two strokes, gravity's and the correction's, running on particles the surface
cannot seat.

1. The seats. A FLUID cell seats eight particles (`fill_all` `FRAC_ONE`); a ninth makes
   it over-full and stage 7's correction reads the excess as inflow, so the solve pushes
   its faces outward at about 1000 quanta per tick at `DENSITY_STIFFNESS_Q` 32_768 (the
   faces of the 112 percent cells in the traces: 914 to 1406), above `REST_SPEED_Q` 655,
   and the particles nearest the top face leave upward into the AIR cell above (A: 0 to
   15 particles in AIR cells at every print, 0 only for a moment). A particle in an AIR
   cell has no seat at all: stage 13 skips it and stage 14 adds the gravity quantum every
   substep (every AIR substep of the traces: +3276), so it falls back into the cell it
   left, which is full again, and the cycle repeats with another particle. Scene A has
   1233 particles for 154 cells of eight: by the pigeonhole principle a cell is over-full
   or a particle is in an AIR cell at every substep, and the state has no fixed point at
   these constants. The sweep says exactly that: A rests only where the push on a
   nine-particle cell falls under the rest speed (8192 gives about 256 per face, under
   655: rest at 437 with three over-full cells; 32_768 needs `REST_SPEED_Q` 2621: rest at
   160 with three over-full cells), rest bought by seating the ninth particle in an
   over-full cell the correction no longer moves.
2. The inflation. The correction is one-sided: it spreads an over-full cell and pulls
   nothing together, and the solve treats an under-full FLUID cell as incompressible
   (the Jacobi reads fills nowhere), so every over-full event leaves holes that never
   close and a disturbance ratchets the pool outward. B and C inflate from 154 to 163 to
   168 FLUID cells with 41 to 54 under-full and the surface a row higher (the floor's p a
   row of water above the hand-set value, 37_092 to 38_149), their 60 to 78 displaced
   particles living in row 3 at 3.6 to 5.4 per cell, on the FLUID threshold of four.
3. The flip. A row-3 cell at four particles is FLUID and carries the hydrostatic p of a
   full row (2000 to 3300 in the column profiles); at three it is AIR at p = 0 and its
   particles free-fall. On the threshold a cell flips every few substeps (B's trace: (4,
   3) flips seven times in 20 substeps), and each flip moves a pressure of 2000 to 3300
   on and off the faces it shares: the gradient stage gives a FLUID cell beside an AIR
   cell of the same row the whole difference on their u face, 2000 to 3300 quanta per
   tick, three to five times the rest speed (the dam-break push of a step in the
   surface), and the free-fall stroke puts 3276 per substep into every particle of a cell
   that has just gone AIR (B's trace, four substeps: 10_037 to 19_865). This is why B and
   C simmer three times harder than A (max |vel| 10_000 to 35_000 against 3500 to 9000):
   A's surface row stays whole, B's and C's row 3 is a layer on the threshold.

Against the brief's candidates: (a) is confirmed and is the mechanism (the
throw-fall-correction cycle, A's trace and counts); (c) is the same cycle's air stroke,
confirmed by B's trace (the threshold flip); (b) is ruled out: the settle rule's slack is
-1 to -23 on the resting rows' faces (A's column at 1200) and the residual of the solve 7
to 317, two orders under the faces that move the particles (the 1000 to 12_000 are the
correction's and the dam-break's); (d) is ruled out as a cause: a particle's own velocity
decays 4 to 11 percent per substep once it is in a FLUID cell (A's trace: 3365 to 645 in
16 substeps; the blend's PIC share is 5 percent) and the rest rule takes it at 655, so
the FLIP noise of a disturbance alone would be gone in about 50 substeps; it persists
because the two strokes re-excite it. The viscosity knob confirms (d)'s place: x3 helps
at the margin (A at 1311 @ 32_768 rests at 316 where x1 does not; the figures elsewhere
move little) and x10 is unusable.

The re-review's controls: (1) no support flip after the landing (the obstacle clause);
the simmer does not feed on the threshold in `supported`. A drop resting on a packed
layer rather than the floor would flip whenever the layer's top cell dips to seven, which
the loosened pool does every few substeps (41 to 54 under-full cells), so the concern
stands for scenario 2's interface (a dead band or hysteresis on the fill in the
predicate may be wanted there), but it is not this probe's mechanism. (2) The floor's p
carries no excess under the drop (37_446 between 37_390 and 37_502) and the inflated
pool's p is the surface's height, not the drop's weight: the under-read is invisible to
rest in these scenes; it matters for a layered pool's horizontal levelling (an interface
whose columns hold different mercury amounts would not level by its own weight under
R24), one sentence for 6.6.

### What would settle it

The knob: `REST_SPEED_Q` 2621 (four times the constant, 0.04 cells per tick) rests every
x1 and x3 combination of both scenes within 88 to 307 substeps (0.7 to 2.6 s), and 5242
within 71 to 304; the fastest pair is 5242 with x3 and 8192 (A at 76, B at 114). Every
such rest seats particles in over-full cells the correction can no longer move (A 1 to
3, B 3 to 8) and zeroes real flows of 4 to 8 percent of a cell per tick, against 6.4's
"of the order of a hundredth": it is rest by defeating the density correction (and at
8192 the correction is the one probe (c) found never spreads an overfilled cell). It
meets the letter of scenario 1 at the price of a pool that compresses by up to an eighth
under a disturbance and creeps at up to 0.4 cells per second before it freezes. The
viscosity is not the knob: x3 changes little, x10 blows up.

The law: the pump runs because a particle above a full cell has no seat: in an AIR cell
it is in free fall (6.2's "a droplet in flight"), whatever lies under it. The generic law
that seats it is the support rule the Archimedes stage already has (R22, R24): a packed
layer, or the floor, supports what rests on it. Applied to stage 14's gravity: a particle
in an AIR cell whose cell below is full (`fill_all >= FRAC_ONE`), an obstacle or off the
grid is supported, takes no gravity, and samples stage 13's blend and rest rule like a
FLUID cell's particle (stage 10's extrapolated field exists for the surface particles,
6.2), so a thin layer on a full cell comes to rest as a drop on the floor does, the
correction's throw has somewhere to land (the excess of a nine-particle cell rests above
it as a film, whatever the count), and a row-3 cell that drops under the threshold keeps
its particles at rest instead of dropping them into the row below; a droplet in free
flight over open air is unsupported and ballistic as now. A rule on fills, the mask and
the types, one predicate with stages 13b and 3b, no scene in it and no threshold beyond
the ones the design has: generic. It closes the gravity stroke; the correction's stroke
then runs down, since a thrown particle that lands on a full cell stays. It leaves the
inflation (an under-full interior is a fixed point of the solve: a seven percent dilation
the design may accept, or close later with a two-sided correction away from the free
surface, which rest does not need) and the dam-break push of a FLUID bump (which spreads
it into a resting film). Not implemented here (the task reports); the probe is its test:
the three gates and the sweep's default row say whether the law settles the scenes, and
`twin_pool_rests` and the layered pin guard the calm fixed points.

The fallback of 6.4 (liquids never sleep) stands unless the law or the knob is taken: at
the constants in force no disturbed scene rests within ten seconds, so scenario 1 as
pinned is unreachable today, which the user must be told if neither is adopted.

### Facts established

19. From the calm pool at the constants in force none of the three disturbed scenes rests
    within 1200 substeps (ten seconds): A simmers at max |vel| 3500 to 9000 with 0 to 15
    particles in AIR cells and 0 to 4 cells over-full; B and C at 10_000 to 42_000 with
    the pool inflated to 163 to 168 FLUID cells (41 to 54 under-full) and 60 to 78
    particles above the original surface row.
20. The mechanism is a pump on particles the surface cannot seat: a ninth particle in a
    cell is pushed out at about 1000 quanta per tick (32_768), a particle in an AIR cell
    falls at 3276 per substep, and a surface cell on the FLUID threshold flips its
    pressure of 2000 to 3300 on and off its faces; not the settle rule's slack (-1 to -23
    per face, residual 7 to 317) and not the blend's noise (decays 4 to 11 percent per
    substep once in a FLUID cell).
21. Rest is reachable only by defeating the correction: at 8192 and `REST_SPEED_Q` 655 A
    rests at 437 with three over-full cells and B does not; at 2621 every x1 and x3
    combination of A and B rests within 88 to 307 substeps with 1 to 7 over-full cells;
    at 5242 within 71 to 304.
22. The water's viscosity at x3 changes little; at x10 (a coefficient of 0.24999 per
    substep, the explicit bound) the pool blows up in four of the sixteen runs and is
    not a usable setting.
23. R24's controls: the tracer on the floor never flips its support (0 flips in 1044
    substeps after landing) and the floor's p carries no excess under it (37_446 between
    37_390 and 37_502): neither bears on rest here.

## Rerun of probes 1 and 2 under ruling R25 (plan Task 9d, 2026-11-09)

Ruling R25 (the controller's, adopting probe 2b's recommendation; plan Task 9d) seats the
particle probe 2b found no seat for: a particle in an `AIR` cell whose cell below carries
it, the cell below an obstacle or off the grid, or full (`fill_all >= FRAC_ONE`) with a
majority not lighter than the particle, takes no gravity in stage 14 and goes through
stage 13's sample, blend, rest rule and cap like a pool particle; an uncarried one keeps
the designed free flight. The clause is the sinking branch of the support predicate of
stages 13b and 3b, factored into one function, `LiqBuoyancy.carried_below`, which the
predicate, stage 13 (`LiqG2p.blends`) and stage 14 read. `twin_probe.gd` is unchanged;
its knobbed solver's stage 13 reads `LiqG2p.blends` for the selection. The rerun is under
`-d` (about 75 s; no WARNING, no SCRIPT ERROR, no assert).

Command:

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd < /dev/null
```

### Output

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash 2914396816773366233 in 961 ms, probe hash 2914396816773366233 in 957 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    13 (first: vy -21934, blended -18660, escaped 0), mercury rows     4 (first: vy  30076, blended  27043), max |p|  41998, residual   431, fill_all drift 0, max |face|   7652, verdict 1, 481 ms
substep  20: steam rows    13 (first: vy -34994, blended -31720, escaped 0), mercury rows     4 (first: vy  46861, blended  43828), max |p|  38089, residual   113, fill_all drift 0, max |face|  11232, verdict 1, 961 ms
substep  30: steam rows    13 (first: vy -45474, blended -42200, escaped 0), mercury rows     5 (first: vy  50582, blended  47549), max |p|  37464, residual    48, fill_all drift 0, max |face|   5842, verdict 1, 1440 ms
substep  40: steam rows    12 (first: vy -48978, blended -45704, escaped 0), mercury rows     6 (first: vy  53752, blended  50719), max |p|  37362, residual    43, fill_all drift 0, max |face|   6126, verdict 1, 1916 ms
substep  50: steam rows    11 (first: vy -49927, blended -46653, escaped 0), mercury rows     6 (first: vy  56003, blended  52970), max |p|  37524, residual    59, fill_all drift 0, max |face|   5590, verdict 1, 2391 ms
substep  60: steam rows    11 (first: vy -53268, blended -49994, escaped 0), mercury rows     7 (first: vy  57385, blended  54352), max |p|  36740, residual   193, fill_all drift 0, max |face|   6479, verdict 1, 2860 ms
substep  70: steam rows    10 (first: vy -53708, blended -50434, escaped 0), mercury rows     8 (first: vy  57815, blended  54782), max |p|  36225, residual    16, fill_all drift 0, max |face|   4880, verdict 1, 3340 ms
substep  80: steam rows     9 (first: vy -51945, blended -48671, escaped 0), mercury rows     9 (first: vy  55888, blended  52855), max |p|  36796, residual   150, fill_all drift 0, max |face|   3941, verdict 1, 3812 ms
substep  90: steam rows     9 (first: vy -54643, blended -51369, escaped 0), mercury rows     9 (first: vy  57821, blended  54788), max |p|  36435, residual    14, fill_all drift 0, max |face|   4357, verdict 1, 4275 ms
substep 100: steam rows     8 (first: vy -53650, blended -50376, escaped 0), mercury rows    10 (first: vy  55363, blended  52330), max |p|  37527, residual   201, fill_all drift 0, max |face|   4226, verdict 1, 4748 ms
substep 110: steam rows     7 (first: vy -58428, blended -55154, escaped 0), mercury rows    11 (first: vy  56449, blended  53416), max |p|  38153, residual   178, fill_all drift 0, max |face|   5832, verdict 1, 5227 ms
substep 120: steam rows     6 (first: vy -61087, blended -57813, escaped 0), mercury rows    11 (first: vy  57584, blended  54551), max |p|  36269, residual   129, fill_all drift 0, max |face|   6861, verdict 1, 5705 ms
substep 130: steam rows     6 (first: vy -61495, blended -58221, escaped 0), mercury rows    12 (first: vy  57982, blended  54949), max |p|  38904, residual   197, fill_all drift 0, max |face|   5670, verdict 1, 6179 ms
substep 140: steam rows     5 (first: vy -63560, blended -60286, escaped 0), mercury rows    13 (first: vy  54620, blended  51587), max |p|  37418, residual   117, fill_all drift 0, max |face|   7038, verdict 1, 6660 ms
substep 150: steam rows     4 (first: vy -63902, blended -60628, escaped 0), mercury rows    14 (first: vy  51685, blended  51685), max |p|  38775, residual   129, fill_all drift 0, max |face|   7639, verdict 1, 7136 ms
substep 160: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy  30654, blended  30654), max |p|  35853, residual    93, fill_all drift -131072, max |face|   6198, verdict 1, 7615 ms
substep 170: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy  18556, blended  18556), max |p|  38217, residual    74, fill_all drift -131072, max |face|   6143, verdict 1, 8095 ms
substep 180: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36994, residual    72, fill_all drift -131072, max |face|   6140, verdict 1, 8573 ms
substep 190: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36732, residual    43, fill_all drift -131072, max |face|   7104, verdict 1, 9052 ms
substep 200: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36456, residual   108, fill_all drift -131072, max |face|   7363, verdict 1, 9530 ms
substep 210: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37684, residual   120, fill_all drift -131072, max |face|   7603, verdict 1, 10010 ms
substep 220: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37564, residual    27, fill_all drift -131072, max |face|   7031, verdict 1, 10494 ms
substep 230: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37138, residual    62, fill_all drift -131072, max |face|   6998, verdict 1, 10979 ms
substep 240: steam rows     3 (first: vy -70397, blended -70397, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37232, residual    36, fill_all drift -131072, max |face|   7456, verdict 1, 11463 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 3 (substep 158), 1 of 1 escaped, mercury row 4 -> max 14 (substep 149), max |p| over the run 50951, max residual 913, fill_all drift -131072, substeps run 240, skipped 0, 11463 ms
GATE steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40: PASS (min row 3 at substep 158)
GATE mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40: PASS (max row 14 at substep 149)
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy  -8911, blended  -5637, escaped 0), mercury rows   4-5 (first: vy  26116, blended  26116), max |p| 179589, residual  7154, fill_all drift 0, max |face|  25738, verdict 1, 482 ms
substep  20: steam rows 11-12 (first: vy -243687, blended -240413, escaped 0), mercury rows   4-5 (first: vy  16876, blended  16876), max |p|  97897, residual  4886, fill_all drift 0, max |face|  44899, verdict 1, 958 ms
substep  30: steam rows  8-11 (first: vy -110542, blended -107268, escaped 0), mercury rows   4-5 (first: vy  34843, blended  34843), max |p|  24244, residual  2704, fill_all drift 0, max |face|  46643, verdict 1, 1437 ms
substep  40: steam rows   6-9 (first: vy -112690, blended -109416, escaped 0), mercury rows   5-6 (first: vy  35385, blended  35385), max |p|  76210, residual  3333, fill_all drift 0, max |face|  32254, verdict 1, 1918 ms
substep  50: steam rows   5-8 (first: vy -86517, blended -83243, escaped 0), mercury rows   5-7 (first: vy  46597, blended  46597), max |p|  44049, residual  1274, fill_all drift 0, max |face|  31847, verdict 1, 2406 ms
substep  60: steam rows   3-7 (first: vy -91042, blended -87768, escaped 0), mercury rows   6-8 (first: vy  39627, blended  39627), max |p|  40523, residual   555, fill_all drift 0, max |face|  23089, verdict 1, 2898 ms
substep  70: steam rows   3-6 (first: vy -72547, blended -69273, escaped 0), mercury rows   6-9 (first: vy  40793, blended  40793), max |p|  41462, residual   486, fill_all drift 0, max |face|  26068, verdict 1, 3391 ms
substep  80: steam rows   2-6 (first: vy -72945, blended -69671, escaped 2), mercury rows  7-10 (first: vy  40526, blended  40526), max |p|  45593, residual   525, fill_all drift -262144, max |face|  23440, verdict 1, 3884 ms
substep  90: steam rows   2-5 (first: vy -69965, blended -69965, escaped 6), mercury rows  7-11 (first: vy  49930, blended  46897), max |p|  35287, residual   487, fill_all drift -786432, max |face|  31254, verdict 1, 4380 ms
substep 100: steam rows   2-4 (first: vy -69965, blended -69965, escaped 6), mercury rows  8-12 (first: vy  50425, blended  50425), max |p|  53693, residual  1735, fill_all drift -786432, max |face|  31043, verdict 1, 4875 ms
substep 110: steam rows   2-3 (first: vy -69965, blended -69965, escaped 6), mercury rows  9-12 (first: vy  48660, blended  48660), max |p|  34223, residual  1222, fill_all drift -786432, max |face|  31198, verdict 1, 5369 ms
substep 120: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows  9-13 (first: vy  46790, blended  43757), max |p|  41071, residual  1580, fill_all drift -1048576, max |face|  26182, verdict 1, 5861 ms
substep 130: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows 10-14 (first: vy  44226, blended  44226), max |p|  45603, residual   504, fill_all drift -1048576, max |face|  25332, verdict 1, 6354 ms
substep 140: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows 10-14 (first: vy  39515, blended  36482), max |p|  48999, residual   680, fill_all drift -1048576, max |face|  21332, verdict 1, 6852 ms
substep 150: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows 11-14 (first: vy  51163, blended  51163), max |p|  45505, residual   693, fill_all drift -1048576, max |face|  25206, verdict 1, 7350 ms
substep 160: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows 12-14 (first: vy  42039, blended  39006), max |p|  37101, residual   870, fill_all drift -1048576, max |face|  42767, verdict 1, 7849 ms
substep 170: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows 12-14 (first: vy  43573, blended  43573), max |p|  42158, residual   575, fill_all drift -1048576, max |face|  24073, verdict 1, 8352 ms
substep 180: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows 13-14 (first: vy  45756, blended  42723), max |p|  48758, residual  1146, fill_all drift -1048576, max |face|  22595, verdict 1, 8852 ms
substep 190: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows 13-14 (first: vy  45740, blended  42707), max |p|  46513, residual  2079, fill_all drift -1048576, max |face|  22881, verdict 1, 9355 ms
substep 200: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows    14 (first: vy  19880, blended  19880), max |p|  38663, residual   301, fill_all drift -1048576, max |face|  14848, verdict 1, 9859 ms
substep 210: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows    14 (first: vy  13175, blended  13175), max |p|  39207, residual  1017, fill_all drift -1048576, max |face|   9760, verdict 1, 10364 ms
substep 220: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows    14 (first: vy  11714, blended  11714), max |p|  49330, residual  3649, fill_all drift -1048576, max |face|   8576, verdict 1, 10867 ms
substep 230: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows    14 (first: vy   7874, blended   7874), max |p|  54263, residual   868, fill_all drift -1048576, max |face|   7448, verdict 1, 11372 ms
substep 240: steam rows     2 (first: vy -69965, blended -69965, escaped 8), mercury rows    14 (first: vy   5100, blended   5100), max |p|  43243, residual  1280, fill_all drift -1048576, max |face|   6752, verdict 1, 11878 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 71), 8 of 8 escaped, mercury row 4 -> max 14 (substep 124), max |p| over the run 277903, max residual 8191408, fill_all drift -1048576, substeps run 240, skipped 0, 11878 ms
ungated: steam reached row 4 yes, mercury reached row 14 yes
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 48 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 48 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  164 from p = 0: rests at substep 47, max |face| 13, max |p| 35959, residual 7, displaced 1176 particles (farthest 1922 quanta), cells over/under full 0/0, 2269 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 31, max |p| 35861, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 1974 ms
REST_SPEED_Q  655 from p = 0: rests at substep 31, max |face| 26, max |p| 36192, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 1500 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 1397 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 1293 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6602 (hand-set   6552, over by 50), v above -24, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -24, fill_all 1048576
  row  7: p  13198 (hand-set  13104, over by 94), v above -20, fill_all 1048576
  row  8: p  16491 (hand-set  16380, over by 111), v above -17, fill_all 1048576
  row  9: p  19781 (hand-set  19656, over by 125), v above -14, fill_all 1048576
  row 10: p  23068 (hand-set  22932, over by 136), v above -11, fill_all 1048576
  row 11: p  26352 (hand-set  26208, over by 144), v above -8, fill_all 1048576
  row 12: p  29634 (hand-set  29484, over by 150), v above -6, fill_all 1048576
  row 13: p  32914 (hand-set  32760, over by 154), v above -4, fill_all 1048576
  row 14: p  36192 (hand-set  36036, over by 156), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1144 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39485, residual 29, max |face| 5197, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38617, residual 64, max |face| 5718, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37667, residual 66, max |face| 5987, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36769, residual 79, max |face| 6049, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36087, residual 117, max |face| 5109, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35676, residual 53, max |face| 4929, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35574, residual 7, max |face| 4769, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35560, residual 96, max |face| 5519, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35874, residual 100, max |face| 5236, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35902, residual 161, max |face| 5173, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1151 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 356, max |face| 17720, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40979, residual 468, max |face| 13872, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33816, residual 993, max |face| 16430, verdict 1
  substep 10:  7 particles, fill_all 917504, max |p| 32114, residual 515, max |face| 14147, verdict 1
  substep 12:  7 particles, fill_all 917504, max |p| 36584, residual 422, max |face| 13537, verdict 1
  substep 14:  9 particles, fill_all 1048576, max |p| 35361, residual 513, max |face| 13704, verdict 1
  substep 16:  9 particles, fill_all 1179648, max |p| 31868, residual 583, max |face| 5436, verdict 1
  substep 18:  8 particles, fill_all 1048576, max |p| 31245, residual 419, max |face| 5064, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 35181, residual 456, max |face| 6375, verdict 1
  substep 22:  8 particles, fill_all 1179648, max |p| 37879, residual 304, max |face| 5684, verdict 1
  substep 24:  8 particles, fill_all 917504, max |p| 39002, residual 488, max |face| 6939, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 7, 8 at substep 24, 1156 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 8] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps (stage 13 selecting through `LiqG2p.blends` in both) | PASS | hashes equal (2914396816773366233) |
| (a) steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | min row 3 at substep 158 (row 4 at 150 as before; converted in row 3 at 158, where under R24 it converted in row 2 at 170) |
| (a) mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | max row 14 at substep 149 (unchanged) |
| (b) pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p | PASS | 1 substep (unchanged; the cold start 47, 41, 31, 29, 27 across the candidates, unchanged) |
| (c) overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32_768 | PASS | substep 20 (unchanged) |

What moved: only the tracer scene's replay (the waters the tracers' passage throws into
the `AIR` cells over the surface row are carried where they fell instead of falling back),
so the steam converts in row 3 at 158 rather than in row 2 at 170, the RESULT line's max
|p| and residual are the same (50_951, 913) and the mercury's run is the same to the
substep; the design-10 whole-cell variant converts all eight steam particles by substep 71
and lands the mercury cell at 124 (121 before). Sections (b) and (c) are the first run's
to the quantum: no particle of a calm pool, or of the overfilled pool, enters an `AIR`
cell. The unit pins moved accordingly (`twin_bubble_rises` to 677559548596672284,
`twin_mercury_sinks` to -5181342446152055649, every fact held) and the pool pins did not.

## Probe 2b rerun under R25 (settle_probe.gd, plan Task 9d, 2026-11-09)

The three scenes of probe 2b at the constants in force (`REST_SPEED_Q` 655, the water's
viscosity x1, `DENSITY_STIFFNESS_Q` 32_768), the probe unchanged (`-- scenes`, about
75 s under `-d`; no WARNING, no SCRIPT ERROR, no assert; the sweep was not rerun, the
question being the constants in force).

Command:

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/settle_probe.gd -- scenes < /dev/null
```

### Output

```
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part scenes ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell, the hand-set hydrostatic p; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1, FLIP 19/20, VISC_RATE_DEN 12; water viscosity_q 314572, mercury 157286
scenes: A one water particle of 131072 at rest at (8.50, 1.50) falling in; B the spigot at that point aimed (0, 65536) at rate_q 524288 for 1 tick, then off; C a mercury particle of 131072 in the first slot of cell (8, 4); REST_WINDOW 600, RUN_LIMIT 1200, SWEEP_LIMIT 600, PRINT_EVERY 20, the skip on
--- check: TwinProbeSolver with the probe's table at x1 against LiquidTwinSolver, 20 substeps of A ---
base hash 4005508189369602743 in 937 ms, probe hash 4005508189369602743 in 939 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver with the x1 table matches LiquidTwinSolver over 20 substeps of A: PASS (hashes equal)
--- A, the splash: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 0, max |v| 0, max |vel| 65520, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 0), max |p| 36036, residual 0, verdict 1, skipped 0, 939 ms
substep   40: max |u| 2524, max |v| 2542, max |vel| 36671, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36119, residual 14, verdict 1, skipped 0, 1880 ms
substep   60: max |u| 1418, max |v| 1478, max |vel| 9432, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 1, under 2), max |p| 36205, residual 5, verdict 1, skipped 0, 2841 ms
substep   80: max |u| 948, max |v| 1560, max |vel| 3856, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36176, residual 4, verdict 1, skipped 0, 3783 ms
substep  100: max |u| 54, max |v| 181, max |vel| 1147, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 0), max |p| 36034, residual 8, verdict 1, skipped 0, 4721 ms
substep  109: max |u| 7, max |v| 13, max |vel| 0, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 0), max |p| 36031, residual 7, verdict 0, skipped 0, 5146 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]
rest at substep 109 (hash 1163409191927975527): the next tick skipped 12 of 12 substeps; with the skip off the tick after holds the hash yes and every velocity 0 yes
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]
bottom row 14 p per column 1 to 14 [36030, 36031, 36031, 36030, 36027, 36026, 36025, 36023, 36024, 36025, 36025, 36025, 36025, 36024] (hand-set 36036)
GATE A, the splash rests within 600 substeps at the constants in force: PASS (substep 109, the fixed point held over a skip-off tick: yes)
--- B, the short pour: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 7698, max |v| 20285, max |vel| 111400, above row 4: 12, in AIR cells 12, FLUID cells 154 (over 0, under 0), max |p| 36696, residual 40, verdict 1, skipped 0, 940 ms
substep   40: max |u| 8468, max |v| 25640, max |vel| 61078, above row 4: 11, in AIR cells 11, FLUID cells 154 (over 5, under 6), max |p| 37549, residual 14, verdict 1, skipped 0, 1894 ms
substep   60: max |u| 7039, max |v| 5920, max |vel| 27372, above row 4: 16, in AIR cells 13, FLUID cells 154 (over 4, under 9), max |p| 35751, residual 70, verdict 1, skipped 0, 2848 ms
substep   80: max |u| 2461, max |v| 5446, max |vel| 9547, above row 4: 16, in AIR cells 16, FLUID cells 154 (over 7, under 12), max |p| 37945, residual 112, verdict 1, skipped 0, 3803 ms
substep  100: max |u| 3796, max |v| 4508, max |vel| 20165, above row 4: 16, in AIR cells 12, FLUID cells 155 (over 2, under 13), max |p| 36474, residual 33, verdict 1, skipped 0, 4762 ms
substep  120: max |u| 4972, max |v| 5005, max |vel| 21404, above row 4: 21, in AIR cells 10, FLUID cells 157 (over 4, under 20), max |p| 36712, residual 10, verdict 1, skipped 0, 5725 ms
substep  140: max |u| 3604, max |v| 4656, max |vel| 15855, above row 4: 23, in AIR cells 15, FLUID cells 156 (over 3, under 17), max |p| 36190, residual 54, verdict 1, skipped 0, 6687 ms
substep  160: max |u| 2393, max |v| 3035, max |vel| 13854, above row 4: 19, in AIR cells 15, FLUID cells 155 (over 4, under 16), max |p| 36297, residual 70, verdict 1, skipped 0, 7646 ms
substep  180: max |u| 2287, max |v| 3998, max |vel| 5913, above row 4: 20, in AIR cells 11, FLUID cells 156 (over 2, under 15), max |p| 36133, residual 54, verdict 1, skipped 0, 8602 ms
substep  200: max |u| 705, max |v| 877, max |vel| 4622, above row 4: 20, in AIR cells 20, FLUID cells 154 (over 0, under 11), max |p| 36122, residual 42, verdict 1, skipped 0, 9558 ms
substep  220: max |u| 153, max |v| 181, max |vel| 1444, above row 4: 20, in AIR cells 20, FLUID cells 154 (over 0, under 10), max |p| 36032, residual 7, verdict 1, skipped 0, 10511 ms
substep  233: max |u| 4, max |v| 11, max |vel| 0, above row 4: 20, in AIR cells 20, FLUID cells 154 (over 0, under 10), max |p| 36032, residual 7, verdict 0, skipped 0, 11129 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 83, 100, 100, 100, 100, 100, 100], particles above it [0, 2, 2, 0, 1, 3, 2, 0, 2, 2, 2, 0, 2, 2]
rest at substep 233 (hash 7670370659633578351): the next tick skipped 12 of 12 substeps; with the skip off the tick after holds the hash yes and every velocity 0 yes
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 83, 100, 100, 100, 100, 100, 100], particles above it [0, 2, 2, 0, 1, 3, 2, 0, 2, 2, 2, 0, 2, 2]
bottom row 14 p per column 1 to 14 [36032, 36031, 36029, 36027, 36025, 36025, 36024, 36022, 36022, 36021, 36020, 36019, 36017, 36017] (hand-set 36036)
GATE B, the short pour rests within 600 substeps at the constants in force: PASS (substep 233, the fixed point held over a skip-off tick: yes)
--- C, the sink: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 1911, max |v| 7676, max |vel| 44376, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 0, under 0), max |p| 36846, residual 10, verdict 1, skipped 0, mercury row 4 vy 44376, its cell 8 particles rho 2686976, supported false, landed at -1, support flips since 0, 955 ms
substep   40: max |u| 2108, max |v| 3398, max |vel| 50545, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 3, under 3), max |p| 37027, residual 37, verdict 1, skipped 0, mercury row 6 vy 50545, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 1910 ms
substep   60: max |u| 1592, max |v| 2908, max |vel| 53535, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 3, under 6), max |p| 36877, residual 42, verdict 1, skipped 0, mercury row 7 vy 53535, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 2863 ms
substep   80: max |u| 1354, max |v| 3601, max |vel| 55177, above row 4: 5, in AIR cells 5, FLUID cells 154 (over 3, under 7), max |p| 37178, residual 15, verdict 1, skipped 0, mercury row 8 vy 55177, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 3818 ms
substep  100: max |u| 1620, max |v| 2318, max |vel| 52729, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 2, under 8), max |p| 37166, residual 49, verdict 1, skipped 0, mercury row 10 vy 52729, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 4773 ms
substep  120: max |u| 1333, max |v| 2869, max |vel| 53635, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 2, under 7), max |p| 37875, residual 7, verdict 1, skipped 0, mercury row 11 vy 53635, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 5727 ms
substep  140: max |u| 1450, max |v| 3250, max |vel| 53972, above row 4: 5, in AIR cells 5, FLUID cells 154 (over 4, under 8), max |p| 37305, residual 112, verdict 1, skipped 0, mercury row 12 vy 53972, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 6684 ms
substep  160: max |u| 5358, max |v| 10882, max |vel| 43158, above row 4: 8, in AIR cells 5, FLUID cells 155 (over 5, under 12), max |p| 37945, residual 27, verdict 1, skipped 0, mercury row 14 vy 43158, its cell 9 particles rho 1048576, supported true, landed at 157, support flips since 0, 7644 ms
substep  180: max |u| 2367, max |v| 3495, max |vel| 15281, above row 4: 11, in AIR cells 6, FLUID cells 155 (over 5, under 14), max |p| 37077, residual 137, verdict 1, skipped 0, mercury row 14 vy 15281, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 8604 ms
substep  200: max |u| 3064, max |v| 3761, max |vel| 7860, above row 4: 15, in AIR cells 11, FLUID cells 155 (over 6, under 20), max |p| 36762, residual 45, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 9566 ms
substep  220: max |u| 3535, max |v| 3219, max |vel| 15275, above row 4: 21, in AIR cells 9, FLUID cells 156 (over 4, under 22), max |p| 37207, residual 31, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 10526 ms
substep  240: max |u| 4601, max |v| 4641, max |vel| 7488, above row 4: 25, in AIR cells 6, FLUID cells 158 (over 2, under 23), max |p| 36296, residual 77, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 11491 ms
substep  260: max |u| 4369, max |v| 9691, max |vel| 13109, above row 4: 23, in AIR cells 13, FLUID cells 156 (over 3, under 20), max |p| 36548, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 12454 ms
substep  280: max |u| 3562, max |v| 4094, max |vel| 20935, above row 4: 22, in AIR cells 12, FLUID cells 156 (over 0, under 22), max |p| 36173, residual 49, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 13416 ms
substep  300: max |u| 5105, max |v| 4079, max |vel| 17161, above row 4: 26, in AIR cells 9, FLUID cells 158 (over 2, under 29), max |p| 36691, residual 11, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 14373 ms
substep  320: max |u| 2309, max |v| 3409, max |vel| 25597, above row 4: 25, in AIR cells 12, FLUID cells 157 (over 0, under 25), max |p| 36201, residual 18, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 15329 ms
substep  340: max |u| 3693, max |v| 5691, max |vel| 15144, above row 4: 22, in AIR cells 18, FLUID cells 155 (over 2, under 20), max |p| 36390, residual 29, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 16291 ms
substep  360: max |u| 2919, max |v| 3012, max |vel| 6795, above row 4: 17, in AIR cells 13, FLUID cells 155 (over 3, under 19), max |p| 36113, residual 66, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 17249 ms
substep  380: max |u| 1881, max |v| 2756, max |vel| 5993, above row 4: 19, in AIR cells 15, FLUID cells 155 (over 2, under 19), max |p| 36145, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 18201 ms
substep  400: max |u| 1513, max |v| 2542, max |vel| 21125, above row 4: 19, in AIR cells 19, FLUID cells 154 (over 0, under 16), max |p| 36146, residual 9, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 19123 ms
substep  420: max |u| 1444, max |v| 2451, max |vel| 6084, above row 4: 22, in AIR cells 18, FLUID cells 155 (over 2, under 22), max |p| 36549, residual 10, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 20043 ms
substep  440: max |u| 1285, max |v| 1174, max |vel| 7894, above row 4: 22, in AIR cells 17, FLUID cells 155 (over 1, under 19), max |p| 36103, residual 23, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 20964 ms
substep  460: max |u| 961, max |v| 2299, max |vel| 8588, above row 4: 19, in AIR cells 15, FLUID cells 155 (over 3, under 20), max |p| 36275, residual 34, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 21885 ms
substep  480: max |u| 1097, max |v| 1733, max |vel| 13104, above row 4: 22, in AIR cells 17, FLUID cells 155 (over 1, under 24), max |p| 36281, residual 10, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 22804 ms
substep  500: max |u| 1684, max |v| 2934, max |vel| 9455, above row 4: 26, in AIR cells 17, FLUID cells 156 (over 1, under 21), max |p| 36241, residual 16, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 23724 ms
substep  520: max |u| 2112, max |v| 3664, max |vel| 11918, above row 4: 27, in AIR cells 19, FLUID cells 156 (over 0, under 24), max |p| 36282, residual 39, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 24643 ms
substep  540: max |u| 1424, max |v| 3054, max |vel| 19019, above row 4: 25, in AIR cells 17, FLUID cells 156 (over 0, under 21), max |p| 36241, residual 44, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 25563 ms
substep  560: max |u| 1668, max |v| 2068, max |vel| 7756, above row 4: 22, in AIR cells 22, FLUID cells 154 (over 2, under 20), max |p| 36415, residual 37, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 26485 ms
substep  580: max |u| 1534, max |v| 2718, max |vel| 6472, above row 4: 26, in AIR cells 14, FLUID cells 157 (over 0, under 24), max |p| 36188, residual 13, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 27413 ms
substep  600: max |u| 2493, max |v| 3898, max |vel| 10218, above row 4: 29, in AIR cells 18, FLUID cells 157 (over 0, under 25), max |p| 36328, residual 27, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 28340 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 3, 4, 4, 4, 4, 4, 3, 4, 3], its fill in percent [100, 100, 100, 100, 100, 50, 100, 100, 100, 87, 62, 50, 75, 50], particles above it [0, 2, 1, 1, 2, 0, 2, 1, 3, 1, 2, 0, 3, 0]
substep  620: max |u| 1698, max |v| 2681, max |vel| 10952, above row 4: 23, in AIR cells 14, FLUID cells 156 (over 2, under 23), max |p| 36330, residual 22, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 29268 ms
substep  640: max |u| 1874, max |v| 2745, max |vel| 8302, above row 4: 24, in AIR cells 14, FLUID cells 156 (over 2, under 20), max |p| 36139, residual 25, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 30194 ms
substep  660: max |u| 2044, max |v| 2769, max |vel| 13664, above row 4: 20, in AIR cells 17, FLUID cells 155 (over 1, under 20), max |p| 36351, residual 20, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 31119 ms
substep  680: max |u| 631, max |v| 1239, max |vel| 8621, above row 4: 20, in AIR cells 20, FLUID cells 154 (over 0, under 19), max |p| 36178, residual 44, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 32045 ms
substep  700: max |u| 1492, max |v| 3010, max |vel| 5300, above row 4: 18, in AIR cells 14, FLUID cells 155 (over 2, under 18), max |p| 36165, residual 11, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 32966 ms
substep  720: max |u| 1547, max |v| 1256, max |vel| 5389, above row 4: 23, in AIR cells 18, FLUID cells 155 (over 0, under 19), max |p| 36322, residual 88, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 33885 ms
substep  740: max |u| 3137, max |v| 6784, max |vel| 6197, above row 4: 20, in AIR cells 13, FLUID cells 156 (over 0, under 20), max |p| 36440, residual 20, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 34807 ms
substep  760: max |u| 3295, max |v| 5828, max |vel| 7277, above row 4: 22, in AIR cells 10, FLUID cells 157 (over 0, under 24), max |p| 36231, residual 25, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 35727 ms
substep  780: max |u| 1180, max |v| 1206, max |vel| 4679, above row 4: 27, in AIR cells 17, FLUID cells 156 (over 0, under 23), max |p| 36250, residual 42, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 36652 ms
substep  800: max |u| 1002, max |v| 1527, max |vel| 11912, above row 4: 22, in AIR cells 18, FLUID cells 155 (over 1, under 20), max |p| 36249, residual 18, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 37596 ms
substep  820: max |u| 1247, max |v| 2990, max |vel| 9543, above row 4: 25, in AIR cells 16, FLUID cells 156 (over 2, under 21), max |p| 36300, residual 19, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 38538 ms
substep  840: max |u| 1585, max |v| 3465, max |vel| 17959, above row 4: 28, in AIR cells 20, FLUID cells 156 (over 2, under 22), max |p| 36486, residual 10, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 39467 ms
substep  860: max |u| 1472, max |v| 2665, max |vel| 10025, above row 4: 30, in AIR cells 16, FLUID cells 157 (over 2, under 25), max |p| 36431, residual 17, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 40401 ms
substep  880: max |u| 2211, max |v| 4067, max |vel| 10416, above row 4: 29, in AIR cells 16, FLUID cells 157 (over 1, under 25), max |p| 36399, residual 36, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 41332 ms
substep  900: max |u| 2101, max |v| 2649, max |vel| 13928, above row 4: 32, in AIR cells 19, FLUID cells 157 (over 2, under 25), max |p| 36579, residual 18, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 42262 ms
substep  920: max |u| 2196, max |v| 2735, max |vel| 13205, above row 4: 28, in AIR cells 15, FLUID cells 157 (over 0, under 24), max |p| 36315, residual 62, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 43195 ms
substep  940: max |u| 2075, max |v| 2336, max |vel| 17926, above row 4: 34, in AIR cells 14, FLUID cells 158 (over 2, under 27), max |p| 36774, residual 8, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 44128 ms
substep  960: max |u| 3660, max |v| 3228, max |vel| 6953, above row 4: 39, in AIR cells 6, FLUID cells 162 (over 2, under 34), max |p| 37042, residual 31, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 45063 ms
substep  980: max |u| 3213, max |v| 2439, max |vel| 22443, above row 4: 29, in AIR cells 16, FLUID cells 157 (over 3, under 26), max |p| 36499, residual 45, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 45997 ms
substep 1000: max |u| 2216, max |v| 2476, max |vel| 10869, above row 4: 28, in AIR cells 23, FLUID cells 155 (over 2, under 22), max |p| 36550, residual 42, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 46925 ms
substep 1020: max |u| 2817, max |v| 4360, max |vel| 8788, above row 4: 31, in AIR cells 14, FLUID cells 158 (over 2, under 27), max |p| 36612, residual 67, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 47862 ms
substep 1040: max |u| 1549, max |v| 2036, max |vel| 19146, above row 4: 24, in AIR cells 20, FLUID cells 155 (over 0, under 22), max |p| 36456, residual 25, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 48811 ms
substep 1060: max |u| 1426, max |v| 3702, max |vel| 6514, above row 4: 23, in AIR cells 15, FLUID cells 156 (over 2, under 21), max |p| 36228, residual 45, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 49753 ms
substep 1080: max |u| 1944, max |v| 2567, max |vel| 8661, above row 4: 20, in AIR cells 16, FLUID cells 155 (over 3, under 20), max |p| 36266, residual 39, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 50684 ms
substep 1100: max |u| 1188, max |v| 2290, max |vel| 6552, above row 4: 21, in AIR cells 13, FLUID cells 156 (over 0, under 22), max |p| 36189, residual 29, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 51607 ms
substep 1120: max |u| 3064, max |v| 4500, max |vel| 4358, above row 4: 24, in AIR cells 17, FLUID cells 156 (over 0, under 22), max |p| 36294, residual 75, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 52528 ms
substep 1140: max |u| 2109, max |v| 3293, max |vel| 7351, above row 4: 22, in AIR cells 18, FLUID cells 155 (over 1, under 22), max |p| 36313, residual 31, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 53473 ms
substep 1160: max |u| 1162, max |v| 2471, max |vel| 10369, above row 4: 23, in AIR cells 19, FLUID cells 155 (over 2, under 18), max |p| 36203, residual 17, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 54416 ms
substep 1180: max |u| 1382, max |v| 2344, max |vel| 5052, above row 4: 21, in AIR cells 17, FLUID cells 155 (over 2, under 19), max |p| 36153, residual 44, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 55344 ms
substep 1200: max |u| 459, max |v| 727, max |vel| 8866, above row 4: 23, in AIR cells 19, FLUID cells 155 (over 0, under 19), max |p| 36071, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 56267 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 3, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 87, 100, 100, 100, 50, 100, 100, 100, 100, 100, 100], particles above it [1, 2, 3, 1, 1, 0, 2, 0, 1, 1, 1, 3, 1, 2]
bottom row 14 p per column 1 to 14 [36024, 36026, 36028, 36030, 36032, 36037, 36042, 36046, 36052, 36058, 36063, 36067, 36070, 36071] (hand-set 36036)
centre column 8, rows 1 to 14 (type, fill percent, p against the hand-set p, v face above, particles):
  row  1: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  2: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  3: FLUID fill  50%, p   -129 (hand-set      0, over by  -129), v above    629, 4 particles
  row  4: FLUID fill  75%, p   3422 (hand-set   3276, over by   146), v above    727, 6 particles
  row  5: FLUID fill  87%, p   6598 (hand-set   6552, over by    46), v above    216, 7 particles
  row  6: FLUID fill  87%, p   9822 (hand-set   9828, over by    -6), v above     52, 7 particles
  row  7: FLUID fill 100%, p  13084 (hand-set  13104, over by   -20), v above     14, 8 particles
  row  8: FLUID fill 100%, p  16358 (hand-set  16380, over by   -22), v above      2, 8 particles
  row  9: FLUID fill 100%, p  19638 (hand-set  19656, over by   -18), v above     -4, 8 particles
  row 10: FLUID fill  87%, p  22923 (hand-set  22932, over by    -9), v above     -9, 7 particles
  row 11: FLUID fill 100%, p  26208 (hand-set  26208, over by     0), v above     -9, 8 particles
  row 12: FLUID fill 100%, p  29490 (hand-set  29484, over by     6), v above     -6, 8 particles
  row 13: FLUID fill 100%, p  32769 (hand-set  32760, over by     9), v above     -3, 8 particles
  row 14: FLUID fill 100%, p  36046 (hand-set  36036, over by    10), v above     -1, 8 particles
trace of 20 substeps from substep 1200: the highest particle 81 (row 3) and the fastest 57 (|vy| 8866):
  substep 1201 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom     11, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 0, in AIR 17
  substep 1201 fastest: from cell ( 8,  4) FLUID fill  75% faces top    679 bottom    202, vy   8866 -> blended   8252 ->   8252, vx   -387 ->   -432, y 4.04 -> 4.05 | cells over 0, in AIR 17
  substep 1202 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom      8, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 0, in AIR 17
  substep 1202 fastest: from cell ( 8,  4) FLUID fill  75% faces top    698 bottom    232, vy   8252 -> blended   7622 ->   7622, vx   -432 ->   -459, y 4.05 -> 4.06 | cells over 0, in AIR 17
  substep 1203 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom      2, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 1, in AIR 17
  substep 1203 fastest: from cell ( 8,  4) FLUID fill  75% faces top    613 bottom    186, vy   7622 -> blended   7081 ->   7081, vx   -459 ->   -458, y 4.06 -> 4.07 | cells over 1, in AIR 17
  substep 1204 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom     -7, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 1, in AIR 18
  substep 1204 fastest: from cell ( 8,  4) FLUID fill  75% faces top    700 bottom    243, vy   7081 -> blended   6703 ->   6703, vx   -458 ->   -390, y 4.07 -> 4.08 | cells over 1, in AIR 18
  substep 1205 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom    -13, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 1, in AIR 18
  substep 1205 fastest: from cell ( 8,  4) FLUID fill  75% faces top    798 bottom    288, vy   6703 -> blended   6396 ->   6396, vx   -390 ->   -268, y 4.08 -> 4.09 | cells over 1, in AIR 18
  substep 1206 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -299, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 1, in AIR 18
  substep 1206 fastest: from cell ( 8,  4) FLUID fill  62% faces top    536 bottom    211, vy   6396 -> blended   5904 ->   5904, vx   -268 ->   -352, y 4.09 -> 4.10 | cells over 1, in AIR 18
  substep 1207 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom     46, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 1, in AIR 17
  substep 1207 fastest: from cell ( 8,  4) FLUID fill  62% faces top    585 bottom    139, vy   5904 -> blended   5728 ->   5728, vx   -352 ->   -167, y 4.10 -> 4.10 | cells over 1, in AIR 17
  substep 1208 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom    -44, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 2, in AIR 19
  substep 1208 fastest: from cell ( 8,  4) FLUID fill  62% faces top    568 bottom    125, vy   5728 -> blended   5513 ->   5513, vx   -167 ->    -57, y 4.10 -> 4.11 | cells over 2, in AIR 19
  substep 1209 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom    -47, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 1, in AIR 20
  substep 1209 fastest: from cell ( 8,  4) FLUID fill  62% faces top    590 bottom    129, vy   5513 -> blended   5326 ->   5326, vx    -57 ->      8, y 4.11 -> 4.12 | cells over 1, in AIR 20
  substep 1210 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom    -48, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 0, in AIR 17
  substep 1210 fastest: from cell ( 8,  4) FLUID fill  62% faces top    643 bottom    157, vy   5326 -> blended   5180 ->   5180, vx      8 ->     28, y 4.12 -> 4.13 | cells over 0, in AIR 17
  substep 1211 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom    -39, vy      0 -> in the air   ->      0, vx      0 ->      0, y 3.88 -> 3.88 | cells over 0, in AIR 16
  substep 1211 fastest: from cell ( 8,  4) FLUID fill  62% faces top    671 bottom    161, vy   5180 -> blended   5032 ->   5032, vx     28 ->     64, y 4.13 -> 4.13 | cells over 0, in AIR 16
  substep 1212 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -712, vy      0 -> in the air   ->   -948, vx      0 ->    373, y 3.88 -> 3.88 | cells over 2, in AIR 21
  substep 1212 fastest: from cell ( 8,  4) FLUID fill  62% faces top    374 bottom    103, vy   5032 -> blended   4591 ->   4591, vx     64 ->    122, y 4.13 -> 4.14 | cells over 2, in AIR 21
  substep 1213 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -347, vy   -948 -> in the air   ->   -732, vx    373 ->    313, y 3.88 -> 3.88 | cells over 0, in AIR 20
  substep 1213 fastest: from cell ( 8,  4) FLUID fill  62% faces top    603 bottom     84, vy   4591 -> blended   4560 ->   4560, vx    122 ->     68, y 4.14 -> 4.14 | cells over 0, in AIR 20
  substep 1214 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -229, vy   -732 -> in the air   ->   -830, vx    313 ->    351, y 3.88 -> 3.88 | cells over 0, in AIR 24
  substep 1214 fastest: from cell ( 8,  4) FLUID fill  62% faces top    412 bottom    104, vy   4560 -> blended   4205 ->   4205, vx     68 ->     48, y 4.14 -> 4.15 | cells over 0, in AIR 24
  substep 1215 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -223, vy   -830 -> in the air   ->   -866, vx    351 ->    358, y 3.88 -> 3.88 | cells over 0, in AIR 21
  substep 1215 fastest: from cell ( 8,  4) FLUID fill  75% faces top    968 bottom    284, vy   4205 -> blended   3631 ->   3631, vx     48 ->     69, y 4.15 -> 4.15 | cells over 0, in AIR 21
  substep 1216 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -265, vy   -866 -> in the air   ->   -932, vx    358 ->    379, y 3.88 -> 3.88 | cells over 0, in AIR 21
  substep 1216 fastest: from cell ( 8,  4) FLUID fill  75% faces top   1084 bottom    323, vy   3631 -> blended   2929 ->   2929, vx     69 ->    108, y 4.15 -> 4.16 | cells over 0, in AIR 21
  substep 1217 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -482, vy   -932 -> in the air   ->  -1237, vx    379 ->    481, y 3.88 -> 3.88 | cells over 1, in AIR 22
  substep 1217 fastest: from cell ( 8,  4) FLUID fill  75% faces top   1088 bottom    325, vy   2929 -> blended   2037 ->   2037, vx    108 ->    -11, y 4.16 -> 4.16 | cells over 1, in AIR 22
  substep 1218 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -182, vy  -1237 -> in the air   ->  -1016, vx    481 ->    375, y 3.88 -> 3.88 | cells over 0, in AIR 21
  substep 1218 fastest: from cell ( 8,  4) FLUID fill  87% faces top   1472 bottom    343, vy   2037 -> blended   1574 ->   1574, vx    -11 ->    138, y 4.16 -> 4.16 | cells over 0, in AIR 21
  substep 1219 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -167, vy  -1016 -> in the air   ->   -872, vx    375 ->    320, y 3.88 -> 3.88 | cells over 0, in AIR 20
  substep 1219 fastest: from cell ( 8,  4) FLUID fill 100% faces top   1541 bottom    397, vy   1574 -> blended   1043 ->   1043, vx    138 ->    183, y 4.16 -> 4.16 | cells over 0, in AIR 20
  substep 1220 highest: from cell (12,  3) AIR   fill  37% faces top      0 bottom   -179, vy   -872 -> in the air   ->   -794, vx    320 ->    288, y 3.88 -> 3.87 | cells over 1, in AIR 25
  substep 1220 fastest: from cell ( 8,  4) FLUID fill  87% faces top   1281 bottom    328, vy   1043 -> blended    523 ->      0, vx    183 ->      0, y 4.16 -> 4.16 | cells over 1, in AIR 25
GATE C, the sink rests within 600 substeps at the constants in force: FAIL (no rest within 1200 substeps; at 600: max |u| 2493, max |v| 3898, max |vel| 10218, above row 4: 29, in AIR cells 18, FLUID cells 157 (over 0, under 25), max |p| 36328, residual 27, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0; at 1200: max |u| 459, max |v| 727, max |vel| 8866, above row 4: 23, in AIR cells 19, FLUID cells 155 (over 0, under 19), max |p| 36071, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0)
the gated scenes took 74683 ms of wall time
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver with the x1 table matches LiquidTwinSolver over 20 substeps of A | PASS | hashes equal (4005508189369602743) |
| A, the splash rests within 600 substeps at the constants in force | PASS | substep 109 (0.9 s; no rest within 1200 before R25); the next tick skipped 12 of 12, the skip-off tick after holds the hash 1163409191927975527 with every velocity 0 |
| B, the short pour rests within 600 substeps at the constants in force | PASS | substep 233 (1.9 s; no rest within 1200 before R25); the next tick skipped 12 of 12, the skip-off tick holds the hash 7670370659633578351 with every velocity 0 |
| C, the sink rests within 600 substeps at the constants in force | FAIL | no rest within 1200; at 600: max \|u\| 2493, max \|v\| 3898, max \|vel\| 10_218, 29 particles above row 4 and 18 in AIR cells, 157 FLUID cells (0 over, 25 under), residual 27, the tracer on the floor since 157 at vy 0 since 200, 0 support flips; at 1200: 459, 727, 8866, 23 above, 19 in AIR, 155 (0 over, 19 under), residual 7 |

### What the figures say

- A, the splash. The droplet lands at substep 36 or so and plows in (max |vel| 36_671 at
  40, the cell under it over-full), the figures decay (9432 at 60, 3856 at 80, 1147 at
  100) and the pool rests at 109: every surface cell at 100 percent, the ninth particle
  of column 8 resting in the `AIR` cell above its full cell as a film (the one particle
  above row 4), the floor's p 36_023 to 36_031 against the hand-set 36_036, the faces 7
  and 13 at rest. Before R25 the same particle cycled between the correction's throw and
  free fall for 1200 substeps.
- B, the short pour. The stream hits at two cells per tick (max |vel| 111_400 at 20,
  61_078 at 40 with 5 over-full and 6 under-full cells, max |p| 37_945 at 80) and the
  pool rests at 233: every surface cell at 100 percent but column 8 at 83 percent, the
  pour's 20 displaced particles resting as films of two or three in the `AIR` cells over
  ten columns (20 above row 4, all 20 in AIR cells, 10 under-full cells inside the pool),
  the floor's p 36_017 to 36_032. Before R25 the pool inflated to 163 to 168 FLUID cells
  and simmered at 10_000 to 42_000 for 1200 substeps.
- C, the sink. The tracer's run is the same as before R25 to the substep until the
  landing (row 14 at 157; its cell reads 1_048_576 from then on, 0 support flips to 1200),
  and the landing's throw is smaller (11 particles above row 4 at 180 against 24; max |p|
  37_945 against 42_287). The pool still loosens (155 to 162 FLUID cells with 16 to 34
  under-full, 17 to 39 particles above the original surface) and does not rest within
  1200, but the simmer is a third of what it was: faces 459 to 5358 (u) and 727 to
  10_882 (v) against 2800 to 12_300, max |vel| 4358 to 25_597 against 10_000 to 35_000,
  over-full cells 0 to 6 and mostly 0 to 2, the centre column's p within -129 (the row-3
  cell of four particles) to +146 of the hand-set value and its resting rows' faces -1
  to -22 (the settle slack). At 1200 the faces are the run's lowest (459, 727, residual
  7) and the fastest particle is a single faller (8866 in the 75 percent cell (8, 4),
  decaying 7 percent per substep to the rest rule's 0 at 1220); the highest particle is a
  film at rest in the `AIR` cell (12, 3) over a full cell (vy 0 for eleven substeps of
  the trace), which then follows the face under it when the pool beneath moves (-948 at
  1212 as that face swings to -712).

### The remaining mechanism in C

The carried law closed the stroke that fed on full cells; what is left feeds on the
holes. The passage of the tracer leaves the pool a cell taller with 16 to 34 under-full
cells it cannot close (the correction is one-sided), so 17 to 39 particles live above the
original surface. Those over a full cell rest as films; those over an under-full surface
cell (the 75 and 87 percent cells of the profiles) are not carried, fall in from row 3 at
up to 10_000 quanta and jostle row 4; and when four films gather in one `AIR` cell it
turns `FLUID` (the half-cell threshold), carries a full row's pressure and spreads
sideways by the dam-break push, as at substep 960 (162 FLUID cells, 39 above row 4 and
only 6 in AIR cells: eight such bumps) and 980 (157 cells, 16 in AIR, max |vel| 22_443, a
particle in free fall): the two strokes of probe 2b at a lower gain, run on the
under-full surface cells that the holes keep opening. Whether it runs down or runs for
ever is the question the longer run below answers; nothing is tuned (the fallback of 6.4
is the controller's to take to the user).

### Scene C to 3600 substeps

A scratch copy of the probe with `REST_WINDOW` and `RUN_LIMIT` at 3600 and `PRINT_EVERY`
100 (in the scratchpad, not the tree; `-- scenes`, about 190 s under `-d`, no WARNING):
A and B rest at 109 and 233 as above; C does not rest within 3600 substeps (30 seconds),
and its figures have no trend from substep 400 on: max |u| 1500 to 3400, max |v| 1900 to
4600, max |vel| 7800 to 17_500, 24 to 38 particles above row 4 and 6 to 19 in AIR cells,
155 to 161 FLUID cells with 21 to 32 under-full and 0 to 2 over-full, the residual 13 to
104; at 3600: 2214, 3692, 9688, 32 above, 10 in AIR, 158 cells (2 over, 23 under). The
pump of the holes runs for as long as it was watched. The candidates for closing it, the
controller's to weigh and not tuned here: a correction that closes under-full cells away
from the free surface (the holes are what put the extra particles on the surface), or the
half-cell threshold itself (a film of four particles over a full cell becomes a FLUID cell
with a full row's pressure, which is the stroke that spreads it).

### Facts established by the reruns

24. Under R25 the splash rests at substep 109 and the pour at 233 at the constants in
    force, each a fixed point held over a skip-off tick, where neither rested within 1200
    before; the floor's p at rest is within 19 of the hand-set value and the displaced
    particles (1 and 20) rest as films in the AIR cells over full surface cells.
25. The tracers sort as before (mercury row 14 at 149, steam row 4 at 150, converting in
    row 3 at 158); the calm pool's rest (1 and 31) and the correction's spread (20) are
    unchanged; the two tracer replays moved and the two pool pins did not.
26. The pool the sinking tracer loosens does not rest within 1200 substeps, nor within
    3600: the simmer is a third of its gain before R25 (faces 459 to 5358 against 2800 to
    12_300, max |vel| 4358 to 25_597 against 10_000 to 35_000) and feeds on the under-full
    cells the passage leaves (16 to 34), through the surface cells they keep under full
    (uncarried films fall into them from row 3) and the films of four that cross the FLUID
    threshold and spread; nothing tuned.
27. R24's controls under R25: 0 support flips after the landing, and the floor's p is
    smooth under the drop (at 1200: 36_046 in column 8 against the hand-set 36_036, the
    row 36_024 to 36_071).

## Rerun of probes 1 and 2 under ruling R26 (plan Task 9e, 2026-11-09)

Ruling R26 (the controller's, closing the holes probe 2b's rerun under R25 left; plan
Task 9e, the last law change of this line): the density correction acts in both
directions below the free surface. A `FLUID` cell with `fill_all` under `FRAC_ONE` that
is not at a free surface, meaning the cell directly above it is an obstacle or off the
grid, or holds liquid and sediment at or above `CellWorld.LIQ_MIN_Q` (`fill_liquid[above]
>= LIQ_MIN_Q`), adds `((FRAC_ONE - fill_all) * DENSITY_STIFFNESS_Q) >> 20` to its
divergence, the deficit read as outflow so the solve draws fluid in; the over-full push
is unchanged for every `FLUID` cell; a free-surface cell (open air or a gas pocket above)
is never pulled on. The stiffness is unchanged. `LiqDivergence.correction` holds both
terms at a given stiffness, which the stage and the probe's knobbed solver (its residual
and its restiffening) read. `twin_probe.gd` is unchanged; the rerun is under `-d` (about
70 s; no WARNING, no SCRIPT ERROR, no assert).

Command:

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd < /dev/null
```

### Output

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash 7849121331248057316 in 968 ms, probe hash 7849121331248057316 in 963 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    13 (first: vy -20755, blended -17481, escaped 0), mercury rows     4 (first: vy  30085, blended  27052), max |p|  40815, residual   554, fill_all drift 0, max |face|   7657, verdict 1, 480 ms
substep  20: steam rows    13 (first: vy -33196, blended -29922, escaped 0), mercury rows     4 (first: vy  47176, blended  44143), max |p|  37344, residual   126, fill_all drift 0, max |face|  11535, verdict 1, 954 ms
substep  30: steam rows    13 (first: vy -43809, blended -40535, escaped 0), mercury rows     5 (first: vy  50935, blended  47902), max |p|  38255, residual   237, fill_all drift 0, max |face|   6002, verdict 1, 1427 ms
substep  40: steam rows    12 (first: vy -47193, blended -43919, escaped 0), mercury rows     6 (first: vy  53889, blended  50856), max |p|  36364, residual     8, fill_all drift 0, max |face|   6033, verdict 1, 1901 ms
substep  50: steam rows    11 (first: vy -47985, blended -44711, escaped 0), mercury rows     6 (first: vy  57336, blended  54303), max |p|  36271, residual   262, fill_all drift 0, max |face|   5240, verdict 1, 2374 ms
substep  60: steam rows    11 (first: vy -51049, blended -47775, escaped 0), mercury rows     7 (first: vy  57399, blended  54366), max |p|  36332, residual   176, fill_all drift 0, max |face|   4442, verdict 1, 2848 ms
substep  70: steam rows    10 (first: vy -50575, blended -47301, escaped 0), mercury rows     8 (first: vy  58509, blended  55476), max |p|  35698, residual    12, fill_all drift 0, max |face|   6362, verdict 1, 3320 ms
substep  80: steam rows     9 (first: vy -51874, blended -48600, escaped 0), mercury rows     9 (first: vy  57045, blended  54012), max |p|  36484, residual   125, fill_all drift 0, max |face|   5118, verdict 1, 3791 ms
substep  90: steam rows     9 (first: vy -55556, blended -52282, escaped 0), mercury rows     9 (first: vy  57895, blended  54862), max |p|  36501, residual    81, fill_all drift 0, max |face|   2811, verdict 1, 4261 ms
substep 100: steam rows     8 (first: vy -54558, blended -51284, escaped 0), mercury rows    10 (first: vy  54320, blended  51287), max |p|  36646, residual   275, fill_all drift 0, max |face|   2929, verdict 1, 4729 ms
substep 110: steam rows     7 (first: vy -54566, blended -51292, escaped 0), mercury rows    11 (first: vy  54378, blended  51345), max |p|  36875, residual   155, fill_all drift 0, max |face|   3295, verdict 1, 5196 ms
substep 120: steam rows     7 (first: vy -56936, blended -53662, escaped 0), mercury rows    11 (first: vy  56354, blended  53321), max |p|  36374, residual    88, fill_all drift 0, max |face|   3651, verdict 1, 5666 ms
substep 130: steam rows     6 (first: vy -56436, blended -53162, escaped 0), mercury rows    12 (first: vy  55931, blended  52898), max |p|  36872, residual   247, fill_all drift 0, max |face|   3001, verdict 1, 6133 ms
substep 140: steam rows     5 (first: vy -55108, blended -51834, escaped 0), mercury rows    13 (first: vy  54067, blended  51034), max |p|  37200, residual   147, fill_all drift 0, max |face|   3976, verdict 1, 6599 ms
substep 150: steam rows     5 (first: vy -61030, blended -57756, escaped 0), mercury rows    14 (first: vy  56039, blended  53006), max |p|  37036, residual   134, fill_all drift 0, max |face|   6864, verdict 1, 7065 ms
substep 160: steam rows     4 (first: vy -58880, blended -55606, escaped 0), mercury rows    14 (first: vy  33504, blended  33504), max |p|  35527, residual   172, fill_all drift 0, max |face|  11646, verdict 1, 7538 ms
substep 170: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy  20103, blended  20103), max |p|  36492, residual   302, fill_all drift -131072, max |face|   3104, verdict 1, 8008 ms
substep 180: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36342, residual    62, fill_all drift -131072, max |face|   2499, verdict 1, 8479 ms
substep 190: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36033, residual   241, fill_all drift -131072, max |face|   3097, verdict 1, 8952 ms
substep 200: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  35953, residual    32, fill_all drift -131072, max |face|   1908, verdict 1, 9425 ms
substep 210: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36034, residual     8, fill_all drift -131072, max |face|    104, verdict 1, 9899 ms
substep 220: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  35944, residual     7, fill_all drift -131072, max |face|     20, verdict 0, 10320 ms
substep 230: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  35944, residual     7, fill_all drift -131072, max |face|     20, verdict 0, 10320 ms
substep 240: steam rows     3 (first: vy -53601, blended -53601, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  35944, residual     7, fill_all drift -131072, max |face|     20, verdict 0, 10320 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 3 (substep 165), 1 of 1 escaped, mercury row 4 -> max 14 (substep 150), max |p| over the run 50951, max residual 913, fill_all drift -131072, substeps run 219, skipped 21 (asleep from substep 219), 10320 ms
GATE steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40: PASS (min row 3 at substep 165)
GATE mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40: PASS (max row 14 at substep 150)
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy  -9928, blended  -6654, escaped 0), mercury rows   4-5 (first: vy  26597, blended  26597), max |p| 168559, residual  7281, fill_all drift 0, max |face|  26376, verdict 1, 482 ms
substep  20: steam rows 11-12 (first: vy -240064, blended -236790, escaped 0), mercury rows   4-5 (first: vy  20474, blended  20474), max |p| 110499, residual  3988, fill_all drift 0, max |face|  42346, verdict 1, 962 ms
substep  30: steam rows  8-11 (first: vy -105500, blended -102226, escaped 0), mercury rows   4-6 (first: vy  44385, blended  41109), max |p|  23016, residual  2087, fill_all drift 0, max |face|  39678, verdict 1, 1444 ms
substep  40: steam rows  6-10 (first: vy -98192, blended -94918, escaped 0), mercury rows   5-7 (first: vy  49492, blended  49492), max |p| 111051, residual  2567, fill_all drift 0, max |face|  37753, verdict 1, 1926 ms
substep  50: steam rows   5-9 (first: vy -75506, blended -72232, escaped 0), mercury rows   6-7 (first: vy  51756, blended  51756), max |p|  15287, residual  2587, fill_all drift 0, max |face|  34762, verdict 1, 2408 ms
substep  60: steam rows   4-8 (first: vy -77584, blended -74310, escaped 0), mercury rows   6-8 (first: vy  62111, blended  59078), max |p|  29392, residual  1764, fill_all drift 0, max |face|  34930, verdict 1, 2888 ms
substep  70: steam rows   3-7 (first: vy -73121, blended -69847, escaped 0), mercury rows   7-9 (first: vy  53418, blended  50385), max |p|  43729, residual  1496, fill_all drift 0, max |face|  29536, verdict 1, 3372 ms
substep  80: steam rows   3-6 (first: vy -64447, blended -64447, escaped 2), mercury rows  8-10 (first: vy  66449, blended  63416), max |p|  41772, residual  1475, fill_all drift -262144, max |face|  31195, verdict 1, 3853 ms
substep  90: steam rows   2-5 (first: vy -64447, blended -64447, escaped 6), mercury rows  9-11 (first: vy  71008, blended  67975), max |p|  37562, residual  1096, fill_all drift -786432, max |face|  33356, verdict 1, 4334 ms
substep 100: steam rows   2-4 (first: vy -64447, blended -64447, escaped 6), mercury rows 10-12 (first: vy  69931, blended  66898), max |p|  39297, residual   418, fill_all drift -786432, max |face|  33739, verdict 1, 4813 ms
substep 110: steam rows   2-4 (first: vy -64447, blended -64447, escaped 7), mercury rows 11-13 (first: vy  70260, blended  67227), max |p|  40981, residual   699, fill_all drift -786432, max |face|  38195, verdict 1, 5294 ms
substep 120: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows 11-14 (first: vy  65703, blended  62670), max |p|  38532, residual  1486, fill_all drift -1048576, max |face|  31739, verdict 1, 5788 ms
substep 130: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows 12-14 (first: vy  66702, blended  63669), max |p|  37407, residual   368, fill_all drift -1048576, max |face|  29267, verdict 1, 6287 ms
substep 140: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows 13-14 (first: vy  60900, blended  57867), max |p|  44142, residual  1026, fill_all drift -1048576, max |face|  27386, verdict 1, 6766 ms
substep 150: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy  33237, blended  33237), max |p|  36593, residual   367, fill_all drift -1048576, max |face|  19198, verdict 1, 7245 ms
substep 160: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy  24152, blended  24152), max |p|  37463, residual   315, fill_all drift -1048576, max |face|  13442, verdict 1, 7725 ms
substep 170: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy  15685, blended  15685), max |p|  37929, residual   655, fill_all drift -1048576, max |face|  12035, verdict 1, 8208 ms
substep 180: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy   9561, blended   9561), max |p|  37274, residual   586, fill_all drift -1048576, max |face|  10354, verdict 1, 8691 ms
substep 190: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  37098, residual   804, fill_all drift -1048576, max |face|   7099, verdict 1, 9174 ms
substep 200: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  37263, residual   458, fill_all drift -1048576, max |face|   5435, verdict 1, 9657 ms
substep 210: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  40851, residual   432, fill_all drift -1048576, max |face|   5382, verdict 1, 10140 ms
substep 220: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  37504, residual   211, fill_all drift -1048576, max |face|   4229, verdict 1, 10621 ms
substep 230: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  37817, residual   364, fill_all drift -1048576, max |face|   4065, verdict 1, 11100 ms
substep 240: steam rows   2-3 (first: vy -64447, blended -64447, escaped 8), mercury rows    14 (first: vy      0, blended      0), max |p|  37629, residual   347, fill_all drift -1048576, max |face|   3276, verdict 1, 11577 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 84), 8 of 8 escaped, mercury row 4 -> max 14 (substep 112), max |p| over the run 274852, max residual 8390727, fill_all drift -1048576, substeps run 240, skipped 0, 11577 ms
ungated: steam reached row 4 yes, mercury reached row 14 yes
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 46 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  164 from p = 0: rests at substep 47, max |face| 13, max |p| 35959, residual 7, displaced 1176 particles (farthest 1922 quanta), cells over/under full 0/0, 2245 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 31, max |p| 35861, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 1941 ms
REST_SPEED_Q  655 from p = 0: rests at substep 31, max |face| 26, max |p| 36192, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 1475 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 1374 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 1258 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6602 (hand-set   6552, over by 50), v above -24, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -24, fill_all 1048576
  row  7: p  13198 (hand-set  13104, over by 94), v above -20, fill_all 1048576
  row  8: p  16491 (hand-set  16380, over by 111), v above -17, fill_all 1048576
  row  9: p  19781 (hand-set  19656, over by 125), v above -14, fill_all 1048576
  row 10: p  23068 (hand-set  22932, over by 136), v above -11, fill_all 1048576
  row 11: p  26352 (hand-set  26208, over by 144), v above -8, fill_all 1048576
  row 12: p  29634 (hand-set  29484, over by 150), v above -6, fill_all 1048576
  row 13: p  32914 (hand-set  32760, over by 154), v above -4, fill_all 1048576
  row 14: p  36192 (hand-set  36036, over by 156), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [47, 41, 31, 29, 27] (max |face| [13, 31, 26, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1103 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39485, residual 29, max |face| 5197, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38617, residual 64, max |face| 5718, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37667, residual 66, max |face| 5987, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36769, residual 79, max |face| 6049, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36087, residual 117, max |face| 5109, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35676, residual 53, max |face| 4929, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35574, residual 7, max |face| 4769, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35560, residual 96, max |face| 5519, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35874, residual 100, max |face| 5236, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35902, residual 161, max |face| 5173, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1124 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 356, max |face| 17720, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40979, residual 468, max |face| 13872, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33816, residual 993, max |face| 16430, verdict 1
  substep 10:  8 particles, fill_all 917504, max |p| 30835, residual 462, max |face| 11349, verdict 1
  substep 12:  8 particles, fill_all 1179648, max |p| 31685, residual 177, max |face| 11705, verdict 1
  substep 14:  8 particles, fill_all 1179648, max |p| 33546, residual 495, max |face| 12038, verdict 1
  substep 16:  8 particles, fill_all 1179648, max |p| 35472, residual 340, max |face| 14879, verdict 1
  substep 18:  8 particles, fill_all 1179648, max |p| 35478, residual 438, max |face| 8321, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 33199, residual 287, max |face| 7603, verdict 1
  substep 22:  9 particles, fill_all 1048576, max |p| 32821, residual 478, max |face| 7292, verdict 1
  substep 24:  7 particles, fill_all 1048576, max |p| 34025, residual 387, max |face| 10165, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 7, 7 at substep 24, 1129 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 7] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps (the correction's two terms through `LiqDivergence.correction` in both) | PASS | hashes equal (7849121331248057316) |
| (a) steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | min row 3 at substep 165 (row 4 at 160; converted in row 3 at 165) |
| (a) mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40 | PASS | max row 14 at substep 150 (149 under R25) |
| (b) pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p | PASS | 1 substep (unchanged; the cold start 47, 41, 31, 29, 27, unchanged) |
| (c) overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32_768 | PASS | substep 20 (unchanged; 8192 none, 131_072 at 6 holding 7 at substep 24 where it held 8) |

What moved: the tracer scene's pool now sleeps. Its RESULT line names an asleep substep
for the first time, 219 (the verdict 0 from substep 220, max |face| 20, run 219 and
skipped 21 of the 240), where under every earlier law it simmered to the end of the run:
the hole the sinking tracer leaves behind and the holes the heave opens are pulled closed
as they form. The tracers themselves are a substep or so from their R25 figures (the
steam reaches row 4 at 160 and converts at 165; the mercury lands at 150); the design-10
whole-cell variant converts all eight steam particles by substep 84 and lands the mercury
cell at 112 (124 under R25). Sections (b) and (c) are the first run's to the quantum but
for the 131_072 candidate's overshoot (7 at substep 24, 8 before: the cells the push
empties are drawn closed). The unit pins moved accordingly (`twin_bubble_rises` to
2861234556567770872, `twin_mercury_sinks` to -8701386112011760305, every fact held), and
the two pool pins did not: a packed pool at rest has no deficit to pull on.

## Probe 2b rerun under R26 (settle_probe.gd, plan Task 9e, 2026-11-09)

The three scenes at the constants in force, the probe unchanged (`-- scenes`, about 30 s
under `-d` now that every scene rests; no WARNING, no SCRIPT ERROR, no assert).

Command:

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/settle_probe.gd -- scenes < /dev/null
```

### Output

```
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part scenes ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell, the hand-set hydrostatic p; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1, FLIP 19/20, VISC_RATE_DEN 12; water viscosity_q 314572, mercury 157286
scenes: A one water particle of 131072 at rest at (8.50, 1.50) falling in; B the spigot at that point aimed (0, 65536) at rate_q 524288 for 1 tick, then off; C a mercury particle of 131072 in the first slot of cell (8, 4); REST_WINDOW 600, RUN_LIMIT 1200, SWEEP_LIMIT 600, PRINT_EVERY 20, the skip on
--- check: TwinProbeSolver with the probe's table at x1 against LiquidTwinSolver, 20 substeps of A ---
base hash 4005508189369602743 in 947 ms, probe hash 4005508189369602743 in 941 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver with the x1 table matches LiquidTwinSolver over 20 substeps of A: PASS (hashes equal)
--- A, the splash: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 0, max |v| 0, max |vel| 65520, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 0), max |p| 36036, residual 0, verdict 1, skipped 0, 946 ms
substep   40: max |u| 2524, max |v| 2542, max |vel| 36671, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36119, residual 14, verdict 1, skipped 0, 1883 ms
substep   60: max |u| 1356, max |v| 1216, max |vel| 10699, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36191, residual 5, verdict 1, skipped 0, 2815 ms
substep   80: max |u| 894, max |v| 1504, max |vel| 3437, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36054, residual 7, verdict 1, skipped 0, 3747 ms
substep  100: max |u| 1027, max |v| 950, max |vel| 2284, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 35957, residual 18, verdict 1, skipped 0, 4681 ms
substep  120: max |u| 129, max |v| 392, max |vel| 2159, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 0), max |p| 35966, residual 15, verdict 1, skipped 0, 5615 ms
substep  140: max |u| 986, max |v| 1619, max |vel| 2445, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 2, under 1), max |p| 36022, residual 23, verdict 1, skipped 0, 6551 ms
substep  160: max |u| 62, max |v| 129, max |vel| 3381, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 0, under 1), max |p| 36036, residual 7, verdict 1, skipped 0, 7482 ms
substep  180: max |u| 29, max |v| 79, max |vel| 847, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 0, under 1), max |p| 36036, residual 7, verdict 1, skipped 0, 8414 ms
substep  185: max |u| 5, max |v| 13, max |vel| 0, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 0, under 1), max |p| 36036, residual 7, verdict 0, skipped 0, 8648 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 87, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0]
rest at substep 185 (hash 4191524243630279162): the next tick skipped 12 of 12 substeps; with the skip off the tick after holds the hash yes and every velocity 0 yes
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 87, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0]
bottom row 14 p per column 1 to 14 [36028, 36029, 36028, 36029, 36030, 36031, 36031, 36031, 36031, 36033, 36035, 36036, 36036, 36036] (hand-set 36036)
GATE A, the splash rests within 600 substeps at the constants in force: PASS (substep 185, the fixed point held over a skip-off tick: yes)
--- B, the short pour: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 7698, max |v| 20285, max |vel| 111400, above row 4: 12, in AIR cells 12, FLUID cells 154 (over 0, under 0), max |p| 36696, residual 40, verdict 1, skipped 0, 938 ms
substep   40: max |u| 8398, max |v| 29762, max |vel| 63329, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 5, under 6), max |p| 37343, residual 71, verdict 1, skipped 0, 1884 ms
substep   60: max |u| 4306, max |v| 6150, max |vel| 16231, above row 4: 9, in AIR cells 9, FLUID cells 154 (over 2, under 4), max |p| 35410, residual 82, verdict 1, skipped 0, 2831 ms
substep   80: max |u| 1841, max |v| 4788, max |vel| 7530, above row 4: 10, in AIR cells 6, FLUID cells 155 (over 5, under 10), max |p| 36050, residual 146, verdict 1, skipped 0, 3782 ms
substep  100: max |u| 1395, max |v| 2851, max |vel| 8478, above row 4: 5, in AIR cells 5, FLUID cells 154 (over 3, under 5), max |p| 36017, residual 67, verdict 1, skipped 0, 4731 ms
substep  120: max |u| 1805, max |v| 2811, max |vel| 3498, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 4, under 5), max |p| 36090, residual 65, verdict 1, skipped 0, 5680 ms
substep  140: max |u| 1668, max |v| 2521, max |vel| 2418, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 0, under 3), max |p| 36088, residual 126, verdict 1, skipped 0, 6632 ms
substep  160: max |u| 45, max |v| 72, max |vel| 1315, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 0, under 2), max |p| 35980, residual 7, verdict 1, skipped 0, 7577 ms
substep  174: max |u| 10, max |v| 20, max |vel| 0, above row 4: 7, in AIR cells 7, FLUID cells 154 (over 0, under 2), max |p| 35980, residual 7, verdict 0, skipped 0, 8234 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 87, 100, 75, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 2, 2, 0, 0, 0, 0, 0, 1, 0, 2, 0]
rest at substep 174 (hash 7097447169566860090): the next tick skipped 12 of 12 substeps; with the skip off the tick after holds the hash yes and every velocity 0 yes
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 87, 100, 75, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 2, 2, 0, 0, 0, 0, 0, 1, 0, 2, 0]
bottom row 14 p per column 1 to 14 [35980, 35977, 35976, 35975, 35972, 35969, 35964, 35956, 35947, 35938, 35931, 35924, 35920, 35918] (hand-set 36036)
GATE B, the short pour rests within 600 substeps at the constants in force: PASS (substep 174, the fixed point held over a skip-off tick: yes)
--- C, the sink: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 1911, max |v| 7676, max |vel| 44376, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 0, under 0), max |p| 36846, residual 10, verdict 1, skipped 0, mercury row 4 vy 44376, its cell 8 particles rho 2686976, supported false, landed at -1, support flips since 0, 942 ms
substep   40: max |u| 3095, max |v| 4909, max |vel| 49797, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 3, under 4), max |p| 36711, residual 56, verdict 1, skipped 0, mercury row 6 vy 49797, its cell 9 particles rho 2359296, supported false, landed at -1, support flips since 0, 1886 ms
substep   60: max |u| 2653, max |v| 2726, max |vel| 55280, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 3, under 4), max |p| 36412, residual 8, verdict 1, skipped 0, mercury row 7 vy 55280, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 2834 ms
substep   80: max |u| 1808, max |v| 2802, max |vel| 55459, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 3, under 3), max |p| 37180, residual 25, verdict 1, skipped 0, mercury row 8 vy 55459, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 3779 ms
substep  100: max |u| 2687, max |v| 2051, max |vel| 51992, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 2, under 3), max |p| 37511, residual 23, verdict 1, skipped 0, mercury row 10 vy 51992, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 4725 ms
substep  120: max |u| 1016, max |v| 2247, max |vel| 53219, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 3, under 3), max |p| 37224, residual 48, verdict 1, skipped 0, mercury row 11 vy 53219, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 5671 ms
substep  140: max |u| 1610, max |v| 2072, max |vel| 53739, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 3, under 3), max |p| 37461, residual 109, verdict 1, skipped 0, mercury row 12 vy 53739, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 6616 ms
substep  160: max |u| 2196, max |v| 1803, max |vel| 43195, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 3, under 3), max |p| 36940, residual 25, verdict 1, skipped 0, mercury row 14 vy 43195, its cell 9 particles rho 1048576, supported true, landed at 157, support flips since 0, 7563 ms
substep  180: max |u| 1772, max |v| 1378, max |vel| 15338, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 2, under 3), max |p| 37081, residual 174, verdict 1, skipped 0, mercury row 14 vy 15338, its cell 9 particles rho 1048576, supported true, landed at 157, support flips since 0, 8508 ms
substep  200: max |u| 1743, max |v| 1453, max |vel| 3136, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 1, under 2), max |p| 37907, residual 87, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 9461 ms
substep  220: max |u| 2267, max |v| 720, max |vel| 3218, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 1, under 2), max |p| 36210, residual 123, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 10403 ms
substep  235: max |u| 13, max |v| 22, max |vel| 0, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 0, under 1), max |p| 35996, residual 7, verdict 0, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 11112 ms
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 62, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 0, 0, 0, 2, 0, 1, 0, 0, 0, 0, 0]
rest at substep 235 (hash 9163962112040901396): the next tick skipped 12 of 12 substeps; with the skip off the tick after holds the hash yes and every velocity 0 yes
surface: top FLUID row per column 1 to 14 [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 100, 100, 100, 100, 100, 100, 62, 100, 100, 100, 100, 100, 100], particles above it [0, 0, 0, 0, 0, 0, 2, 0, 1, 0, 0, 0, 0, 0]
bottom row 14 p per column 1 to 14 [35996, 35995, 35991, 35985, 35977, 35970, 35961, 35953, 35943, 35935, 35926, 35916, 35910, 35908] (hand-set 36036)
GATE C, the sink rests within 600 substeps at the constants in force: PASS (substep 235, the fixed point held over a skip-off tick: yes)
the gated scenes took 29728 ms of wall time
```

### GATE verdicts of the rerun

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver with the x1 table matches LiquidTwinSolver over 20 substeps of A | PASS | hashes equal (4005508189369602743) |
| A, the splash rests within 600 substeps at the constants in force | PASS | substep 185 (109 under R25 alone; no rest within 1200 before R25); the next tick skipped 12 of 12, the skip-off tick holds the hash 4191524243630279162 with every velocity 0 |
| B, the short pour rests within 600 substeps at the constants in force | PASS | substep 174 (233 under R25 alone); the skip-off tick holds the hash 7097447169566860090 |
| C, the sink rests within 600 substeps at the constants in force | PASS | substep 235 (no rest within 3600 under R25 alone, nor within 1200 before it); the skip-off tick holds the hash 9163962112040901396, the tracer on the floor since 157 at vy 0 since 200, its cell reading 1_048_576, 0 support flips |

### What the figures say

- A, the splash. The droplet plows in as before (max |vel| 36_671 at 40, one over-full
  cell), the figures decay (10_699 at 60, 3437 at 80, 2284 at 100) and, where under R25
  alone the pool rested at 109, the pull now closes the hole the plunge opened under the
  surface (a cell under full at 140 to 180, drawn closed by 185) and the pool rests at
  185 with 154 FLUID cells, the surface row at 100 percent but column 8 at 87 percent (a
  free-surface cell, never pulled on) and two films above it (columns 7 and 9); the
  floor's p 36_028 to 36_036 against the hand-set 36_036.
- B, the short pour. The stream hits at two cells per tick (max |vel| 111_400 at 20,
  63_329 at 40 with 5 over-full and 6 under-full cells), the holes close as they open (5
  to 10 under-full at 80, 2 to 5 from 100, 2 at rest) and the pool rests at 174 (233
  under R25 alone), 154 FLUID cells throughout, seven films above the surface row, the
  surface row's columns 6 and 8 at 87 and 75 percent; the floor's p 35_918 to 35_980.
- C, the sink. The tracer's descent is the same to the row (lands at 157, vy 0 from 200;
  its cell nine particles at 2_504_931 on the way, 1_048_576 on the floor; 0 support
  flips), but the pool no longer loosens: 154 FLUID cells at every print, at most 3 to 4
  under-full and 3 over-full on the way down (against 6 to 12 and 2 to 6 before), 0 to 3
  particles above the surface row, and the landing's throw is gone (3 above row 4 at
  180 against 24 under R24 and 11 under R25). After the landing the figures run down
  (max |vel| 15_338 at 180, 3136 at 200, 3218 at 220) and the pool rests at 235 with the
  surface row at 100 percent but column 8 at 62 percent and three films above it; the
  floor's p 35_908 to 35_996, smooth under the drop (column 8 at 35_953 between 35_961
  and 35_943).

Nothing is tuned: the constants are those in force and the three scenes rest under the
laws of R25 and R26 together, where none rested under the laws before them. On the unit
suite's 8x12 column the same scenes are pinned by replay (`twin_splash_rests` at 120
with one film, `twin_pour_rests` at 187 with five, `twin_lone_tracer_pool_rests` at 138
with two and the tracer on the floor, each a fixed point held over a skip-off tick).

### Facts established by the reruns

28. Under R25 and R26 every disturbed scene rests at the constants in force: the splash
    at substep 185, the pour at 174 and the sinking tracer's pool at 235 on the 16x16
    pool (120, 187 and 138 on the 8x12 column), each a fixed point held over a skip-off
    tick, with 154 FLUID cells throughout (the holes close as they open: at most 4
    under-full cells during the sink against 16 to 34) and the displaced particles as
    films above full surface cells (2, 7 and 3).
29. Probe 1's tracer scene sleeps at substep 219 where it never had; the tracers sort as
    before (mercury row 14 at 150, steam row 4 at 160 and converting in row 3 at 165);
    the calm pool's rest (1 and 31) and the correction's spread (under 9 at 20) are
    unchanged, the 131_072 candidate holding 7 at substep 24 where it held 8.
30. The tracer replays moved with every fact held (the hole a tracer leaves behind is
    pulled closed); the pool pins did not.
31. A free-surface cell is never pulled on, so a partial surface row (62 to 87 percent
    in the resting scenes) is a fixed point; a hand-typed FLUID cell with fill 0 under
    an obstacle is pulled at 32_768 (the grid-stage fixtures carry the target fill).

## Reruns of both probes under ruling R27, and its fallback (fix round 1 of Tasks 9c to 9e, 2026-11-09)

The first review of Tasks 9c to 9e found that the design (6.2), the stage 13 header and
the extrapolation stage all say a surface or carried particle samples the field stage 10
extrapolates into the air, while the pipeline hands it zeros: stage 12 is stage 4's full
wall zero run again (`liquid_twin_solver.gd`), which zeroes every face without a FLUID
side, so the extrapolation reaches the viscosity alone and a carried particle reads the
top face of the full cell below it and, in its upper half, zeros. Ruling R27: stage 12
zeroes the wall-sided faces only, as 6.1 states, so the extrapolated faces survive to
stage 13. Built as `LiqWallZero.run_walls` (every face with a `TYPE_WALL` side, the
border's included, and no other) at stage 12 in the driver and the probe's knobbed solver,
with `wall_zero_walls_only_keeps_extrapolated` (an AIR-AIR face filled by the
extrapolation survives, a wall-sided one is zeroed, a kept one untouched; green) and the
extrapolated-faces case of `g2p_carried_air_particle_follows_grid` (a particle in the
upper half of a carried cell reads the row above at 8192 per face: 750 over a zeroed row
against 1000; kept, it pins the field either way), and measured: every replay moved, and
on the unit suite's 8x12 column the splash and the pour no longer rested within 600
substeps (6 and 11 particles above the surface row at the limit) while the sink rested at
314 against 138. The probes at the constants in force, under `-d` (no WARNING, no SCRIPT
ERROR; the knobbed solver's first GATE equal to the base with `run_walls` in both):

```
timeout 900 godot --path . --headless -d --script tests/perf/liquids/twin_probe.gd < /dev/null
timeout 900 godot --path . --headless -d --script tests/perf/liquids/settle_probe.gd -- scenes < /dev/null
```

### Output of twin_probe.gd under R27

```
=== twin probe: probes 1 and 2 on the twin (liquids design 10; plan Tasks 9 and 9b) ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1
--- check: TwinProbeSolver against LiquidTwinSolver, 20 substeps of (a)'s scene ---
base hash -6457529822057515724 in 969 ms, probe hash -6457529822057515724 in 962 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver matches LiquidTwinSolver over 20 substeps: PASS (hashes equal)
--- (a) one steam particle at (8, 14) and one mercury particle at (8, 4), the plan's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    13 (first: vy -20758, blended -17484, escaped 0), mercury rows     4 (first: vy  30194, blended  27161), max |p|  40779, residual   553, fill_all drift 0, max |face|   8433, verdict 1, 482 ms
substep  20: steam rows    13 (first: vy -33219, blended -29945, escaped 0), mercury rows     4 (first: vy  46855, blended  43822), max |p|  37130, residual   120, fill_all drift 0, max |face|  12572, verdict 1, 962 ms
substep  30: steam rows    13 (first: vy -43771, blended -40497, escaped 0), mercury rows     5 (first: vy  50042, blended  47009), max |p|  38398, residual   229, fill_all drift 0, max |face|   6604, verdict 1, 1440 ms
substep  40: steam rows    12 (first: vy -47301, blended -44027, escaped 0), mercury rows     6 (first: vy  53230, blended  50197), max |p|  36073, residual    36, fill_all drift 0, max |face|   7573, verdict 1, 1921 ms
substep  50: steam rows    11 (first: vy -48374, blended -45100, escaped 0), mercury rows     6 (first: vy  56248, blended  53215), max |p|  35960, residual   274, fill_all drift 0, max |face|  10122, verdict 1, 2403 ms
substep  60: steam rows    11 (first: vy -51187, blended -47913, escaped 0), mercury rows     7 (first: vy  59708, blended  56675), max |p|  36559, residual   234, fill_all drift 0, max |face|  13704, verdict 1, 2885 ms
substep  70: steam rows    10 (first: vy -50655, blended -47381, escaped 0), mercury rows     8 (first: vy  59844, blended  56811), max |p|  36947, residual   107, fill_all drift 0, max |face|  47212, verdict 1, 3366 ms
substep  80: steam rows     9 (first: vy -52081, blended -48807, escaped 0), mercury rows     9 (first: vy  56272, blended  53239), max |p|  38074, residual   132, fill_all drift 0, max |face|  15041, verdict 1, 3846 ms
substep  90: steam rows     9 (first: vy -54755, blended -51481, escaped 0), mercury rows     9 (first: vy  56161, blended  53128), max |p|  36384, residual   289, fill_all drift 0, max |face|  33574, verdict 1, 4328 ms
substep 100: steam rows     8 (first: vy -56764, blended -53490, escaped 0), mercury rows    10 (first: vy  55388, blended  52355), max |p|  37018, residual   146, fill_all drift 0, max |face|  12522, verdict 1, 4811 ms
substep 110: steam rows     7 (first: vy -57227, blended -53953, escaped 0), mercury rows    11 (first: vy  54677, blended  51644), max |p|  38101, residual   149, fill_all drift 0, max |face|   9988, verdict 1, 5294 ms
substep 120: steam rows     7 (first: vy -58383, blended -55109, escaped 0), mercury rows    11 (first: vy  58392, blended  55359), max |p|  37262, residual   287, fill_all drift 0, max |face|  15104, verdict 1, 5776 ms
substep 130: steam rows     6 (first: vy -57836, blended -54562, escaped 0), mercury rows    12 (first: vy  58992, blended  55959), max |p|  36925, residual   267, fill_all drift 0, max |face|  29215, verdict 1, 6257 ms
substep 140: steam rows     5 (first: vy -53718, blended -50444, escaped 0), mercury rows    13 (first: vy  58764, blended  55731), max |p|  38200, residual   275, fill_all drift 0, max |face|  38971, verdict 1, 6740 ms
substep 150: steam rows     4 (first: vy -56455, blended -53181, escaped 0), mercury rows    14 (first: vy  48943, blended  48943), max |p|  36651, residual   127, fill_all drift 0, max |face|  37873, verdict 1, 7223 ms
substep 160: steam rows     4 (first: vy -61291, blended -58017, escaped 0), mercury rows    14 (first: vy  30529, blended  30529), max |p|  35639, residual   488, fill_all drift 0, max |face|  78331, verdict 1, 7706 ms
substep 170: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy  18527, blended  18527), max |p|  37588, residual    90, fill_all drift -131072, max |face|  52189, verdict 1, 8190 ms
substep 180: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37632, residual   306, fill_all drift -131072, max |face|  38037, verdict 1, 8676 ms
substep 190: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36636, residual   223, fill_all drift -131072, max |face|  48747, verdict 1, 9161 ms
substep 200: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  35697, residual   407, fill_all drift -131072, max |face|  35111, verdict 1, 9653 ms
substep 210: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  37311, residual   267, fill_all drift -131072, max |face|  22217, verdict 1, 10146 ms
substep 220: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36256, residual   239, fill_all drift -131072, max |face|  13304, verdict 1, 10636 ms
substep 230: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36802, residual   353, fill_all drift -131072, max |face|  14692, verdict 1, 11126 ms
substep 240: steam rows     3 (first: vy -54195, blended -54195, escaped 1), mercury rows    14 (first: vy      0, blended      0), max |p|  36283, residual   240, fill_all drift -131072, max |face|  15440, verdict 1, 11612 ms
RESULT (a) plan at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 3 (substep 164), 1 of 1 escaped, mercury row 4 -> max 14 (substep 148), max |p| over the run 50948, max residual 913, fill_all drift -131072, substeps run 240, skipped 0, 11612 ms
GATE steam reaches row 4 within 240 substeps at JACOBI_ITERATIONS 40: PASS (min row 3 at substep 164)
GATE mercury reaches row 14 within 240 substeps at JACOBI_ITERATIONS 40: PASS (max row 14 at substep 148)
--- (a) a steam cell at (8, 14) and a mercury cell at (8, 4), design 10's probe 1: 240 substeps from p = 0, JACOBI_ITERATIONS 40, REST_SPEED_Q 655 ---
start: live 1232, fill_all total 161480704, steam rows 14, mercury rows 4
substep  10: steam rows    14 (first: vy  -9926, blended  -6652, escaped 0), mercury rows   4-5 (first: vy  26594, blended  26594), max |p| 168552, residual  7279, fill_all drift 0, max |face|  26539, verdict 1, 488 ms
substep  20: steam rows 11-13 (first: vy -242194, blended -238920, escaped 0), mercury rows   4-5 (first: vy  20466, blended  20466), max |p| 109007, residual  3161, fill_all drift 0, max |face|  43333, verdict 1, 974 ms
substep  30: steam rows  8-11 (first: vy -108697, blended -105423, escaped 0), mercury rows   4-6 (first: vy  44061, blended  40785), max |p|  28457, residual  2024, fill_all drift 0, max |face|  43140, verdict 1, 1458 ms
substep  40: steam rows  6-10 (first: vy -97741, blended -94467, escaped 0), mercury rows   5-7 (first: vy  47190, blended  47190), max |p| 106769, residual  2876, fill_all drift 0, max |face|  39122, verdict 1, 1943 ms
substep  50: steam rows   5-9 (first: vy -78296, blended -75022, escaped 0), mercury rows   6-7 (first: vy  53995, blended  53995), max |p|  16874, residual  1875, fill_all drift 0, max |face|  37704, verdict 1, 2430 ms
substep  60: steam rows   4-8 (first: vy -80995, blended -77721, escaped 0), mercury rows   6-8 (first: vy  58974, blended  55941), max |p|  30870, residual  1649, fill_all drift 0, max |face|  32195, verdict 1, 2916 ms
substep  70: steam rows   3-7 (first: vy -74092, blended -70818, escaped 0), mercury rows   7-9 (first: vy  64669, blended  61636), max |p|  44409, residual   456, fill_all drift 0, max |face|  28568, verdict 1, 3409 ms
substep  80: steam rows   2-6 (first: vy -64916, blended -64916, escaped 3), mercury rows  8-10 (first: vy  63745, blended  63745), max |p|  42128, residual   833, fill_all drift -393216, max |face|  32810, verdict 1, 3892 ms
substep  90: steam rows   2-6 (first: vy -64916, blended -64916, escaped 3), mercury rows  9-11 (first: vy  57555, blended  54522), max |p|  37852, residual   654, fill_all drift -393216, max |face|  41920, verdict 1, 4376 ms
substep 100: steam rows   2-5 (first: vy -64916, blended -64916, escaped 5), mercury rows 10-12 (first: vy  64163, blended  61130), max |p|  34406, residual   628, fill_all drift -655360, max |face|  44743, verdict 1, 4861 ms
substep 110: steam rows   2-4 (first: vy -64916, blended -64916, escaped 7), mercury rows 10-13 (first: vy  65718, blended  62685), max |p|  40694, residual   442, fill_all drift -917504, max |face|  39941, verdict 1, 5345 ms
substep 120: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows 11-14 (first: vy  61762, blended  58729), max |p|  41143, residual   440, fill_all drift -1048576, max |face|  31995, verdict 1, 5831 ms
substep 130: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows 12-14 (first: vy  57602, blended  54569), max |p|  35611, residual   299, fill_all drift -1048576, max |face|  31679, verdict 1, 6316 ms
substep 140: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows 13-14 (first: vy  40403, blended  37370), max |p|  40742, residual  2244, fill_all drift -1048576, max |face|  96532, verdict 1, 6798 ms
substep 150: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows 13-14 (first: vy  42643, blended  39610), max |p|  40174, residual   926, fill_all drift -1048576, max |face| 131302, verdict 1, 7281 ms
substep 160: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy  29132, blended  29132), max |p|  32685, residual   655, fill_all drift -1048576, max |face|  88317, verdict 1, 7761 ms
substep 170: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy  15579, blended  15579), max |p|  36899, residual   928, fill_all drift -1048576, max |face|  72492, verdict 1, 8242 ms
substep 180: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy   8064, blended   8064), max |p|  38585, residual   554, fill_all drift -1048576, max |face|  58752, verdict 1, 8733 ms
substep 190: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy   5656, blended   5656), max |p|  34166, residual   594, fill_all drift -1048576, max |face|  56889, verdict 1, 9219 ms
substep 200: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy   3918, blended   3918), max |p|  36972, residual   488, fill_all drift -1048576, max |face|  55104, verdict 1, 9708 ms
substep 210: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy   2404, blended   2404), max |p|  39381, residual   552, fill_all drift -1048576, max |face|  44705, verdict 1, 10197 ms
substep 220: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy   1906, blended   1906), max |p|  36033, residual   963, fill_all drift -1048576, max |face|  45579, verdict 1, 10685 ms
substep 230: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy   1963, blended   1963), max |p|  38029, residual   924, fill_all drift -1048576, max |face|  43098, verdict 1, 11172 ms
substep 240: steam rows   2-3 (first: vy -64916, blended -64916, escaped 8), mercury rows    14 (first: vy   1486, blended   1486), max |p|  43966, residual   894, fill_all drift -1048576, max |face|  25480, verdict 1, 11658 ms
RESULT (a) design 10 at JACOBI_ITERATIONS 40, REST_SPEED_Q 655: steam row 14 -> min 2 (substep 76), 8 of 8 escaped, mercury row 4 -> max 14 (substep 116), max |p| over the run 274852, max residual 8390728, fill_all drift -1048576, substeps run 240, skipped 0, 11658 ms
ungated: steam reached row 4 yes, mercury reached row 14 yes
--- (b) probe 2: the pool alone, substeps until the changed flag clears, REST_LIMIT 240 ---
REST_SPEED_Q  164 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  328 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  655 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q 1311 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q 2621 from the hand-set p: rests at substep 1, max |face| 0, max |p| 36036, residual 0, displaced 0 particles (farthest 0 quanta), cells over/under full 0/0, 47 ms
REST_SPEED_Q  164 from p = 0: rests at substep 49, max |face| 13, max |p| 35960, residual 7, displaced 1176 particles (farthest 1948 quanta), cells over/under full 0/0, 2350 ms
REST_SPEED_Q  328 from p = 0: rests at substep 41, max |face| 29, max |p| 35874, residual 7, displaced 1146 particles (farthest 1832 quanta), cells over/under full 0/0, 1965 ms
REST_SPEED_Q  655 from p = 0: rests at substep 32, max |face| 27, max |p| 36188, residual 4, displaced 1060 particles (farthest 1601 quanta), cells over/under full 0/0, 1533 ms
REST_SPEED_Q 1311 from p = 0: rests at substep 29, max |face| 49, max |p| 35762, residual 5, displaced 952 particles (farthest 1939 quanta), cells over/under full 0/0, 1400 ms
REST_SPEED_Q 2621 from p = 0: rests at substep 27, max |face| 26, max |p| 36186, residual 4, displaced 600 particles (farthest 2859 quanta), cells over/under full 0/0, 1287 ms
resting profile from p = 0 at REST_SPEED_Q 655, column 8 (p against the hand-set value; v above the cell is the gravity balance, 0 exact):
  row  4: p   3302 (hand-set   3276, over by 26), v above -26, fill_all 1048576
  row  5: p   6604 (hand-set   6552, over by 52), v above -26, fill_all 1048576
  row  6: p   9902 (hand-set   9828, over by 74), v above -22, fill_all 1048576
  row  7: p  13197 (hand-set  13104, over by 93), v above -19, fill_all 1048576
  row  8: p  16489 (hand-set  16380, over by 109), v above -16, fill_all 1048576
  row  9: p  19778 (hand-set  19656, over by 122), v above -13, fill_all 1048576
  row 10: p  23064 (hand-set  22932, over by 132), v above -10, fill_all 1048576
  row 11: p  26348 (hand-set  26208, over by 140), v above -8, fill_all 1048576
  row 12: p  29630 (hand-set  29484, over by 146), v above -6, fill_all 1048576
  row 13: p  32910 (hand-set  32760, over by 150), v above -4, fill_all 1048576
  row 14: p  36188 (hand-set  36036, over by 152), v above -2, fill_all 1048576
RESULT (b): from the hand-set p the flag clears at substep [1, 1, 1, 1, 1] for REST_SPEED_Q [164, 328, 655, 1311, 2621] (max |face| at rest [0, 0, 0, 0, 0]); from p = 0 at [49, 41, 32, 29, 27] (max |face| [13, 29, 27, 49, 26]); -1 is no rest within 240
GATE pool rests within 240 substeps at REST_SPEED_Q 655 from the hand-set p: PASS (1 substeps)
--- (c) the density correction: cell (8, 9) at 12 particles (fill_all 3 * FRAC_ONE / 2), from the hand-set p, 24 substeps ---
DENSITY_STIFFNESS_Q 8192: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 36560, residual 54, max |face| 950, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 36980, residual 37, max |face| 1015, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 37257, residual 25, max |face| 1069, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 37434, residual 17, max |face| 1112, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37541, residual 12, max |face| 1143, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 37570, residual 8, max |face| 1163, verdict 1
  substep 14: 12 particles, fill_all 1572864, max |p| 37576, residual 7, max |face| 1178, verdict 1
  substep 16: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1190, verdict 1
  substep 18: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1197, verdict 1
  substep 20: 12 particles, fill_all 1572864, max |p| 37578, residual 7, max |face| 1203, verdict 1
  substep 22: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1209, verdict 1
  substep 24: 12 particles, fill_all 1572864, max |p| 37580, residual 7, max |face| 1213, verdict 1
DENSITY_STIFFNESS_Q 8192: not under 9 within 24 substeps, least 12, 12 at substep 24, 1138 ms
DENSITY_STIFFNESS_Q 32768: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 38388, residual 220, max |face| 3806, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 39680, residual 91, max |face| 4435, verdict 1
  substep  6: 12 particles, fill_all 1572864, max |p| 39487, residual 36, max |face| 5196, verdict 1
  substep  8: 12 particles, fill_all 1572864, max |p| 38621, residual 70, max |face| 5720, verdict 1
  substep 10: 12 particles, fill_all 1572864, max |p| 37677, residual 84, max |face| 5994, verdict 1
  substep 12: 12 particles, fill_all 1572864, max |p| 36786, residual 78, max |face| 6055, verdict 1
  substep 14: 11 particles, fill_all 1441792, max |p| 36094, residual 114, max |face| 5119, verdict 1
  substep 16: 11 particles, fill_all 1441792, max |p| 35682, residual 58, max |face| 4938, verdict 1
  substep 18:  9 particles, fill_all 1441792, max |p| 35577, residual 9, max |face| 4781, verdict 1
  substep 20:  8 particles, fill_all 1179648, max |p| 35562, residual 97, max |face| 5531, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 35870, residual 101, max |face| 5246, verdict 1
  substep 24:  9 particles, fill_all 1179648, max |p| 35896, residual 168, max |face| 5189, verdict 1
DENSITY_STIFFNESS_Q 32768: under 9 at substep 20, least 8, 9 at substep 24, 1147 ms
DENSITY_STIFFNESS_Q 131072: start 12 particles in the cell
  substep  2: 12 particles, fill_all 1572864, max |p| 45897, residual 866, max |face| 15431, verdict 1
  substep  4: 12 particles, fill_all 1572864, max |p| 46765, residual 349, max |face| 17723, verdict 1
  substep  6:  8 particles, fill_all 1441792, max |p| 40995, residual 467, max |face| 13877, verdict 1
  substep  8:  8 particles, fill_all 1048576, max |p| 33819, residual 997, max |face| 16438, verdict 1
  substep 10:  8 particles, fill_all 917504, max |p| 30834, residual 465, max |face| 11374, verdict 1
  substep 12:  8 particles, fill_all 1179648, max |p| 31692, residual 180, max |face| 11756, verdict 1
  substep 14:  8 particles, fill_all 1179648, max |p| 33540, residual 499, max |face| 12145, verdict 1
  substep 16:  8 particles, fill_all 1179648, max |p| 34977, residual 288, max |face| 7034, verdict 1
  substep 18:  8 particles, fill_all 1179648, max |p| 35761, residual 354, max |face| 8946, verdict 1
  substep 20:  9 particles, fill_all 1179648, max |p| 33311, residual 198, max |face| 7029, verdict 1
  substep 22:  8 particles, fill_all 1048576, max |p| 33776, residual 675, max |face| 6941, verdict 1
  substep 24:  6 particles, fill_all 1179648, max |p| 34707, residual 663, max |face| 6666, verdict 1
DENSITY_STIFFNESS_Q 131072: under 9 at substep 6, least 6, 6 at substep 24, 1170 ms
RESULT (c): the overfilled cell first holds under 9 at substep [-1, 20, 6] for DENSITY_STIFFNESS_Q [8192, 32768, 131072] (-1 is not within 24), holding [12, 9, 6] at substep 24
GATE overfilled cell under 9 particles within 24 substeps at DENSITY_STIFFNESS_Q 32768: PASS (substep 20)
chosen values: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768
```

### Output of settle_probe.gd under R27

```
=== settle probe: a disturbed pool's rest on the twin (liquids design 6.4, 9 scenario 1; plan Task 9c): part scenes ===
Godot 4.6.2-stable (official) | debug build true | arch arm64 | cpu Apple M5 Max
pool 16x16, water rows 4 to 14 in columns 1 to 14, 8 particles of 131072 per cell, the hand-set hydrostatic p; constants in force: JACOBI_ITERATIONS 40, REST_SPEED_Q 655, DENSITY_STIFFNESS_Q 32768, P_SETTLE_Q 1, FLIP 19/20, VISC_RATE_DEN 12; water viscosity_q 314572, mercury 157286
scenes: A one water particle of 131072 at rest at (8.50, 1.50) falling in; B the spigot at that point aimed (0, 65536) at rate_q 524288 for 1 tick, then off; C a mercury particle of 131072 in the first slot of cell (8, 4); REST_WINDOW 600, RUN_LIMIT 1200, SWEEP_LIMIT 600, PRINT_EVERY 20, the skip on
--- check: TwinProbeSolver with the probe's table at x1 against LiquidTwinSolver, 20 substeps of A ---
base hash 4005508189369602743 in 954 ms, probe hash 4005508189369602743 in 944 ms, run 20 and 20, skipped 0 and 0
GATE TwinProbeSolver with the x1 table matches LiquidTwinSolver over 20 substeps of A: PASS (hashes equal)
--- A, the splash: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 0, max |v| 0, max |vel| 65520, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 0, under 0), max |p| 36036, residual 0, verdict 1, skipped 0, 940 ms
substep   40: max |u| 3453, max |v| 3967, max |vel| 46548, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 1, under 0), max |p| 36235, residual 8, verdict 1, skipped 0, 1883 ms
substep   60: max |u| 1613, max |v| 2225, max |vel| 13736, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 1, under 1), max |p| 36133, residual 23, verdict 1, skipped 0, 2832 ms
substep   80: max |u| 1023, max |v| 2438, max |vel| 6375, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 2, under 1), max |p| 36086, residual 8, verdict 1, skipped 0, 3783 ms
substep  100: max |u| 1738, max |v| 2262, max |vel| 8861, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 1, under 1), max |p| 35968, residual 7, verdict 1, skipped 0, 4737 ms
substep  120: max |u| 4127, max |v| 1246, max |vel| 14035, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 2, under 3), max |p| 36016, residual 7, verdict 1, skipped 0, 5693 ms
substep  140: max |u| 5001, max |v| 2564, max |vel| 25246, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 0, under 1), max |p| 35825, residual 7, verdict 1, skipped 0, 6648 ms
substep  160: max |u| 17439, max |v| 8109, max |vel| 67205, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 1, under 2), max |p| 36098, residual 30, verdict 1, skipped 0, 7604 ms
substep  180: max |u| 33951, max |v| 23472, max |vel| 106609, above row 4: 11, in AIR cells 0, FLUID cells 156 (over 2, under 10), max |p| 38526, residual 145, verdict 1, skipped 0, 8565 ms
substep  200: max |u| 8389, max |v| 7943, max |vel| 38276, above row 4: 11, in AIR cells 0, FLUID cells 156 (over 6, under 11), max |p| 36517, residual 40, verdict 1, skipped 0, 9532 ms
substep  220: max |u| 12178, max |v| 13144, max |vel| 25004, above row 4: 7, in AIR cells 4, FLUID cells 155 (over 8, under 11), max |p| 37080, residual 57, verdict 1, skipped 0, 10499 ms
substep  240: max |u| 32050, max |v| 13888, max |vel| 91941, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 6, under 8), max |p| 37127, residual 204, verdict 1, skipped 0, 11465 ms
substep  260: max |u| 92721, max |v| 13056, max |vel| 200781, above row 4: 14, in AIR cells 5, FLUID cells 156 (over 5, under 14), max |p| 35913, residual 86, verdict 1, skipped 0, 12430 ms
substep  280: max |u| 125750, max |v| 85213, max |vel| 234856, above row 4: 25, in AIR cells 5, FLUID cells 155 (over 7, under 15), max |p| 43536, residual 265, verdict 1, skipped 0, 13395 ms
substep  300: max |u| 62547, max |v| 26570, max |vel| 243331, above row 4: 27, in AIR cells 14, FLUID cells 155 (over 17, under 22), max |p| 35355, residual 239, verdict 1, skipped 0, 14363 ms
substep  320: max |u| 30484, max |v| 18920, max |vel| 128287, above row 4: 18, in AIR cells 6, FLUID cells 156 (over 24, under 31), max |p| 36893, residual 189, verdict 1, skipped 0, 15335 ms
substep  340: max |u| 20092, max |v| 21540, max |vel| 79270, above row 4: 16, in AIR cells 9, FLUID cells 155 (over 21, under 30), max |p| 37144, residual 350, verdict 1, skipped 0, 16309 ms
substep  360: max |u| 50276, max |v| 17377, max |vel| 67731, above row 4: 11, in AIR cells 3, FLUID cells 156 (over 26, under 36), max |p| 36987, residual 329, verdict 1, skipped 0, 17279 ms
substep  380: max |u| 23140, max |v| 19725, max |vel| 35834, above row 4: 9, in AIR cells 0, FLUID cells 156 (over 27, under 35), max |p| 36504, residual 267, verdict 1, skipped 0, 18250 ms
substep  400: max |u| 9607, max |v| 14884, max |vel| 24054, above row 4: 7, in AIR cells 3, FLUID cells 155 (over 30, under 32), max |p| 36716, residual 519, verdict 1, skipped 0, 19211 ms
substep  420: max |u| 6879, max |v| 11853, max |vel| 25836, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 25, under 22), max |p| 36722, residual 246, verdict 1, skipped 0, 20174 ms
substep  440: max |u| 26266, max |v| 17491, max |vel| 83434, above row 4: 0, in AIR cells 2, FLUID cells 153 (over 26, under 18), max |p| 35920, residual 535, verdict 1, skipped 0, 21142 ms
substep  460: max |u| 28370, max |v| 16197, max |vel| 110854, above row 4: 10, in AIR cells 14, FLUID cells 152 (over 21, under 20), max |p| 35244, residual 204, verdict 1, skipped 0, 22103 ms
substep  480: max |u| 124671, max |v| 37659, max |vel| 235923, above row 4: 24, in AIR cells 7, FLUID cells 156 (over 21, under 31), max |p| 38240, residual 435, verdict 1, skipped 0, 23067 ms
substep  500: max |u| 56986, max |v| 42144, max |vel| 95013, above row 4: 21, in AIR cells 2, FLUID cells 157 (over 26, under 38), max |p| 38688, residual 334, verdict 1, skipped 0, 24038 ms
substep  520: max |u| 14303, max |v| 24995, max |vel| 37596, above row 4: 14, in AIR cells 3, FLUID cells 156 (over 30, under 38), max |p| 37799, residual 372, verdict 1, skipped 0, 25012 ms
substep  540: max |u| 16522, max |v| 48170, max |vel| 82236, above row 4: 6, in AIR cells 0, FLUID cells 155 (over 35, under 36), max |p| 36753, residual 115, verdict 1, skipped 0, 25985 ms
substep  560: max |u| 15788, max |v| 19825, max |vel| 54855, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 31, under 30), max |p| 37057, residual 441, verdict 1, skipped 0, 26951 ms
substep  580: max |u| 57228, max |v| 28270, max |vel| 88066, above row 4: 15, in AIR cells 11, FLUID cells 154 (over 29, under 28), max |p| 35112, residual 157, verdict 1, skipped 0, 27917 ms
substep  600: max |u| 69291, max |v| 30702, max |vel| 226374, above row 4: 23, in AIR cells 5, FLUID cells 156 (over 21, under 29), max |p| 35960, residual 372, verdict 1, skipped 0, 28886 ms
surface: top FLUID row per column 1 to 14 [4, 5, 4, 5, 4, 4, 4, 4, 4, 3, 3, 3, 4, 3], its fill in percent [87, 87, 62, 100, 75, 62, 50, 137, 87, 75, 50, 62, 100, 100], particles above it [0, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1]
substep  620: max |u| 27575, max |v| 14527, max |vel| 60074, above row 4: 28, in AIR cells 7, FLUID cells 156 (over 19, under 31), max |p| 35192, residual 131, verdict 1, skipped 0, 29848 ms
substep  640: max |u| 12460, max |v| 17864, max |vel| 50124, above row 4: 22, in AIR cells 9, FLUID cells 156 (over 22, under 35), max |p| 38174, residual 219, verdict 1, skipped 0, 30812 ms
substep  660: max |u| 10353, max |v| 20338, max |vel| 38530, above row 4: 14, in AIR cells 2, FLUID cells 156 (over 27, under 36), max |p| 36691, residual 281, verdict 1, skipped 0, 31774 ms
substep  680: max |u| 17615, max |v| 17129, max |vel| 47037, above row 4: 7, in AIR cells 3, FLUID cells 155 (over 32, under 34), max |p| 36444, residual 459, verdict 1, skipped 0, 32736 ms
substep  700: max |u| 14469, max |v| 10635, max |vel| 56114, above row 4: 5, in AIR cells 1, FLUID cells 154 (over 26, under 23), max |p| 35593, residual 197, verdict 1, skipped 0, 33692 ms
substep  720: max |u| 26082, max |v| 15313, max |vel| 97421, above row 4: 4, in AIR cells 6, FLUID cells 153 (over 28, under 24), max |p| 36754, residual 226, verdict 1, skipped 0, 34648 ms
substep  740: max |u| 81095, max |v| 27260, max |vel| 290799, above row 4: 18, in AIR cells 10, FLUID cells 154 (over 20, under 22), max |p| 40456, residual 427, verdict 1, skipped 0, 35606 ms
substep  760: max |u| 38107, max |v| 23762, max |vel| 155807, above row 4: 27, in AIR cells 13, FLUID cells 154 (over 37, under 39), max |p| 33045, residual 507, verdict 1, skipped 0, 36539 ms
substep  780: max |u| 18594, max |v| 22356, max |vel| 96178, above row 4: 25, in AIR cells 2, FLUID cells 157 (over 31, under 44), max |p| 36245, residual 235, verdict 1, skipped 0, 37470 ms
substep  800: max |u| 15877, max |v| 19272, max |vel| 38699, above row 4: 20, in AIR cells 2, FLUID cells 157 (over 32, under 46), max |p| 35761, residual 277, verdict 1, skipped 0, 38404 ms
substep  820: max |u| 13810, max |v| 11602, max |vel| 38834, above row 4: 19, in AIR cells 1, FLUID cells 157 (over 23, under 36), max |p| 35482, residual 357, verdict 1, skipped 0, 39342 ms
substep  840: max |u| 9633, max |v| 9249, max |vel| 27183, above row 4: 19, in AIR cells 0, FLUID cells 157 (over 23, under 33), max |p| 36467, residual 338, verdict 1, skipped 0, 40275 ms
substep  860: max |u| 8749, max |v| 6198, max |vel| 17247, above row 4: 18, in AIR cells 0, FLUID cells 157 (over 22, under 30), max |p| 35875, residual 114, verdict 1, skipped 0, 41210 ms
substep  880: max |u| 7892, max |v| 5023, max |vel| 10622, above row 4: 19, in AIR cells 0, FLUID cells 157 (over 15, under 24), max |p| 37857, residual 290, verdict 1, skipped 0, 42138 ms
substep  900: max |u| 9023, max |v| 2819, max |vel| 16966, above row 4: 20, in AIR cells 4, FLUID cells 156 (over 9, under 17), max |p| 36197, residual 80, verdict 1, skipped 0, 43064 ms
substep  920: max |u| 11538, max |v| 5095, max |vel| 28626, above row 4: 20, in AIR cells 4, FLUID cells 155 (over 12, under 16), max |p| 36411, residual 186, verdict 1, skipped 0, 43989 ms
substep  940: max |u| 6582, max |v| 11996, max |vel| 16000, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 8, under 18), max |p| 36050, residual 269, verdict 1, skipped 0, 44911 ms
substep  960: max |u| 14180, max |v| 7466, max |vel| 32718, above row 4: 23, in AIR cells 2, FLUID cells 157 (over 6, under 15), max |p| 35836, residual 249, verdict 1, skipped 0, 45839 ms
substep  980: max |u| 32355, max |v| 12941, max |vel| 66406, above row 4: 28, in AIR cells 0, FLUID cells 158 (over 7, under 20), max |p| 35393, residual 137, verdict 1, skipped 0, 46765 ms
substep 1000: max |u| 16528, max |v| 13027, max |vel| 48920, above row 4: 25, in AIR cells 7, FLUID cells 156 (over 14, under 22), max |p| 35761, residual 251, verdict 1, skipped 0, 47690 ms
substep 1020: max |u| 8594, max |v| 6451, max |vel| 48994, above row 4: 24, in AIR cells 3, FLUID cells 157 (over 7, under 18), max |p| 35482, residual 169, verdict 1, skipped 0, 48616 ms
substep 1040: max |u| 7349, max |v| 6404, max |vel| 18170, above row 4: 25, in AIR cells 0, FLUID cells 158 (over 6, under 18), max |p| 36145, residual 45, verdict 1, skipped 0, 49543 ms
substep 1060: max |u| 6043, max |v| 4049, max |vel| 11560, above row 4: 23, in AIR cells 2, FLUID cells 157 (over 4, under 15), max |p| 36373, residual 88, verdict 1, skipped 0, 50463 ms
substep 1080: max |u| 18482, max |v| 6032, max |vel| 23927, above row 4: 25, in AIR cells 0, FLUID cells 158 (over 5, under 17), max |p| 36152, residual 69, verdict 1, skipped 0, 51386 ms
substep 1100: max |u| 12395, max |v| 11542, max |vel| 32866, above row 4: 27, in AIR cells 2, FLUID cells 158 (over 5, under 19), max |p| 35576, residual 44, verdict 1, skipped 0, 52309 ms
substep 1120: max |u| 20522, max |v| 6760, max |vel| 67134, above row 4: 24, in AIR cells 3, FLUID cells 157 (over 5, under 14), max |p| 35807, residual 53, verdict 1, skipped 0, 53229 ms
substep 1140: max |u| 56498, max |v| 11849, max |vel| 158708, above row 4: 26, in AIR cells 8, FLUID cells 156 (over 7, under 18), max |p| 36501, residual 236, verdict 1, skipped 0, 54155 ms
substep 1160: max |u| 85873, max |v| 32286, max |vel| 341086, above row 4: 26, in AIR cells 9, FLUID cells 155 (over 17, under 27), max |p| 34223, residual 405, verdict 1, skipped 0, 55079 ms
substep 1180: max |u| 34137, max |v| 46639, max |vel| 84520, above row 4: 15, in AIR cells 11, FLUID cells 153 (over 34, under 42), max |p| 33487, residual 291, verdict 1, skipped 0, 56010 ms
substep 1200: max |u| 43527, max |v| 43118, max |vel| 84697, above row 4: 11, in AIR cells 7, FLUID cells 153 (over 37, under 39), max |p| 41389, residual 497, verdict 1, skipped 0, 56935 ms
surface: top FLUID row per column 1 to 14 [1, 5, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [100, 112, 62, 125, 62, 137, 62, 100, 100, 125, 87, 112, 75, 112], particles above it [0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0]
bottom row 14 p per column 1 to 14 [38131, 38274, 38235, 38373, 38505, 38976, 39343, 39875, 40447, 40876, 41063, 41282, 41317, 41389] (hand-set 36036)
centre column 8, rows 1 to 14 (type, fill percent, p against the hand-set p, v face above, particles):
  row  1: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  2: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above  -4467, 0 particles
  row  3: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above  -4467, 0 particles
  row  4: FLUID fill 100%, p   3827 (hand-set   3276, over by   551), v above  -4504, 8 particles
  row  5: FLUID fill 100%, p   7264 (hand-set   6552, over by   712), v above  -5283, 8 particles
  row  6: FLUID fill 100%, p  10919 (hand-set   9828, over by  1091), v above  -5459, 8 particles
  row  7: FLUID fill 100%, p  15323 (hand-set  13104, over by  2219), v above  -4475, 8 particles
  row  8: FLUID fill 100%, p  19126 (hand-set  16380, over by  2746), v above  -4855, 8 particles
  row  9: FLUID fill  87%, p  21330 (hand-set  19656, over by  1674), v above  -3500, 7 particles
  row 10: FLUID fill 125%, p  26067 (hand-set  22932, over by  3135), v above  -4782, 10 particles
  row 11: FLUID fill 100%, p  29609 (hand-set  26208, over by  3401), v above   -964, 8 particles
  row 12: FLUID fill 112%, p  33479 (hand-set  29484, over by  3995), v above  -1946, 8 particles
  row 13: FLUID fill 100%, p  36275 (hand-set  32760, over by  3515), v above     19, 9 particles
  row 14: FLUID fill 100%, p  39875 (hand-set  36036, over by  3839), v above   -172, 8 particles
trace of 20 substeps from substep 1200: the highest particle 139 (row 1) and the fastest 286 (|vy| 84697):
  substep 1201 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   2101, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 37, in AIR 10
  substep 1201 fastest: from cell ( 2,  4) AIR   fill  37% faces top  17507 bottom  11626, vy  84697 -> in the air   ->  82793, vx -31294 -> -24390, y 4.68 -> 4.78 | cells over 37, in AIR 10
  substep 1202 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   2360, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 37, in AIR 6
  substep 1202 fastest: from cell ( 2,  4) AIR   fill  37% faces top  12400 bottom   2317, vy  82793 -> in the air   ->  71700, vx -24390 -> -17764, y 4.78 -> 4.88 | cells over 37, in AIR 6
  substep 1203 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   2595, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 37, in AIR 6
  substep 1203 fastest: from cell ( 2,  4) AIR   fill  37% faces top  11779 bottom   3115, vy  71700 -> in the air   ->  66605, vx -17764 -> -14363, y 4.88 -> 4.96 | cells over 37, in AIR 6
  substep 1204 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   2793, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 40, in AIR 6
  substep 1204 fastest: from cell ( 2,  4) AIR   fill  37% faces top  13649 bottom   7546, vy  66605 -> in the air   ->  65853, vx -14363 -> -11830, y 4.96 -> 5.04 | cells over 40, in AIR 6
  substep 1205 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   2946, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 38, in AIR 11
  substep 1205 fastest: from cell ( 2,  5) FLUID fill 112% faces top   8904 bottom  15155, vy  65853 -> blended  64149 ->  64149, vx -11830 ->  -9207, y 5.04 -> 5.13 | cells over 38, in AIR 11
  substep 1206 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3071, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 41, in AIR 10
  substep 1206 fastest: from cell ( 2,  5) FLUID fill 125% faces top   7788 bottom  14292, vy  64149 -> blended  61122 ->  61122, vx  -9207 ->  -7372, y 5.13 -> 5.20 | cells over 41, in AIR 10
  substep 1207 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3182, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 39, in AIR 5
  substep 1207 fastest: from cell ( 2,  5) FLUID fill 112% faces top  11548 bottom  19047, vy  61122 -> blended  60865 ->  60865, vx  -7372 ->  -4142, y 5.20 -> 5.28 | cells over 39, in AIR 5
  substep 1208 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3237, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 42, in AIR 6
  substep 1208 fastest: from cell ( 2,  5) FLUID fill 112% faces top  12734 bottom  21096, vy  60865 -> blended  61347 ->  61347, vx  -4142 ->    124, y 5.28 -> 5.36 | cells over 42, in AIR 6
  substep 1209 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3251, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 41, in AIR 1
  substep 1209 fastest: from cell ( 2,  5) FLUID fill 125% faces top   3305 bottom   9371, vy  61347 -> blended  52134 ->  52134, vx    124 ->   1280, y 5.36 -> 5.43 | cells over 41, in AIR 1
  substep 1210 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3295, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 39, in AIR 8
  substep 1210 fastest: from cell ( 2,  5) FLUID fill 125% faces top   8166 bottom  17070, vy  52134 -> blended  53251 ->  53251, vx   1280 ->    -41, y 5.43 -> 5.49 | cells over 39, in AIR 8
  substep 1211 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3307, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 40, in AIR 8
  substep 1211 fastest: from cell ( 2,  5) FLUID fill 112% faces top  10423 bottom  17808, vy  53251 -> blended  53815 ->  53815, vx    -41 ->    509, y 5.49 -> 5.56 | cells over 40, in AIR 8
  substep 1212 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3276, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 37, in AIR 3
  substep 1212 fastest: from cell ( 2,  5) FLUID fill 125% faces top   3470 bottom   9298, vy  53815 -> blended  46233 ->  46233, vx    509 ->    640, y 5.56 -> 5.62 | cells over 37, in AIR 3
  substep 1213 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3272, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 39, in AIR 7
  substep 1213 fastest: from cell ( 2,  5) FLUID fill 125% faces top   7441 bottom  15632, vy  46233 -> blended  46327 ->  46327, vx    640 ->    788, y 5.62 -> 5.68 | cells over 39, in AIR 7
  substep 1214 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3216, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 38, in AIR 3
  substep 1214 fastest: from cell ( 2,  5) FLUID fill 125% faces top   2635 bottom   9790, vy  46327 -> blended  40671 ->  40671, vx    788 ->   2735, y 5.68 -> 5.73 | cells over 38, in AIR 3
  substep 1215 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3184, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 37, in AIR 3
  substep 1215 fastest: from cell ( 2,  5) FLUID fill 112% faces top   2724 bottom   8829, vy  40671 -> blended  36980 ->  36980, vx   2735 ->   3837, y 5.73 -> 5.78 | cells over 37, in AIR 3
  substep 1216 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3151, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 33, in AIR 7
  substep 1216 fastest: from cell ( 2,  5) FLUID fill 112% faces top   5469 bottom  12482, vy  36980 -> blended  37387 ->  37387, vx   3837 ->   6320, y 5.78 -> 5.83 | cells over 33, in AIR 7
  substep 1217 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3079, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 33, in AIR 4
  substep 1217 fastest: from cell ( 2,  5) FLUID fill 125% faces top   1226 bottom  10123, vy  37387 -> blended  33847 ->  33847, vx   6320 ->   7500, y 5.83 -> 5.87 | cells over 33, in AIR 4
  substep 1218 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   3008, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 32, in AIR 7
  substep 1218 fastest: from cell ( 2,  5) FLUID fill 125% faces top   3454 bottom  15377, vy  33847 -> blended  36560 ->  36560, vx   7500 ->  10347, y 5.87 -> 5.92 | cells over 32, in AIR 7
  substep 1219 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   2877, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 37, in AIR 6
  substep 1219 fastest: from cell ( 2,  5) FLUID fill 112% faces top  12564 bottom  20965, vy  36560 -> blended  42417 ->  42417, vx  10347 ->  13232, y 5.92 -> 5.97 | cells over 37, in AIR 6
  substep 1220 highest: from cell ( 1,  1) FLUID fill 100% faces top      0 bottom   2862, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 29, in AIR 4
  substep 1220 fastest: from cell ( 2,  5) FLUID fill 112% faces top   7345 bottom  12049, vy  42417 -> blended  36722 ->  36722, vx  13232 ->  12031, y 5.97 -> 6.02 | cells over 29, in AIR 4
GATE A, the splash rests within 600 substeps at the constants in force: FAIL (no rest within 1200 substeps; at 600: max |u| 69291, max |v| 30702, max |vel| 226374, above row 4: 23, in AIR cells 5, FLUID cells 156 (over 21, under 29), max |p| 35960, residual 372, verdict 1, skipped 0; at 1200: max |u| 43527, max |v| 43118, max |vel| 84697, above row 4: 11, in AIR cells 7, FLUID cells 153 (over 37, under 39), max |p| 41389, residual 497, verdict 1, skipped 0)
--- B, the short pour: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 11719, max |v| 30550, max |vel| 138650, above row 4: 12, in AIR cells 12, FLUID cells 154 (over 0, under 0), max |p| 36845, residual 67, verdict 1, skipped 0, 914 ms
substep   40: max |u| 25497, max |v| 33935, max |vel| 125988, above row 4: 14, in AIR cells 14, FLUID cells 153 (over 5, under 10), max |p| 37449, residual 135, verdict 1, skipped 0, 1838 ms
substep   60: max |u| 60695, max |v| 25301, max |vel| 114563, above row 4: 24, in AIR cells 0, FLUID cells 158 (over 17, under 22), max |p| 40050, residual 215, verdict 1, skipped 0, 2771 ms
substep   80: max |u| 29641, max |v| 27773, max |vel| 63403, above row 4: 20, in AIR cells 8, FLUID cells 156 (over 22, under 33), max |p| 34758, residual 375, verdict 1, skipped 0, 3709 ms
substep  100: max |u| 15450, max |v| 26829, max |vel| 38280, above row 4: 8, in AIR cells 2, FLUID cells 155 (over 26, under 31), max |p| 36584, residual 658, verdict 1, skipped 0, 4644 ms
substep  120: max |u| 11917, max |v| 21129, max |vel| 41270, above row 4: 5, in AIR cells 1, FLUID cells 155 (over 33, under 32), max |p| 35871, residual 564, verdict 1, skipped 0, 5575 ms
substep  140: max |u| 26268, max |v| 9928, max |vel| 102517, above row 4: 8, in AIR cells 8, FLUID cells 154 (over 21, under 20), max |p| 36133, residual 88, verdict 1, skipped 0, 6506 ms
substep  160: max |u| 63484, max |v| 52871, max |vel| 196866, above row 4: 11, in AIR cells 10, FLUID cells 154 (over 26, under 27), max |p| 37344, residual 891, verdict 1, skipped 0, 7437 ms
substep  180: max |u| 133977, max |v| 55589, max |vel| 419202, above row 4: 16, in AIR cells 16, FLUID cells 152 (over 35, under 35), max |p| 36265, residual 475, verdict 1, skipped 0, 8371 ms
substep  200: max |u| 70392, max |v| 41904, max |vel| 115413, above row 4: 15, in AIR cells 9, FLUID cells 155 (over 34, under 40), max |p| 36762, residual 503, verdict 1, skipped 0, 9309 ms
substep  220: max |u| 22324, max |v| 22767, max |vel| 58695, above row 4: 17, in AIR cells 4, FLUID cells 156 (over 34, under 37), max |p| 37090, residual 167, verdict 1, skipped 0, 10245 ms
substep  240: max |u| 20907, max |v| 36959, max |vel| 57300, above row 4: 14, in AIR cells 0, FLUID cells 156 (over 34, under 37), max |p| 40530, residual 522, verdict 1, skipped 0, 11186 ms
substep  260: max |u| 19145, max |v| 27810, max |vel| 99247, above row 4: 11, in AIR cells 4, FLUID cells 154 (over 26, under 28), max |p| 34703, residual 424, verdict 1, skipped 0, 12123 ms
substep  280: max |u| 9411, max |v| 23000, max |vel| 28663, above row 4: 7, in AIR cells 2, FLUID cells 154 (over 35, under 32), max |p| 36954, residual 240, verdict 1, skipped 0, 13059 ms
substep  300: max |u| 12445, max |v| 8094, max |vel| 43193, above row 4: 3, in AIR cells 6, FLUID cells 153 (over 31, under 28), max |p| 35582, residual 245, verdict 1, skipped 0, 13991 ms
substep  320: max |u| 20437, max |v| 12072, max |vel| 88416, above row 4: 5, in AIR cells 2, FLUID cells 155 (over 33, under 28), max |p| 38365, residual 584, verdict 1, skipped 0, 14924 ms
substep  340: max |u| 45267, max |v| 33682, max |vel| 213021, above row 4: 7, in AIR cells 0, FLUID cells 156 (over 26, under 28), max |p| 35039, residual 1165, verdict 1, skipped 0, 15860 ms
substep  360: max |u| 56063, max |v| 48696, max |vel| 181913, above row 4: 9, in AIR cells 7, FLUID cells 154 (over 26, under 29), max |p| 36777, residual 629, verdict 1, skipped 0, 16797 ms
substep  380: max |u| 28754, max |v| 18310, max |vel| 82361, above row 4: 9, in AIR cells 3, FLUID cells 155 (over 26, under 31), max |p| 35469, residual 150, verdict 1, skipped 0, 17731 ms
substep  400: max |u| 45323, max |v| 15353, max |vel| 141913, above row 4: 10, in AIR cells 5, FLUID cells 154 (over 32, under 30), max |p| 36375, residual 284, verdict 1, skipped 0, 18668 ms
substep  420: max |u| 166802, max |v| 23320, max |vel| 215762, above row 4: 21, in AIR cells 15, FLUID cells 154 (over 36, under 41), max |p| 34978, residual 681, verdict 1, skipped 0, 19606 ms
substep  440: max |u| 266433, max |v| 62897, max |vel| 309352, above row 4: 32, in AIR cells 12, FLUID cells 155 (over 33, under 42), max |p| 35173, residual 707, verdict 1, skipped 0, 20548 ms
substep  460: max |u| 82785, max |v| 55659, max |vel| 225105, above row 4: 42, in AIR cells 18, FLUID cells 154 (over 42, under 41), max |p| 40677, residual 818, verdict 1, skipped 0, 21485 ms
substep  480: max |u| 73397, max |v| 60551, max |vel| 287544, above row 4: 40, in AIR cells 23, FLUID cells 152 (over 38, under 45), max |p| 58259, residual 896, verdict 1, skipped 0, 22423 ms
substep  500: max |u| 61326, max |v| 35216, max |vel| 220578, above row 4: 31, in AIR cells 14, FLUID cells 153 (over 48, under 47), max |p| 40767, residual 383, verdict 1, skipped 0, 23358 ms
substep  520: max |u| 53039, max |v| 41652, max |vel| 152492, above row 4: 21, in AIR cells 16, FLUID cells 152 (over 48, under 52), max |p| 28005, residual 504, verdict 1, skipped 0, 24295 ms
substep  540: max |u| 22535, max |v| 45624, max |vel| 80016, above row 4: 15, in AIR cells 8, FLUID cells 152 (over 55, under 51), max |p| 34882, residual 1162, verdict 1, skipped 0, 25237 ms
substep  560: max |u| 44004, max |v| 37299, max |vel| 73189, above row 4: 14, in AIR cells 4, FLUID cells 153 (over 53, under 50), max |p| 39314, residual 1296, verdict 1, skipped 0, 26176 ms
substep  580: max |u| 35066, max |v| 15226, max |vel| 73763, above row 4: 15, in AIR cells 10, FLUID cells 153 (over 42, under 41), max |p| 41679, residual 610, verdict 1, skipped 0, 27115 ms
substep  600: max |u| 50431, max |v| 12917, max |vel| 107733, above row 4: 18, in AIR cells 6, FLUID cells 155 (over 47, under 49), max |p| 38743, residual 1245, verdict 1, skipped 0, 28058 ms
surface: top FLUID row per column 1 to 14 [3, 4, 5, 4, 4, 4, 4, 4, 4, 4, 3, 4, 4, 4], its fill in percent [116, 50, 87, 75, 79, 87, 87, 125, 87, 87, 50, 87, 75, 125], particles above it [0, 0, 4, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0]
substep  620: max |u| 54274, max |v| 11662, max |vel| 295256, above row 4: 17, in AIR cells 10, FLUID cells 153 (over 51, under 46), max |p| 36064, residual 615, verdict 1, skipped 0, 29007 ms
substep  640: max |u| 300960, max |v| 63780, max |vel| 523236, above row 4: 15, in AIR cells 17, FLUID cells 153 (over 50, under 55), max |p| 30969, residual 736, verdict 1, skipped 0, 29940 ms
substep  660: max |u| 56308, max |v| 40636, max |vel| 146201, above row 4: 27, in AIR cells 20, FLUID cells 153 (over 46, under 53), max |p| 41794, residual 1002, verdict 1, skipped 0, 30882 ms
substep  680: max |u| 122711, max |v| 26189, max |vel| 237852, above row 4: 31, in AIR cells 1, FLUID cells 157 (over 50, under 53), max |p| 33585, residual 767, verdict 1, skipped 0, 31821 ms
substep  700: max |u| 37534, max |v| 27160, max |vel| 86869, above row 4: 26, in AIR cells 3, FLUID cells 156 (over 52, under 56), max |p| 42424, residual 1505, verdict 1, skipped 0, 32759 ms
substep  720: max |u| 33490, max |v| 28752, max |vel| 107990, above row 4: 24, in AIR cells 6, FLUID cells 155 (over 48, under 53), max |p| 40083, residual 2066, verdict 1, skipped 0, 33702 ms
substep  740: max |u| 14541, max |v| 18988, max |vel| 44646, above row 4: 23, in AIR cells 9, FLUID cells 156 (over 47, under 56), max |p| 37246, residual 1713, verdict 1, skipped 0, 34647 ms
substep  760: max |u| 12896, max |v| 10141, max |vel| 17459, above row 4: 23, in AIR cells 3, FLUID cells 156 (over 36, under 45), max |p| 38999, residual 758, verdict 1, skipped 0, 35594 ms
substep  780: max |u| 9709, max |v| 9578, max |vel| 14551, above row 4: 23, in AIR cells 3, FLUID cells 156 (over 43, under 54), max |p| 35737, residual 231, verdict 1, skipped 0, 36543 ms
substep  800: max |u| 6954, max |v| 6388, max |vel| 10798, above row 4: 24, in AIR cells 0, FLUID cells 157 (over 35, under 48), max |p| 36850, residual 194, verdict 1, skipped 0, 37496 ms
substep  820: max |u| 7103, max |v| 6110, max |vel| 9547, above row 4: 24, in AIR cells 0, FLUID cells 157 (over 32, under 43), max |p| 36408, residual 883, verdict 1, skipped 0, 38460 ms
substep  840: max |u| 7142, max |v| 7770, max |vel| 9752, above row 4: 24, in AIR cells 0, FLUID cells 157 (over 32, under 41), max |p| 39021, residual 608, verdict 1, skipped 0, 39400 ms
substep  860: max |u| 7094, max |v| 5830, max |vel| 6660, above row 4: 25, in AIR cells 3, FLUID cells 156 (over 33, under 40), max |p| 43801, residual 1613, verdict 1, skipped 0, 40341 ms
substep  880: max |u| 7068, max |v| 4643, max |vel| 11089, above row 4: 26, in AIR cells 0, FLUID cells 157 (over 26, under 33), max |p| 37662, residual 464, verdict 1, skipped 0, 41290 ms
substep  900: max |u| 7439, max |v| 4441, max |vel| 20133, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 16, under 22), max |p| 35948, residual 256, verdict 1, skipped 0, 42228 ms
substep  920: max |u| 7151, max |v| 4517, max |vel| 35078, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 9, under 20), max |p| 36364, residual 382, verdict 1, skipped 0, 43163 ms
substep  940: max |u| 9546, max |v| 5569, max |vel| 46364, above row 4: 25, in AIR cells 3, FLUID cells 156 (over 16, under 23), max |p| 36558, residual 250, verdict 1, skipped 0, 44102 ms
substep  960: max |u| 11283, max |v| 6838, max |vel| 60159, above row 4: 25, in AIR cells 3, FLUID cells 156 (over 15, under 17), max |p| 37460, residual 121, verdict 1, skipped 0, 45044 ms
substep  980: max |u| 7815, max |v| 5631, max |vel| 35396, above row 4: 26, in AIR cells 3, FLUID cells 156 (over 15, under 22), max |p| 36218, residual 293, verdict 1, skipped 0, 45990 ms
substep 1000: max |u| 5931, max |v| 3021, max |vel| 16899, above row 4: 27, in AIR cells 0, FLUID cells 157 (over 14, under 21), max |p| 36347, residual 229, verdict 1, skipped 0, 46936 ms
substep 1020: max |u| 6747, max |v| 3408, max |vel| 10839, above row 4: 26, in AIR cells 1, FLUID cells 157 (over 17, under 24), max |p| 36187, residual 373, verdict 1, skipped 0, 47883 ms
substep 1040: max |u| 9457, max |v| 17307, max |vel| 57774, above row 4: 26, in AIR cells 0, FLUID cells 157 (over 16, under 25), max |p| 39655, residual 396, verdict 1, skipped 0, 48829 ms
substep 1060: max |u| 6351, max |v| 3408, max |vel| 37129, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 13, under 22), max |p| 36655, residual 243, verdict 1, skipped 0, 49774 ms
substep 1080: max |u| 5819, max |v| 1542, max |vel| 14962, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 11, under 17), max |p| 37466, residual 98, verdict 1, skipped 0, 50718 ms
substep 1100: max |u| 5800, max |v| 2342, max |vel| 4995, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 13, under 20), max |p| 37306, residual 535, verdict 1, skipped 0, 51662 ms
substep 1120: max |u| 5802, max |v| 1409, max |vel| 3063, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 9, under 17), max |p| 36855, residual 37, verdict 1, skipped 0, 52603 ms
substep 1140: max |u| 5896, max |v| 2932, max |vel| 4741, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 10, under 19), max |p| 35841, residual 414, verdict 1, skipped 0, 53538 ms
substep 1160: max |u| 5790, max |v| 2525, max |vel| 5497, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 9, under 18), max |p| 36180, residual 131, verdict 1, skipped 0, 54473 ms
substep 1180: max |u| 5822, max |v| 3380, max |vel| 5440, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 8, under 17), max |p| 36627, residual 400, verdict 1, skipped 0, 55410 ms
substep 1200: max |u| 5821, max |v| 1790, max |vel| 3145, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 8, under 17), max |p| 36722, residual 246, verdict 1, skipped 0, 56348 ms
surface: top FLUID row per column 1 to 14 [1, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [83, 50, 100, 75, 75, 62, 62, 100, 100, 100, 87, 100, 75, 87], particles above it [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
bottom row 14 p per column 1 to 14 [36722, 36618, 36332, 36249, 36100, 36118, 36039, 36080, 36028, 36065, 36028, 36058, 36030, 36054] (hand-set 36036)
centre column 8, rows 1 to 14 (type, fill percent, p against the hand-set p, v face above, particles):
  row  1: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  2: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      6, 0 particles
  row  3: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      6, 0 particles
  row  4: FLUID fill 100%, p   3270 (hand-set   3276, over by    -6), v above      6, 8 particles
  row  5: FLUID fill 100%, p   6543 (hand-set   6552, over by    -9), v above      3, 8 particles
  row  6: FLUID fill 100%, p   9815 (hand-set   9828, over by   -13), v above      4, 8 particles
  row  7: FLUID fill 100%, p  13091 (hand-set  13104, over by   -13), v above      0, 8 particles
  row  8: FLUID fill 100%, p  16373 (hand-set  16380, over by    -7), v above     -5, 8 particles
  row  9: FLUID fill 100%, p  19636 (hand-set  19656, over by   -20), v above     11, 8 particles
  row 10: FLUID fill 100%, p  22934 (hand-set  22932, over by     2), v above    -18, 8 particles
  row 11: FLUID fill 100%, p  26184 (hand-set  26208, over by   -24), v above     20, 8 particles
  row 12: FLUID fill 100%, p  29508 (hand-set  29484, over by    24), v above    -41, 8 particles
  row 13: FLUID fill 100%, p  32749 (hand-set  32760, over by   -11), v above     27, 8 particles
  row 14: FLUID fill 100%, p  36080 (hand-set  36036, over by    44), v above    -47, 8 particles
trace of 20 substeps from substep 1200: the highest particle 207 (row 1) and the fastest 494 (|vy| 2266):
  substep 1201 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    299, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 8, in AIR 0
  substep 1201 fastest: from cell ( 3,  5) FLUID fill 100% faces top    491 bottom    890, vy   2266 -> blended   2266 ->   2266, vx    878 ->   1174, y 5.16 -> 5.16 | cells over 8, in AIR 0
  substep 1202 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    350, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 8, in AIR 0
  substep 1202 fastest: from cell ( 3,  5) FLUID fill 112% faces top   -146 bottom   1628, vy   2266 -> blended   2229 ->   2229, vx   1174 ->    -50, y 5.16 -> 5.16 | cells over 8, in AIR 0
  substep 1203 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    334, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 10, in AIR 0
  substep 1203 fastest: from cell ( 3,  5) FLUID fill 112% faces top   -159 bottom   1039, vy   2229 -> blended   2271 ->   2271, vx    -50 ->  -1353, y 5.16 -> 5.17 | cells over 10, in AIR 0
  substep 1204 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    201, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 7, in AIR 0
  substep 1204 fastest: from cell ( 3,  5) FLUID fill  87% faces top   1059 bottom  -1195, vy   2271 -> blended   2121 ->   2121, vx  -1353 ->    125, y 5.17 -> 5.17 | cells over 7, in AIR 0
  substep 1205 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    297, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 6, in AIR 0
  substep 1205 fastest: from cell ( 3,  5) FLUID fill  87% faces top    843 bottom  -1499, vy   2121 -> blended   2191 ->   2191, vx    125 ->    700, y 5.17 -> 5.17 | cells over 6, in AIR 0
  substep 1206 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    282, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 5, in AIR 0
  substep 1206 fastest: from cell ( 3,  5) FLUID fill 100% faces top    256 bottom    260, vy   2191 -> blended   2236 ->   2236, vx    700 ->    742, y 5.17 -> 5.17 | cells over 5, in AIR 0
  substep 1207 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    429, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 7, in AIR 4
  substep 1207 fastest: from cell ( 3,  5) FLUID fill 100% faces top    846 bottom    494, vy   2236 -> blended   1685 ->   1685, vx    742 ->   -719, y 5.17 -> 5.18 | cells over 7, in AIR 4
  substep 1208 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    226, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 6, in AIR 0
  substep 1208 fastest: from cell ( 3,  5) FLUID fill 100% faces top    -60 bottom    -43, vy   1685 -> blended   1662 ->   1662, vx   -719 ->   -223, y 5.18 -> 5.18 | cells over 6, in AIR 0
  substep 1209 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    256, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 7, in AIR 0
  substep 1209 fastest: from cell ( 3,  5) FLUID fill 100% faces top    202 bottom    389, vy   1662 -> blended   1850 ->   1850, vx   -223 ->    164, y 5.18 -> 5.18 | cells over 7, in AIR 0
  substep 1210 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    316, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 8, in AIR 0
  substep 1210 fastest: from cell ( 3,  5) FLUID fill 100% faces top    339 bottom    259, vy   1850 -> blended   2135 ->   2135, vx    164 ->     97, y 5.18 -> 5.18 | cells over 8, in AIR 0
  substep 1211 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    259, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 8, in AIR 0
  substep 1211 fastest: from cell ( 3,  5) FLUID fill 100% faces top    428 bottom   1083, vy   2135 -> blended   2108 ->   2108, vx     97 ->    840, y 5.18 -> 5.19 | cells over 8, in AIR 0
  substep 1212 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    378, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 10, in AIR 0
  substep 1212 fastest: from cell ( 3,  5) FLUID fill 100% faces top   -117 bottom   -510, vy   2108 -> blended   2068 ->   2068, vx    840 ->   -112, y 5.19 -> 5.19 | cells over 10, in AIR 0
  substep 1213 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    264, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 8, in AIR 0
  substep 1213 fastest: from cell ( 3,  5) FLUID fill 100% faces top    566 bottom   1214, vy   2068 -> blended   2156 ->   2156, vx   -112 ->    689, y 5.19 -> 5.19 | cells over 8, in AIR 0
  substep 1214 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    421, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 11, in AIR 0
  substep 1214 fastest: from cell ( 3,  5) FLUID fill 100% faces top    120 bottom  -1070, vy   2156 -> blended   2326 ->   2326, vx    689 ->  -1060, y 5.19 -> 5.19 | cells over 11, in AIR 0
  substep 1215 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    409, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 7, in AIR 0
  substep 1215 fastest: from cell ( 3,  5) FLUID fill  87% faces top   1268 bottom   -318, vy   2326 -> blended   2372 ->   2372, vx  -1060 ->   1312, y 5.19 -> 5.20 | cells over 7, in AIR 0
  substep 1216 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    293, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 7, in AIR 0
  substep 1216 fastest: from cell ( 3,  5) FLUID fill 125% faces top  -1002 bottom   2765, vy   2372 -> blended   1913 ->   1913, vx   1312 ->   -738, y 5.20 -> 5.20 | cells over 7, in AIR 0
  substep 1217 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    255, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 7, in AIR 0
  substep 1217 fastest: from cell ( 3,  5) FLUID fill 112% faces top   -712 bottom    691, vy   1913 -> blended   1495 ->   1495, vx   -738 ->  -1436, y 5.20 -> 5.20 | cells over 7, in AIR 0
  substep 1218 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    267, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 8, in AIR 0
  substep 1218 fastest: from cell ( 3,  5) FLUID fill 100% faces top     78 bottom   -683, vy   1495 -> blended   1630 ->   1630, vx  -1436 ->  -1400, y 5.20 -> 5.20 | cells over 8, in AIR 0
  substep 1219 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    231, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 7, in AIR 0
  substep 1219 fastest: from cell ( 3,  5) FLUID fill  87% faces top    819 bottom  -1274, vy   1630 -> blended   1761 ->   1761, vx  -1400 ->    -75, y 5.20 -> 5.21 | cells over 7, in AIR 0
  substep 1220 highest: from cell ( 1,  1) FLUID fill  83% faces top      0 bottom    417, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 6, in AIR 4
  substep 1220 fastest: from cell ( 3,  5) FLUID fill 100% faces top   -452 bottom   -683, vy   1761 -> blended    534 ->    534, vx    -75 ->  -1084, y 5.21 -> 5.21 | cells over 6, in AIR 4
GATE B, the short pour rests within 600 substeps at the constants in force: FAIL (no rest within 1200 substeps; at 600: max |u| 50431, max |v| 12917, max |vel| 107733, above row 4: 18, in AIR cells 6, FLUID cells 155 (over 47, under 49), max |p| 38743, residual 1245, verdict 1, skipped 0; at 1200: max |u| 5821, max |v| 1790, max |vel| 3145, above row 4: 25, in AIR cells 0, FLUID cells 157 (over 8, under 17), max |p| 36722, residual 246, verdict 1, skipped 0)
--- C, the sink: 1200 substeps from the calm pool at REST_SPEED_Q 655, the water's viscosity x1, DENSITY_STIFFNESS_Q 32768 ---
substep   20: max |u| 2600, max |v| 8297, max |vel| 43983, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 0, under 0), max |p| 36815, residual 7, verdict 1, skipped 0, mercury row 4 vy 43983, its cell 8 particles rho 2686976, supported false, landed at -1, support flips since 0, 922 ms
substep   40: max |u| 2352, max |v| 4371, max |vel| 51557, above row 4: 0, in AIR cells 0, FLUID cells 154 (over 3, under 3), max |p| 36550, residual 41, verdict 1, skipped 0, mercury row 6 vy 51557, its cell 9 particles rho 1048576, supported false, landed at -1, support flips since 0, 1847 ms
substep   60: max |u| 4638, max |v| 3416, max |vel| 54648, above row 4: 1, in AIR cells 1, FLUID cells 154 (over 4, under 4), max |p| 37047, residual 50, verdict 1, skipped 0, mercury row 7 vy 54648, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 2772 ms
substep   80: max |u| 5941, max |v| 3601, max |vel| 54943, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 4, under 5), max |p| 36625, residual 39, verdict 1, skipped 0, mercury row 8 vy 54943, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 3700 ms
substep  100: max |u| 20622, max |v| 9575, max |vel| 85862, above row 4: 6, in AIR cells 6, FLUID cells 154 (over 5, under 7), max |p| 36840, residual 170, verdict 1, skipped 0, mercury row 10 vy 52381, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 4628 ms
substep  120: max |u| 8894, max |v| 12522, max |vel| 53849, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 7, under 10), max |p| 36744, residual 127, verdict 1, skipped 0, mercury row 11 vy 53849, its cell 9 particles rho 2504931, supported false, landed at -1, support flips since 0, 5560 ms
substep  140: max |u| 5298, max |v| 7307, max |vel| 54329, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 10, under 13), max |p| 37032, residual 117, verdict 1, skipped 0, mercury row 12 vy 54329, its cell 9 particles rho 1048576, supported false, landed at -1, support flips since 0, 6492 ms
substep  160: max |u| 2534, max |v| 8726, max |vel| 43277, above row 4: 4, in AIR cells 0, FLUID cells 155 (over 8, under 12), max |p| 37383, residual 95, verdict 1, skipped 0, mercury row 14 vy 43277, its cell 9 particles rho 1048576, supported true, landed at 157, support flips since 0, 7425 ms
substep  180: max |u| 13426, max |v| 7263, max |vel| 47568, above row 4: 2, in AIR cells 2, FLUID cells 154 (over 9, under 9), max |p| 36308, residual 177, verdict 1, skipped 0, mercury row 14 vy 15923, its cell 9 particles rho 1048576, supported true, landed at 157, support flips since 0, 8356 ms
substep  200: max |u| 90768, max |v| 20976, max |vel| 135825, above row 4: 6, in AIR cells 1, FLUID cells 155 (over 9, under 12), max |p| 37661, residual 232, verdict 1, skipped 0, mercury row 14 vy 0, its cell 9 particles rho 1048576, supported true, landed at 157, support flips since 0, 9289 ms
substep  220: max |u| 136683, max |v| 25663, max |vel| 361201, above row 4: 15, in AIR cells 6, FLUID cells 156 (over 9, under 21), max |p| 35708, residual 230, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 10226 ms
substep  240: max |u| 142091, max |v| 21169, max |vel| 322896, above row 4: 27, in AIR cells 14, FLUID cells 155 (over 11, under 20), max |p| 36189, residual 163, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 11166 ms
substep  260: max |u| 49715, max |v| 44213, max |vel| 130711, above row 4: 25, in AIR cells 0, FLUID cells 159 (over 26, under 39), max |p| 36372, residual 567, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 12110 ms
substep  280: max |u| 24254, max |v| 25889, max |vel| 70648, above row 4: 18, in AIR cells 4, FLUID cells 156 (over 24, under 37), max |p| 35707, residual 270, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 13055 ms
substep  300: max |u| 20202, max |v| 26465, max |vel| 74954, above row 4: 10, in AIR cells 6, FLUID cells 154 (over 28, under 30), max |p| 35461, residual 178, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 13997 ms
substep  320: max |u| 23705, max |v| 23011, max |vel| 102838, above row 4: 6, in AIR cells 0, FLUID cells 155 (over 29, under 31), max |p| 37056, residual 195, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 14941 ms
substep  340: max |u| 19584, max |v| 12360, max |vel| 70762, above row 4: 6, in AIR cells 1, FLUID cells 155 (over 30, under 36), max |p| 36652, residual 440, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 15884 ms
substep  360: max |u| 29731, max |v| 13760, max |vel| 121286, above row 4: 5, in AIR cells 0, FLUID cells 155 (over 27, under 28), max |p| 36398, residual 165, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 16826 ms
substep  380: max |u| 28747, max |v| 14883, max |vel| 122606, above row 4: 4, in AIR cells 4, FLUID cells 154 (over 28, under 30), max |p| 36117, residual 189, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 17767 ms
substep  400: max |u| 33271, max |v| 15452, max |vel| 153636, above row 4: 3, in AIR cells 3, FLUID cells 154 (over 27, under 30), max |p| 36232, residual 187, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 18704 ms
substep  420: max |u| 90340, max |v| 39765, max |vel| 315841, above row 4: 10, in AIR cells 5, FLUID cells 155 (over 34, under 37), max |p| 35992, residual 501, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 19647 ms
substep  440: max |u| 57524, max |v| 62511, max |vel| 217171, above row 4: 15, in AIR cells 9, FLUID cells 154 (over 31, under 41), max |p| 35719, residual 408, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 20588 ms
substep  460: max |u| 27585, max |v| 19226, max |vel| 72753, above row 4: 20, in AIR cells 0, FLUID cells 157 (over 30, under 37), max |p| 41636, residual 754, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 21529 ms
substep  480: max |u| 19853, max |v| 13681, max |vel| 56294, above row 4: 20, in AIR cells 0, FLUID cells 157 (over 29, under 45), max |p| 36295, residual 352, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 22471 ms
substep  500: max |u| 13289, max |v| 11313, max |vel| 59066, above row 4: 20, in AIR cells 4, FLUID cells 156 (over 32, under 39), max |p| 37557, residual 262, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 23416 ms
substep  520: max |u| 10624, max |v| 7901, max |vel| 27452, above row 4: 20, in AIR cells 0, FLUID cells 157 (over 30, under 38), max |p| 36232, residual 532, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 24360 ms
substep  540: max |u| 9711, max |v| 6668, max |vel| 13213, above row 4: 20, in AIR cells 0, FLUID cells 157 (over 22, under 36), max |p| 34960, residual 333, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 25304 ms
substep  560: max |u| 8456, max |v| 5924, max |vel| 10233, above row 4: 19, in AIR cells 0, FLUID cells 157 (over 19, under 31), max |p| 36059, residual 253, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 26250 ms
substep  580: max |u| 7602, max |v| 4141, max |vel| 6528, above row 4: 20, in AIR cells 0, FLUID cells 157 (over 16, under 27), max |p| 36011, residual 129, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 27192 ms
substep  600: max |u| 7433, max |v| 3594, max |vel| 5378, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 12, under 23), max |p| 36050, residual 150, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 28138 ms
surface: top FLUID row per column 1 to 14 [1, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [75, 50, 62, 75, 75, 100, 75, 62, 100, 112, 100, 87, 100, 50], particles above it [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
substep  620: max |u| 7500, max |v| 3379, max |vel| 4567, above row 4: 21, in AIR cells 4, FLUID cells 156 (over 11, under 18), max |p| 36365, residual 117, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 29080 ms
substep  640: max |u| 6983, max |v| 1992, max |vel| 4973, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 5, under 15), max |p| 35764, residual 68, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 30010 ms
substep  660: max |u| 7611, max |v| 2243, max |vel| 3078, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 5, under 14), max |p| 35925, residual 103, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 30942 ms
substep  680: max |u| 7644, max |v| 1230, max |vel| 3195, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 3, under 12), max |p| 36011, residual 91, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 31871 ms
substep  700: max |u| 7831, max |v| 2284, max |vel| 4556, above row 4: 22, in AIR cells 0, FLUID cells 157 (over 3, under 12), max |p| 36121, residual 70, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 32801 ms
substep  720: max |u| 7629, max |v| 1146, max |vel| 2754, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 1, under 11), max |p| 36018, residual 54, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 33729 ms
substep  740: max |u| 7621, max |v| 1704, max |vel| 3571, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 1, under 11), max |p| 35986, residual 98, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 34656 ms
substep  760: max |u| 7616, max |v| 851, max |vel| 2409, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 1, under 11), max |p| 36014, residual 153, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 35581 ms
substep  780: max |u| 7612, max |v| 863, max |vel| 2387, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35960, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 36508 ms
substep  800: max |u| 7302, max |v| 1945, max |vel| 4623, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35930, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 37432 ms
substep  820: max |u| 7315, max |v| 2032, max |vel| 5042, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35930, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 38357 ms
substep  840: max |u| 7148, max |v| 1685, max |vel| 2998, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 1, under 10), max |p| 35867, residual 71, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 39283 ms
substep  860: max |u| 7393, max |v| 952, max |vel| 2082, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35956, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 40209 ms
substep  880: max |u| 7463, max |v| 795, max |vel| 2446, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 41134 ms
substep  900: max |u| 7423, max |v| 819, max |vel| 2732, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 42057 ms
substep  920: max |u| 7421, max |v| 817, max |vel| 3111, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 42982 ms
substep  940: max |u| 7231, max |v| 960, max |vel| 2622, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 43907 ms
substep  960: max |u| 7193, max |v| 999, max |vel| 2563, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 44833 ms
substep  980: max |u| 7170, max |v| 1024, max |vel| 2523, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 45768 ms
substep 1000: max |u| 6296, max |v| 2198, max |vel| 3813, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 46712 ms
substep 1020: max |u| 6339, max |v| 2244, max |vel| 5068, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 47666 ms
substep 1040: max |u| 6575, max |v| 2479, max |vel| 6056, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 48608 ms
substep 1060: max |u| 7860, max |v| 619, max |vel| 4472, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35917, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 49553 ms
substep 1080: max |u| 7000, max |v| 1894, max |vel| 4550, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35915, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 50494 ms
substep 1100: max |u| 7442, max |v| 804, max |vel| 3224, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35915, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 51439 ms
substep 1120: max |u| 7463, max |v| 783, max |vel| 3780, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35915, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 52380 ms
substep 1140: max |u| 7473, max |v| 759, max |vel| 3807, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35915, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 53321 ms
substep 1160: max |u| 7483, max |v| 731, max |vel| 3718, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35915, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 54263 ms
substep 1180: max |u| 7265, max |v| 1295, max |vel| 4336, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 1, under 10), max |p| 35935, residual 65, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 55195 ms
substep 1200: max |u| 7462, max |v| 775, max |vel| 3348, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35947, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0, 56122 ms
surface: top FLUID row per column 1 to 14 [1, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4], its fill in percent [75, 62, 62, 50, 50, 100, 75, 87, 100, 100, 100, 100, 87, 62], particles above it [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
bottom row 14 p per column 1 to 14 [35947, 35947, 35947, 35947, 35946, 35944, 35942, 35938, 35931, 35921, 35914, 35907, 35902, 35900] (hand-set 36036)
centre column 8, rows 1 to 14 (type, fill percent, p against the hand-set p, v face above, particles):
  row  1: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above      0, 0 particles
  row  2: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above     19, 0 particles
  row  3: AIR   fill   0%, p      0 (hand-set      0, over by     0), v above     19, 0 particles
  row  4: FLUID fill  87%, p   3257 (hand-set   3276, over by   -19), v above     19, 7 particles
  row  5: FLUID fill 100%, p   6517 (hand-set   6552, over by   -35), v above     16, 8 particles
  row  6: FLUID fill 100%, p   9779 (hand-set   9828, over by   -49), v above     14, 8 particles
  row  7: FLUID fill 100%, p  13042 (hand-set  13104, over by   -62), v above     13, 8 particles
  row  8: FLUID fill 100%, p  16306 (hand-set  16380, over by   -74), v above     12, 8 particles
  row  9: FLUID fill 100%, p  19574 (hand-set  19656, over by   -82), v above      8, 8 particles
  row 10: FLUID fill 100%, p  22845 (hand-set  22932, over by   -87), v above      5, 8 particles
  row 11: FLUID fill 100%, p  26117 (hand-set  26208, over by   -91), v above      4, 8 particles
  row 12: FLUID fill 100%, p  29390 (hand-set  29484, over by   -94), v above      3, 8 particles
  row 13: FLUID fill 100%, p  32662 (hand-set  32760, over by   -98), v above      4, 8 particles
  row 14: FLUID fill 100%, p  35938 (hand-set  36036, over by   -98), v above      0, 8 particles
trace of 20 substeps from substep 1200: the highest particle 37 (row 1) and the fastest 69 (|vy| 3348):
  substep 1201 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -696, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1201 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -696 bottom   -776, vy  -3348 -> blended  -3313 ->  -3313, vx      0 ->      0, y 2.47 -> 2.47 | cells over 0, in AIR 0
  substep 1202 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -696, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1202 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -696 bottom   -777, vy  -3313 -> blended  -3280 ->  -3280, vx      0 ->      0, y 2.47 -> 2.46 | cells over 0, in AIR 0
  substep 1203 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -696, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1203 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -696 bottom   -778, vy  -3280 -> blended  -3249 ->  -3249, vx      0 ->      0, y 2.46 -> 2.46 | cells over 0, in AIR 0
  substep 1204 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -695, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1204 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -695 bottom   -780, vy  -3249 -> blended  -3219 ->  -3219, vx      0 ->      0, y 2.46 -> 2.45 | cells over 0, in AIR 0
  substep 1205 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -695, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1205 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -695 bottom   -781, vy  -3219 -> blended  -3191 ->  -3191, vx      0 ->      0, y 2.45 -> 2.45 | cells over 0, in AIR 0
  substep 1206 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1206 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -782, vy  -3191 -> blended  -3164 ->  -3164, vx      0 ->      0, y 2.45 -> 2.45 | cells over 0, in AIR 0
  substep 1207 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1207 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -783, vy  -3164 -> blended  -3139 ->  -3139, vx      0 ->      0, y 2.45 -> 2.44 | cells over 0, in AIR 0
  substep 1208 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -695, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1208 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -695 bottom   -782, vy  -3139 -> blended  -3115 ->  -3115, vx      0 ->      0, y 2.44 -> 2.44 | cells over 0, in AIR 0
  substep 1209 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1209 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -784, vy  -3115 -> blended  -3092 ->  -3092, vx      0 ->      0, y 2.44 -> 2.43 | cells over 0, in AIR 0
  substep 1210 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -693, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1210 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -693 bottom   -784, vy  -3092 -> blended  -3070 ->  -3070, vx      0 ->      0, y 2.43 -> 2.43 | cells over 0, in AIR 0
  substep 1211 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1211 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -784, vy  -3070 -> blended  -3049 ->  -3049, vx      0 ->      0, y 2.43 -> 2.43 | cells over 0, in AIR 0
  substep 1212 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1212 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -786, vy  -3049 -> blended  -3029 ->  -3029, vx      0 ->      0, y 2.43 -> 2.42 | cells over 0, in AIR 0
  substep 1213 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -695, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1213 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -695 bottom   -786, vy  -3029 -> blended  -3010 ->  -3010, vx      0 ->      0, y 2.42 -> 2.42 | cells over 0, in AIR 0
  substep 1214 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1214 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -786, vy  -3010 -> blended  -2992 ->  -2992, vx      0 ->      0, y 2.42 -> 2.41 | cells over 0, in AIR 0
  substep 1215 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1215 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -787, vy  -2992 -> blended  -2974 ->  -2974, vx      0 ->      0, y 2.41 -> 2.41 | cells over 0, in AIR 0
  substep 1216 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -693, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1216 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -693 bottom   -788, vy  -2974 -> blended  -2957 ->  -2957, vx      0 ->      0, y 2.41 -> 2.41 | cells over 0, in AIR 0
  substep 1217 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1217 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -789, vy  -2957 -> blended  -2941 ->  -2941, vx      0 ->      0, y 2.41 -> 2.40 | cells over 0, in AIR 0
  substep 1218 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1218 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -790, vy  -2941 -> blended  -2926 ->  -2926, vx      0 ->      0, y 2.40 -> 2.40 | cells over 0, in AIR 0
  substep 1219 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -694, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1219 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -694 bottom   -791, vy  -2926 -> blended  -2911 ->  -2911, vx      0 ->      0, y 2.40 -> 2.40 | cells over 0, in AIR 0
  substep 1220 highest: from cell ( 1,  1) FLUID fill  75% faces top      0 bottom   -695, vy      0 -> blended      0 ->      0, vx      0 ->      0, y 1.00 -> 1.00 | cells over 0, in AIR 0
  substep 1220 fastest: from cell ( 1,  2) FLUID fill  87% faces top   -695 bottom   -790, vy  -2911 -> blended  -2897 ->  -2897, vx      0 ->      0, y 2.40 -> 2.39 | cells over 0, in AIR 0
GATE C, the sink rests within 600 substeps at the constants in force: FAIL (no rest within 1200 substeps; at 600: max |u| 7433, max |v| 3594, max |vel| 5378, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 12, under 23), max |p| 36050, residual 150, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0; at 1200: max |u| 7462, max |v| 775, max |vel| 3348, above row 4: 21, in AIR cells 0, FLUID cells 157 (over 0, under 10), max |p| 35947, residual 7, verdict 1, skipped 0, mercury row 14 vy 0, its cell 8 particles rho 1048576, supported true, landed at 157, support flips since 0)
the gated scenes took 172273 ms of wall time
```

### GATE verdicts under R27

| GATE | Verdict | Figure |
| --- | --- | --- |
| TwinProbeSolver matches LiquidTwinSolver over 20 substeps | PASS | hashes equal |
| (a) steam reaches row 4 within 240 at JACOBI_ITERATIONS 40 | PASS | min row 3 at substep 164 |
| (a) mercury reaches row 14 within 240 | PASS | max row 14 at substep 148; but the pool no longer sleeps (run 240, skipped 0, no asleep substep, where under R26 it slept from 219) |
| (b) pool rests within 240 from the hand-set p | PASS | 1 (the cold start 49, 41, 32, 29, 27 against 47, 41, 31, 29, 27) |
| (c) overfilled cell under 9 within 24 at 32_768 | PASS | 20 (131_072 holding 6 at substep 24) |
| A, the splash rests within 600 | FAIL | no rest within 1200; at 600: max \|u\| 69_291, max \|v\| 30_702, max \|vel\| 226_374 (3.5 cells per tick), 23 above row 4, 156 FLUID cells (21 over, 29 under), residual 372; at 1200: 43_527, 43_118, 84_697, 153 cells (37 over, 39 under) |
| B, the short pour rests within 600 | FAIL | at 600: 50_431, 12_917, 107_733, 18 above, 155 cells (47 over, 49 under), residual 1245; at 1200: 5821, 1790, 3145, 25 above, 157 (8 over, 17 under) |
| C, the sink rests within 600 | FAIL | at 600: 7433, 3594, 5378, 21 above, 157 cells (12 over, 23 under); at 1200: 7462, 775, 3348, 21 above, 157 (0 over, 10 under) |

### Why, and the fallback

Stage 5 saves the faces right after stage 4's full pass (`LiqWallZero.run`, then
`LiqSaveVel.run`), so a face between two AIR cells is saved at 0 every substep. Under R27
that face holds the extrapolated value at stage 13, and the FLIP blend's delta on it is
the whole value rather than the change the grid stages made: a surface particle in the
upper half of its cell, whose u sample weighs the row above, and every carried film take
a kick of the surface's horizontal velocity per substep instead of its increment. The
surface accelerates itself (A's max |vel| 226_374 at substep 600 against 2284 at 100
under R26; 21 to 47 over-full cells where R26 had 0 to 5), the pools tear up instead of
settling, and the tracer scene of probe 1, which slept at 219, runs to the end. The
fallback the ruling named is taken: stage 12 stays stage 4's full pass (`run_walls` and
its test removed; the stage-12 code is the commit before this round's), and design 6.2,
6.1 stage 12 and the three docstrings now say what is sampled: the kept faces mixed with
zeros, a carried particle reading the kept faces of the cell below it in its lower half
and zeros above. The change that would let R27 stand is to extrapolate the saved field of
stage 5 the same way (or to save after the extrapolation), so that the delta on an
extrapolated face is the change and not the value; it is a design change for the
controller, not this round's. Under the fallback the replays are the R26 commit's
(every pin unchanged), and ruling R28 (the grid's top edge is open sky for the pull of
R26: `at_free_surface` returns true in the top row, the hole test's cell 2 reads 0)
moves no replay, no scene holding a FLUID cell in row 0.

### Facts established by the reruns

32. Under R27 as built (a wall-only stage 12) no disturbed scene rests within 1200
    substeps and probe 1's tracer scene no longer sleeps; the pools are torn up (A at
    max |vel| 226_374 with 21 over-full cells at substep 600), the FLIP delta on a face
    saved at 0 being the whole extrapolated value.
33. The field stage 13 samples under the fallback is the kept faces mixed with zeros; the
    extrapolation of stage 10 serves the viscosity alone, as it did through Tasks 9c to
    9e, whose figures and pins stand.
34. R28 changes no figure of either probe.

## Poured pools: three pumps traced, no law-set found (plan Task 16b, 2026-11-11)

The question. Scenario 2 of design 9 (water poured onto mercury settles with the mercury
under the water, an interface of one row, the solver asleep) did not hold on the twin:
after Task 16's scenarios no poured two-liquid scene came to rest. Why not, and is there
a set of laws under which poured pools rest and sort? The record is
`tests/perf/liquids/poured_pools/`: three reports, and the candidate laws and the probes
as one patch against `d3df064`. None of it is in the tree, and no candidate law was built.

### Method

Three steps in a scratch copy of `d3df064`, every candidate law a switch, default off.

1. The substep instrumented stage by stage on the smallest scenes that do not rest: what
   each stage stores, the cells stage 7 corrects, and every crossing of a cell face with
   the stage that last wrote the particle.
2. The candidates one at a time on a short list (the fill at 11/16 of a cell a tick, a
   level two-liquid pool with a drop, the acceptance pour), then sets of them on a family
   of 58 scenes: 11 one-liquid fills, 11 two-liquid scenes, 36 generated two-liquid pours.
   The criteria: at rest (every later tick's substeps skipped), every column sorted, mixed
   cells in at most one row, no cell above a cell and a particle, and for one liquid a
   flat top row.
3. Three traces built down to the smallest failing scene of each kind, then the family
   once more.

### The figures that matter

The band and the particle: the correction's band is 20_960 quanta, 2 percent of a cell. A
particle is 43_691 to 131_072, 4 to 12 percent.

Under the laws in force, those now in the tree with ruling R91's split, read with the
record's probe:

- One liquid: the fill at half a cell a tick rests (asleep from tick 25); at 11/16 of a
  cell a tick it does not within 300 ticks (4 particles moving at up to 2_433).
- Laid level: the layer rests and no particle in it ever moves. The full row of water
  on mercury is asleep from tick 13 (20 before ruling R91), level layers of 2, 4 and 6
  eighths of a cell from ticks 12, 13 and 13; before ruling R91 the level layers of 4
  and 6 eighths did not rest within 200 ticks (87 particles moving at up to 33_239, and
  49 at up to 8_998).
- Laid unevenly, as whole cells from the left ledge: the layer of 6 eighths settles and
  is asleep from tick 38, sorted. Those of 2 and 4 eighths do not rest in 300 ticks (54
  particles moving at up to 44_668, and 80 at up to 51_709), nor does water at 6
  eighths on six cells beside five empty (93 at up to 23_941).
- Poured, two liquids: none of the 13 scenes tried rests within 300 ticks. The
  acceptance pour (5 cells of water onto 8 of mercury) has 107 particles moving at up to
  35_567; the eight pours of a full row beside the well have 94 to 219 moving at up to
  5_897 to 51_440; the laid full row disturbed by one tick of the stream does not rest
  either.

Under the candidate laws, none of them built. Single laws ran on the short list; seven
sets ran on the family, 250 to 400 ticks a scene, at the laws of `d3df064`:

  | candidate laws | at rest of 58 | every criterion |
  |---|---|---|
  | K1+K3+K4+K6 (H1) | 32 | 12 |
  | H1 + K7+K8+K9 | 24 | 18 |
  | the same + K13 | 21 | 18 |
  | H1 + K7+K9+K13+K14 | 26 | 15 |
  | the same + K17 | 27 | 15 |
  | K3+K11+K15 | 38 | 4 |
  | H1 + K7+K9+K15+K17 | 30 | 12 |

- With bands a particle wide (H1) all eleven fills from 6/16 to 16/16 rest within 46
  ticks.
- The class no set cured is the pour that leaves a top layer between about a quarter and
  three quarters of its row: under H1 + K7+K8+K9 none of the 24 generated pours of 3 and
  6 cells rests and all 8 pours of a full row beside the well rest sorted. Without the
  candidates those 8 do not rest.
- In the acceptance pour's churn under three candidate sets (K1+K3+K4+K6+K7+K8+K9,
  K3+K11, K3+K11+K12) stage 13 makes 87 to 96 percent of the moves that raise
  potential, and still does with the correction kept out of the velocities.
- The smallest scene that churned under a candidate set: water at 6 eighths on six
  cells of a full mercury row, with bands a particle wide (K1+K3+K4+K6). In the one
  column traced, a mercury cell holding nine particles for eight places is pushed at
  an excess of exactly a particle, two mercury particles cross up together, both fit
  back and fall: a period of 3 to 5 substeps, 71 crossings up in 240 substeps.

### Outcome

No candidate law is built (ruling R89); the one law that changed is ruling R91's split,
which the review of this work raised. Scenario 1 is met at the tested amount and scenario 2
for water laid on mercury (`scenario_2_water_laid_on_mercury`). Scenario 2 as poured is
unmet, and what to do about it is the user's decision. Design 6.4, 9 and 10 carry the
amendments.

### Facts established by the probe

35. A poured pool's rest depends on the amounts: an interior cell need not rest where no
    whole number of particles brings its fill within the correction's band (it still
    rests where its push reaches no particle: two fills of step 1).
36. Step 1 found three pumps in a poured two-liquid pool: stage 7 hunting on a cell no
    whole number of particles fills, the pull drawing the lighter liquid into a hole of
    the heavier layer, and an over-full cell of the heavier layer venting upward into a
    thin lighter layer. The third is traced in outline, and that the flux goes by the
    lightest face is a reading of the solve, not a measurement.
37. Under the laws in force no poured two-liquid scene tried rests. No set of the
    candidate laws K1 to K21 rests and sorts the family; the best meets every criterion
    in 18 of 58 scenes, and the class none cured is the partial top layer.
38. With every particle at its own weight (K13, R24 withdrawn) a lone tracer's pool
    never rests: the projection answers the heavy cell on the floor with flow. R24 stays.
39. The cell type is binary at half a cell and a FLUID cell carries a whole cell's head:
    128 of 150 sideways crossings in a churning one-liquid layer are from a FLUID cell
    into an AIR cell by stage 13. Placing the free surface by the fill (K15) cuts the
    type flips from 350 to 52, leaves a cell between 0.5 and 0.7 of a cell without a
    push, and lets a drive under the rest speed keep a moving particle moving.
40. In the one column traced, the push and the fit test each act on more than one
    particle a substep: the push at one particle over throws the pair at the face, and
    two particles fit into room for one. The pours' churn is taken to be this cycle and
    was not traced again. No law tried on stages 7, 13b and 14 cures it; choosing the
    particle that moves is another design of them.
41. Ruling R91 (a split's half stays in its particle's cell) came of this work's review.
    Since it level laid layers of 2, 4 and 6 eighths rest with no particle moving, where
    those of 4 and 6 eighths did not. Of the layers laid unevenly that of 6 eighths
    rests at tick 38 and those of 2 and 4 eighths do not within 300 ticks. The poured
    scenes still do not rest.

## The 96x72 scenarios on the device and the G6 probe (plan Task 22a, 2026-11-11)

The five acceptance scenarios of design 9 at the game's size on the GPU solver, on Metal
and on Vulkan, with committed hashes (`tests/integration/liquids/test_liquid_scenarios_gpu.gd`,
`GOLDEN_96_*`), and the perf probe of design G6 (`tests/perf/liquids/gpu_probe.gd`). No law
and no line of the solver changed for either: the laws are those of `e1a6777`.

Fix round 1 (2026-11-12, after the review of Task 22a; ruling R136) restated this section
where the review found it to conclude more than its figures carry: the gates are now given
for two regimes, the engine catching up and the engine keeping its frames, from two phases
the probe gained (`kept` and `place`: the solver driven alone) and from the wait before a
frame's call read by the frame's place in the tick; the eruption's account names the laws
that make it, with its reproduction as a probe (`tests/perf/liquids/eruption_probe.gd`);
and every clause recorded as unmet has a guard in the test. No law and no code line of
`src/` changed for it either, and no pinned hash moved.

Fix round 2 (2026-11-12, after the re-review of fix round 1; ruling R144) restated it once
more where a conclusion about the kept regime was carried by frames that were not in it.
The probe now counts the frames the engine did not keep by what makes them so (run at once
behind the frame before, or begun early), by the frame's place in the tick, and gives gate
1's figure apart for the frames the engine kept; the two phases of the solver alone were
run again on both drivers for it. With the boundary last the solver alone is under gate
1's budget in the frames the engine kept, and "over both budgets in both orders" is
withdrawn for it; the wait of the frame after the tick frame is the catch-up's, made by a
tick frame longer than the display's interval. The eruption's probe prints the cell's type
(its row with an eighth of air is no `FLUID` cell), and the guard of `fill_10`'s "within
50 ticks" takes a pin of -1 for what it is. No law and no line of `src/` changed for it,
and no pin moved.

### Environment

| Item | Value |
| --- | --- |
| Godot | 4.6.2.stable.official (71f334935), `OS.is_debug_build()` true (the editor binary) |
| CPU / OS | Apple M5 Max, arm64, macOS 27.2.1 (Darwin 27.2.0) |
| Metal | Metal 4.0, Forward+, device `Apple M5 Max (Apple9)` |
| Vulkan | Vulkan 1.2.283 through MoltenVK (`--rendering-driver vulkan`), the same GPU |
| Substances | the unit fixture `CellTestHelpers.make_props` |
| Display | 120 Hz, vsync on (the probe's own line; fix rounds 1 and 2) |
| Date | 2026-11-11; fix rounds 1 and 2 on 2026-11-12 |

Commands (each opens a window, but the last):

```
godot --path . -d --script tests/integration/run_integration_tests.gd
godot --path . -d --rendering-driver vulkan --script tests/integration/run_integration_tests.gd
godot --path . --script tests/perf/liquids/gpu_probe.gd
godot --path . --rendering-driver vulkan --script tests/perf/liquids/gpu_probe.gd
godot --path . --script tests/perf/liquids/gpu_probe.gd -- --only=kept,place
godot --path . --headless --script tests/perf/liquids/eruption_probe.gd
```

Logs. Every figure of this section stands on a log of the plan's ledger,
`.superpowers/sdd/2026-11-02-liquids-integer-solver/task-22a-logs/` (the ledger is not in
git), and a log is named in brackets where a figure or a conclusion leans on it. Task
22a's: `w4-probe-metal.log` and `w5-probe-vulkan.log` (the probe whole), `w8` to `w11`
(two of its phases run again alone), `twin-dry/<scene>.log` (each scene on the twin by
the test's own functions) and `twin/` (the scenes explored and the eruption traced). Fix
round 1's begin `fix1-`: `fix1-w5-probe-metal.log` and `fix1-w4-probe-vulkan.log` (the
probe whole with its new phases and lines, each run alone on the machine, with
`fix1-w5-beside.log` and `fix1-w4-beside.log`, which list every Godot process that ran
beside it: none), `fix1-eruption-probe.log`, `twin/fix1-eruption-smallest.log` and
`twin/fix1-deep-calm.log`. Three earlier runs of the probe in fix round 1 are kept and
are not of record, because another session's Godot processes ran beside them:
`fix1-w1-probe-only-metal.log` (the two new phases alone, in their first form, beside
headless runs), `fix1-w2-probe-metal.log` and `fix1-w3-probe-vulkan.log` (the probe
whole, beside windowed runs).
Fix round 2's begin `fix2-`: `fix2-w2-probe-metal.log` and `fix2-w1-probe-vulkan.log` (the
two phases of the solver alone, `-- --only=kept,place`, with the frames the engine did not
keep; each run alone on the machine under the lock of ruling R146, with
`fix2-w2-beside.log` and `fix2-w1-beside.log`, which list every Godot process every 5
seconds: none but the probe's own), `fix2-eruption-probe.log` (the probe with the cell's
type) and `fix2-red.log` (the guard of "within 50 ticks" and a pin of -1).

### The scenarios: method

A scene is the sandbox's vessel (`Vessel.build(CellWorld.new(96, 72), IRON)`, full of air at
ambient, run seed 42) under `CellTick`, built as the 16x12 scenes of
`tests/unit/test_liquid_scenarios.gd` are (`LiquidScenarios96`), with a GPU solver put where
the fixture's twin stands. At every hash point of every scene: the T2 identity of the
bridge per substance and for the energy (`LiquidTestHelpers.books_hold`, chained), the
mirror law of design 7.4, the substeps the tick before ran and skipped, and the state's
particles. A scene's hash is pinned only where it repeats: on the run that reads every
hash point (the tick's substeps in one call of twelve), on a second run with nothing read
between the ticks and the substeps in six calls of two (the game's frames), with the
solver's skip off where the first run skipped a substep, and on both drivers. The twelve
hashes below were first read on the twin, headless, by the test's own functions (the twin
takes 2 to 17 seconds a tick at this size and is not run by the test), and then on the
device: **the twin, Metal and Vulkan agree on every one of the twelve**, and on every
clause, met or unmet.

| scene | design's scenario | ticks | hash at the last hash point | runs equal | what holds |
| --- | --- | --- | --- | --- | --- |
| `fill` | 1, the design's 30 ticks of the spigot and 50 more | 80 | -8382461700700063830 | 2 (no substep is ever skipped) | the rates, the water, the books, no gas; **rest and flat top unmet** |
| `fill_10` | 1, the 16x12 scene's own ten ticks | 75 | 3060436901600133617 | 3 | rests in the middle of a tick, asleep, no gas; **at the 58th hash point after the spigot's last tick, and as a film** |
| `laid` | 2, water laid unevenly (all of row 68 but the last two cells) | 60 | 5489308043433009344 | 3 | settles, sorted, one interface row, asleep from tick 55 |
| `laid_scaled` | 2, the 16x12 layer scaled (6 eighths of the row from the left) | 100 | 94023225705409093 | 3 | the books and the mirror; **does not rest, erupts at tick 88** |
| `level` | 2, the level laid row | 24 | -4124378582690384116 | 3 | no particle ever moves, asleep from tick 13 |
| `poured` | 2 as the design words it, 30 ticks of water onto mercury | 90 | 5357499696399662226 | 3 | the rates, the amounts, the books; **does not rest, not sorted** |
| `calm` | 3, the floor row and the well, pressure at 0 | 11 | -3305144201358942931 | 3 | repeats from tick 1, 2 substeps run in all |
| `calm_fixed` | 3, the cauldron half full, pressure at its fixed point | 8 | 6659860000161495991 | 3 | repeats from the first tick, 1 substep run in all, 19_016 particles |
| `bubble` | 4 | 34 | -4813407131162684161 | 3 | every clause |
| `wash` | 5, the scaled 30 ticks of the stream | 60 | -4643413186744085162 | 2 (no substep is ever skipped) | every clause of the scenario; the water does not rest (not a clause) |
| `drop` | a pool that comes to rest in the middle of a tick | 40 | -1213447474888423565 | 3 | rests after 5 of a tick's 12 substeps |
| `ledge` | a pool at rest woken by a change of the obstacle mask | 32 | 2275749210770671370 | 3 | woken by the mask alone, 3 particles pushed out |

And apart: a save at tick 7 of `fill` loaded onto a new device ends at `fill`'s hash; the
two calm pools, unread, cost `[dispatches, reads]` = `[29, 1]`, `[810, 1]`, `[789, 1]` and
then `[0, 0]` at every tick, the figures of the 16x12 scene `rest`.

### Since the settling plan's Task 20 (2026-12-23): the twelve scenes under the settle stage

The table above and the section below hold for the laws before the settle stage. With the settle stage in the device's substep (Task 20), the four rest scenes meet every clause of `LiquidScenarios96.rest_clauses`, on the twin and on both drivers. The test labels no clause UNMET, and `stale_unmet` is gone. laid, laid_scaled and poured run 70, 130 and 160 ticks (rulings R312 and R316). Every hash and figure was re-taken from the twin, headless, through the test's own functions. The device holds them on Metal and on Vulkan: the windowed runner passed 11 of 11 on each. Each gate's driver was read from its log's driver line (2026-12-23, fix round 1). The Vulkan gate of commit 4928deb is the controller's run, `gate_windowed_vulkan_task20_controller.log`. The log first filed as the Vulkan gate ran on Metal (its flag never reached Godot) and is now `gate_windowed_metal_unflagged_task20.log`. The full list, old and new, is in `tests/perf/liquids/settling/logs/device/task20.md`, part 5.

| scene | ticks | hash at the last hash point | what holds |
| --- | --- | --- | --- |
| `fill` | 80 | -607841409693636938 | every rest clause; asleep from tick 68 |
| `fill_10` | 75 | -3352230652952975550 | every rest clause; at rest at tick 44, at a tick's edge |
| `laid` | 70 | -7634901640062891814 | sorted, asleep from tick 61, no air trapped |
| `laid_scaled` | 130 | 4544914863940141912 | every rest clause; asleep from tick 95; nothing by the sky |
| `level` | 24 | 1545591180102074579 | asleep from tick 13 |
| `poured` | 160 | -4206206308385234683 | every rest clause; asleep from tick 117 |
| `calm`, `calm_fixed` | 11, 8 | unchanged | unchanged |
| `bubble` | 34 | -5107289595792772519 | every clause. The SET_ENERGY edits are each the cell's liquid share (ruling R318), [0, 17, 3, 3] over ticks 3 to 6, -6 to +7 quanta from ambient |
| `wash` | 60 | 10458800410092856 | every clause of the scenario |
| `drop` | 40 | -3779104518951670680 | rests after 7 of a tick's 12 substeps |
| `ledge` | 32 | -4447452997344143391 | woken by the mask; the settle stage carries the pushed water on (ruling R317) |

The calm pools' costs at rest are now `[29, 1]`, `[1098, 1]`, `[1077, 1]`, then `[0, 0]`. A substep is 89 dispatches, the settle stage's 24 among them.

### Since the settle stage keeps a pass's class sums (the settling plan's Task 20b, 2026-12-23)

The settle stage's device form (the pack `tests/integration/liquids/liquid_settle_pack.gd` and `src/shaders/liquids/liq_settle.glsl`) forms a class's slopes (`slopes`) and the next class under a density (`next_class`) once a pass, and reads them again from a memo of the pass: `CLASS_MEMO = 8` classes and `UNDER_MEMO = 9` askings, emptied by `begin_pass`. A class or an asking past the room is walked at every asking, so the two figures bound the memo and never a result. The memo rests on the stage's own order: between `begin_pass` and `apply_best` nothing that the two walks read is stored. Nothing the stage gives changed: the twin is untouched, no pin, hash or judged figure moved, every scene above holds its committed hash on both drivers, and the windowed runner passed 11 of 11 on Vulkan and on Metal. The record, with every run, is `tests/perf/liquids/settling/logs/device/task20b.md`. The step counts behind the change are the cost probe's (`tests/perf/liquids/settling/diagnosis/device/task-20/cost-probe/task-20-cost-probe.md`, items 1 to 3).

The times, on the M5 Max, before (Task 20's logs, a quiet machine) and after. **The after runs were taken with other programs loading the machine** (the 1-minute load in brackets); the before runs at a load of 0.6 to 3.8:

| measure | Vulkan before | Vulkan after | Metal before | Metal after |
| --- | --- | --- | --- | --- |
| poured, the longest call of twelve substeps | 1085.6 ms (tick 58) | 367.8 ms (tick 58) [10] | 1088.2 ms (58) | 375.8 ms (64) [5 to 7] |
| poured, the mean call over 159 | 243.5 ms | 101.0 ms | 244.0 ms | 107.0 ms |
| poured, calls at or over 100 ms / 500 ms | 89 / 22 | 80 / 0 | 89 / 22 | 83 / 0 |
| wash, the longest call | 106.9 ms | 74.9 ms | 106.9 ms | 78.7 ms |
| fill, the longest call | 88.8 ms | 55.4 ms | 88.3 ms | 57.0 ms |
| poured at tick 57, the settle stage's phases 0, 1, 2, 3 alone | 46.8, 36.8, 29.0, 0.9 ms | 21.9, 10.2, 6.5, 0.8 ms [9] | | |
| clause 12, its slowest run (`edge_fill_at_the_words_end`) | 737.7 ms | 645.2 ms [2.4] | 771.3 ms | 810.1 ms [9 to 32] |
| the crowded cell of 1200 particles, phase 0 / phase 2 | 399 814.6 ms / stopped at 600 s | 44 084.4 / 47 565.3 ms [4] | | |

The Vulkan counts before (89 / 22) are those of the second of Task 20's two Vulkan runs in `submissions_vulkan_task20.log` (its longest call 1091.4 ms, its mean 243.7 ms); the first run, which gives the 1085.6 and 243.5 above, printed no counts. Every scene but poured has its longest call under 100 ms on both drivers (before: every scene but poured and wash). The crowd of 64 to 512 particles takes what it took (4 to 25 ms on the device). The device's words equal the twin's in every one of these runs.

The same runners again on a quiet machine (the controller's taking the same evening, the 1-minute load 1.6 to 1.8; logs `*_quiet_task20b.log` beside the record), every hash equal to its pin:

| measure | Vulkan | Metal (two runs) |
| --- | --- | --- |
| poured, the longest call of twelve substeps | 352.2 ms (tick 58) | 355.4 and 355.5 ms (tick 58) |
| poured, the mean call over 159 | 96.0 ms | 96.9 and 97.0 ms |
| poured, calls at or over 100 ms / 500 ms | 81 / 0 | 83 / 0 in both |
| wash, the longest call | 70.3 ms | 78.3 and 77.8 ms |
| fill, the longest call | 57.2 ms | 56.6 and 56.4 ms |
| poured at tick 57, the settle stage's phases 0, 1, 2, 3 alone | 19.6, 10.2, 6.5, 0.8 ms | 20.3, 10.2, 6.5, 0.8 ms |
| the same four phases in the twin, GDScript on the CPU | 25.5, 26.2, 23.0, 5.2 ms | 25.7, 26.2, 23.0, 5.2 ms |

So at that tick the stage's four phases take 37.1 ms a substep on the device (113.5 ms before) against 79.9 ms in the twin, and about half of poured's calls of twelve substeps (81 to 83 of 159) are still at or over the tick's 100 ms.

No threshold is set on any of these times. The stage's other walks (`read_key`, `first_of_key`, `is_paced`, `gain_of`, the enumeration walks, `exchange_with`, `change_receiver`) are as they were.

### The scenarios: what is unmet, with its figures

Under the laws in force a poured pool's rest depends on the amounts and no poured
two-liquid scene rests (design 6.4, 9; rulings R89, R93). In the test each of the nine
clauses a judge labels UNMET (the rest, the sleep and the flat top of `fill`; "within 50
ticks" and the flat top of `fill_10`; the rest and the layering of `laid_scaled` and of
`poured`) is pinned by replay and has a guard on its pin (`stale_unmet`): a pin that
would say the clause is met fails the scene, a flat top being read against the open
width of the pinned row, and "within 50 ticks" on a pin that names a hash point at rest
(a pin of -1, no rest at all, is not met and gives no line: fix round 2, `fix2-red.log`).
At 96x72, where the stream falls 57 rows and lands at eight cells a tick:

- **Scenario 1, rest and flat top: unmet at the three amounts tried** (the plan's rule: the
  16x12 scene scaled and two more, no hunting).
  - The design's figures, which are also the 16x12 scene scaled by the vessel's shape
    (fifteen cells: the well and 14 / 23 of the floor row, as five cells are the 16x12
    well and 4 / 7 of its floor row): at the hash point of tick 79, the fiftieth after
    the spigot's last, **140 particles move, the fastest at 41_424**; no substep of the
    run was skipped; the top liquid row is row 68 with 1 of its 33 cells `FLUID`, 13
    `FLUID` cells in all. The stream is long in landing: the highest row that holds a
    particle is the nozzle's until the hash point of tick 30 and row 68 only from that
    of tick 63, so 33 of the design's 50 ticks pass before the last water is in the
    pool (`twin-dry/fill.log`, `top`). The clause is unmet all the same: on the twin to
    tick 139, 74 moving at 21_754 (`twin/fill30.log`).
  - The 16x12 scene's own ten ticks (five cells): **at rest at the hash point of tick
    67** (3 substeps of tick 66 run, 9 slept through), the 58th after the spigot's last
    tick, 9, counted as tick 79 above is the fiftieth after tick 29, and so outside the
    design's 50; the pool is the well and a film of 4 / 23 of a cell on the floor row,
    under the half cell that types a cell `FLUID`: 0 of the top row's 23 cells are
    `FLUID`, so "flat" as the design counts it is unmet too.
  - 48 ticks (24 cells, the amount at which the well and the floor row hold whole
    cells): on the twin, not on the device, to tick 159: **104 particles moving at up to
    20_820**, top row 68 with 3 of 33 `FLUID`; hash at tick 159 -8211556568381471875.
- **Scenario 2 as laid: met at one amount of three.**
  - The 16x12 layer scaled, 6 eighths of row 68 as whole cells from the left ledge (24
    full cells, 6 eighths, eight empty): does not rest. At tick 59, where the 16x12
    scene is asleep, 117 particles move at up to 33_937. Then the eruption below; at
    the hash point of tick 99, **316 moving, the fastest at 223_061**, 6 columns with
    water under mercury, 23 cells holding both, half a cell of mercury gone by the sky.
  - The 16x12 scene's own events (8 full cells and 2 eighths): on the twin to tick 99,
    106 moving at up to 12_528, 1 column unsorted, 11 cells mixed.
  - The 16x12 scene's shape at its right end, every cell but the last two (30 full
    cells and 6 eighths): **settles and rests layered**, 47 particles moving at the
    most, at rest after 5 substeps of tick 53, asleep from tick 55. This is the scene
    `laid`.
- **Scenario 2 as poured (the form the owner will see in the sandbox): unmet.** At the
  hash point of tick 89, the fiftieth after the spigot's last, **310 particles move, the
  fastest at 47_248**; 1 column holds water under its highest mercury and 15 cells hold
  both. On the twin to tick 159: 299 moving at 47_294, 9 columns unsorted, 35 cells
  mixed.
- **Scenario 5's water does not rest** within 60 ticks (the pool of `fill`); the
  scenario's own clauses hold: three erosions of the pile's edge, 76_605 quanta in all,
  each the rate law's figure on its tick's readback; sediment seen left of the stream's
  column; all the sand powder again from tick 42; the sand conserved at each of the 60
  hash points.

### The eruption of the scaled laid layer (ticks 86 to 99)

The churning layer closes over air and the gas pass traps it: four requests of
`KIND_GAS` in the run (ticks 35, 77, 86 and 97; 98_304, 65_536, 262_144 and 492_801 of
air). The third, a quarter of a cell trapped in the mercury row's (49, 69) at tick 86,
rises into (49, 68). At substep 6 of tick 87 that cell holds the bubble's 262_144 of air,
262_144 of water in two particles and 131_072 of mercury in one, 0.625 of a cell,
`FLUID`. Traced on the twin, substep by substep:

- stage 3 ranks the cell's substances by amount, the lower id on a tie (ruling R23),
  over sums to which stage 2 adds every particle's amount whatever its kind: the
  bubble's air and the water tie at 262_144 and **air, the lowest id there is, is the
  cell's dominant substance**;
- stage 3b loads a particle that rests in its medium at the medium's density (ruling
  R24, by ruling R22's support rule). With a gas as the medium every liquid of the cell
  is heavier than its medium, so the rule asks `LiqBuoyancy.carried_below`, and the
  full mercury cell below carries the cell's water and mercury: they weigh as air.
  `mass` 786 and `rho` 1257, the floor of that mass over the cell's fill (air's
  `density_q` is 1258, mercury's 14_155_776), `inv_rho` 54_669_432 against mercury's
  4854;
- stages 8 and 9 weigh a face between two `FLUID` cells by the mean of their `inv_rho`,
  27.3 million here where water's is 65_536. In the solve the cell takes its ring's
  weighted mean and each ring cell, bound to it by that weight, takes the cell's old
  value: a two-cycle that the forty sweeps hand back nearly as they found it. So the
  pressure difference that stood between the cell and its ring, the pool's own
  hydrostatic step or its motion, still stands when stage 9 multiplies it by that
  weight: `u` +3_093_263 and -3_092_139, `v` +2_998_184 and -3_170_073, 46 to 48 cells
  a tick, where the cap is ten;
- of the 48 particles the trace lists around the cell, 31 stand at the cap on an axis
  after that substep (mercury at (655_360, -655_360) and its like) and 36 at 300_000 or
  more, and are thrown; the pressure then swings to 3_631_248 and -5_378_967 around
  the well (`twin/geyser.log`, `twin/geyser2.log`).

Stage 7's pull on the under-full cell (ruling R26), which Task 22a's account named as
the third law, has no part in it: with the pull taken out of the cell's divergence the
faces are the same (below).

At the hash point of tick 88 the largest speed is 648_808 (50_008 at the most before
it); liquid reaches the sky row from tick 97 and 524_288 of mercury has left the world
by tick 99, booked by the bridge's sky figures. The books and the mirror law hold at
every tick through it, no particle stands in a wall and nothing is logged: by the
task's list this is no defect of the books or of the device (the twin does it, and
Metal and Vulkan reproduce its hash), it is what the laws do.

The condition, by the laws: a `FLUID` cell in which a gas's amount ties or passes each
liquid's, whose liquids the cell below carries (the floor, an obstacle, or a full cell
whose majority is not lighter than they), next to cells at another pressure. A full
cell below is not needed and neither is a second liquid: one liquid on the floor does
it. `tests/perf/liquids/eruption_probe.gd` is the smallest reproduction, the review's,
homed here (headless on the twin, under two seconds, no line of `src/` changed): a
vessel of 5 by 6 cells, six cells of one liquid laid full and run to rest so that the
pressure is the solver's own, six of the eight particles of the floor row's middle
cell taken out and one gas particle of air put in, then one substep by the twin's own
`run_substeps` (`fix2-eruption-probe.log`; the row prints the cell's type since fix round
2, the other integers are those of `fix1-eruption-probe.log`):

| the cell (2, 4) after the swap | the cell's type as stage 3 wrote it (its fill; `FLUID` from 524_288) | dominant substance, `rho`, `inv_rho` | the largest speed of a particle after one substep | particles at the cap, 655_360 |
| --- | --- | --- | --- | --- |
| a quarter of water and an eighth of air | `AIR`, not `FLUID` (393_216) | water, 699_469, 98_245 | 3180 | 0 of 43 |
| a quarter of water and a quarter of air | `FLUID` (524_288) | air, 1258, 54_625_975 | 264_397 | 0 of 43 |
| a quarter of mercury and an eighth of air | `AIR`, not `FLUID` (393_216) | mercury, 9_437_602, 7281 | 3246 | 0 of 43 |
| a quarter of mercury and a quarter of air | `FLUID` (524_288) | air, 1258, 54_625_975 | 655_360 | 17 of 43 |

The two rows with an eighth of air are a control of the swap and not of the ranking alone:
their cell holds three eighths, under the half cell that types a cell `FLUID`, so stage 3
types it `AIR` and the solve does not treat it as fluid. Between such a row and its case
two things change, the ranking and the cell's type (a quarter of water with no bubble,
typed `AIR` as well, gives the same 3180: `twin/fix1-eruption-smallest.log`, row 4). The
control that changes the ranking alone is the last row of the next table: three eighths of
water beside the quarter of air, the cell `FLUID` as in the case and water first.

Which law is needed was read by the review with one word replaced between two stages
of the twin's stage list run by hand (a diagnosis, not a proposal:
`review-22a-probes/scenarios/eruption_smallest.gd` in the ledger, run again as
`twin/fix1-eruption-smallest.log`), on the water row with the quarter of air:

| the substep | the cell's `rho`, `inv_rho` | pressure [the cell, left, right, above] after the forty sweeps (before them [6545, 6545, 6545, 3270]) | the cell's faces after stage 9 (`u` left, `u` right, `v` above) | the largest speed |
| --- | --- | --- | --- | --- |
| as built | 1258, 54_625_975 | [6181, 5139, 5139, 5115] | -434_788, 434_788, -441_526 | 264_397 |
| stage 7's pull taken out of the cell's divergence (ruling R26) | the same | [6441, 5399, 5399, 5374] | -434_788, 434_788, -441_943 | 264_721 |
| the cell's mass summed at each particle's own density (ruling R24's medium density not used) | 524_916, 130_915 | [-5714, -2857, -2857, -2726] | 4282, -4282, 7754 | 6678 |
| the cell's medium named by its liquids alone (ruling R23's ranking without the gas) | 524_916, 130_915 | [-5714, -2857, -2857, -2726] | 4282, -4282, 7754 | 6678 |
| the control that changes the ranking alone: three eighths of water beside the quarter of air (the cell `FLUID`, fill 655_360; water the larger sum) | 629_648, 109_139 | [-3036, -583, -583, -1206] | 3269, -3269, 5714 | 4951 |

The sweeps of the first row are the two-cycle: [5442, 6545, 6545, 6513], [6523, 5444,
5444, 5418], and so on to [5136, 6201, 6201, 6174] and [6181, 5139, 5139, 5115]. In the
mercury the pressure is [88_451, 88_451, 88_451, 44_223] before the sweeps and [88_068,
73_394, 73_394, 73_369] after, and the faces -6_116_125, 6_116_125 and -6_123_269.
The trace's own cell laid by hand (a quarter of air, a quarter of water and an eighth
of mercury over a full mercury cell) gives `rho` 1257, the faces 295_239, -295_239,
286_405 and -294_973 and a largest speed of 179_796.

What was not found is a way to it by the tick's own path with one liquid: four tries
at 16x12 (scenario 4's scene under a film, bubbles of a quarter to half a cell) gave
nothing, because the cell a rising bubble has just left is not full and so carries
nothing (the review's `eruption_one_liquid_tick.log`, in the ledger). Two liquids
churning make the cell easy to reach, which is an observation and not a condition. None
of the other eleven scenes reaches it; the 16x12 record does not mention it. For the
redesign of the settling stages: ruling R23's ranking with the gas in it and ruling
R24's medium density for what `carried_below` holds are each needed (either
counterfactual removes the eruption), and the multiplier is the face weight of stages
8 and 9.

**Update, 2026-12-20: cured by S19.** The settling redesign's amendment 1 (`docs/superpowers/specs/2026-12-14-liquid-settling-amendment-1-design.md`, 5.1, law S19) changes stage 3's ranking: in a cell that holds any liquid or sediment the leading substance is the largest of those, so a bubble no longer names the cell's medium, whatever share of the cell it takes. The settling probe's run of record on the tree with the amendment's laws built (Godot 4.8, not committed when this was written; `tests/perf/liquids/settling/REPORT.md`, "Run of record") runs the two `FLUID` rows of the table above as its `eruption` set, by the same `EruptionScene.row`, and its gate H7 reads them (`tests/perf/liquids/settling/logs/record/eruption.log`):

| the cell (2, 4) after the swap | the cell's type (its fill) | dominant substance, `rho`, `inv_rho` | the largest speed of a particle after one substep | particles at the cap, 655_360 |
| --- | --- | --- | --- | --- |
| a quarter of water and a quarter of air | `FLUID` (524_288) | water, 524_916, 130_915 | 3_272 | 0 of 43 |
| a quarter of mercury and a quarter of air | `FLUID` (524_288) | mercury, 7_078_516, 9_708 | 3_275 | 0 of 43 |

```
GATE H7 eruption: PASS (2 rows, a particle at the cap in: none)
```

Water is now the cell's leading substance and the cell weighs as water (the integers of the counterfactual row above in which the medium is named by the liquids alone, 524_916 and 130_915); in the mercury row mercury leads; in neither is a particle at the cap. The account above is the eruption as the laws then built made it, and stays as it was written.

### The figures of every scenario (the input of the cell-fill item, R65 and R124)

Read at every hash point; equal on the twin, on Metal and on Vulkan. "Fill" and
"portion" are the tick's readback (the largest sum of a cell's merge slots, and the
largest slot: one cell, one key), in quanta of `FRAC_ONE` = 1_048_576; the counts are a
cell's live particles before the boundary's merge (the readback's) and after it (the
state at the hash point).

| scene | largest fill of a cell | largest portion | particles in a cell before / after the merge | largest live count | spawn entries that waited | overflow entries | slow-road readbacks |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `fill` | 4_106_919 (3.92 cells) | 4_106_919 | 34 / 32 | 313 | 0 | 0 | 0 |
| `fill_10` | 2_053_458 (1.96) | 2_053_458 | 21 / 16 | 120 | 0 | 0 | 0 |
| `laid` | 1_310_720 (1.25) | 1_310_720 | 8 / 8 | 242 | 0 | 0 | 0 |
| `laid_scaled` | 2_097_152 (2.00) | 2_097_152 | 13 / 13 | 348 | 0 | 0 | 0 |
| `level` | 1_048_576 | 1_048_576 | 4 / 4 | 228 | 0 | 0 | 0 |
| `poured` | 3_538_943 (3.37) | 3_495_253 | 30 / 27 | 469 | 0 | 0 | 0 |
| `calm` | 1_048_576 | 1_048_576 | 8 / 8 | 192 | 0 | 0 | 0 |
| `calm_fixed` | 1_048_576 | 1_048_576 | 8 / 8 | 19_016 | 0 | 0 | 0 |
| `bubble` | 1_179_648 (1.125) | 1_048_576 | 9 / 9 | 193 | 0 | 0 | 0 |
| `wash` | 2_053_462 (1.96) | 2_053_462 | 26 / 17 | 328 | 0 | 0 | 0 |
| `drop` | 1_310_720 (1.25) | 1_310_720 | 10 / 10 | 199 | 0 | 0 | 0 |
| `ledge` | 1_048_576 | 1_048_576 | 8 / 8 | 291 | 0 | 0 | 0 |

On the twin, `fill` run on to tick 139 and the 48-tick fill to tick 159 reach the same
maxima as at their first hundred ticks and a little more: 4_106_919 and 34 particles;
4_674_894 (4.46 cells) and 37. The probe's fill, a cell a tick for 2392 ticks, reaches
**8_126_465 quanta in one slot (7.75 cells of water in one cell) and 93 particles of
one key in a cell**, read from every tick's readback: the largest slot and the largest
count of one key, where the scenes' "fill" is a cell's sum, so a cell of the fill held
at least that. It is the most seen in one run of one aim and one seed, not a bound.
No scene made a spawn entry wait, an overflow entry or a slow-road readback (read at
every hash point), and no tick of the probe's fill did: Task 22a's run inferred its
three zeros; since fix round 1 the fill counts them, and at each of its 2452 ticks
(the 2392 and the 60 after the spigot is off) 0 spawn entries waited, the readback
held 0 overflow entries and 0 ticks made more than the one read, on both drivers
(`fix1-w5-probe-metal.log`, `fix1-w4-probe-vulkan.log`). Those three arise only in the
states the probe lays for them (below).

### A deep pool laid with its pressure at 0 is not a calm start

The 16x12 calm pool is two rows deep and finds its hydrostatic pressure in two
substeps. On the twin, the vessel laid full from row 14 down (36_680 particles) with the
pressure at 0: at the hash point of tick 1, 36_101 particles move at up to 38_316, and at
tick 5 36_474 at up to 142_249; the pool is a disturbed pool before the solve has built
its column (`twin/fix1-deep-calm.log`: Task 22a kept no log of these five figures, and
the review's run and this one give them again). The same pool laid with the pressure at
its fixed point (3276 a row of water at or above the cell, whatever the vessel's shape)
repeats its hash from the first tick: `calm_fixed` holds that for the cauldron half
full. Design 9's scenario 3 says both; at depth only the second is a calm start.

### The G6 probe: the scene, the cadence, the clocks

- **The scene.** The vessel full of air; one spigot event at tick 0, water from the centre
  of (48, 12), aimed straight down at eight cells a tick, asked a cell a tick. At that aim
  a particle leaves the nozzle's cell in the substep it is born in, so the tick hands the
  whole cell at every tick (0 of the fill's ticks handed less): twelve particles of
  87_381 or 87_382 a tick, twelve to a cell, too large to merge. 2392 ticks back to back
  (336 s on Metal, 338 s on Vulkan: 141 ms a tick), then the spigot off and 60 ticks more.
  The world then holds 2_501_028_515 quanta of water, 2385 cells of the vessel's 4769
  open cells under the rim, in **28_966 live particles**; 7_165_277 quanta (6.8 cells)
  of water left by the sky during the fill, thrown up by the stream's landing. Every one
  of these integers is the same on Metal and on Vulkan.
- **The cadence.** One engine physics frame (60 a second) is one frame of the game: two
  substeps a frame, and in every sixth frame the tick's boundary first (`run_tick`: the
  readback, the build, the inputs, the cell world's passes, the apply), then that frame's
  substeps 0 and 1. When a frame overruns, the engine runs the next at once, as it would
  in the game. The count Task 22a and fix round 1 printed for it is of the frames begun
  under 8 ms after the one before, and it does not see every such frame: one run at once
  behind a frame that held the main thread for 8 ms or more begins that long after it.
  Since fix round 2 the probe counts a frame the engine did not keep by what makes it so
  (the section of the solver at a kept cadence), and prints the first count beside it over
  the frames that have a frame before them; the logs before fix round 2 print the phase's
  frames there, one more ("249 of 300" is 249 of 299).
- **The two regimes.** With the cauldron half full the tick's boundary holds the main
  thread for 123 ms, seven frames and more, so the engine runs the frames behind it at
  once: 249 of the 299 frames of the gates' phase that have a frame before them began
  under 8 ms after it, in each of the four runs of record (Task 22a's two and fix round
  1's two). The other 50 are the frames after a tick frame: each begins the tick frame's
  123 ms and more after it, so that count leaves it out however the engine ran it (its
  call waits 3.5 ms for the tick frame's substeps: the gates, below). Every figure taken
  on the fill's pool is of that regime, **the engine catching up**: the game as it stands.
  The frames the engine did not keep were not counted in it (the fill was not run again in
  fix round 2). A game whose tick fits its frame keeps its sixty frames a second, and its
  main thread and its device then idle most of every frame. Task 22a measured no working
  solver in that regime; since fix round 1 two phases do, on the solver driven alone, with
  no cell world, no bridge and none of the tick's passes, so that **the engine keeps its
  frames**, all but a few of a row: `kept` and `place` ("The solver at a kept cadence"
  below). Each of their rows prints the frames the engine did not keep (fix round 2).
- **The clocks.** Gate 1: the whole call of a frame's two substeps on the main thread,
  the wait for the frame before included (the base class takes that wait at its first
  dispatch; the probe's solver takes it first, apart, so that the clock sees it), over
  300 frames. Gate 2: the whole of `LiquidBridge.build` on the main thread, the solver's
  readback (its waits, its one read, its unpacking) and the world's side, over the 50
  ticks of those frames. A gate passes when its mean and its max are both under 2 ms.

### The G6 probe: the gates (the engine catching up)

Task 22a's two full runs were on a quiet machine: the Metal run began at a load average of
1.01 and its timed phases printed 1.22 to 1.44; the Vulkan run began at 1.30 and its timed
phases printed 1.07 to 1.21; no other Godot process ran when each began
(`w4-probe-metal.log`, `w5-probe-vulkan.log`). The two phases run again alone (the slow
road and the crowds, below) at load averages of 1.4 to 2.3.

```
Metal:  GATE G6 solver per frame, main thread (mean 3.301 ms, max 8.479 ms over 300, budget 2.000 ms): FAIL
Metal:  GATE G6 readback and build per tick, main thread (mean 30.422 ms, max 33.251 ms over 50, budget 2.000 ms): FAIL
Vulkan: GATE G6 solver per frame, main thread (mean 3.301 ms, max 8.194 ms over 300, budget 2.000 ms): FAIL
Vulkan: GATE G6 readback and build per tick, main thread (mean 30.096 ms, max 32.705 ms over 50, budget 2.000 ms): FAIL
```

Fix round 1 has the probe whole on record once more for each driver, the wait before a
frame's call now printed by the frame's place in the tick. Each of the two runs was alone
on the machine: a log beside it lists the load and every Godot process every 20 seconds
and names none but the probe's own (`fix1-w5-probe-metal.log` with `fix1-w5-beside.log`,
01:43:53 to 01:50:38, load 1.47 at its gates and 1.03 to 1.47 through its timed phases;
`fix1-w4-probe-vulkan.log` with `fix1-w4-beside.log`, 01:36:45 to 01:43:27, load 1.05 at
its gates and 0.93 to 1.29 through its timed phases). They give the gates again: the four
means and three of the four maxima are within one percent of Task 22a's, and Metal's gate
1 max within 1.3 percent (8.365 ms against 8.479):

```
Metal, fix round 1:  GATE G6 solver per frame, main thread (mean 3.303 ms, max 8.365 ms over 300, budget 2.000 ms): FAIL
Metal, fix round 1:  GATE G6 readback and build per tick, main thread (mean 30.413 ms, max 33.038 ms over 50, budget 2.000 ms): FAIL
Vulkan, fix round 1: GATE G6 solver per frame, main thread (mean 3.269 ms, max 8.223 ms over 300, budget 2.000 ms): FAIL
Vulkan, fix round 1: GATE G6 readback and build per tick, main thread (mean 30.188 ms, max 32.981 ms over 50, budget 2.000 ms): FAIL
```

Two earlier runs of fix round 1 are not of record, and no figure of this section is
theirs: another session's Godot processes ran beside `fix1-w2-probe-metal.log` (through
the first minutes of its fill) and beside `fix1-w3-probe-vulkan.log` (from its start to
its end).

What each gate is made of (mean, max; ms):

| part | Metal, Task 22a | Vulkan, Task 22a | Metal, fix round 1 | Vulkan, fix round 1 |
| --- | --- | --- | --- | --- |
| gate 1: the call itself (131 dispatches recorded, one submit, no wait) | 0.266, 0.313 | 0.236, 0.289 | 0.263, 0.320 | 0.236, 0.288 |
| gate 1: the wait before it, over 300 frames | 3.035, 8.184 | 3.065, 7.936 | 3.040, 8.077 | 3.033, 7.952 |
| of that wait, by the frame's place in the tick: the tick frame's, over 50 | not printed | not printed | 7.175, 8.077 | 7.267, 7.952 |
| the frame after it, over 50 |  |  | 3.496, 3.915 | 3.440, 3.915 |
| the four others, over 200 |  |  | 1.892, 2.606 | 1.873, 2.573 |
| each place's share of the mean wait a frame: the tick frame / the frame after it / the four others |  |  | 1.196 / 0.583 / 1.261 | 1.211 / 0.573 / 1.249 |
| gate 2: the wait before the readback, for the frame before | 1.478, 1.899 | 1.510, 2.064 | 1.479, 1.752 | 1.515, 2.063 |
| gate 2: the solver's readback (8 dispatches, their wait, one read of 2_184_320 bytes, the unpacking) | 0.966, 1.074 | 0.764, 0.945 | 0.986, 1.139 | 0.786, 1.036 |
| gate 2: the build's own walk of the world's 6912 cells in GDScript (what is left) | 27.98 | 27.82 | 27.95 | 27.89 |

**Gate 1 fails by the wait, and the wait is two things** (Metal's figures,
`fix1-w5-probe-metal.log`; Vulkan's, in the table, are `fix1-w4-probe-vulkan.log`'s).

- *The order's.* In a tick frame the probe runs the boundary and then that frame's two
  substeps. The apply submits and does not wait, and the first dispatch the substeps
  record takes the wait (`LiquidGpuFrame.record`). So the tick frame's call waits for the
  apply's device time, whatever the tick took before it: 7.175 ms (6.698 to 8.077), where
  the apply costs the device 7.148 ms (the next phase of the same run). That is 1.196 ms
  of the gate's mean of 3.303 and the whole of its max: 8.077 of 8.365 ms.
- *The catch-up's.* The other five frames of a tick wait for what the frame before them
  left out, because the engine runs them at once: 3.496 ms in the frame after the tick
  frame and 1.892 ms in the four others, 1.84 ms of the mean. A frame the engine keeps
  finds nothing out before its call, the tick frame's own wait in the probe's order apart:
  0.008 ms at the most on Metal and 0.081 on Vulkan in the rows of the solver alone (the
  section after the next, which also has the frames the engine does not keep there).
- The call itself is 0.263 ms.

Task 22a's sentence here, that the gate fails by a wait the tick's length forces, is
withdrawn: a tick that fits its frame takes the catch-up's part away and leaves the
order's.

The other order of a tick frame, the boundary after the tick's last substeps (the phase
`tick_last`), moves the wait for the apply and does not remove it while the engine catches
up: the frame after the tick frame opens the next tick, the engine runs it at once, and
its call waits 7.214 ms (6.680 to 8.258, over 20). The two figures the gates read are then
3.336 ms a frame (max 8.575, over 120) and 30.115 ms a tick, and the readback's own wait
is that frame's substeps, 1.530 ms. On Vulkan: 7.197 ms in the frame after, 3.289 ms a
frame (max 8.227), 29.942 ms a tick, and 1.519 ms of wait before the readback.

**Gate 2 fails fifteenfold in this regime.** Of its 30.413 ms, 27.95 are the bridge's
build walking every cell of the grid in GDScript and 2.46 the solver's readback with its
wait (1.479 and 0.986), which is over the gate's 2 ms by itself (on Vulkan 2.30: 1.515 and
0.786). That wait is the catch-up's, the frame before's substeps; with the device idle
before it the readback is 0.935 ms here (0.746 on Vulkan). At a kept cadence the readback
alone is over the budget (the section after the next).

### The G6 probe: the figures beside the gates (the engine catching up)

Task 22a's figures (`w4-probe-metal.log`, `w5-probe-vulkan.log`; the last four rows `w8`
to `w11`). Mean and max in ms unless said, over the 120 frames and the 20 ticks of a
phase unless the row says; counts are equal on both drivers. Load averages as above for
every row (each phase printed its own: 1.22 to 1.44 on Metal, 1.07 to 1.21 on Vulkan).
The phases with a tick of the cell world in them ran while the engine caught up (of the
phases that print it, 99 of the 119 frames that have a frame before them began under 8 ms
after it where the pool moves or the burner is on, 49 of 59 at the pool's bound, and 17 of
119 on Metal and 21 on Vulkan over the pool at rest; the logs print the phase's frames as
the denominator, one more), so the device's time below is that of a device that idles only
through a tick's boundary, and the main thread's that of a thread that never idles: the
next section has the same calls at a kept cadence.

| figure | Metal | Vulkan |
| --- | --- | --- |
| the device's time for a frame's two substeps (131 dispatches; the call waited for at once) | 2.111, 3.933 | 2.161, 3.824 |
| the same with the spigot on (133 dispatches) | 2.107, 3.877 | 2.124, 3.673 |
| the same sized by the exact live count instead of the apply's cover | 2.070, 6.873 | 2.080, 3.823 |
| the read of the live count after an apply, the price of the exact count | 0.272, 0.790 | 0.243, 0.268 |
| the apply, the pool moving (27 dispatches, 654 SET_ENERGY edits a tick): the solver's call on the main thread | 0.835, 0.907 | 0.843, 0.947 |
| the same: the device | 7.196, 7.588 | 7.223, 7.726 |
| the same: the bridge's apply whole on the main thread (the gates' phase, no wait taken in it) | 5.529, 6.172 | 5.439, 5.730 |
| the apply under a burner (27 dispatches, 1568 edits a tick): the solver's call | 1.828, 2.147 | 1.803, 1.937 |
| the same: the device | 8.098, 8.448 | 8.005, 8.362 |
| the same: the bridge's apply whole (with the wait for the device taken in it) | 14.867, 15.629 | 14.656, 15.151 |
| the whole tick on the main thread, the pool moving | 123.512, 140.873 | 122.504, 139.812 |
| of it: the build (readback and build) | 30.422, 33.251 | 30.096, 32.705 |
| of it: heat / powder / gas / handoffs | 12.3 / 18.7 / 54.1 / 2.4 | (the cell world's own: not the driver's) |
| the whole tick under the burner (the device's wait for the apply taken in it) | 144.271, 153.388 | 142.672, 150.411 |
| the readback, the device idle before it: whole | 0.948, 0.991 | 0.779, 0.873 |
| of it: the read alone | 0.331, 0.338 | 0.197, 0.209 |
| of it: the unpacking alone | 0.065, 0.067 | 0.068, 0.079 |
| of it: the 8 dispatches recorded and the wait for them (what is left) | 0.552 | 0.514 |
| the readback's first wait when the boundary follows a frame's substeps (the other order of a tick frame) | 1.482, 1.665 | 1.509, 2.070 |
| a pool at rest (the cauldron half full, 19_016 particles): a tick's dispatches and reads | 0 and 0 | 0 and 0 |
| the same: a frame's call on the main thread | 0.002, 0.004 | 0.001, 0.003 |
| the same: the whole tick on the main thread | 35.194, 37.817 | 35.517, 36.788 |
| of it: the bridge's build / the bridge's apply (no dispatch, no read: GDScript over the cells) | 27.469 / 4.414 | 27.788 / 4.392 |
| the pool at rest under a burner: dispatches a tick (six calls of 131, the readback's 8, the apply's 27) and reads | 821 and 1 | 821 and 1 |
| the same: the device's time for a frame slept through | 0.756, 1.219 | 0.751, 1.190 |
| the same: the apply (1075 edits a tick): the solver's call / the device | 1.253 / 6.064 | 1.245 / 6.166 |
| the same: the whole tick on the main thread | 95.386, 100.392 | 94.437, 100.343 |
| the pool at its bound (110_392 particles laid over-full, 400 spawn entries for 200 free slots): entries waiting at ticks 0 to 3 | 200, 200, 221, 0 | 200, 200, 221, 0 |
| the same: the readback's live count at ticks 0 to 3 | 110_392, 110_592, 110_592, 108_887 | the same |
| the same: the device's time for a frame's substeps / for an apply (87_936 particles left) | 2.204 / 8.208 | 2.246 / 8.031 |
| the readback's slow road (the half-full pool at rest, six particles a cell logged for a third solute id: 14_262 overflow entries against a room of 6912): a built `readback()`, over 5 readbacks after one that is not timed | 84.119, 85.351 (52 reads) | 82.871, 86.519 (52 reads) |
| a crowd of 64 in one cell over the pool at rest: a frame's substeps on the device, the mean of the 3 frames after the first / the one apply that merges it | 2.246 / 1.609 | 2.252 / 1.620 |
| a crowd of 256, the same samples | 2.402 / 2.029 | 2.397 / 1.906 |
| a crowd of 1024, the same samples | 3.616 / 5.683 | 3.595 / 5.197 |

Notes on the rows:

- "816 dispatches and a read a tick as built" for the pool at rest under a burner is
  821 at the game's cadence: a call of twelve substeps is 781 dispatches and six calls
  of two are 786.
- The pool at its bound is a state no pool at rest can be (sixteen particles a cell
  that cannot merge are a cell of water exactly, and the pool's 110_592 slots are every
  cell of the grid, walls included, at sixteen): it is laid at 1.44 cells of water a
  cell so that the tail exists at all, and it throws itself apart. The entries wait
  for two ticks, the message is logged once a tick, and the tail is taken at the third
  boundary. A waiting tail over a pool at rest cannot be laid at this size.
- The slow road is a built readback's cost: the state goes up again before each of the
  timed readbacks. Over the pool at rest the readback after a slow one is the held one,
  handed back with nothing read (0.003 ms), so a pool at rest pays the slow road once;
  a pool that moves pays it at every tick while its overflow list stands past the room.
  In the full run of the probe this phase and the crowds' ran with no obstacle mask (the
  states went up without the vessel's walls and the pool ran out through them: a fault of
  the probe's first form): the slow road was then 75.0 ms (max 92.1) on Metal and 73.5
  (max 90.1) on Vulkan at 41 reads, on a state that moved, and the crowds' figures were
  within 5 percent of those above. The rows above are the two phases run again alone
  (`-- --only=slow_road,crowds`, then `-- --only=slow_road`) with the walls in place.
- The crowds merge down at their first boundary (19_033 to 19_035 live after it from
  19_080 to 20_040): a crowd lasts one tick. The first frame after a state goes up is
  two to three times the frames after it (4.8, 5.5 and 8.7 ms) and is given apart in the
  probe's output.

### The G6 probe: the solver at a kept cadence (fix rounds 1 and 2)

Two phases drive the solver alone (`-- --only=kept,place`; they also close the probe's
whole course): no cell world, no bridge and none of the tick's passes, so that a frame
costs the main thread the solver's calls and nothing else and the engine can keep its
frames. Every row is a solver of its own, a warm-up that is not kept and then 120 frames
(`kept`) or 180 (`place`), and prints the gap between two frames' starts, the frames the
engine did not keep, and how the engine paced it. The display runs at 120 Hz with vsync
on, and the probe's window could draw and did not have the focus: in a row that awaits the
engine's frames, two process frames of an empty window lie between two physics frames (229
and 231 process frames in the 120 physics frames of the two such rows of `kept` on Metal,
235 and 235 on Vulkan, in fix round 1's runs).

**A frame the engine did not keep** (fix round 2, ruling R144) is one that began within a
millisecond of the end of the frame before it on the main thread, *at once* behind it, or
else under 12.5 ms, three quarters of a frame, after the frame before began, *early*. The
count fix round 1 printed, the frames begun under 8 ms after the one before, cannot see a
frame the engine runs at once behind one that held the main thread for 8 ms or more: such
a frame begins the long frame's length after it. It is printed beside the new count and is
the only one the logs of fix round 1 have.

The runs. Fix round 1's, the probe whole: `fix1-w5-probe-metal.log` and
`fix1-w4-probe-vulkan.log`, each alone on the machine (the log beside it), at load
averages of 1.03 to 1.35 and 0.93 to 1.18 in these two phases, which begin six minutes
after the process starts. Fix round 2's, the two phases alone, for the frames the engine
did not keep: `fix2-w2-probe-metal.log` (05:37:39 to 05:38:10, with `fix2-w2-beside.log`)
and `fix2-w1-probe-vulkan.log` (05:31:01 to 05:31:31, with `fix2-w1-beside.log`), each
alone on the machine under the lock of ruling R146 (the log beside it lists the load and
every Godot process every 5 seconds and names none but the probe's own), at load averages
of 0.93 to 1.10 and 2.03 to 2.66. On Vulkan the load average, 1.32 before the run, read
2.66 five seconds into it and fell at every sample after, to 2.03 at the end: one burst of
runnable threads while the probe was starting, by the average's own arithmetic, and none
to speak of after it; what the burst was is not established. The cost of the calls
(`kept`) is fix round 1's; the frames the engine did not keep, and every figure of
`place`, are fix round 2's.

**One state, the same work a frame, against the idle gap (`kept`).** The half-full pool
laid at rest with its pressure at the fixed point (19_016 particles), the solver's skip
off, so that every substep runs whole on a state it maps to itself: a frame's two substeps
are the same 131 dispatches over the same words in every frame of every row. Every sixth
frame holds the boundary first: a readback, built, and an apply that hands nothing and is
dispatched (21 dispatches). The wait for what a call submitted is taken, and timed, right
after the call (but for the tick frame's substeps, whose wait is left to the frame after,
so that the tick frame stays inside a frame's 16.7 ms: it holds the main thread 7.1 to 9.5
ms on average all the same, by the row, which is over the display's interval of 8.33 ms in
many ticks; below), which sets the figures apart: the call on the main thread, the
device's time for it, the readback with the device idle before it. The read of the
readback's 2_184_320 bytes and their unpacking are timed alone in the frame after the tick
frame. A row with no engine frame between two frames sleeps once a gap, or keeps the main
thread busy through it. Mean, max in ms: the call over 120 frames, the device's time for
it over 100, the readback, its two parts and the apply over 20 ticks.

Metal (`fix1-w5-probe-metal.log`):

| the frames | the gap kept: mean (min to max) | frames begun under 8 ms after the one before | the call of a frame's two substeps | the device's time for them | a built readback | of it: the read alone | the unpacking alone | an apply's call | the device's time for it | load |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| back to back | 1.937 (1.468 to 3.369) | 120 of 120 | 0.241, 0.286 | 1.292, 1.335 | 0.933, 0.976 | 0.375, 0.403 | 0.066, 0.070 | 0.066, 0.078 | 0.941, 0.969 | 1.12 |
| a frame every 4 ms, the main thread asleep between two | 4.108 (3.762 to 5.949) | 120 of 120 | 0.318, 0.458 | 2.325, 3.323 | 1.409, 2.145 | 0.440, 0.520 | 0.100, 0.144 | 0.101, 0.141 | 1.454, 2.023 | 1.12 |
| a frame every 8 ms, asleep between two | 8.461 (7.346 to 14.746) | 48 of 120 | 0.880, 1.073 | 4.341, 6.545 | 3.095, 3.945 | 1.031, 2.225 | 0.239, 0.271 | 0.292, 0.357 | 3.310, 4.576 | 1.12 |
| a frame every 16.7 ms, asleep between two | 16.667 (15.075 to 18.009) | 0 of 120 | 0.867, 1.092 | 6.407, 6.603 | 4.103, 4.598 | 1.168, 1.542 | 0.237, 0.324 | 0.292, 0.347 | 4.529, 4.610 | 1.03 |
| a frame every 16.7 ms, the main thread kept busy between two | 16.667 (16.667 to 16.667) | 0 of 120 | 0.220, 0.294 | 2.825, 3.347 | 2.297, 2.712 | 0.943, 1.220 | 0.067, 0.070 | 0.070, 0.090 | 2.192, 2.598 | 1.03 |
| **one engine frame a frame** | 16.613 (8.878 to 23.456) | 0 of 120 | 0.823, 1.056 | 4.907, 6.542 | 3.620, 4.353 | 1.154, 1.639 | 0.234, 0.298 | 0.301, 0.414 | 4.044, 4.680 | 1.12 |
| **one engine frame a frame, again** | 16.744 (8.506 to 23.456) | 0 of 120 | 0.878, 1.054 | 5.010, 6.557 | 3.737, 4.313 | 1.064, 1.574 | 0.238, 0.285 | 0.314, 0.401 | 3.990, 4.640 | 1.03 |
| back to back, again | 1.944 (1.478 to 3.359) | 120 of 120 | 0.241, 0.285 | 1.297, 1.339 | 0.936, 1.006 | 0.373, 0.403 | 0.066, 0.073 | 0.064, 0.072 | 0.948, 0.968 | 1.03 |

Vulkan (`fix1-w4-probe-vulkan.log`):

| the frames | the gap kept: mean (min to max) | frames begun under 8 ms after the one before | the call of a frame's two substeps | the device's time for them | a built readback | of it: the read alone | the unpacking alone | an apply's call | the device's time for it | load |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| back to back | 1.847 (1.436 to 3.188) | 120 of 120 | 0.207, 0.242 | 1.290, 1.343 | 0.742, 0.771 | 0.221, 0.248 | 0.066, 0.079 | 0.062, 0.070 | 0.965, 1.004 | 1.10 |
| a frame every 4 ms, the main thread asleep between two | 4.205 (3.679 to 7.884) | 120 of 120 | 0.432, 0.752 | 2.458, 3.736 | 1.321, 1.853 | 0.269, 0.412 | 0.134, 0.211 | 0.140, 0.259 | 1.665, 2.709 | 1.10 |
| a frame every 8 ms, asleep between two | 8.319 (7.351 to 14.067) | 50 of 120 | 0.799, 1.029 | 4.350, 6.694 | 2.557, 3.484 | 0.627, 1.056 | 0.228, 0.272 | 0.285, 0.354 | 3.167, 4.473 | 1.02 |
| a frame every 16.7 ms, asleep between two | 16.677 (15.017 to 18.207) | 0 of 120 | 0.776, 0.941 | 5.892, 6.610 | 3.427, 3.698 | 0.694, 1.027 | 0.231, 0.276 | 0.283, 0.345 | 4.399, 4.642 | 1.02 |
| a frame every 16.7 ms, the main thread kept busy between two | 16.667 (16.667 to 16.667) | 0 of 120 | 0.208, 0.259 | 2.784, 3.517 | 2.304, 2.649 | 0.935, 1.043 | 0.073, 0.088 | 0.067, 0.099 | 2.263, 3.728 | 1.01 |
| **one engine frame a frame** | 16.728 (8.935 to 19.275) | 0 of 120 | 0.874, 1.033 | 4.742, 6.637 | 3.019, 3.434 | 0.432, 0.979 | 0.250, 0.332 | 0.320, 0.388 | 4.139, 4.620 | 1.10 |
| **one engine frame a frame, again** | 16.704 (8.244 to 18.755) | 0 of 120 | 0.908, 1.036 | 5.185, 6.560 | 3.060, 3.461 | 0.408, 0.467 | 0.254, 0.274 | 0.328, 0.367 | 4.393, 4.635 | 1.01 |
| back to back, again | 1.841 (1.439 to 3.190) | 120 of 120 | 0.208, 0.247 | 1.281, 1.340 | 0.744, 0.837 | 0.212, 0.242 | 0.066, 0.076 | 0.063, 0.073 | 0.962, 1.004 | 1.01 |

What the rows say:

- **At the engine's cadence the same calls cost 3.4 to 5.3 times what they cost back to
  back.** On Metal: the call of a frame's two substeps 0.823 and 0.878 ms against 0.241;
  the device's time for them 4.907 and 5.010 ms against 1.292; a built readback 3.620 and
  3.737 ms against 0.933; an apply that hands nothing 0.301 and 0.314 ms on the main
  thread and 4.044 and 3.990 ms of device against 0.066 and 0.941. On Vulkan: the call of
  a frame's two substeps 0.874 and 0.908 ms against 0.207; the device's time for them
  4.742 and 5.185 ms against 1.290; a built readback 3.019 and 3.060 ms against 0.742; an
  apply that hands nothing 0.320 and 0.328 ms on the main thread and 4.139 and 4.393 ms of
  device against 0.062 and 0.965. The back-to-back rows agree with Task 22a's figures
  (0.25 ms a call and 0.95 ms a readback with the device idle, on Metal), and the engine's
  rows on Metal with the review's two (0.92 and 0.88 ms a call, 5.2 and 4.9 ms of device,
  3.8 and 3.7 ms a readback, 0.33 and 0.34 ms an apply's call). These four rows are not a
  kept cadence in every frame: the count they print, frames begun under 8 ms after the one
  before, is 0 of 120 in each, and each has its least gap at 8.2 to 8.9 ms, a frame begun
  about one display interval after the one before, which that count cannot see. The same
  rows with the count that does are below.
- **The cost grows with the gap.** On Metal, a frame every 4 ms: the call 0.318 ms, the
  device's time 2.325, a built readback 1.409; every 8 ms: the call 0.880 ms, the device's
  time 4.341, a built readback 3.095; every 16.7 ms: the call 0.867 ms, the device's time
  6.407, a built readback 4.103. On Vulkan: the call 0.432 ms, the device's time 2.458, a
  built readback 1.321; the call 0.799 ms, the device's time 4.350, a built readback
  2.557; the call 0.776 ms, the device's time 5.892, a built readback 3.427. The call has
  all of its growth by 8 ms; the device's time and the readback are at two thirds to three
  quarters of their 16.7 ms figures by then.
- **The busy row tells the main thread's idleness from everything else that idles through
  the gap.** What the main thread does itself costs its back-to-back figure when the
  thread is kept busy through the same 16.7 ms: on Metal the call 0.220 ms (0.867 asleep),
  the unpacking 0.067 (0.237), the apply's call 0.070 (0.292); on Vulkan 0.208 (0.776),
  0.073 (0.231) and 0.067 (0.283). The device's time and the readback grow with the gap
  whatever the thread does, and more when the thread idles too: the device's time for a
  frame is 2.825 ms with the thread busy and 6.407 with it asleep on Metal, against 1.292
  back to back, and 2.784 and 5.892 against 1.290 on Vulkan: 2.2 and 2.2 times busy, 5.0
  and 4.6 times asleep. A built readback likewise: 2.297 and 4.103 against 0.933 on Metal,
  2.304 and 3.427 against 0.742 on Vulkan. So about two thirds of the growth of the
  device's time, and about half of the readback's, goes with the thread's idleness as
  well; that what is left is the device's own idleness is not measured (below). The read
  of the readback's bytes alone costs 1.8 to 4.2 times its back-to-back figure in every
  row with a gap of 8 ms or more, the busy rows among them.
- **What the engine does in the gap is not it.** The engine's own rows cost what the
  asleep row of the same gap costs, to within a quarter: on Metal the call 0.823 and 0.878
  ms against 0.867, the device's time 4.907 and 5.010 against 6.407, a built readback
  3.620 and 3.737 against 4.103; on Vulkan 0.874 and 0.908 against 0.776, 4.742 and 5.185
  against 5.892 and 3.019 and 3.060 against 3.427.
- **A built readback alone is over gate 2's budget at the engine's cadence**: 3.620 and
  3.737 ms on Metal and 3.019 and 3.060 on Vulkan, against 2 ms for the readback and the
  build together.

**The frames the engine did not keep in those rows (fix round 2).** The same eight rows
run again on each driver, each row with the frames the engine did not keep and, apart, the
call and the device's time over the frames it kept. Mean, max in ms, the frames in
brackets; the device's time is taken in the 100 frames that hold no boundary.

Metal (`fix2-w2-probe-metal.log`):

| the frames | the gap kept: mean (min to max) | frames not kept, of 120: at once, early | of them the frame after a tick frame, run at once | begun under 8 ms after the one before | the tick frame on the main thread: mean (min to max) | tick frames longer than the display's 8.333 ms | the frame before a frame run at once (min to max) | the call: the row's; over the frames kept | the device's time: the row's; over the frames kept | load |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| back to back | 1.923 (1.469 to 3.323) | 120: 120, 0 | 20 of 20 | 120 of 120 | 2.176 (2.088 to 2.277) | 0 of 20 | 1.468 to 3.323 | 0.246, 0.309; none kept | 1.278, 1.330; none kept | 1.10 |
| a frame every 4 ms, the main thread asleep between two | 4.183 (3.798 to 7.352) | 120: 65, 55 | 16 of 20 | 120 of 120 | 3.474 (2.652 to 5.037) | 0 of 20 | 2.920 to 7.350 | 0.398, 0.646; none kept | 2.384, 3.657; none kept | 1.10 |
| a frame every 8 ms, asleep between two | 8.461 (7.328 to 14.991) | 120: 36, 84 | 14 of 20 | 46 of 120 | 7.551 (4.775 to 9.318) | 5 of 20 | 6.550 to 14.989 | 0.685, 1.013; none kept | 4.646, 6.498; none kept | 1.10 |
| a frame every 16.7 ms, asleep between two | 16.665 (15.184 to 18.058) | 0: 0, 0 | 0 of 20 | 0 of 120 | 9.430 (6.544 to 10.525) | 18 of 20 | none run at once | 0.855, 1.030; 0.855, 1.030 (120) | 5.121, 6.557; 5.121, 6.557 (100) | 1.01 |
| a frame every 16.7 ms, the main thread kept busy between two | 16.667 (16.667 to 16.667) | 0: 0, 0 | 0 of 20 | 0 of 120 | 4.954 (3.705 to 7.799) | 0 of 20 | none run at once | 0.222, 0.296; 0.222, 0.296 (120) | 2.962, 5.705; 2.962, 5.705 (100) | 1.01 |
| **one engine frame a frame** | 16.697 (8.115 to 23.434) | 7: 6, 1 | 6 of 20 | 0 of 120 | 8.666 (5.933 to 10.188) | 13 of 20 | 9.248 to 10.114 | 0.742, 1.118; 0.736, 1.118 (113) | 4.598, 6.698; 4.565, 6.698 (93) | 1.10 |
| **one engine frame a frame, again** | 16.631 (7.989 to 20.545) | 7: 1, 6 | 1 of 20 | 1 of 120 | 9.478 (7.390 to 10.183) | 17 of 20 | 9.248 | 0.912, 1.106; 0.917, 1.106 (113) | 5.189, 6.570; 5.219, 6.570 (93) | 1.01 |
| back to back, again | 1.926 (1.469 to 3.342) | 120: 120, 0 | 20 of 20 | 120 of 120 | 2.181 (2.074 to 2.291) | 0 of 20 | 1.469 to 3.341 | 0.245, 0.294; none kept | 1.277, 1.331; none kept | 1.01 |

Vulkan (`fix2-w1-probe-vulkan.log`):

| the frames | the gap kept: mean (min to max) | frames not kept, of 120: at once, early | of them the frame after a tick frame, run at once | begun under 8 ms after the one before | the tick frame on the main thread: mean (min to max) | tick frames longer than the display's 8.333 ms | the frame before a frame run at once (min to max) | the call: the row's; over the frames kept | the device's time: the row's; over the frames kept | load |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| back to back | 1.827 (1.442 to 3.113) | 120: 120, 0 | 20 of 20 | 120 of 120 | 1.942 (1.871 to 2.012) | 0 of 20 | 1.441 to 3.113 | 0.200, 0.227; none kept | 1.288, 1.340; none kept | 2.66 |
| a frame every 4 ms, the main thread asleep between two | 4.126 (3.782 to 6.756) | 120: 77, 43 | 18 of 20 | 120 of 120 | 3.365 (2.708 to 4.312) | 0 of 20 | 2.941 to 6.754 | 0.420, 0.601; none kept | 2.393, 3.487; none kept | 2.66 |
| a frame every 8 ms, asleep between two | 8.282 (7.495 to 14.767) | 120: 31, 89 | 10 of 20 | 52 of 120 | 6.777 (5.080 to 8.465) | 3 of 20 | 6.712 to 14.765 | 0.672, 1.029; none kept | 4.447, 6.478; none kept | 2.66 |
| a frame every 16.7 ms, asleep between two | 16.673 (14.819 to 17.738) | 0: 0, 0 | 0 of 20 | 0 of 120 | 8.949 (7.723 to 9.601) | 17 of 20 | none run at once | 0.740, 0.992; 0.740, 0.992 (120) | 6.370, 6.658; 6.370, 6.658 (100) | 2.60 |
| a frame every 16.7 ms, the main thread kept busy between two | 16.667 (16.667 to 16.667) | 0: 0, 0 | 0 of 20 | 0 of 120 | 4.819 (4.157 to 5.343) | 0 of 20 | none run at once | 0.205, 0.248; 0.205, 0.248 (120) | 2.900, 6.205; 2.900, 6.205 (100) | 2.60 |
| **one engine frame a frame** | 16.676 (8.496 to 18.183) | 1: 0, 1 | 0 of 20 | 0 of 120 | 7.148 (4.143 to 8.618) | 4 of 20 | none run at once | 0.534, 0.731; 0.534, 0.731 (119) | 3.195, 6.110; 3.190, 6.110 (99) | 2.66 |
| **one engine frame a frame, again** | 16.646 (8.175 to 18.896) | 3: 1, 2 | 1 of 20 | 0 of 120 | 7.945 (5.571 to 9.242) | 10 of 20 | 9.242 | 0.866, 1.003; 0.866, 1.003 (117) | 4.631, 6.567; 4.645, 6.567 (97) | 2.40 |
| back to back, again | 1.838 (1.434 to 3.157) | 120: 120, 0 | 20 of 20 | 120 of 120 | 1.980 (1.886 to 2.118) | 0 of 20 | 1.433 to 3.157 | 0.209, 0.244; none kept | 1.282, 1.346; none kept | 2.40 |

What the rows say:

- **In a row that awaits the engine's frames the engine did not keep 7 and 7 of 120 frames
  on Metal and 1 and 3 on Vulkan**, where the first count is 0 and 1 of 120 on Metal and 0
  and 0 on Vulkan. Of them 6 and 1 on Metal and 0 and 1 on Vulkan are the frame after a
  tick frame, run at once: each began within a millisecond of the end of a tick frame that
  had held the main thread for 9.2 to 10.1 ms, longer than the display's interval of 8.33
  ms. The others (1 and 6 on Metal, 1 and 2 on Vulkan) are early: begun under 12.5 ms
  after the one before began and not at once (the least gap of each of these rows, 8.0 to
  8.5 ms, is one display interval).
- **The tick frame is inside a frame's 16.7 ms and often over the display's interval**:
  8.666 and 9.478 ms on average on Metal, longer than 8.333 ms in 13 and 17 of 20 ticks;
  7.148 and 7.945 ms on Vulkan, in 4 and 10 of 20. The engine ran the frame after such a
  tick frame at once in 6 and 1 of those ticks on Metal and 0 and 1 on Vulkan, and kept
  its cadence behind the others; it ran no frame at once behind a shorter one.
- **The frames the engine did not keep do not make the rows' figures.** Over the frames it
  kept the call is 0.736 and 0.917 ms against the rows' 0.742 and 0.912 on Metal, and
  0.534 and 0.866 against 0.534 and 0.866 on Vulkan; the device's time 4.565 and 5.219
  against 4.598 and 5.189, and 3.190 and 4.645 against 3.195 and 4.631: within one
  percent.
- **Run alone, the phase's first row is taken in the seconds after the process starts, and
  it is the cheaper of the two**: 0.742 ms a call against 0.912 on Metal and 0.534 against
  0.866 on Vulkan, 4.598 ms of device against 5.189 and 3.195 against 4.631, a built
  readback 3.591 against 3.826 and 2.560 against 2.909. In the whole course the phase
  begins six minutes after the start and its two rows are within 7 percent of each other
  (fix round 1: 0.823 and 0.878 ms a call on Metal, 0.874 and 0.908 on Vulkan). So fix
  round 1's rows stay the figures of record for the cost, and these are of record for the
  counts. Nothing here says why the first seconds are cheaper (on Vulkan they are also the
  seconds of the load average's burst); it points where the busy rows point.
- The rows with no engine frame between two frames are what their gaps make them: no frame
  of the back-to-back, 4 ms and 8 ms rows is kept, and every frame of the two 16.7 ms rows
  is, asleep or busy.

**The wait by the frame's place in the tick, in both orders of a tick frame (`place`; fix
round 2's runs).** The half-full pool laid with its pressure at 0 (19_016 particles: at
this depth such a pool is no calm start, it moves through the whole row), the skip on as
in the game, an apply that hands nothing. The calls return as the game's do, with their
work out, and a wait falls where the frame's gate takes it; two rows more take the wait
right after each call, for the device's time in the same scene. 180 frames and 30 ticks a
row. A row that awaits the engine's frames is not a kept cadence in every frame, so each
figure is given apart for the frames the engine kept and for the others. Mean, max in ms,
the frames in brackets.

How the engine ran the frames (`fix2-w2-probe-metal.log`, `fix2-w1-probe-vulkan.log`):

| the driver, the frames and the order of a tick frame | the gap between two frames' starts: mean (min to max) | frames not kept, of 180: at once, early | at once / early, by the frame's place: the tick frame | the frame after it | the four others | begun under 8 ms after the one before | the tick frame on the main thread: mean (min to max) | tick frames longer than the display's 8.333 ms | the frame before a frame run at once (min to max) | load |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Metal, **one engine frame a frame**, the boundary first | 16.628 (8.677 to 19.728) | 7: 2, 5 | 0 / 1 of 30 | 2 / 0 of 30 | 0 / 4 of 120 | 0 of 180 | 9.209 (7.042 to 10.334) | 24 of 30 | 9.912 to 10.071 | 0.93 |
| Metal, **one engine frame a frame**, the boundary last | 16.644 (8.613 to 20.515) | 8: 6, 2 | 0 / 0 of 30 | 6 / 0 of 30 | 0 / 2 of 120 | 0 of 180 | 9.429 (5.750 to 11.867) | 24 of 30 | 9.021 to 11.867 | 0.93 |
| Metal, **one engine frame a frame**, the boundary first, the wait taken right after each call | 16.642 (7.580 to 22.701) | 11: 6, 5 | 0 / 2 of 30 | 6 / 0 of 30 | 0 / 3 of 120 | 1 of 180 | 9.571 (7.306 to 10.359) | 27 of 30 | 9.539 to 10.274 | 0.94 |
| Vulkan, **one engine frame a frame**, the boundary first | 16.696 (8.726 to 18.946) | 3: 1, 2 | 0 / 0 of 30 | 1 / 0 of 30 | 0 / 2 of 120 | 0 of 180 | 8.218 (5.026 to 9.402) | 18 of 30 | 9.107 | 2.20 |
| Vulkan, **one engine frame a frame**, the boundary last | 16.639 (8.433 to 19.424) | 5: 1, 4 | 0 / 0 of 30 | 1 / 0 of 30 | 0 / 4 of 120 | 0 of 180 | 8.420 (6.245 to 9.756) | 19 of 30 | 9.471 | 2.20 |
| Vulkan, **one engine frame a frame**, the boundary first, the wait taken right after each call | 16.728 (8.907 to 19.850) | 3: 2, 1 | 0 / 0 of 30 | 2 / 0 of 30 | 0 / 1 of 120 | 0 of 180 | 8.009 (3.822 to 9.368) | 16 of 30 | 8.521 to 9.244 | 2.03 |

The wait before the call of a frame's two substeps, by the frame's place in the tick and by how the engine ran the frame:

| the driver and the order of a tick frame | the wait before the call: the tick frame, kept | the tick frame, early | the frame after it, kept | the frame after it, run at once | the four others, kept | the four others, early | every frame (180) | the call (180) | the wait before the readback (30) | the readback (30) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Metal, the boundary first | 4.190, 4.619 (29) | 4.571, 4.571 (1) | 0.003, 0.006 (28) | 6.037, 6.253 (2) | 0.003, 0.006 (116) | 0.003, 0.003 (4) | 0.770, 6.253 | 0.868, 1.114 | 0.003, 0.007 | 3.756, 4.313 |
| Metal, the boundary last | 0.003, 0.007 (30) | none | 0.003, 0.006 (24) | 3.367, 4.294 (6) | 0.003, 0.008 (118) | 0.002, 0.002 (2) | 0.115, 4.294 | 0.754, 1.098 | 5.334, 6.617 | 3.034, 3.892 |
| Vulkan, the boundary first | 4.076, 4.672 (30) | none | 0.026, 0.043 (29) | 5.510, 5.510 (1) | 0.026, 0.075 (118) | 0.015, 0.015 (2) | 0.731, 5.510 | 0.794, 1.026 | 0.023, 0.047 | 2.961, 3.580 |
| Vulkan, the boundary last | 0.020, 0.033 (30) | none | 0.008, 0.021 (29) | 1.493, 1.493 (1) | 0.024, 0.081 (116) | 0.025, 0.042 (4) | 0.029, 1.493 | 0.824, 1.021 | 4.850, 6.193 | 2.411, 3.025 |

Gate 1's figure, read against its 2 ms as the gate reads it (under when the mean and the max are both under):

| the driver and the order of a tick frame | gate 1's figure, the call with its wait: over the frames the engine kept | of them the tick frame's | the frame after's | the four others' | over the frames it ran at once (each the frame after a tick frame) | over the early ones | over all 180, as the gate reads it | the readback with its wait (the solver's part of gate 2's figure), over 30 ticks |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Metal, the boundary first | 1.570, 5.572 (173): over by its max | 5.063, 5.572 (29): over | 0.862, 1.092 (28): under | 0.868, 1.117 (116): under | 6.960, 7.147 (2): over | 1.853, 5.496 (5): over by its max | 1.638, 7.147: over by its max | 3.759, 4.320: over |
| Metal, the boundary last | 0.754, 1.104 (172): under | 0.745, 1.050 (30): under | 0.729, 1.104 (24): under | 0.761, 1.071 (118): under | 4.152, 5.239 (6): over | 0.913, 0.929 (2): under | 0.869, 5.239: over by its max | 8.369, 10.509: over |
| Vulkan, the boundary first | 1.504, 5.548 (177): over by its max | 4.879, 5.548 (30): over | 0.804, 1.011 (29): under | 0.819, 1.061 (118): under | 6.375, 6.375 (1): over | 0.886, 0.891 (2): under | 1.525, 6.375: over by its max | 2.985, 3.599: over |
| Vulkan, the boundary last | 0.847, 1.033 (175): under | 0.829, 0.961 (30): under | 0.842, 1.033 (29): under | 0.853, 1.021 (116): under | 2.357, 2.357 (1): over | 0.725, 0.894 (4): under | 0.853, 2.357: over by its max | 7.261, 8.509: over |

The device's time in this scene:

| the driver and the frames, the boundary first, the wait taken right after each call | the device's time for a frame's two substeps (150) | over the frames the engine kept | over those it ran at once | over the early ones | for an apply that hands nothing (30) | load |
| --- | --- | --- | --- | --- | --- | --- |
| Metal, **one engine frame a frame** | 5.315, 6.554 | 5.316, 6.554 (141) | 5.294, 6.482 (6) | 5.289, 6.431 (3) | 4.341, 4.666 | 0.94 |
| Metal, back to back | 1.288, 1.349 | none | 1.288, 1.349 (150) | none | 0.906, 0.963 | 0.94 |
| Vulkan, **one engine frame a frame** | 4.587, 6.597 | 4.580, 6.597 (147) | 4.188, 4.258 (2) | 6.341, 6.341 (1) | 3.898, 4.608 | 2.03 |
| Vulkan, back to back | 1.296, 1.351 | none | 1.296, 1.351 (150) | none | 0.958, 1.006 | 2.03 |

The same solver with the frames back to back, where every frame is run at once behind the one before:

| the driver and the order of a tick frame, the frames back to back | the wait before the call: the tick frame | the frame after it | the four others | the call | the call with its wait (gate 1's figure) | the wait before the readback | the readback | the readback with its wait (the solver's part of gate 2's figure) | load |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Metal, the boundary first | 0.904, 0.962 | 1.286, 1.340 | 1.284, 1.336 | 0.256, 0.317 | 1.476, 1.592: under | 1.287, 1.322 | 0.941, 1.033 | 2.228, 2.329: over | 0.94 |
| Metal, the boundary last | 1.286, 1.343 | 0.903, 0.955 | 1.283, 1.341 | 0.255, 0.298 | 1.476, 1.595: under | 1.284, 1.308 | 0.939, 1.054 | 2.223, 2.339: over | 0.94 |
| Vulkan, the boundary first | 0.963, 1.003 | 1.280, 1.347 | 1.294, 1.347 | 0.216, 0.254 | 1.453, 1.564: under | 1.288, 1.337 | 0.734, 0.848 | 2.022, 2.105: over | 2.03 |
| Vulkan, the boundary last | 1.292, 1.352 | 0.946, 1.003 | 1.285, 1.349 | 0.216, 0.255 | 1.446, 1.573: under | 1.282, 1.347 | 0.734, 0.811 | 2.015, 2.074: over | 2.03 |

What the rows say:

- **The engine does not keep every frame of such a row, and the first count sees none of
  them.** On Metal the tick frame holds the main thread 9.209 ms (7.042 to 10.334) with
  the boundary first and 9.429 ms (5.750 to 11.867) with it last, longer than the
  display's interval in 24 and 24 of 30 ticks, and the engine ran the frame after it at
  once behind 2 and 6 of them (tick frames of 9.912 to 10.071 ms; tick frames of 9.021 to
  11.867 ms). On Vulkan the tick frame holds the main thread 8.218 ms (5.026 to 9.402)
  with the boundary first and 8.420 ms (6.245 to 9.756) with it last, longer than the
  display's interval in 18 and 19 of 30 ticks, and the engine ran the frame after it at
  once behind 1 and 1 of them (a tick frame of 9.107 ms; a tick frame of 9.471 ms). Every
  frame run at once in these rows is the frame after a tick frame, begun within a
  millisecond of the end of a tick frame that had held the main thread longer than the
  display's interval of 8.33 ms; behind the other tick frames that long the engine kept
  its cadence. In the two rows of each driver 7 more frames on Metal and 6 on Vulkan are
  early, begun under 12.5 ms after the one before began and not at once. The count of fix
  round 1, frames begun under 8 ms after the one before, is 0 of 180 in all four rows: a
  frame run at once behind a tick frame of 9 ms begins 9 ms after it.
- *The probe's order, the boundary first.* On Metal the tick frame's call waits 4.203 ms
  (2.661 to 4.619, over 30) for the apply submitted just before it, whose device time in
  this scene is 4.341 ms (max 4.666): each tick frame is over gate 1's 2 ms by that wait
  alone, and with the call the tick frames the engine kept are 5.063 ms, max 5.572. The
  other frames it kept wait 0.006 ms at the most and are 0.862 ms with the call, max 1.092
  (the frame after the tick frame) and 0.868, max 1.117 (the four others): under the
  budget. The 2 frames after a tick frame that the engine ran at once waited 5.822 to
  6.253 ms for the tick frame's substeps, whose device time here is 5.315 ms (max 6.554),
  and with the call hold the row's max, 7.147 ms. Read as the gate reads it the row is
  1.638 ms a frame, max 7.147; the readback, which finds the device idle, is 3.756 ms (max
  4.313). On Vulkan the tick frame's call waits 4.076 ms (2.617 to 4.672, over 30) for the
  apply submitted just before it, whose device time in this scene is 3.898 ms (max 4.608):
  each tick frame is over gate 1's 2 ms by that wait alone, and with the call the tick
  frames the engine kept are 4.879 ms, max 5.548. The other frames it kept wait 0.075 ms
  at the most and are 0.804 ms with the call, max 1.011 (the frame after the tick frame)
  and 0.819, max 1.061 (the four others): under the budget. The one frame after a tick
  frame that the engine ran at once waited 5.510 ms for the tick frame's substeps, whose
  device time here is 4.587 ms (max 6.597), and with the call is the row's max, 6.375 ms.
  Read as the gate reads it the row is 1.525 ms a frame, max 6.375; the readback, which
  finds the device idle, is 2.961 ms (max 3.580). So the row is over gate 1's budget by
  the tick frames, which the order makes, and at its max by a frame the engine ran at
  once, which the catch-up makes.
- *The other order, the boundary after the tick's last substeps.* On Metal in the 172
  frames the engine kept the call waits 0.008 ms at the most and gate 1's figure is 0.754
  ms, max 1.104: under its budget. The 6 frames it ran at once behind a tick frame waited
  1.574 to 4.294 ms for the apply and are over: 4.152 ms, max 5.239, the row's max. The
  order's whole wait is the readback's: it waits 5.334 ms (max 6.617) for the substeps
  submitted just before it and then takes 3.034 ms, 8.369 ms a tick with its wait, max
  10.509. On Vulkan in the 175 frames the engine kept the call waits 0.081 ms at the most
  and gate 1's figure is 0.847 ms, max 1.033: under its budget. The one frame it ran at
  once behind a tick frame waited 1.493 ms for the apply and is over: 2.357 ms, max 2.357,
  the row's max. The order's whole wait is the readback's: it waits 4.850 ms (max 6.193)
  for the substeps submitted just before it and then takes 2.411 ms, 7.261 ms a tick with
  its wait, max 8.509.
- **A device wait falls on the main thread in either order, and what it does to gate 1
  differs.** The order of a tick frame moves the wait between the tick frame's call and
  the readback and does not remove it, and the readback with its wait is over gate 2's 2
  ms in both orders, before any build, on both drivers. For gate 1: with the boundary
  first the solver alone is over its budget in every tick frame; with the boundary last it
  is **under its budget in every frame the engine kept** (172 of 180 on Metal, 175 on
  Vulkan) and over only in the frames the engine ran at once behind a tick frame (6 and
  1). Fix round 1's sentence here, that the call with its wait is over its 2 ms by its max
  in both orders and so the solver alone is over both budgets in both orders, is withdrawn
  for gate 1 with the boundary last (ruling R144): that max was a frame that was not at
  the cadence, under a count that said it was.
- **The wait of the frame after the tick frame is the catch-up's, at the engine's cadence
  too.** A tick frame that overran the display's interval made it: the engine ran the next
  physics frame at once behind it, and that frame found the tick frame's work still out
  (the substeps with the boundary first, the apply with the boundary last). In the frames
  the engine kept the same frame waits 0.006 ms at the most on Metal and 0.043 on Vulkan.
  Fix round 1's rows of this phase (`fix1-w5-probe-metal.log`, `fix1-w4-probe-vulkan.log`)
  had the same frames under a count of 0: their maxima, 7.329 and 6.283 ms with the
  boundary first and 4.682 and 5.080 with it last, are the frame after's largest wait with
  a call (6.378 and 5.413 ms; 3.728 and 4.188), which no other frame of those rows could
  reach.
- A frame the engine kept finds the frame before done: the device's time for a frame's two
  substeps in this scene is 5.316 ms on Metal (max 6.554) and 4.580 on Vulkan (max 6.597)
  in the frames the engine kept, inside a frame's 16.7 ms. A frame run at once behind a
  tick frame begins within a millisecond of the tick frame's last submit (the frame's
  substeps with the boundary first, the apply with it last), and waits for it.
- *Back to back* the same solver alone is under gate 1's budget in both orders (1.476 and
  1.476 ms a frame on Metal, max 1.592 and 1.595; 1.453 and 1.446 on Vulkan, max 1.564 and
  1.573: every call waits for the frame before, 1.288 ms of device time on Metal, or for
  the apply, 0.906) and over gate 2's by the readback with its wait (2.228 and 2.223 ms on
  Metal, 2.022 and 2.015 on Vulkan).
- Fix round 1's rows of the same phase (`fix1-w5-probe-metal.log`,
  `fix1-w4-probe-vulkan.log`) are replaced by these and not repeated here. Read as the
  gates read them they gave 1.694 ms a frame on Metal and 1.607 on Vulkan with the
  boundary first and 0.966 and 0.868 with it last, and for the readback with its wait
  3.700 and 3.031, and 7.798 and 7.865. Against them these rows stand -19 to +15 percent
  on Metal and -14 to +1 percent on Vulkan in the means the two logs share (the tick
  frame's wait for the apply, the call, the readback and its wait, the device's time for a
  frame and for an apply): the figures of this phase follow the machine's idleness as
  those of `kept` do, and the load average is printed with each row.

What these rows do not establish:

- *Why idleness costs.* The rows read times, not states. A clock or power state of the
  processor's cores and of the GPU that follows their idleness is the reading they
  suggest, and nothing here measures it.
- *That what is left of the cost with the thread busy is the device's own idleness.* The
  busy row tells the main thread's idleness from everything else that idles through the
  gap. No row keeps the device busy with the thread asleep, and the row with the thread
  busy is one gap, 16.7 ms.
- *What the solver costs in the game at the engine's cadence.* These rows are a solver
  alone, in a process that does nothing else, on a machine that does nothing else. The
  sandbox's own frame (the cell renderer, a tick that fits) keeps the main thread and the
  GPU busier than an empty window does. The busy rows bound what that can change: with the
  thread busy through the gap its own work is at its back-to-back cost and the device's
  time is still twice the back-to-back figure. Task 23 takes the figure at the sandbox's
  own cadence, with its own rendering and the display's rate printed beside it.
- *Whether what else runs on the machine changes them.* It was not measured. The two runs
  of fix round 1 that are not of record were taken beside another session's Godot
  processes, and their rows at the engine's cadence were cheaper than the ones above (in
  `fix1-w3-probe-vulkan.log` the call of a frame's two substeps is 0.226 ms in both such
  rows, where it is 0.874 and 0.908 ms alone); and the first row of a run of the two
  phases alone, taken in the seconds after the process starts, is cheaper than the same
  row fifteen seconds later (above). Neither is a row of the probe; both point where the
  busy rows point.
- *How often the engine runs a frame at once behind a tick frame, and what decides it.* In
  the six rows of `place` that await the engine's frames it did so behind 18 of the 128
  tick frames longer than the display's interval, 14 of them on Metal. The engine's own
  pacing decides, and the probe does not read it. A longer tick frame changes it (the
  game's holds the cell world's passes), and so does the display: at 60 Hz a tick frame of
  9 ms should overrun nothing, and that is not measured.
- *The kept cadence with the cell world in the loop.* No state of the game today has both
  a tick that fits its frame and a solver that works: the pool at rest dispatches nothing
  and its tick is 35 ms.
- *The game's own apply at the engine's cadence.* The apply here hands nothing (21
  dispatches). With its SET_ENERGY edits the game's is 27 dispatches and costs the device
  7.148 ms behind a boundary of 123 ms (7.286 on Vulkan); what it costs 16.7 ms after the
  frame before it was not measured.
- One machine, a 120 Hz display, a window that could draw and did not have the focus.

### What the figures say

The figures are of two regimes, and a sentence about what the solver costs holds in the
regime it was measured in.

**The engine catching up** (the game as it stands, the cell world's tick at 123 ms; Task
22a's figures, `w4-probe-metal.log` and `w5-probe-vulkan.log`, unless said):

- The tick's boundary is 123 ms of GDScript on the main thread (the gas pass 54, the
  bridge's build 28, the powder pass 19, the heat pass 12, the bridge's apply 5.5), seven
  frames and more, so five frames of six run at once behind it and the device idles only
  through the boundary.
- In this regime the solver's own calls are small on the main thread: 0.25 ms a frame to
  record and submit, 0.84 ms for an apply's call, 0.95 ms for a readback with the device
  idle before it. The device's time is 2.1 ms a frame and 7.2 ms an apply, and it is flat
  in the particle count: 2.2 ms a frame at 87_936 particles against 2.1 ms at 28_966, and
  0.75 ms for a frame every stage of which returns at its first test. The frame is
  dispatches, not particles: 80 of its 131 are the pressure's sweeps.
- Gate 1 is the call, 0.263 ms, and two waits: the tick frame's for the apply submitted
  just before it, 1.196 ms of the mean and the whole of the max, which the order of a tick
  frame makes whatever the tick took; and the other frames' for the frame before, 1.84 ms,
  which the catch-up makes (`fix1-w5-probe-metal.log`; on Vulkan 0.236, 1.211 and 1.82 ms,
  `fix1-w4-probe-vulkan.log`).
- Gate 2 is the bridge's build, 28 ms of its 30. The build and the bridge's apply walk the
  grid whatever the pool does: a pool at rest costs the device nothing and the main thread
  35 ms a tick (27.5 the build, 4.4 the apply, 2.7 the handoff pass).
- The cover costs under 0.1 ms of a frame's 2.1 on the device, and is not separated from
  the pool's settling: it is the difference of two means over 120 frames each, of two
  phases run one after the other on a pool that goes on settling (on Metal their maxima
  are 3.933 and 6.873 ms). Sized by the cover against sized by the exact count: 2.111
  against 2.070 ms on Metal and 2.161 against 2.080 on Vulkan (`w4-probe-metal.log`,
  `w5-probe-vulkan.log`); 2.124 against 2.067 and 2.108 against 2.101 in fix round 1
  (`fix1-w5-probe-metal.log`, `fix1-w4-probe-vulkan.log`). The read of the count that the
  exact sizing needs is 0.27 ms a tick on Metal and 0.24 on Vulkan. Not worth a remedy by
  itself.
- Under a burner every liquid cell is edited every tick (1568 edits with the pool moving,
  1075 over the pool at rest) and the pool at rest pays 821 dispatches, a read and 6 ms of
  device time for an apply a tick, for a state that does not move.
- The slow road is 84 ms a built readback at 19 thousand particles and 14 thousand
  entries, and the build behind it would walk the overflow list once a cell in three
  places.

**The engine's own cadence** (the solver alone, one engine frame a frame: the cost of the
calls from fix round 1, `fix1-w5-probe-metal.log` and `fix1-w4-probe-vulkan.log`; the
frames the engine did not keep and the waits from fix round 2, `fix2-w2-probe-metal.log`
and `fix2-w1-probe-vulkan.log`):

- The same calls cost 3.4 to 5.3 times their back-to-back figures: on Metal a frame's call
  0.823 and 0.878 ms against 0.241, the device's time for it 4.907 and 5.010 against
  1.292, a built readback 3.620 and 3.737 against 0.933; on Vulkan 0.874 and 0.908 against
  0.207, 4.742 and 5.185 against 1.290 and 3.019 and 3.060 against 0.742. The engine does
  not keep every frame of such a row (1 to 7 of 120 in the same rows run again), and those
  frames do not make the figures.
- A built readback alone is over gate 2's 2 ms, and in either order of a tick frame a
  device wait falls on the main thread: 4.203 ms before the tick frame's call with the
  boundary first, 5.334 ms before the readback with the boundary last (Metal; 4.076 and
  4.850 on Vulkan). With its wait the readback is over gate 2's budget in both orders.
- Gate 1's figure, the call with its wait, depends on the order and on how the engine ran
  the frame. With the boundary first it is over its 2 ms in every tick frame (5.063 ms,
  max 5.572, on Metal; 4.879, max 5.548, on Vulkan) and under it in the other frames the
  engine kept. With the boundary last it is under its 2 ms in every frame the engine kept:
  0.754 ms, max 1.104, over 172 of 180 frames on Metal and 0.847 ms, max 1.033, over 175
  on Vulkan. It is over in the frames the engine ran at once behind a tick frame that had
  held the main thread longer than the display's interval of 8.33 ms: 6 and 1 of 180 with
  the boundary last (5.239 ms at the most and 2.357), 2 and 1 with it first (7.147 and
  6.375), each the row's max. That wait is the catch-up's. Fix round 1's "the solver alone
  is over both budgets in both orders" is withdrawn for gate 1 with the boundary last
  (ruling R144).
- The cost is the cost of idleness. What the main thread does itself has all of its growth
  from a gap of 8 ms and none of it when the thread is kept busy through the gap. The
  device's time and the readback grow with the gap whatever the thread does (2.2 times the
  back-to-back figure at 16.7 ms with the thread busy, 5.0 with it asleep, on Metal): the
  busy row tells the main thread's idleness from everything else that idles through the
  gap, and that what is left is the device's own is not measured. Why, and what it comes
  to in the game's own frames, is not established.

So "the solver's own cost on the main thread is small", as this section first had it,
holds of the engine catching up, where it was measured, and not of the cadence the
remedies aim for; and "gate 1 fails by a wait the tick's length forces" is withdrawn
(ruling R136): the tick's length makes the catch-up's part of the wait, and the order of a
tick frame makes the rest at any tick length. At the engine's own cadence the catch-up's
part does not need a tick longer than a frame: a tick frame longer than the display's
interval is enough for the engine to run the next frame at once behind it (ruling R144).

### Facts established

42. At 96x72 the device equals the twin: twelve scenes of 8 to 100 ticks, the hash at
    the last hash point and every clause, on Metal and on Vulkan; and the integers of a
    2452-tick pour of 2385 cells are the same on the two drivers.
43. Scenario 1's rest and flat top are unmet at the game's size at the three amounts
    tried; the 16x12 scene's own ten ticks rest, late and as a film. Scenario 2 as laid
    is met where the layer leaves the last two cells of its row empty and unmet at the
    16x12 layer scaled; as poured it is unmet. Scenarios 3, 4 and 5 are met.
44. A gas whose amount ties or passes each liquid's in a `FLUID` cell is the cell's
    dominant substance (ruling R23's ranking, with the gas in it); the liquid the cell
    below carries then weighs as the gas (ruling R24's medium density for what
    `carried_below` holds), and the face weight of stages 8 and 9 multiplies a pressure
    difference that the forty sweeps leave standing: the solve throws the liquid around
    the cell at the speed cap. Ruling R26 has no part in it, and neither a full cell below
    nor a second liquid is needed: one liquid on the floor does it
    (`tests/perf/liquids/eruption_probe.gd`: 17 of 43 particles at the cap after one
    substep). Seen once by the tick's own path, in the scaled laid layer at tick 87, with
    half a cell of mercury lost by the sky. The books hold through it.
    (Note of 2026-12-27, the settling plan's Task 21: cured by S19 of the settling
    design's amendment 1; the entry's update of 2026-12-20, "Update, 2026-12-20: cured
    by S19", at the end of "The eruption of the scaled laid layer" above, gives the rows
    under the laws since, no particle at the cap.)
45. A filled pool laid with its pressure at 0 is a calm start only when it is shallow;
    laid at its fixed point it repeats from the first tick at any depth.
46. With the game as it stands, the engine catching up behind a tick of 123 ms, G6 is
    unmet on both drivers. Gate 1 is 3.3 ms a frame against 2 ms: 0.263 ms the call, 1.196
    ms the tick frame's wait for the apply submitted just before it, which the order of a
    tick frame makes whatever the tick took and which is the gate's whole max (8.077 of
    8.365 ms), and 1.84 ms the other frames' waits for the frame before, which the
    catch-up makes. Gate 2 is 30 ms a tick against 2 ms: 28 ms the bridge's walk of the
    grid in GDScript and 2.46 ms the solver's readback with its wait.
47. A cell's fill reaches 7.75 cells and 93 particles of one key under a stream of a
    cell a tick; 3.9 cells and 34 particles under the scenes' half cell a tick.
48. At the engine's cadence (the solver alone, one engine frame a frame) the same
    calls cost 3.4 to 5.3 times their back-to-back figures: on Metal a frame's call 0.823
    and 0.878 ms against 0.241, the device's time for it 4.907 and 5.010 against 1.292 and
    a built readback 3.620 and 3.737 against 0.933; on Vulkan 0.874 and 0.908 against
    0.207, 4.742 and 5.185 against 1.290 and 3.019 and 3.060 against 0.742. A built
    readback alone is over gate 2's budget there. The engine does not keep every frame of
    such a row: in the same rows run again it ran 1 to 7 of 120 frames at once behind a
    tick frame or early, which the count of frames begun under 8 ms after the one before
    does not see, and over the frames it kept the call and the device's time are the rows'
    to within one percent.
49. In either order of a tick frame a device wait falls on the main thread at the
    engine's cadence: with the boundary first the tick frame's call waits 4.203 ms for the
    apply (4.076 on Vulkan), and gate 1's figure, the call with its wait, is over its 2 ms
    in every tick frame; with the boundary last the readback waits 5.334 ms for the
    frame's substeps (4.850) and is 8.369 ms a tick with its wait (7.261), over gate 2's 2
    ms before any build, and gate 1's figure is under its budget in every frame the engine
    kept (0.754 ms, max 1.104, over 172 of 180 frames on Metal; 0.847, max 1.033, over 175
    on Vulkan). In both orders the row's max is a frame the engine ran at once behind a
    tick frame that had held the main thread longer than the display's interval of 8.33 ms
    (6 and 1 of 180 frames with the boundary last, 5.239 and 2.357 ms at the most; 2 and 1
    with it first, 7.147 and 6.375): the catch-up's wait. Fix round 1's "over both budgets
    in both orders" is withdrawn for gate 1 with the boundary last (ruling R144).
50. The cost at the engine's cadence is the cost of idleness: the main thread's own
    work (the call, the unpacking) has all of its growth from a gap of 8 ms and costs its
    back-to-back figure when the thread is kept busy through the gap. The device's time
    grows with the gap whatever the thread does (2.2 times at 16.7 ms with the thread
    busy, 5.0 with it asleep, on Metal); the busy row tells the main thread's idleness
    from everything else that idles through the gap, and that what is left is the device's
    own was not measured. Why was not established, nor what the cost is in the game's own
    frames.

## A device that fails a wait (the safety item's part 2, 2026-11-12 and 2026-11-15; its fix round 1, 2026-11-15)

What the graphics device hands back for a buffer when a dispatch outlasts the driver's
wait, and what the GPU liquid solver makes of it, on Metal and on Vulkan
(`tests/perf/liquids/device_stall/stall_probe.gd`: run by hand and in no suite, it stalls
the device for seconds). Task 21b saw it once by accident (a merge's search over 4096
particles of one cell, about a second a dispatch: the engine logged `timeout waiting for
fence` and the state read back with no particle); nobody had reproduced it. The record
was taken twice: first on the solver of `065b225`, which believed a read by its size, and
again, three times on Metal and once on Vulkan, with the seal in (ruling R140: every read
of the device must bring a word chosen for it, a failed read is taken for nothing, the
solver is lost and the tick does not run: `LiquidGpuFrame`'s and `LiquidGpuSolver`'s
headers). The record is why the seal is a word chosen for each read and not a constant:
the two drivers fail a read differently, and on Metal a read behind a failed wait is not
always a failed read.

The fix round (rulings R153 and R154) added part 4, a write that waits: the reviews of the
first record found that a write made while the device is out can replace one that is still
waiting for it, and that the frame made such a write at every plain read. The part was
taken first on the frame as it then was, three times on Metal, and then, with parts 1 to
3, on the frame of the round, once on each driver. The words the first record quotes for
the frame's reads (102, 204, 205) are a counter's, as the frame then chose them; since the
round the words are a spread row's (`LiquidGpuFrame.nonce_after`), which the round's runs
show. 7777 is the probe's own constant for part 3, then and now.

### Environment

| Item | Value |
| --- | --- |
| Godot | 4.6.2.stable.official (71f334935), `OS.is_debug_build()` true (the editor binary) |
| CPU / OS | Apple M5 Max, arm64, macOS 27.2.1 (Darwin 27.2.0) |
| Metal | Metal 4.0, Forward+, device `Apple M5 Max (Apple9)` |
| Vulkan | Vulkan 1.2.283 through MoltenVK (`--rendering-driver vulkan`), the same GPU |
| Substances | the unit fixture `CellTestHelpers.make_props` |
| Date | 2026-11-12 (the solver of `065b225`; the cost runs) and 2026-11-15 (the runs with the seal in; fix round 1's) |

Commands (each opens a window; about three quarters of a minute since part 4):

```
godot --path . --script tests/perf/liquids/device_stall/stall_probe.gd -- --refused
godot --path . --rendering-driver vulkan --script tests/perf/liquids/device_stall/stall_probe.gd -- --refused
```

Logs, in the plan's ledger
(`.superpowers/sdd/2026-11-02-liquids-integer-solver/task-22t-logs/`, not in git). The
solver of `065b225`: `w2-stall-before-metal.log` and
`w3-stall-before-vulkan.log` (the probe in its first form, kept beside them as
`stall_probe-as-run-before.gd.txt`: parts 1 and 2). With the seal in, each with `--
--refused`: `w11-stall-after-metal.log` (the probe before it marked the readback buffer),
`w12-stall-after-vulkan.log` and `w13-stall-after-metal-marked.log` (the mark written in
the stalled submit itself; that probe is kept as `stall_probe-as-run-w12-w13.gd.txt`) and
`w14-stall-after-metal-final.log` (the mark in a submit of its own; the file committed in
`c77da63` differs from the one this run ran by the line breaks of a comment, md5
`a92e6a4b...` against the run's `eee60193...`, so none of these four is a run of the
committed file: the source review's two are,
`review-22t-probes/s2src/w6-stall-committed-metal.log` and
`w5-stall-committed-vulkan.log` in the ledger, and they repeat `w14` and `w12` but for the
one read named under Part 1). Each was run under the lock of ruling R146, with a log of
every Godot process on the machine every 5 seconds (`-beside.log`): no other windowed one
ran beside any of them; `w12` and `w14` ran beside another project's headless test
processes, and `w13` beside no Godot process, on a machine at a load of 34.

### The stall

A stage of the probe's own, compiled on the solver's device: one invocation that walks a
count of steps of an integer chain it cannot fold. A pass is calibrated at the start of
every run (4_194_304 steps, 57.1 or 57.2 ms in each of the first record's six runs, 57.1
to 57.5 in the fix round's five, which calibrate once a part) and the stall is as many
passes as its length asks, a compute list each, recorded in front of the solver's own
dispatches and sent in the one submit the solver then makes: 102 passes, 5.8 s, in front
of a call of twelve substeps (part 1; 119 passes, 6.8 s, in the fix round's runs, whose
part 1 makes one read more while the device is out), and 81 passes, 4.6 s, in front of a
tick's boundary (part 2). No single dispatch is long: the driver's wait is for the submit,
whatever it holds. It does not lean on the merge; any work that outlasts the wait does.
Part 4's three stalls are of 3.5 s, 4.5 s and 6.5 s, each submitted as the part says.

The scene is the golden scene (the 16x12 cauldron under the spigot) run to the hash point
of tick 5 on the twin and loaded onto the device, then one tick on both with no stall:
the hashes are equal (-5135391965502309296), 60 particles.

### Part 1: the wait, and every read behind it

The reads are taken from the device itself (`RenderingDevice.buffer_get_data` on the
frame's buffers), so that the bytes are the device's whatever the frame would make of
them. Times are from the submit. On Metal [`w2-stall-before-metal.log`;
the runs with the seal in differ from it in one line, below the table]:

| at | what | returned after | what it brought | the engine's line |
| --- | --- | --- | --- | --- |
| 0 ms | the wait for the submit (`LiquidGpuFrame.settle`, the device's `sync`) | 1002 ms | nothing: `sync` returns no value | `timeout waiting for fence (wait, drivers/metal/rendering_device_driver_metal.h:209)` |
| 1002 ms | a read of the readback buffer, 60_800 bytes | 1002 ms | 60_800 bytes, every byte 0 | the same line |
| 2004 ms | a read of the scalars, 64 bytes | 1002 ms | 64 bytes, every byte 0 | the same line |
| 3007 ms | a read of the driver's words, 32 bytes | 1002 ms | 32 bytes, every byte 0 | the same line |
| 4009 ms | a read of the particle buffer, 196_608 bytes | 1002 ms | 196_608 bytes, every byte 0 | the same line |
| 5011 ms | a `buffer_update` of one word of the probe's own buffer | 0 ms | `OK`; the word read back later: it took | none |
| 5011 ms | a read of the probe's own 16 bytes | 812 ms | the stall's last words (104 passes done): the device is back at 5823 ms | none |
| 5823 ms | a submit of nothing and its wait | 0.0 ms | | none |
| 5824 ms | the four reads, twice | under 1 ms each | each buffer's words, the same twice | none |

The device's state then equals the twin's after the same twelve substeps, word for word:
the work behind the failed wait was done whole. So on Metal the driver gives a wait up
after one second and says so in the engine's log alone; in this run every read made while
the device was still out waited its own second and came back **at its full size, every
byte 0**; a read in flight when the device comes back is the buffer's words; and nothing
is lost on the device.

The three Metal runs with the seal in repeat the table to within 10 ms in every line;
what the second line's read brought differs between them. A call of substeps does not
write the readback buffer, and the read of it behind the failed wait, zeros in the first
run, came back in `w11` as the buffer's words. The probe could
not then tell the device's answer from the bytes of the read made of that buffer before
the stall (the stalled work leaves it as it was), so it was made to mark a free word of
the buffer's header before the stall. With the mark written in the stalled submit itself
(`w13`) the read was zeros again, as every read of a buffer that submit writes; with the
mark written in a submit of its own, waited for, so that the stalled submit does not
touch the buffer (`w14`), the read came back **with the mark: the device's answer**,
after its full second and with the engine's timeout line all the same. So on Metal a read
behind a failed wait is zeros for a buffer the stalled submit uses (the scalars, the
driver's words and the particles in every run; the readback buffer in `w13`; the
readback's own read behind its build in every tick of part 2; the probe's own words
behind that tick), and **may be** answered rightly for a buffer the stalled submit leaves
alone: the readback buffer's read was answered in `w11`, in `w14` and in the fix round's
`f6`, and was zeros in `w2`, in the source review's run of the committed probe (the same
mark, in a submit of its own) and in the fix round's `f1`; in that review's raw probe a
buffer that no submit used at all read as zeros, and in part 4's raw device such a buffer
read as zeros three times and was answered once. Answered in three runs of the six in
which the stalled submit left the readback buffer alone: "may be answered" is the whole of
what is known. The engine's line and the second's wait do not tell the two apart; the
bytes do.

The frame's own plain read while the device is out (the fix round's line of part 1, at
5011 ms, behind the four reads above: the scalars read through `LiquidGpuFrame.read`, with
the word chosen for it) was refused in both Metal runs that made it, after its own 1002 ms and
with the engine's line and the frame's: `the read of 16 words of `scalars` brought 0 in
its word 16 where 102 was chosen for this read (zeros: the device did not complete the
read)` on the frame as it was (`f1`: the word written to the buffer first) and the same
with the word 1866034124 on the round's frame (`f6`: the word stamped by a dispatch behind
the stall). A plain read of a buffer the stalled submit uses is refused, as the raw reads
said it would be.

The engine's line itself is the editor binary's: `timeout waiting for fence` is printed
under `DEBUG_ENABLED` alone (`drivers/metal/rendering_device_driver_metal.h:208-210`), so
an exported game logs nothing at a failed wait, and the solver's own lines are then the
only word of it.

On Vulkan [`w3-stall-before-vulkan.log`; `w12-stall-after-vulkan.log`, the same but for
6 ms] no wait fails: the wait for the submit returned after 5821 ms with nothing logged
(MoltenVK's wait has no limit), and every read behind it brought the buffer's words, the
readback buffer's with its mark; the state equals the twin's. The main thread stands
still for the whole stall instead. The fix round's `f7` repeats it (a stall of 6.8 s, the
wait 6783 ms), and the frame's own plain read behind that wait was believed at once.

### Part 2: a tick whose readback meets the failed wait

`CellTick.run_tick` on the device with the stall recorded in front of it: the readback's
eight dispatches go into the one submit behind the stall, and the readback's read meets
the failed wait.

| | Metal, the solver of `065b225` | Metal, with the seal | Vulkan, `065b225` | Vulkan, with the seal |
| --- | --- | --- | --- | --- |
| the tick held the main thread | 4626 ms | 2002 to 2003 ms | 4619 ms | 4623 ms |
| reads of the device it made | 50 | 1 | 1 | 1 |
| the engine's lines | 4 (`timeout waiting for fence`) | 2 (`timeout waiting for fence`) | none | none |
| the solver's lines | none | **1**, the failed read's | none | none |
| the tick's messages | none | **1**: `tick 6 did not run: ...` | none | none |
| `tick_index` | 6 to 7 | **6 to 6** | 6 to 7 | 6 to 7 |
| the world's water, quanta (2_621_440 before; the twin's after its tick 3_145_728) | **0** | **2_621_440**, the world's hash unchanged | 3_145_728 | 3_145_728 |
| the device's particles, once it is back (the twin: 72 after the readback alone, 66 after the whole tick) | **0** | **72** | 66 | 66 |
| the solver's word on itself (`LiquidSolver.lost`) | no such word | the failed read's text | no such word | "" (not lost) |

[`w2-stall-before-metal.log`; `w11`, `w13` and `w14`, the same in the three;
`w3-stall-before-vulkan.log`; `w12-stall-after-vulkan.log`]

On the solver of `065b225` the liquid was erased with no line of the solver's logged. By
its code: the readback's read came back as zeros and was taken as the buffer's words: a
live count of 0, the pool awake, no fault, and a readback that is not whole; the slow
road then read the state back, the driver's words and the scalars as zeros (a second
each), ran the twin's merge on a state with no particle, handed the bridge a pool with no
liquid and wrote that state back to the device, which by then was answering again. The
world's water went from 2_621_440 quanta to 0 and the device's 72 particles to 0.

With the seal in, on Metal, the same tick returned after 2003 ms (the wait's second and
the read's own) with the engine's two lines and one line of the solver's:
`LiquidGpuSolver.readback: the read of 15200 words of `readback` brought 0 in its word 9
where 204 was chosen for this read (zeros: the device did not complete the read); nothing
of it is believed`. The tick did not run: `messages` holds `tick 6 did not run: the solver
is lost: in readback, the read of 15200 words of `readback` brought 0 in its word 9 where
204 was chosen for this read (zeros: the device did not complete the read)`, `tick_index`
is still 6, the world's hash is unchanged and its water is the 2_621_440 quanta it was;
the solver's `lost()` is that text, and from there on it runs nothing until a state is
loaded. On Vulkan no wait failed, the tick is the twin's as before, and the solver is not
lost.

The readback behind the failed wait was built all the same. Once the device was back the
readback buffer held a whole readback in every run (the header's first words `[72, 1, 4,
524288, 2400248, 0, 0, 0, 1]`: 72 particles, changed, the spigot's substance 4 with
524_288 quanta at an energy of 2_400_248, whole), and unpacked it equals the readback the
twin built at that boundary, field for field. With the seal in, the header's word 9
holds the word the frame chose for that build (204) and the frame still awaits it: a read
of the buffer through the frame, made by the probe once the device was back, was believed
by that word and brought the device's own bytes; and the device's state then equals the
twin's after its readback alone, word for word (72 particles): the build ran, nothing was
written back, and the tick's flows stand in that buffer and nowhere else. (On Vulkan,
where the tick ran and took its readback, no build is awaited: a read through the frame
is then a plain read, for which the frame writes a word of its own to the header's word
9; `w12` printed the difference as "NOT the device's own": by the code it is that one
word, and the probe's line was reworded after the run to say so.)

### Part 3: a read the driver refuses

The probe's first run on Vulkan made, by its own fault, a read of the device between a
submit and its wait, which the device's own rule forbids and no door of `LiquidGpuFrame`
allows. MoltenVK logged `VK_NOT_READY: Command buffer cannot accept commands before
vkBeginCommandBuffer() is called` (142 lines), the engine `Condition "err != VK_SUCCESS"
is true. Returning: FAILED (command_queue_execute_and_present,
drivers/vulkan/rendering_device_driver_vulkan.cpp:2975)`, and the read, of the probe's own
16 bytes, came back after 1 ms **at its full size as `[72, 1, 4, 524288]`**: the first
four words of the read made before it, of another buffer (the tick's read of the readback
buffer). The next read was the buffer's own words. A failed read on Vulkan is therefore
not zeros: it is whatever the read before left [`w3-stall-before-vulkan.log`].

The part makes that read on purpose (`-- --refused`), as the frame makes a read: a word
written to the buffer's last word, then the buffer read through it.

On Vulkan [`w12-stall-after-vulkan.log`] the driver refused it again (MoltenVK's
`VK_NOT_READY` lines, the engine's `Condition "err != VK_SUCCESS"` line): `buffer_update`
returned `OK` and the write **did not take**, and the 16 bytes came back as `[72, 1, 4,
524288]`, the first words of the read made before it, where the buffer held `[4194304,
834744080, 185, 20261112]`. The frame's check of those bytes (`LiquidGpuFrame.seal_fault`
with the word written, 7777): `REFUSED: brought 524288 in its word 3 where 7777 was chosen
for this read (the word of an earlier read or build: the device did not do this one)`. A
check that asked only for a word that is not 0 would have believed it. On Metal [`w11`,
`w13`, `w14`] the same read is answered: the write takes, the bytes are the buffer's with
the word written, nothing is logged, and the check believes it.

### Part 4: a write that waits (fix round 1)

The source review of the first record found what its fact 52 had not looked for: a write
made while the device is out can replace a write that is still waiting for it.
`RenderingDevice.buffer_update` copies its bytes to a staging block of the engine and
queues a copy from that block; a local device has one frame, a wait that gave up is taken
for a frame that ended, and the next frame's first staged write lands on the block's first
bytes again (the review's reading of Godot 4.6.2, `servers/rendering/rendering_device.cpp`:
`_stall_for_frame` drops the fence wait's result; `_staging_buffer_allocate`, "an old
block, which was already processed, let's reuse"). Until this round the frame wrote the
word of every plain read to the buffer before it read it: a staged write, made also by
the read that finds the loss, before the loss is known.

The part stalls a device three times, each on a device or a solver of its own (an 8x8
pool for the two through the solver):

- **a, the device alone.** The stall's 62 passes on a buffer A (3.5 s) and, behind them in
  the same submit, A's word 3 written 286_331_153; the wait for the submit; then a word
  written to a buffer B that nothing uses, 7001, and B read.
- **b, an upload behind the stall.** A stall that binds the solver's scalars (79 passes,
  4.5 s) submitted by itself; then `upload_state` of a state with three particles, whose
  particle buffer begins `[133072, 68536, -80, 70]`; then the solver's plain read of the
  driver's words, twice, while the device is out.
- **c, an apply behind the stall.** The same stall (114 passes, 6.5 s) submitted by
  itself; then an apply whose spigot event is on, its seven words `[1, 100000, 100000, 0,
  1000, 4, 4096]` written from the scalars' word 4; then the same two reads.

**On the frame as it was** (head `884e148`, the solver code of `c77da63`; Metal; three
runs, in the ledger's `task-22t-logs/fix1/`: `f1-stall-red-metal.log`, the whole probe,
`f2-stall-red-metal-waiting.log` and `f3-stall-red-metal-waiting.log`, part 4 alone; the
form of the probe each ran is kept beside it):

| | while the device was out | the device back |
| --- | --- | --- |
| a (`f1`, `f2`, `f3`: the same in the three) | the wait returned after 1002 ms with the engine's line; B written and read: 1002 ms, zeros | **A's word 3 reads 7001**, the word written for B after the wait: the bytes staged for A were replaced before the device took them |
| b (`f3`) | `upload_state` returned after 1002 ms (its gate's wait gave up) and staged the state; the two reads were refused as zeros, a second each, the words chosen for them 102 and 103 | the particle buffer begins **`[103, 68536, -80, 70]`**: the second read's word where the upload's first word was written; the state differs from the one uploaded there and nowhere else |
| c (`f1`, `f2`, `f3`) | the apply returned after 1002 ms, having staged its writes and recorded 21 dispatches; the two reads were refused as zeros | the event's first word on the device is **307**, **153** and **154** in the three runs, the last read's word each time, where the apply wrote 1; the rest of the state is the twin's after the same apply |

In its first form (`f1`, and `f2` with the stall bound as a writer of the scalars) row b
recorded the stall and an apply in one submit: the apply's event was then taken at once
(`[1, 100000, 100000, 0, 1000, 4, 4096]`, as written) while the stall's passes still ran.
A write staged in the stall's own submit does not wait on Metal; what waits is a submit
behind a submit, and the part was reshaped to that.

**On the round's frame** (`f6-stall-metal.log` and `f7-stall-vulkan.log`, each the whole
probe as committed, with `-- --refused`; behind the two runs the round's tree changed in
comments and in this report alone, so the code they ran is the commit's):

| | Metal (`f6`) | Vulkan (`f7`) |
| --- | --- | --- |
| a, the device alone | as before, the engine's own: the wait returned after 1002 ms, and A's word 3 reads 7001 once the device is back | the wait waited the stall out (3532 ms): A's word 3 reads 286_331_153, as written |
| b, an upload behind the stall | `upload_state` returned after 1002 ms (its gate's wait gave up) and asked no proof; the two plain reads were refused as zeros, a second each, their words (798156997, 1979775007) stamped by dispatches that wait behind the stall; the device back: the particle buffer begins **`[133072, 68536, -80, 70]`, as uploaded**, and the state equals the state uploaded | `upload_state` returned after 4501 ms, the stall waited out, and asked no proof; the two reads were believed at once; the particle buffer and the state are the ones uploaded |
| c, an apply behind the stall | the apply returned after 3007 ms: its gate's wait gave up (1002 ms), the frame asked one proof, whose read of the driver's seal was answered after its second (the stall binds the scalars, not the driver's words) and whose read of the scalars' seal was zeros after another; **nothing was staged and nothing recorded**, one line says so, and the solver is lost in `apply`; the device back: the event's words are `[0, 0, 0, 0, 0, 0, 0]`, as they stood, and the state is the twin's before the apply | the apply returned after 6506 ms: the wait waited the stall out, which is half a second or more, so the frame asked one proof and was given it; 21 dispatches, the solver not lost; the event's words are as the apply wrote them and the state is the twin's after the same apply |

So a read stages nothing: an upload that waits behind a stall arrives as written whatever is
read meanwhile. And behind a wait that gave up nothing but an upload is staged: the apply
is refused before its first write, loudly, and the device holds what it held. The proof's
first read being answered while the device was out is Part 1's fact again (a read of a
buffer the stalled work leaves alone may be answered), and it is why the proof reads the
scalars' seal too and the seal of every buffer a write was staged to: one seal is no proof.
On Vulkan a wait of half a second or more that did not give up costs the proof's reads
and nothing else. Row a is the engine's and stays as it is on Metal: no door of the frame
makes a write between a wait in doubt and its proof, an upload's apart, and an upload
rewrites every word a write still waiting could have been aimed at
(`LiquidGpuSolver.upload_state`).

Parts 1 to 3 on the round's frame repeat the first record (the words quoted are now the
spread row's): on Metal the tick behind the stall did not run (2004 ms, one read, the
solver's one line, `tick 6 did not run: the solver is lost: in readback, the read of 15200
words of `readback` brought 0 in its word 9 where 1234093339 was chosen for this read
...`; the readback built behind the failed wait whole in its buffer under that word, and
believed by it when read once the device was back); on Vulkan no wait failed and the tick
was the twin's (4622 ms, one read, nothing logged; by the code its apply, behind a wait of
4.6 s, asks the proof and is given it, which the probe prints for part 4 alone, where row
c shows it on this driver). Part 3: refused on Vulkan as the words of the read before,
answered on Metal, as before. `f6` and `f7` ran beside another project's Godot processes
at moments (their `-beside.log`); nothing in them is a timing of the solver's.

### The seal's cost

The G6 probe's two phases of the solver alone (`gpu_probe.gd -- --only=kept,place`), on
Metal, before any change and on the tree of the commit, each under the lock of ruling
R146 [`w1-cost-before-metal.log`, `w9-cost-after-metal.log` and
`w10-cost-after-metal-again.log`, each with its `-beside.log`]; and once more on the
solver of fix round 1 [`fix1/f9-cost-metal.log`: the commit's code, run before the round's
last changes, which are of comments and of this report], the last row and the section's
last paragraph.

Milliseconds, means. "Back to back" is the frames run with no gap, where a figure is
steadiest; its five rows are the two of `kept` and the three of `place`.

| Run | What ran beside | The first `kept` row and its "again": a built readback; the apply's call | Back to back: a built readback | Back to back: the apply's call |
| --- | --- | --- | --- | --- |
| before, `cff6803`: Task 22a's record [`task-22a-logs/fix2-w2-probe-metal.log`], the same solver code on these paths | no Godot process | 3.591 and 3.826; 0.299 and 0.322 | 0.936, 0.946, 0.941, 0.939, 0.932 | 0.064, 0.065, 0.065, 0.064, 0.063 |
| before, `065b225` [`w1-cost-before-metal.log`] | no Godot process (load 1.4) | 3.708 and 3.694; 0.322 and 0.321 | 0.927, 0.916, 0.932, 0.918, 0.925 | 0.064, 0.066, 0.065, 0.066, 0.064 |
| after [`w9-cost-after-metal.log`] | no Godot process; the machine busier (load 4.2) | 2.763 and 3.831; 0.111 and 0.322 | 0.913, 0.938, 0.929, 0.927, 0.898 | 0.068, 0.068, 0.065, 0.073, 0.065 |
| after, again [`w10-cost-after-metal-again.log`] | no Godot process until its last 5 seconds (load 2.7) | 3.855 and 3.726; 0.331 and 0.318 | 0.943, 0.953, 0.947, (0.947), (0.960) | 0.065, 0.066, 0.066, (0.085), (0.081) |
| fix round 1 [`fix1/f9-cost-metal.log`] | no Godot process (load 4.4) | 3.395 and 3.321; 0.310 and 0.335 | 0.935, 0.950, 0.937, 0.971, 0.959 | 0.073, 0.078, 0.070, 0.083, 0.076 |

`w9` fails the check of ruling R150 (its first `kept` row is far under its "again": the
main thread's work at its back-to-back cost, as when the machine is kept busy) and was
taken again; `w10` passes it for the readback and the apply (3.5 and 4 percent apart). The
two rows of `w10` in brackets ran while another project's Godot process started.

On the unchanged code the two before-runs' back-to-back readbacks lie between 0.916 and
0.946 ms over ten rows, their means 0.924 and 0.939, 1.6 percent apart. After, the eight
rows that ran alone lie between 0.898 and 0.953, the means 0.921 (`w9`) and 0.948 (`w10`).
The apply's call is 0.063 to 0.066 before and 0.065 to 0.073 after. At the engine's
cadence the same row of the unchanged code differs by 17 percent between the two
before-runs (the boundary-first row's readback, 3.205 and 3.756 ms); the after-runs read
3.804 and 3.839 there. No figure is beyond the spread between two runs of the unchanged
code; two runs each on a machine other work shares carry no finer statement.

By the code, as of `c77da63`, the readback's own road gained the word's choice and one
comparison: its read is the same one read of the same size and no write is made for it,
the word riding in the push block. A plain read (the driver's words before an apply, a
live count, a download) made one 4-byte write and reads one word more; an apply that hands
spawn entries made one 4-byte write more (the probe's applies hand none). The probe's
split of the readback ("the read alone") is such a plain read since that change: it reads
the buffer through the frame with no build awaited, so it was the readback's read and one
4-byte write. Its figures do not show the write (0.366 and 0.362 ms in `w1`, 0.379 and
0.380 in the earlier record; 0.381 and 0.378 in `w10`, 0.356 and 0.383 in `w9`).

**Fix round 1** (one run, `f9`, beside no Godot process; it passes the check of ruling
R150: its first `kept` row and its "again" are 2.2 percent apart for the readback and 7.5
for the apply's call). By the code the readback's own road gained two readings of the
clock, around the gate's wait and around the read, and nothing else: no stamp is recorded
for a build's read. Its five back-to-back rows are 0.935 to 0.971 ms, mean 0.950, against
0.948 in `w10`; one of them, 0.971, is above every row of the earlier runs (0.960 the
highest, 0.946 on the unchanged code), by 1.1 and by 2.6 percent, and one run carries no
finer statement than the runs before it did. The apply's call is 0.070 to
0.083 ms back to back, mean 0.076, where the unchanged code reads 0.063 to 0.066 and the
first item's rows that ran alone 0.065 to 0.073: about a hundredth of a millisecond more
an apply. That is the round's: the not-taken word is written at every dispatched apply
now, one 4-byte write more for an apply that hands no entry, as the probe's do, and the
proof is asked before the first write (a flag read while no wait is in doubt). A plain
read records one dispatch of one invocation where it made a 4-byte write: the probe's
split of the readback reads 0.331 and 0.334 ms back to back. The longest wait before a
call or a readback in the run is 6.1 ms; the frame takes a wait for one in doubt from 500.

### What the figures say

- **A wait that fails is silent to the caller.** `RenderingDevice.sync` returns nothing;
  the only trace is the engine's own error line. What tells a failed read from a good
  one is in the bytes or nowhere.
- **The two drivers fail a read differently.** Metal: full size, a second a read for as
  long as the device is out; zeros for a buffer the stalled work uses, and sometimes the
  true words for one it leaves alone. Vulkan (MoltenVK): no wait gives up, and the failed
  read on record (twice, by a read the frame never makes) came back at its full size as
  the words of the read before it. None of it can be told by a read's size, by the
  engine's line or by how long the read took, and a word that is merely not 0 would be
  believed in the Vulkan case. A word chosen for each read, stored at the buffer's seal
  in front of a plain read (by a dispatch of one invocation since fix round 1; until it
  the CPU wrote it, which is Part 4's hazard) and carried to the readback's last stage in
  its push block, tells all three: zeros and an earlier read's words are refused, and a
  read the device did answer is believed, rightly, whatever the wait before it said.
- **A write made while the device is out can replace one that is still waiting** (Part
  4): the engine reuses its staging block once a wait returns, given up or not. So a read
  must write nothing, and nothing but an upload, which rewrites what it could spoil, may
  be staged behind a wait that may have given up. The device does not say that a wait gave
  up; the wait's length does, a second on Metal, and behind a wait of half a second or
  more a write first asks the device for reads it can only answer by having run what was
  submitted.
- **The device loses nothing.** Behind a failed wait the work is done whole and the
  buffers hold it; only the reads made meanwhile were not answers.
- **Believing such a read erased the liquid**, in one tick and with no line of the
  solver's; with the seal the same tick does not run, says why in one line and in
  `messages`, and the world and the device hold what they held.

### Facts established

51. A wait the device fails is silent to the caller: `RenderingDevice.sync` returns
    nothing. On Metal the driver gives a wait up after one second and the engine logs
    `timeout waiting for fence`; on Vulkan (MoltenVK) no wait gives up, and the main thread
    stands still for as long as the work takes (5.8 s here).
52. On Metal every read made while the device is out takes its own second and comes back
    at its full size: every byte 0 when the stalled submit uses the buffer (every such
    read on record), and, in three runs of the six in which the stalled submit left the
    readback buffer alone, the buffer's true words (a mark shows them to be the device's
    answer and not an earlier read's bytes): such a read may be answered, and no more is
    known. The engine's line, `timeout waiting for fence`, is the editor binary's: an
    exported game logs nothing. The device loses nothing of the work it was given: it is
    done whole and the reads are right once it is back. (As first written this fact said
    that a `buffer_update` made meanwhile takes. It does, and fact 57 is what that costs.)
53. On Vulkan a read made between a submit and its wait, which no door of the frame
    allows, is refused by the driver and comes back at its full size as the words of the
    read made before it, of another buffer; a `buffer_update` made there returns `OK` and
    does not take. On Metal the same write and read are answered.
54. The solver of `065b225` believed a read by its size: a tick behind a stall of 4.6 s on
    Metal erased the liquid (the world's 2_621_440 quanta of water and the device's 72
    particles to 0) with four lines of the engine's and none of its own.
55. With the seal (ruling R140) the same tick does not run: 2.0 s, one line of the
    solver's, one message, the world and `tick_index` as they were, the solver lost until
    a state is loaded. The readback built behind the failed wait is whole in its buffer
    once the device is back, carries the word the frame still awaits, is believed by that
    word when read then and equals the twin's; the device's state is the twin's after its
    readback alone. A late read could take the tick exactly; none is built.
56. The seal's cost is inside the spread between two runs: a built readback back to back
    is 0.916 to 0.946 ms in two runs of the unchanged code (means 0.924 and 0.939) and
    0.898 to 0.953 ms in two runs after (means 0.921 and 0.948).
57. The engine keeps the bytes of a `buffer_update` on a staging block until the device
    copies them, and reuses the block from its first byte once a wait returns, given up
    or not (a local device has one frame). A write staged after a wait that gave up lies
    on the bytes of a write that is still waiting: on Metal a word written behind a stall
    read, once the device was back, as the word written for another buffer after the wait
    (the raw device: four runs of four), and on the solver of `c77da63`, whose plain reads
    wrote their word first, a read's word stood where an upload's first word and an
    apply's event had been written (103 for 133072; 307, 153 and 154 for 1).
58. What waits on Metal is a submit behind a submit: a write staged in the stalled submit
    itself, to a buffer the stall's passes do not write, was taken at once (two runs).
59. Since fix round 1 a read stages nothing (its word is stored by a dispatch of one
    invocation): an upload behind a stall of 4.5 s on Metal arrived as written with two
    plain reads made meanwhile. And behind a wait of half a second or more a write asks a
    proof first: an apply behind a stall of 6.5 s on Metal was refused it after 3.0 s (the
    wait and two reads, a second each), staged nothing, recorded nothing and lost the
    solver, the device's state the twin's before the apply. The proof's read of the
    driver's seal was answered while the device was out and its read of the scalars' seal
    was not: one seal is no proof.
60. On Vulkan, where no wait gives up, the same upload and apply wait the stall out; the
    apply asks its proof behind the wait of 6.5 s, is given it, and both go up as written.
    A wait that is long and did not give up costs the proof's reads and nothing else.
61. The words the frame chooses for its reads are a spread row's since fix round 1
    (`w * 48271 mod (2^31 - 1)`); the round's runs show them (1866034124, 1234093339). The
    words of the earlier runs (102, 204, 205) are a counter's.
62. Fix round 1's cost, in one run: a built readback back to back is 0.935 to 0.971 ms
    (mean 0.950; 0.948 in the run before it), and an apply's call 0.070 to 0.083 ms where
    the unchanged code reads 0.063 to 0.066: about 0.01 ms more an apply, one 4-byte write
    at every dispatched apply. The longest wait in the run is 6.1 ms, against the 500 ms
    from which a wait is in doubt.

### Godot 4.8 (the settling plan's Task 20, 2026-12-23)

The record above was taken on Godot 4.6.2. The engine has been 4.8 since 2026-12-16 (4.8.stable.official.6b1d9928d). The probe was run again as committed, with `-- --refused`:

- under the probe lock (ruling R146);
- on Vulkan first, at 12:50:38 to 12:51:07 PST (load 3.20);
- then on Metal, at 12:51:14 to 12:51:44 (load 2.88);
- on the same M5 Max (macOS 27.3.0; Vulkan 1.2.357 through MoltenVK, Metal 4.0);
- with no other Godot process running, and 2 Godot crash reports before and after.

An earlier Vulkan run the same minute ran without the lock, because the lock's directory was absent. It is kept apart and is not a run of record.

Logs: `tests/perf/liquids/settling/logs/device/stall_probe_vulkan_task20.log` and `stall_probe_metal_task20.log`.

**Metal gives a wait up after two seconds on 4.8, against one on 4.6.2.** Every wait that gave up returned after 2002 or 2003 ms, with the engine's `timeout waiting for fence` (now at `drivers/metal/rendering_device_driver_metal3.cpp:58`). That covers:

- part 1's submit and its first two reads;
- part 2's readback;
- part 4's three stalls and the proofs' reads.

The longest wait that returned without giving up was 1480 ms (part 4a, B's read behind the stall). A wait of 4.6.2's 1002 ms is now sat through.

The seal and the proofs did their work on every line, as facts 55, 57 and 59 say:

- **Part 2:** the tick behind the stall does not run. It returned after 4005 ms, with one message and the solver lost; the world and `tick_index` are as they were. The readback, read once the device was back, equals the twin's.
- **Part 4a:** a write staged after a wait that gave up again lies on a write still waiting.
- **Part 4b:** the upload arrives as written. The two plain reads made while the device was out are refused and lose the solver.
- **Part 4c:** the apply is refused its proof after 4003 ms, stages nothing, and the solver is lost.

One reading is new on 4.8, in part 1. The reads of the readback buffer and of the scalars behind the failed wait came back **a part of each**. Of the readback buffer's 15_200 words, 14_681 were as after the stalled submit, 1 as before it, 30 zero, and 488 none of these. Of the scalars' 16 words, 4 were as after, 1 as before, 4 zero and 7 other. On 4.6.2 such reads were all zeros, or the device's answer. The frame believes no such read: the seal's word is chosen for each read and lands in it only when the device did the read. Part 2's refused readback is that case on this engine.

**On Vulkan no wait gives up**, as on 4.6.2:

- part 1's wait returned after 6805 ms;
- part 2's tick ran behind a wait of 4609 ms, and its state equals the twin's;
- part 4b's upload waited 4542 ms, and part 4c's apply 6567 ms, asking its proof and being given it.

Part 3's refused read logged MoltenVK's `VK_NOT_READY` lines and the engine's `Couldn't submit to Vulkan queue`, and the frame refused it by its word (fact 53).

**Beside this, the work that can now make a wait long.** These come from the settling plan's Task 20, under ruling R313's condition b:

- **The settle stage's valuations.** The settle stage of Tasks 14 and 19 values pairs of cells phase by phase. Task 14's most valuations in a pair in a phase is 6 060 (`pour2:wm`, the settling record).
- **The longest submissions in the substep's wiring** (`submissions_{vulkan,metal}_task20.log` in the same directory). With the stage wired into the substep, the longest submission of a tick, one call of twelve substeps, is in poured: 1085.6 and 1091.4 ms on Vulkan in two runs, and 1088.2 ms on Metal. 22 of poured's ticks, 44 to 69, pass 500 ms, so each of their waits puts the staged writes in doubt and asks a proof. The other eleven 96x72 scenes take at most 107.2 ms (wash). These submission runs laid the laid scene at 60 ticks, before ruling R312 took it to 70.
- **On 4.6.2, Metal would have given such a wait up.** Its one second is under poured's longest submission. This is inferred from the two figures; the wiring never ran on 4.6.2.
- **On 4.8, Metal sits through it.** Its two seconds are over it, and the windowed gates of Task 20 ran 11 of 11 on Metal with no wait given up (their logs' driver lines read `Metal 4.0 - Forward+`).
- **The margin is under a factor of two.** A tick whose call of twelve takes two seconds would be given up on Metal, and the tick would not run (fact 55).

## The tick's CPU side with liquid in the world (plan Task 22b, 2026-11-15)

Task 22a measured that the cell world's tick with the cauldron half full holds the main
thread for 123 ms, 30 of them the bridge's build, and that a pool at rest still costs 35 ms
a tick with no dispatch and no read. This section is the record of the remedy on the
bridge's side (ruling R132): what was measured before a line of `src/` changed, here, and
what the same instruments read after (below, behind probe 6). The solver's side is plan
Task 22c's.

2026-12-28: the passes' speed work of 2026-12-28 (W1 to W5) and its gates are recorded in `tests/perf/passes/REPORT.md`.

### Environment

| Item | Value |
| --- | --- |
| Godot | 4.6.2.stable.official (71f334935), `OS.is_debug_build()` true (the editor binary) |
| CPU / OS | Apple M5 Max, arm64, macOS 27.2.1 (Darwin 27.2.0) |
| Metal | Metal 4.0, Forward+, device `Apple M5 Max (Apple9)`; 120 Hz, vsync on |
| Substances | the unit fixture `CellTestHelpers.make_props` |
| Sources, before | `e6d1eae` (the base of the task; the probes are files under `tests/perf`) |
| Sources, after | `dcabe8e` (the bridge's change) and `4db8554` (probe 6 and its test; no source changed) |
| Sources, fix round 1 | `e14ef0a` with the round's commit (2026-11-22); no figure of record was taken on it (the section's last part) |
| Date | 2026-11-15 |

The machine was not idle on the day: Godot processes of other projects ran on it through
the afternoon (headless test runs and two windowed probes, of `gd-endless-drive`,
`gd-experiment-tetrorpg` and `gd-wfc-fps`), and the load average stood between 2.3 and 5.4
through the runs below. No Godot process of this project ran beside a run of record
(the lock of ruling R146). Every run has a log beside it of the load and of every Godot
process on the machine with the directory it ran in; what ran beside each is said with
its figures. Logs: `.superpowers/sdd/2026-11-02-liquids-integer-solver/task-22b-logs/`
(the ledger is not in git).

Commands:

```
godot --path . --headless --script tests/perf/liquids/bridge_probe.gd -- --parts
godot --path . --script tests/perf/liquids/gpu_probe.gd
godot --path . --script tests/perf/liquids/gpu_probe.gd -- --only=at_rest,settling
```

### The instruments

- **`bridge_probe.gd`, headless.** The twin takes seconds a tick at 96x72 and a device is
  not headless, so no solver is run: the bridge's cost is a function of the world and of
  the readback, and a stub (`StubLiquidSolver`, the unit suite's double, which hands the
  readbacks a caller lays) hands readbacks laid by `LaidPools`. One laid: the same object
  at every tick with its flows emptied, the held readback of a solver asleep. Two laid:
  each in turn, a built readback at every tick. The stub answers `lost()`, `unusable()` and
  `table_fault()` as a healthy solver, takes the apply and the mask and follows no edit;
  the solver's own cost is in no figure of this probe. The world is the sandbox's 96x72
  iron vessel full of air; the pool is the cauldron half full, the 2377 open cells of rows
  38 to 70. Every scene runs 20 ticks that are not kept and then 100; the whole tick, the
  readback taken, the build, the apply, the handoffs and the three passes are
  `CellTick.timings_us` and `TimedLiquidBridge`'s spans (the inputs are in none). A scene
  is a pure function of what is laid, so the world's state hash after its last tick is the
  same number before and after a change that moves no result; the probe prints it.
- **The passes by their parts.** `TimedHeatPass`, `TimedPowderPass` and `TimedGasPass` are
  the passes' own `run` with the clock read between its parts and nothing else in the run
  (the counts are read behind a tick). With `-- --parts` every scene is run once more with
  them, and that run's state hash is held to the scene's own (equal in every scene).
- **`gpu_probe.gd`, windowed.** Task 22a's probe, with four additions: the readback taken
  and the build alone are printed apart beside their sum; the ticks behind the fill count
  how the tick's merge differs from the tick before's; a phase `settling` (the half-full
  pool laid with its pressure at 0) runs with the `--only` phases; and a phase of the
  passes by their parts stands behind the gates (ten ticks with the three passes timed,
  then new passes put in their place). The last was added between the run before and the
  run after, so the phases of the fill's pool behind it start ten ticks later in the run
  after: that shifts one row of the tables below, "the same under the burner" of the
  moving pool (1568.5 edits a tick before, 1577.8 after). `gates` runs before the new
  phase (691.9 edits a tick in both runs, to the decimal), and `at_rest` and `settling`
  lay their own state. Every solver the probe drives says how many proofs its frame
  asked before a write (`LiquidGpuFrame.proofs`): 0 in every run below.

### What the half-full cauldron's merge does from one tick to the next

Read off the device in the run of the probe whole (`w1-probe-before-metal.log`): the
fill's pool at each of the 59 ticks behind the first with the spigot off, the pool laid
with its pressure at 0 at each of the 19 ticks of that phase's warm-up behind its first;
mean (least to most):

| count a tick | the fill's pool | the pool laid with its pressure at 0 (`settling`) |
| --- | --- | --- |
| cells the merge names | 2397.9 (2380 to 2416) | 2377 |
| of them, cells whose substances or amounts differ from the tick before's | 1908.7 (1725 to 2087) | 5.6 (0 to 34) |
| the chunks those lie in | 54.5 (53 to 59) | 1.4 (0 to 6) |
| cells with the same amounts at other energies | 187.5 (135 to 242) | 0.2 (0 to 4) |
| cells under seven eighths of a cell | 442.8 (324 to 545) | 0.9 (0 to 17) |
| cells of the world that hold gas beside their liquid | 1086.3 (1041 to 1134) | 0.9 (0 to 17) |
| chunks active in the tick's passes, of 108 | 101.0 (96 to 104) | 14.7 (0 to 46) |

Two regimes, then, and neither is a pool at rest. The poured pool never rests (section
6.4 of the design, as amended): four of five of its cells hold another amount at every
tick, and nearly half of its cells hold gas beside their liquid, because twelve particles
of 87_381 quanta are a cell less four quanta: a "full" cell of that pool is open to the
gas pass. The pool laid with its pressure at 0 moves within its cells: the solver runs
every substep and builds a readback at every tick, and the merge stays almost as it was.
The first is what `gates` and its phases measure and what the headless probe's `moving`
scene is laid to; the second is the phase `settling`.

**The headless `moving` scene** is two readbacks of the same matter handed in turn
(`LaidPools.moving`): the pool's cells in pairs, a pair in ten still (twelve twelfths of a
cell each), one warmed alone (thirteen each, at another energy in each readback), four
open and moving (ten and eleven twelfths, exchanged), two closed and open in turn (twelve
and thirteen) and two closed and moving (thirteen and fourteen). Against the fill's pool:
1900 cells of 2377 hold another amount at every tick (1909 of 2398), 238 the same amount
at another energy (188), 476 stand under seven eighths of a cell (443), 1429 hold gas
beside their liquid at the scene's end (1086), 99.6 chunks are active in a tick's passes
(101.0) and 950 edits are sent a tick (692). Before the change (`h1` against `w1`) its
tick is the real pool's to within a tenth in every part but two: the apply, 11 percent
under the device's, and the gas pass, which reads a seventh higher (the table below
against the windowed figures). After the change (`h3` against `w4`) its build reads 12
percent, its handoffs 13, its powder pass 10 and its gas pass 17 percent over the
device's, and its apply 5 percent under. A fair picture, and the windowed run is the
measure.

### Before: the headless probe (`e6d1eae`)

`h1-bridge-before.log`, with `h1-bridge-before-beside.log`: 20:52:07 to 20:53:33, load 4.5
to 5.4; beside it three Godot processes of other projects (two headless test runs of
`gd-experiment-tetrorpg`, a windowed probe of `gd-wfc-fps`), none of this project. Mean
(max) in ms over 100 ticks:

| scene | whole tick | build | apply | handoffs | heat | powder | gas | sleep flags |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `rest`: the pool at rest, the held readback | 32.084 (34.759) | 24.679 (26.786) | 4.311 (5.326) | 2.484 (2.848) | 0.162 | 0.356 | 0.003 | 0.080 |
| `moving`: two readbacks in turn | 132.974 (150.893) | 30.558 (35.166) | 5.172 (5.744) | 2.520 (2.844) | 12.575 | 19.942 | 62.107 | 0.086 |
| `layered`: water on mercury at rest | 32.596 (34.279) | 25.081 (26.515) | 4.369 (4.969) | 2.524 (2.999) | 0.166 | 0.362 | 0.003 | 0.081 |
| `layered_moving` | 133.702 (153.515) | 30.606 (33.200) | 5.229 (6.506) | 2.511 (3.018) | 12.713 | 20.060 | 62.483 | 0.086 |
| `empty`: no liquid, the held readback | 25.872 (28.128) | 20.885 (22.574) | 1.887 (2.892) | 2.484 (3.499) | 0.163 | 0.362 | 0.003 | 0.081 |

The readback taken is the stub's call, 0.004 ms. The build costs 20.9 ms with no liquid in
the world at all: it walks the grid's 6912 cells several times whatever the readback
holds. With the pool at rest it is 10.4 us a cell of liquid for writing back what is
there. The state hashes after the last tick: `rest` -5445726393865922208, `moving`
3357900841158740455, `layered` -2226457793012063214, `layered_moving`
974940593262287895, `empty` 4583966146953827430.

Where the passes' time is with the pool moving (the same run, the `moving` scene with the
timed passes; mean ms a tick):

| pass | part | ms | what it walked |
| --- | --- | --- | --- |
| heat | the pairs' walk (`_conduct_chunk`, with every cell's snapshot) | 12.207 | 99.6 chunks, 6514 cells prepared: 1.87 us a cell; 927 cells changed |
| heat | the fluxes applied / the boundary | 0.335 / 0.145 | |
| powder | the vertical phase | 7.124 | 99.6 active chunks, of whose cells 0 hold powder |
| powder | the diagonal phase | 10.358 | the same cells |
| powder | the rest rule / settle | 1.144 / 1.493 | 3.16 us a cell of an active chunk a tick, the three substeps together |
| gas | the snapshot (`_snapshot`) | 13.747 | 6372 cells refreshed: 2.16 us a cell; a kind changed and the bodies were rebuilt in 100 ticks of 100 |
| gas | links | 3.477 | 6372 cells listed |
| gas | advection | 28.561 | |
| gas | diffusion | 9.293 | |
| gas | the trap / the touched cells' refresh / pooling / the sky | 0.460 / 2.669 / 3.967 / 0.142 | 948 closed cells read by the trap |

### Before: the windowed probe on Metal (`e6d1eae`)

The probe whole, `w1-probe-before-metal.log` with `w1-probe-before-metal-beside.log`
(20:22:33 to 20:29:20; load 1.4 at its start and 2.3 to 2.6 through its timed phases).
Headless test runs of `gd-endless-drive` ran beside the fill, between 20:23:34 and
20:26:56; none of its timed phases had a Godot process beside it. The fill is the
record's: 2392 ticks, 2385 cells of water, 28_966 live particles, 7_165_277 quanta left
by the sky, 0 messages. Mean (max) in ms, over the 50 ticks of the gates' phase and the
20 of each other:

| phase | whole tick | readback taken | build alone | apply | handoffs | heat | powder | gas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `gates`: the cauldron half full, moving (692 edits a tick) | 126.844 (144.038) | 3.140 (5.010) | 29.392 (32.181) | 5.806 (6.070) | 2.403 (2.498) | 12.468 (12.823) | 18.823 (19.226) | 54.713 (73.831) |
| the same under the burner (1569 edits) | 145.995 (162.649) | 1.913 (16.098) | 28.833 (29.806) | 13.784 (15.399) | 2.398 (2.448) | 14.084 (14.274) | 18.753 (19.118) | 66.128 (73.806) |
| `at_rest`: the pool at rest (0 dispatches, 0 reads) | 36.315 (38.061) | 0.023 (0.042) | 28.469 (29.989) | 4.500 (4.652) | 2.655 (2.757) | 0.176 (0.189) | 0.386 (0.407) | 0.005 (0.007) |
| the same under the burner (1075 edits) | 98.159 (104.103) | 2.652 (8.514) | 23.304 (23.848) | 11.673 (12.354) | 2.384 (2.493) | 10.913 (11.402) | 14.869 (15.472) | 32.265 (37.286) |
| the pool laid with its pressure at 0 (`settling`) | 45.830 (54.487) | 2.973 (15.266) | 27.602 (29.340) | 7.668 (10.738) | 2.567 (2.720) | 0.929 (1.697) | 1.649 (2.914) | 2.339 (5.578) |

```
Metal, before: GATE G6 solver per frame, main thread (mean 3.649 ms, max 8.424 ms over 300, budget 2.000 ms): FAIL
Metal, before: GATE G6 readback and build per tick, main thread (mean 32.532 ms, max 35.973 ms over 50, budget 2.000 ms): FAIL
```

The readback taken holds the wait for the frame before (1.793 ms in the gates' phase)
and the solver's readback (1.340 ms); under a burner the bridge's apply holds the wait
for the device (the phase takes it at once). The two phases that lay a state of their
own, run alone in a process of their own (`-- --only=at_rest,settling`,
`w2-only-before-metal.log` with its beside-log; load 4.1; the same three processes of
other projects beside it): at rest 31.804 ms a tick (build alone 24.236, apply 4.385,
handoffs 2.552), under the burner 102.342 (build alone 24.418, heat 11.517, powder
15.662, gas 34.006, apply 11.904), settling 40.749 (build alone 24.177, apply 7.598,
handoffs 2.498). A phase reads cheaper in the seconds after a process starts than
behind the fill's seven minutes, as the kept-cadence rows did.

### Probe 6: the idle cost of a pool in the passes (design 10 item 6)

`tests/perf/liquids/idle_probe.gd`, headless (plan Task 24 step 1, pulled forward into
Task 22b): the sandbox's 96x72 vessel with water ONE painted as `OWNER_LIQUID` into every
open cell of rows 40 to 70 (2193 cells, their air gone), no solver, so no readback, build,
handoff or apply; before every tick every painted cell's chunk is marked changed, the
plan's premise of a build that touches the pool at every tick; 5 ticks not kept, then 100.
Beside it the same pool with no chunk marked. The marked chunks are the 42 that hold a
painted cell; 60 chunks are then active in the passes, those and the chunks beside them.
The gate is the whole tick under 2 ms.

```
godot --path . --headless --script tests/perf/liquids/idle_probe.gd -- --parts
```

Mean (max) in ms. The three runs: on `e6d1eae` before the change (`h2-idle-before.log`,
20:54:55, load 4.3; beside it two headless test runs of `gd-experiment-tetrorpg` and a
windowed probe of `gd-wfc-fps`); on the last commit before the change again, in a mirror
of `30a83f9`, in the session of the run after (`h6-idle-before-again-mirror.log`,
22:51:34, load 2.2); and after, on `dcabe8e` (`h4-idle-after.log`, 22:51:41, load 2.1;
beside the last two one headless test run of `gd-experiment-tetrorpg`). The task changed
no pass, and the three agree:

| run | the pool's chunks marked: whole tick | heat | powder | gas | chunks active | no chunk marked: whole tick |
| --- | --- | --- | --- | --- | --- | --- |
| before, `e6d1eae` | 28.227 (30.064) | 6.465 | 10.867 | 10.813 | 60 of 108 | 0.611 (0.942) |
| before again, `30a83f9` | 26.829 (27.338) | 6.147 | 10.296 | 10.306 | 60 | 0.569 (0.594) |
| after, `dcabe8e` | 27.202 (27.599) | 6.274 | 10.399 | 10.450 | 60 | 0.563 (0.592) |

```
after: GATE probe 6, the whole tick with the pool's chunks marked changed (mean 27.202 ms, max 27.599 ms over 100, budget 2.000 ms): FAIL
after: GATE the same pool, no chunk marked (mean 0.563 ms, max 0.592 ms over 100, budget 2.000 ms): PASS
```

The state hash after the last tick is -2122350584984973696 in every run and in both
rows: the passes change nothing in the pool, marked or not. Where the 27 ms are (the
timed passes; the run before, the run after within 5 percent of it in every part):

| pass | part | ms | what it walked |
| --- | --- | --- | --- |
| heat | the pairs' walk | 6.343 | 60 chunks, 3936 cells prepared: 1.61 us a cell; 0 cells changed |
| powder | the vertical / the diagonal phase | 3.736 / 5.722 | the cells of 60 active chunks, 0 of which hold powder |
| powder | the rest rule / settle | 0.687 / 0.861 | 2.87 us a cell of an active chunk a tick, the three substeps together |
| gas | the snapshot | 5.411 | 3840 cells refreshed: 1.41 us a cell |
| gas | links / advection / diffusion | 0.732 / 1.247 / 1.887 | |
| gas | the trap / pooling | 0.605 / 0.879 | 2193 closed cells read by the trap |

**The outcome.** The probe fails its gate as it is stated, and no change to the bridge
can make it pass: it has no bridge. What it times is every pass's walk over the cells of
an active chunk, a chunk at a time, which finds nothing to do where the cells hold liquid
alone: no cell changes its energy, no chunk holds powder, every cell is closed to gas.

The fallback of the design's item, "the passes skip liquid-only chunks whose merge did
not change", is in force without a rule in any pass. A pass skips a chunk the sleeper
holds asleep, and what marks a pool's chunks is the bridge's build: it marks a cell only
when the cell's portions or energy changed (design 7.4), and since this task it is not
made at all where it would be the identity. A merge that did not change therefore leaves
the pool's chunks unmarked, which is the probe's second row, 0.56 ms.
`passes_skip_unchanged_liquid_chunks` (`tests/unit/test_liquid_idle.gd`) holds it on the
probe's pool under a tick with a solver asleep: from the second tick on no chunk is
active in the passes and none of the 42 liquid-only chunks is visited, and the same scene
with every chunk marked before each tick, all 108 visited by all three passes, reaches
the same state hash at each of six hash points (P5).

What the probe's first row still describes is a pool whose merge does change: in its
amounts at every tick (the poured pool, which never rests) or in its energy alone (a
pool at rest over a burner, whose cells the heat pass marks). There the passes walk the
pool's chunks at the probe's cost and more. What a skip by content would have to hold
for each pass, none of it built or proved here:

- **Powder.** A chunk that holds no powder-owned portion has no grain to move, to settle
  or to rest; a grain of the chunk beside enters it through that chunk's own walk. To be
  proved: that the pass keeps no scratch a chunk passed by would leave stale (its moved
  flags), and how the pass knows a chunk holds no powder for less than the walk costs (a
  search of the owners' array, as the handoff pass now makes for liquid). In probe 6 it
  would take powder's 10.4 ms to the search; in the poured pool, where no chunk holds
  powder either, most of 20 ms.
- **Gas.** A chunk whose every cell is a wall or closed (no room and liquid at or above
  `LIQ_MIN_Q`) and holds no gas has none to move and nothing for the trap. To be proved:
  that the cells of the chunks beside read the kinds of this chunk's border cells from a
  field that is still current, and that the bodies and the pooling leave such a chunk
  out. In probe 6 it would take the gas pass's 10.5 ms; in the poured pool nearly half
  of the pool's cells hold gas beside their liquid, so few chunks qualify.
- **Heat.** None. A liquid conducts; the pass's own rule (exact R5: a chunk is visited
  while a pair in it moved a quantum, or while transport marked it) is the skip it has,
  and a chunk of liquid at one temperature costs it the walk once and then nothing.

The figures of the two pools whose merge changes are in the tables above and below; what
is done about the passes there is the owner's decision, with the gas pass's gates
(accepted unmet on 2026-10-20 and 2026-11-02).

### After: the headless probe (`dcabe8e`)

`h3-bridge-after.log` with its beside-log: 22:50:14 to 22:51:12, load 1.9 to 2.5. A
minute before it, in the same session, the base was taken again from a scratch mirror of
`30a83f9` (the last commit before the change; it differs from `e6d1eae` in the save's
fourth key alone): `h5-bridge-before-again-mirror.log`, 22:48:38 to 22:49:59, load 1.9.
Beside both, one headless test run of `gd-experiment-tetrorpg`. Mean (max) in ms over 100
ticks:

| scene | run | whole tick | build | apply | handoffs | heat | powder | gas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `rest` | before `e6d1eae` | 32.084 (34.759) | 24.679 (26.786) | 4.311 (5.326) | 2.484 (2.848) | 0.162 | 0.356 | 0.003 |
| `rest` | before again `30a83f9` | 29.938 (30.405) | 22.974 (23.362) | 4.042 (4.153) | 2.340 (2.422) | 0.153 | 0.344 | 0.002 |
| `rest` | after `dcabe8e` | 0.600 (0.628) | 0.009 (0.010) | 0.017 (0.024) | 0.010 (0.012) | 0.149 | 0.335 | 0.002 |
| `moving` | before `e6d1eae` | 132.974 (150.893) | 30.558 (35.166) | 5.172 (5.744) | 2.520 (2.844) | 12.575 | 19.942 | 62.107 |
| `moving` | before again `30a83f9` | 123.885 (140.067) | 28.270 (28.745) | 4.822 (5.076) | 2.365 (2.623) | 11.822 | 18.653 | 57.865 |
| `moving` | after `dcabe8e` | 118.154 (147.140) | 16.416 (18.504) | 4.272 (5.121) | 0.701 (0.882) | 12.934 | 20.543 | 63.198 |
| `layered` | before `e6d1eae` | 32.596 (34.279) | 25.081 (26.515) | 4.369 (4.969) | 2.524 (2.999) | 0.166 | 0.362 | 0.003 |
| `layered` | before again `30a83f9` | 30.333 (30.921) | 23.256 (23.687) | 4.119 (4.263) | 2.370 (2.471) | 0.155 | 0.349 | 0.002 |
| `layered` | after `dcabe8e` | 0.622 (0.763) | 0.009 (0.011) | 0.017 (0.020) | 0.011 (0.012) | 0.157 | 0.349 | 0.002 |
| `layered_moving` | before `e6d1eae` | 133.702 (153.515) | 30.606 (33.200) | 5.229 (6.506) | 2.511 (3.018) | 12.713 | 20.060 | 62.483 |
| `layered_moving` | before again `30a83f9` | 125.283 (140.346) | 28.469 (29.192) | 4.874 (5.379) | 2.398 (2.941) | 11.919 | 18.819 | 58.715 |
| `layered_moving` | after `dcabe8e` | 117.987 (136.176) | 16.440 (19.092) | 4.272 (5.016) | 0.686 (0.868) | 12.942 | 20.677 | 62.878 |
| `empty` | before `e6d1eae` | 25.872 (28.128) | 20.885 (22.574) | 1.887 (2.892) | 2.484 (3.499) | 0.163 | 0.362 | 0.003 |
| `empty` | before again `30a83f9` | 24.206 (24.550) | 19.494 (19.777) | 1.781 (1.823) | 2.345 (2.432) | 0.154 | 0.348 | 0.002 |
| `empty` | after `dcabe8e` | 0.610 (0.702) | 0.005 (0.010) | 0.014 (0.024) | 0.007 (0.008) | 0.159 | 0.345 | 0.002 |

The state hash after the last tick is the same number in the three runs, in each of the
five scenes (above, under the first table): no result moved. The bridge's own counts: at
rest, layered at rest and empty, 2 builds ran and 118 were not made; moving, 120 ran.

The three passes are the same code in the three runs. Their figures in the `moving`
scenes read 88.3 ms on the base taken again and 96.7 ms after, a tenth apart with no
line of theirs changed: that is the spread of one run against another on this machine
(the gas pass's max is 74 ms in one and 87 in the other), and it is larger than what the
whole tick of the moving pool gained. So the moving pool is read part by part: the
bridge's three parts were 35.5 ms and are 21.4.

What a build that runs costs by what it walks. These figures are a scratch probe's,
which is not in the tree: its source and its log are kept with the task's logs beside
the ledger, which is not in git (`task-22b-logs/as-run/h7-walk_probe.gd.txt` and
`task-22b-logs/h7-walk-probe-after.log`); the same world and stub as the headless
probe's. On two readbacks that name nothing, handed in turn, 0.236 ms, which is the scan
of the readback's 6912 first slots and what
a list of named cells handed by the solver could save; on the pool at rest with the
build made at every tick (the tests' seam), 5.683 ms, 2.39 us a cell of liquid alone,
with the apply at 1.240 ms and the handoffs at 0.585 ms. The moving pool's 6.9 us a
cell is that walk over cells of which 1429 hold gas beside their liquid and go by the
general functions.

### After: the windowed probe on Metal and on Vulkan (`4db8554`)

The probe whole on Metal, `w4-probe-after-metal.log` with its beside-log: 23:03:46 to
23:09:44, no other Godot process on the machine from its first tick to its last, load 6.1
falling to 1.0 (the minute's average behind another project's batch that had ended). The
fill is the record's and the run before's to the quantum (2392 ticks, 2385 cells of
water, 28_966 live particles, 7_165_277 quanta left by the sky, 0 messages, the same
counts of the merge from tick to tick), and its 2392 ticks took 292.7 s where they took
338.2. The probe whole on Vulkan, `w5-probe-after-vulkan.log`: 23:09:59 to 23:16:12
(headless runs of `gd-endless-drive` beside parts of it; load 1.5 to 2.9), the same fill
to the quantum in 307.6 s. The run before and the run after are two hours and forty
minutes apart (20:22 and 23:03) and the probe gained its phase of the passes' parts
between them (the instruments, above); what makes them one comparison is that the three
passes, whose code the task did not touch, read 86.0 ms a tick before and 85.1 after in
the `gates` phase. Mean (max) in ms; before is `w1-probe-before-metal.log`:

| phase | run | whole tick | readback taken | build alone | apply | handoffs | heat | powder | gas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `gates`: the cauldron half full, moving | before, Metal | 126.844 (144.038) | 3.140 (5.010) | 29.392 (32.181) | 5.806 (6.070) | 2.403 (2.498) | 12.468 (12.823) | 18.823 (19.226) | 54.713 (73.831) |
| `gates`: the cauldron half full, moving | after, Metal | 107.405 (124.595) | 2.443 (3.117) | 14.705 (17.736) | 4.486 (4.720) | 0.618 (0.656) | 12.362 (12.922) | 18.616 (18.911) | 54.087 (72.782) |
| `gates`: the cauldron half full, moving | after, Vulkan | 113.605 (129.725) | 2.251 (2.758) | 15.226 (17.978) | 4.788 (5.868) | 0.675 (0.839) | 12.905 (14.603) | 20.125 (23.825) | 57.543 (74.570) |
| the same under the burner | before, Metal | 145.995 (162.649) | 1.913 (16.098) | 28.833 (29.806) | 13.784 (15.399) | 2.398 (2.448) | 14.084 (14.274) | 18.753 (19.118) | 66.128 (73.806) |
| the same under the burner | after, Metal | 128.151 (137.261) | 1.013 (1.963) | 14.170 (14.848) | 13.685 (14.133) | 0.627 (0.657) | 13.989 (14.236) | 18.570 (18.722) | 66.004 (74.582) |
| the same under the burner | after, Vulkan | 135.377 (148.234) | 0.775 (0.889) | 14.931 (16.451) | 14.121 (14.980) | 0.677 (0.791) | 14.750 (16.052) | 20.168 (22.916) | 69.857 (81.814) |
| `at_rest`: the pool at rest | before, Metal | 36.315 (38.061) | 0.023 (0.042) | 28.469 (29.989) | 4.500 (4.652) | 2.655 (2.757) | 0.176 (0.189) | 0.386 (0.407) | 0.005 (0.007) |
| `at_rest`: the pool at rest | after, Metal | 1.694 (2.768) | 0.022 (0.043) | 0.031 (0.051) | 0.094 (0.163) | 0.030 (0.048) | 0.412 (0.676) | 0.883 (1.443) | 0.008 (0.013) |
| `at_rest`: the pool at rest | after, Vulkan | 2.419 (2.801) | 0.027 (0.040) | 0.043 (0.052) | 0.120 (0.188) | 0.039 (0.050) | 0.602 (0.687) | 1.275 (1.459) | 0.010 (0.013) |
| the same under the burner | before, Metal | 98.159 (104.103) | 2.652 (8.514) | 23.304 (23.848) | 11.673 (12.354) | 2.384 (2.493) | 10.913 (11.402) | 14.869 (15.472) | 32.265 (37.286) |
| the same under the burner | after, Metal | 75.853 (82.072) | 1.646 (2.166) | 5.741 (6.133) | 9.853 (10.095) | 0.600 (0.618) | 11.081 (12.111) | 14.906 (15.641) | 31.936 (37.356) |
| the same under the burner | after, Vulkan | 78.380 (84.124) | 1.359 (1.982) | 5.992 (6.620) | 10.005 (10.570) | 0.614 (0.734) | 11.498 (12.979) | 15.530 (16.617) | 33.289 (38.922) |
| `settling`: the pool laid with its pressure at 0 | before, Metal | 45.830 (54.487) | 2.973 (15.266) | 27.602 (29.340) | 7.668 (10.738) | 2.567 (2.720) | 0.929 (1.697) | 1.649 (2.914) | 2.339 (5.578) |
| `settling`: the pool laid with its pressure at 0 | after, Metal | 27.314 (39.898) | 3.036 (4.095) | 10.530 (14.531) | 6.389 (8.191) | 0.897 (1.126) | 1.251 (2.346) | 2.156 (4.018) | 2.917 (8.440) |
| `settling`: the pool laid with its pressure at 0 | after, Vulkan | 27.178 (37.947) | 2.462 (3.545) | 10.691 (13.754) | 6.278 (8.588) | 0.910 (1.114) | 1.315 (2.732) | 2.275 (4.788) | 3.104 (8.235) |

```
Metal, before:  GATE G6 readback and build per tick, main thread (mean 32.532 ms, max 35.973 ms over 50, budget 2.000 ms): FAIL
Metal, after:   GATE G6 readback and build per tick, main thread (mean 17.148 ms, max 20.195 ms over 50, budget 2.000 ms): FAIL
Metal, after:   GATE G6 solver per frame, main thread (mean 3.302 ms, max 8.473 ms over 300, budget 2.000 ms): FAIL
Vulkan, after:  GATE G6 solver per frame, main thread (mean 3.302 ms, max 8.443 ms over 300, budget 2.000 ms): FAIL
Vulkan, after:  GATE G6 readback and build per tick, main thread (mean 17.477 ms, max 20.261 ms over 50, budget 2.000 ms): FAIL
```

Every solver driven said how many proofs its frame asked: 0 in each run.

The two phases that lay a state of their own, alone in a process of their own (`--
--only=at_rest,settling`), before `w2-only-before-metal.log` (load 4.1) and after
`w3b-only-after-metal.log` (23:16:22; no other Godot process on the machine; load 1.6 to
2.1; the first take of it, `w3-only-after-metal.log` at 23:00, had seventeen headless
processes of `gd-experiment-tetrorpg` at full load beside it, load 24, and is kept as not
of record):

| phase | run | whole tick | readback taken | build alone | apply | handoffs | heat | powder | gas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `at_rest`: the pool at rest | before | 31.804 (33.803) | 0.011 (0.016) | 24.236 (26.100) | 4.385 (4.833) | 2.552 (3.376) | 0.167 (0.199) | 0.357 (0.381) | 0.004 (0.005) |
| `at_rest`: the pool at rest | after | 2.226 (2.790) | 0.027 (0.052) | 0.040 (0.058) | 0.111 (0.165) | 0.037 (0.049) | 0.551 (0.700) | 1.167 (1.440) | 0.010 (0.016) |
| the same under the burner | before | 102.342 (108.342) | 2.237 (2.618) | 24.418 (25.917) | 11.904 (12.311) | 2.500 (2.646) | 11.517 (12.214) | 15.662 (16.293) | 34.006 (39.463) |
| the same under the burner | after | 74.834 (81.374) | 1.578 (1.860) | 5.767 (6.201) | 9.788 (10.054) | 0.588 (0.607) | 11.030 (12.105) | 14.756 (15.259) | 31.237 (36.192) |
| `settling`: the pool laid with its pressure at 0 | before | 40.749 (48.360) | 1.539 (3.049) | 24.177 (25.615) | 7.598 (10.367) | 2.498 (2.613) | 0.898 (1.645) | 1.610 (2.924) | 2.337 (5.515) |
| `settling`: the pool laid with its pressure at 0 | after | 28.190 (40.201) | 3.076 (4.368) | 10.931 (14.722) | 6.581 (8.154) | 0.899 (1.138) | 1.281 (2.414) | 2.244 (3.984) | 3.036 (8.356) |

The pair alone in a process of its own was taken under unlike loads (before: load 4.1,
three processes of other projects beside it; after: nothing beside it), and its
untouched passes read 4 to 9 percent apart under the burner (heat 11.5 and 11.0, powder
15.7 and 14.8, gas 34.0 and 31.2): the pair is the probe whole's rows seen once more,
not a second measure of the same weight.

The pool at rest on the device reads its passes at two to four times the headless
probe's figures for the same code, in each of the three runs after (heat 0.41 to 0.60
ms against 0.15, powder 0.88 to 1.28 against 0.34, the sleep flags 0.19 to 0.28 against
0.08), where before the change, with the tick at 36 ms, it read them as the headless
probe does (0.18, 0.39, 0.09). The windowed probe's main thread now sleeps through
nearly all of a frame at rest, and the machine was otherwise idle in two of the three
runs; a thread that is mostly idle reading slower when it does run is the likeliest
reason, and it is not proved here. The tick at rest is 0.60 ms where the thread is kept
busy (the headless probe, its ticks back to back) and 1.7 to 2.4 ms as the windowed
probe reads it; the bridge's part of it is 0.18 to 0.23 ms in every run.

### Before and after, part by part

The cauldron half full, at the game's size, on Metal, in ms a tick:

| part of the tick | moving, before | moving, after | at rest, before | at rest, after |
| --- | --- | --- | --- | --- |
| the readback taken | 3.140 | 2.443 | 0.023 | 0.022 |
| the build | 29.392 | 14.705 | 28.469 | 0.031 |
| the apply | 5.806 | 4.486 | 4.500 | 0.094 |
| the handoffs | 2.403 | 0.618 | 2.655 | 0.030 |
| heat | 12.468 | 12.362 | 0.176 | 0.412 |
| powder | 18.823 | 18.616 | 0.386 | 0.883 |
| gas | 54.713 | 54.087 | 0.005 | 0.008 |
| the sleep flags | 0.082 | 0.080 | 0.085 | 0.193 |
| **the whole tick** | 126.844 | 107.405 | 36.315 | 1.694 |

### What the figures say

"The bridge" is one sum in every sentence below: the readback taken, the build, the
apply and the handoff pass, the four parts of the tick that are the bridge's or stand at
its boundary. The readback taken holds the solver's call and its wait, and the apply the
solver's own apply (its staging and its dispatches on the main thread), which are named
where they matter.

**A pool at rest costs the tick nothing of the bridge.** The readback is the held one
(0.02 ms: the solver's call, no dispatch and no read), the build is not made (0.03 ms
for asking), the apply forms no edit and finds no chunk to look at for the mask (0.09
ms), the handoff pass makes no rest walk (0.03 ms): 0.18 ms where they were 35.6 (the
probe whole on Metal; 0.22 and 0.23 in the other two runs). What is left of the tick is
the three passes over a world asleep and the sleeper's flags: 0.6 ms with the thread
busy, the windowed readings above. G6's second gate, the readback and the build under
2 ms, is met by a pool at rest: 0.05 to 0.07 ms.

**The same pool is not at rest for the tick once something keeps writing it.** Over a
burner the merge's amounts stand and its energies move: the solver is asleep, but the
readback is built at every tick, the build runs, and the heat pass's marks wake the
pool's chunks for the powder and the gas pass, which find nothing to do there: 75.9 ms
a tick (98.2 before), of which the bridge is 17.8 (the readback taken 1.6, the build
5.7, the apply 9.9, the handoffs 0.6; 40.0 before) and the three passes 57.9. And a pool
that moves within its cells (`settling`: 5.6 of
2377 cells change a tick) is built whole at every tick: 27.3 ms (45.8 before), the
build 10.5.

**The poured pool, which never rests, costs 107 ms a tick where it cost 127**, and the
bridge is no longer the largest part of it:

- the bridge, 22.3 ms where it was 40.7: the readback taken 2.4 (the wait for the frame
  before and the solver's readback; the solver's side, plan Task 22c), the build 14.7
  (29.4), the apply 4.5 (5.8), the handoffs 0.6 (2.4);
- the three passes, 85.1 ms, as before and untouched: gas 54.1, powder 18.6, heat 12.4.

G6's second gate is not met there: 17.1 ms against 2.

**What of the remainder is a walk of cells in GDScript.** The figures a cell:

| walk | us a cell | cells a tick, the poured pool | ms |
| --- | --- | --- | --- |
| the build, a cell of liquid (the poured pool: half its cells hold gas beside) | 6.9 headless, 6.1 on the device | about 2400 | 14.7 to 16.4 |
| the build, a cell of liquid alone (the pool at rest, built) | 2.4 | 2377 | 5.7 |
| the build's scan of the readback's first slots | 0.034 a cell of the grid | 6912 | 0.24 |
| the apply (SET_ENERGY over the liquid's cells, the edits' sort, the mask; on the device the solver's own apply, 0.9 ms, is in it) | 1.8 | about 2400, 700 to 950 edits | 4.3 to 4.5 |
| the handoff pass's rest walk | 0.26 to 0.29 | about 2400 | 0.6 to 0.7 |
| heat, a cell prepared (the pairs' walk) | 1.84 | 6520 | 12.0 |
| powder, a cell of an active chunk (three substeps), none holding powder | 2.93 | 6374 | 18.7 |
| gas, the snapshot, a cell refreshed | 1.93 | 6374 | 12.3 |

Each is a loop over cells whose body is a few tens of typed reads, compares and stores
on packed arrays, with no allocation in the build's direct paths. The bridge's own
GDScript in the poured pool's tick on the device is 18.9 ms: the build 14.7, the apply
4.5 less the solver's own 0.9, the handoffs 0.6. Native code would make the same
statements for less; by how much was measured nowhere in this task, so that it would
take most of those 18.9 ms away is an expectation and not a figure. What the two
figures of the handoff pass do give is the script's cost of passing by a cell that holds
no liquid: the old walk went over all 6912 cells by the script's loop in 2.4 ms, and the
new one goes from one of the pool's 2400 cells to the next by the engine's search in
0.6, so the 4500 cells passed by cost the script about 0.4 us each. That is no ratio of
native code to script for the rule's work.

Two rows of the table are a walk in one more sense: the powder pass's 18.7 ms and the
gas pass's snapshot, 12.3 ms. Each is a per-cell walk that native code would shrink by a
fraction nobody measured, and each is also a walk that a rule would take away whole
(the list below). They are the same milliseconds under either reading and are counted
once, in the table.

**What a rule would take away, in whatever language the walks are written:**

- the powder pass walks every cell of every active chunk in three substeps to find no
  powder: the table's row, 18.6 ms of nothing on the device, and 10.4 in probe 6. A test
  of "this chunk holds no powder" before the walk is a rule, not a language (probe 6's
  section says what its proof would need). What a native walk over the same cells would
  cost was not measured;
- the gas pass rebuilds its bodies at nine ticks of ten in the poured pool, because a
  cell's kind changes somewhere at nearly every tick (a full cell of that pool is four
  quanta short of closed), and refreshes every cell of the active chunks for it: the
  snapshot is the table's 12.3 ms. Advection, 21.7 ms, and diffusion, 7.6, are not in
  the table: they sweep the cells of the hundred active chunks, the pool's among them,
  1086 of which hold gas beside their liquid;
- the build of a pool that moves within its cells (`settling`) enters 2377 cells to
  change 6: a build that left a cell alone whose merge slots are its portions would
  cost the comparison and save the rest; in the poured pool four cells of five change
  and it would save a fifth;
- the readback's 6912-slot scan, 0.24 ms, which a list of named cells from the solver
  would take away, and no more than that.

### Facts established

- A build on the held readback is the identity exactly when six things hold
  (`LiquidBridge._build_is_identity`; five at `dcabe8e`, the sixth by fix round 1,
  below), and the held readback alone is not enough: the tick's inputs and passes write
  liquid cells without the solver hearing of it.
- No result moved: the five headless scenes' state hashes, the fill's counts on the
  device to the quantum, the three unit goldens and the twelve `GOLDEN_96_*` on Vulkan
  and on Metal.
- At rest the bridge costs 0.18 ms a tick on the device (35.6 before); the tick whole is
  0.6 ms with the thread busy.
- The poured pool's tick is 107 ms (127 before): the bridge 22 (41), the passes 85.
- A pool at rest over a burner is 76 ms a tick (98): the bridge 18 (40), the passes 58.
- Probe 6 fails its gate as stated, 27 ms against 2, before and after alike.

### Fix round 1 (2026-11-22): what the round changed, and what it costs

The review's round restated sentences of this section in place (one footing for "the
bridge"; 18.9 ms for the bridge's own GDScript in the poured pool; the powder pass's
walk and the gas snapshot counted once; each pass's max beside its mean in the windowed
tables; the scratch probe named as one; the windowed runs' distance in time and the
probe's added phase). No run of record was taken again: every figure above is from the
logs of 2026-11-15.

The round also changed the source, and none of the figures above was taken on it. The
build's condition gained a sixth clause (the sleeper is the one the last build was
handed and has begun one tick since: a tick run with no solver attached now forces a
build and a mask formed over every cell), the build says a merge portion of no amount
at every tick, and four asserts hold what the walks lean on. What that costs, in two
scratch pairs taken back to back (`fix1-cost-*-scratch.log` beside the ledger; **not of
record**: the lock was not written and no beside-log was kept; the load was 4.5 at
their start), the headless `moving` scene's build, mean ms a tick: 16.206 and 16.299 on
`e14ef0a`, 16.278 and 16.363 with the round's changes, 0.07 and 0.06 ms more where two
runs of one tree stand 0.09 apart; the pool at rest 0.009 and 0.010. The parts: one compare a merge portion handed on by
the general functions and one add a slot in use, in every build of every binary; and in
a debug build the asserts' two engine calls, a search of the world's 41_472 owner words
for a liquid-owned slot behind step 1, 9.8 us, and a count of the readback's 27_648 slot
words, 2.9 us (`fix1-assert-cost-scratch.log`).

No result moved in the round: the state hashes of both scenes are the record's in each
of those runs, the three unit goldens hold, and the windowed runner on Metal under the
debugger passes 11 of 11 with the twelve `GOLDEN_96_*` held and none of the new asserts
firing on the device's readbacks (`f1-integration-metal-windowed.log`, not a timing run,
taken on the round's sources: behind it this file's words and one unit test changed, and
no source). It was not run again on Vulkan: no stage file changed in the round and no
line of code under `src/liquids` (the readback's header gained sentences).

## The settling redesign's run of record (2026-12-20)

The settling redesign (`docs/superpowers/specs/2026-11-23-liquid-settling-design.md` and its amendment 1) is measured by its own probe, whose record is `tests/perf/liquids/settling/REPORT.md`. Its run of record on the tree with the amendment's laws built in is that report's last section, "Run of record: amendment 1's laws as built (2026-12-20)": all 109 gate lines pass, and two open findings, two ways a still pool never sleeps, wait on the owner. (Updated 2026-12-21: the owner decided both. The first is closed by a rule adopted and built that day, the pressure solve's changed flag judged over the whole solve, design 6.3 and 6.4; the second, a film's front that pumps a floor particle, stays open with a design round to come. That section's dated paragraphs say how.) The eruption above is among what it reads (gate H7; the update at the end of the eruption's entry).

## The device's liquid layer (plan Task 23b, 2026-12-27)

Plan Task 23b gave the solvers a pair of calls for the sandbox's picture: `prepare_layer()`
fixes the liquid layer (`LiquidLayer`'s bytes) of the state as it is, and `layer_bytes()`
hands it. On the device the prepare records six dispatches (the merge's scatter and
compaction on a buffer of their own, then the stage `liq_layer`) behind the frame's
substeps and sends them in the same submit, and the read is made a frame later. The
sandbox draws that layer and no longer encodes the readback's layer in GDScript on a tick
frame, but as a fallback when the solver hands none. This section records what the change
costs and saves on the sandbox's frame (the task's contract, C5). The figures are
measured, not gated: no test asserts a time.

### Environment

| Item | Value |
| --- | --- |
| Godot | `Godot Engine v4.8.stable.official.6b1d9928d` |
| CPU / OS | Apple M5 Max, arm64, macOS 27.3 (26C62) |
| Metal | `Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)`; the sandbox printed a display refresh rate of 120.0 Hz; vsync as the project sets it (the default) |
| Sources, before | `26e0041` (the task's base), in a scratch worktree, with the checkout's `project.godot` |
| Sources, after | the task's tree (committed as `2be075a`) |
| Date | 2026-12-27, 16:09 to 16:21 PST |

The machine was busy with other projects' runs: the load average was 19.9 to 24.7 across
the three runs (read from `uptime` before and after each). The before and after runs of the
sandbox ran back to back, under the same load. No other Godot process of this project ran
beside them.

### The instruments

Both are kept beside this record in `tests/perf/liquids/layer/` as `.txt` files, so they
stay out of the engine's scripts and the entry guard. Each file's head says how it was
run.

- **`sandbox_measure.gd.txt`, windowed, no `-d`.** It runs the cells sandbox itself
  (`cells_sandbox.tscn`) with its perf monitor's per-call timings logged to a CSV: 120
  frames idle, the spigot on for 1 800 physics frames (300 ticks of water), off for 1 500,
  then 600 frames left alone. It quits by itself under a 400 s limit. The lines read:
  `solver frame` (the frame's two substeps), `render` (on a tick frame: the cells' image
  and, before the task, the readback's layer encoded and handed to the renderer; after
  it, only as the fallback), and after the task `layer prepare`, `layer read` and `layer
  draw` (one each a physics frame). `analyse_c5.py.txt` reads the CSVs
  (`c5_sandbox_before_metal.csv`, `c5_sandbox_after_metal.csv`).
- **`layer_cost.gd.txt`, windowed, no `-d`.** The layer's own cost on the device at the
  sandbox's size (`LiquidParityScenes.sandbox_state`: 96x72 with 24 904 live particles).
  In each of 200 rounds: two substeps run and waited for (not timed), then the prepare
  (the call: six dispatches recorded and submitted), the device's wait for them (the six
  dispatches alone) and the read (`layer_bytes`: one stamped read of 6 912 words, with the
  device idle) are timed apart. Log `c5_layer_cost_metal.log`.

### The sandbox's lines, before and after

Water poured by the spigot. Each cell is the mean / median / p95 in ms, per call.

| line | pour, before | pour, after | settling, before | settling, after | rest, before | rest, after |
|---|---|---|---|---|---|---|
| `solver frame` | 7.44 / 6.41 / 15.3 | 0.36 / 0.27 / 0.78 | 6.85 / 6.64 / 14.9 | 0.32 / 0.27 / 0.31 | 1.68 / 0.01 / 9.06 | 0.07 / 0.01 / 0.27 |
| `render` (a tick) | 12.9 / 11.0 / 24.3 | 6.21 / 5.97 / 7.16 | 13.5 / 12.0 / 18.8 | 6.19 / 5.91 / 7.59 | 13.9 / 11.9 / 18.2 | 5.82 / 5.79 / 6.04 |
| `layer prepare` | | 0.72 / 0.70 / 0.77 | | 0.79 / 0.69 / 0.77 | | 0.16 / 0.002 / 0.71 |
| `layer read` | | 7.82 / 5.83 / 14.8 | | 6.91 / 6.60 / 14.6 | | 2.51 / 0.67 / 7.69 |
| `layer draw` | | 0.008 | | 0.009 | | 0.009 |
| `tick total` (mean) | 123 | 104 | 55.9 | 45.3 | 13.1 | 7.2 |

At rest, the prepare was asked in all 600 frames. In 465 of them it answered false with
no dispatch, and no read followed. The 135 reads are the frames where the sandbox's world
still woke the solver.

The reads of the pour and the settling, split by the gap between a frame's prepare and the
next frame's read: 2 969 reads came less than 4 ms after the prepare, with physics frames
running back to back, and took 8.11 ms mean (6.49 median). 329 came 4 ms or more after it
and took 1.00 ms mean (0.62 median).

### The layer's own cost

200 rounds, 200 layers made, 1 200 dispatches and 200 reads in all: six dispatches and one
read a layer.

| part | mean | median | p95 | max |
|---|---|---|---|---|
| the call (`prepare_layer`) | 0.081 ms | 0.077 ms | 0.108 ms | 0.209 ms |
| the six dispatches on the device | 0.230 ms | 0.211 ms | 0.283 ms | 1.399 ms |
| the read (`layer_bytes`) | 0.273 ms | 0.224 ms | 0.379 ms | 2.213 ms |

### What the figures say

**The wait a frame was moved, not added.** Godot's local device takes one submit at a
time. When the engine runs physics frames back to back, the first device call of the next
frame waits for the frame before's submit. Before the task, that call was the next
frame's first record of its substeps, so the wait sat inside `solver frame` (7.44 ms while
pouring). After it, the call is the layer's read at the head of the frame, so the wait
sits inside `layer read` (7.82 ms while pouring), and `solver frame` only records and
submits (0.36 ms). The split by the gap says the same: a read the engine gives a gap
before costs what the read itself costs (1.00 ms mean, 0.62 median). A read that follows
its prepare with no gap costs the substeps' device time (8.11 ms). Reading two frames
later, or skipping the read while the device is busy, would not remove that wait: the
next record would wait for the same submit.

**What the layer itself adds to a frame is about 1.5 ms while pouring.** The wait is the
same wait; the layer's own work is new: the prepare's recording (0.72 ms a frame) and the
read's own cost (0.27 ms with the device idle, the layer's own cost above). The frame's
three lines sum to 8.90 ms while pouring (`solver frame` 0.36, `layer prepare` 0.72,
`layer read` 7.82) where `solver frame` alone was 7.44. By these means a tick's six frames
carry about 8.8 ms more and its tick frame's `render` about 6.7 ms less (the next
paragraph): on the main thread the task is about even while pouring, within what this
machine's load moves the lines. What it buys is the liquid drawn at the frame's rate.

**`tick total` is not the task's to explain.** The line is `CellTick`'s own total: it
holds neither `render` nor the layer's lines. On a tick frame the layer's read now runs
before the boundary and, by the mechanism above, takes the wait for the frame before's
submit that the boundary's readback took before the task, so some of the difference
between the two runs (123 and 104 ms while pouring) is that wait leaving the line. The
runs give no finer account: they were taken once each under a load of 19.9 to 24.7, and
nothing the boundary computes was changed.

**The tick frame no longer encodes the layer in GDScript.** `render` on a tick frame went
from 12.9 to 6.2 ms while pouring and from 13.9 to 5.8 ms at rest. The difference is
`LiquidLayer.bytes_of` over the readback, which now runs only as the fallback.

**A pool at rest costs no device work for the layer.** The prepare answers false from the
CPU's count of dispatches, so there is no dispatch and no read.

**One exact saving is left, and it was not built.** The layer is read once per physics
frame, but only the last physics frame of a burst is drawn. Reading once per drawn frame
would save the read on the second and later physics frames of a burst: a fraction of a
millisecond each (the read's own cost, above).
