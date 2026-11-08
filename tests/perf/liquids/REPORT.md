# Twin probes: measured facts (liquids design 10, probes 1 and 2)

Date: 2026-11-08. Scope: the integer twin solver (`src/liquids/twin`) on a 16x16
pool of the test fixture's water, measured by `tests/perf/liquids/twin_probe.gd`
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
