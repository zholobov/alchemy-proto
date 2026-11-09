# Twin probes: measured facts (liquids design 10, probes 1 and 2)

Date: 2026-11-08; the reruns with stage 13b, with its support rule, with its medium
rule and with the mass rule (plan Task 9b and its three fix rounds, 2026-11-09) are
recorded under their own headings at the end. Scope: the integer twin solver (`src/liquids/twin`)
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
