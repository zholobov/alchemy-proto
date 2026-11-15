class_name LiquidConstants
extends RefCounted
## The integer liquid solver's constants (liquids design 2026-11-02,
## sections 3 to 7 and 13), one place for the twin, the bridge and the GLSL
## transcription: every quantum is derived in its comment from the scales
## of FixedMath (exact arithmetic design 4.1) and the design's rates, as an
## integer rational (exact R4). The builder's values at the end (the Jacobi
## count, the rest speed, the stiffness, the spigot spread and the erosion
## pair) start where the design says and are re-pinned by the probes and
## tests named beside them. test_liquid_constants.gd holds every value by
## equality and the pressure bound of design B4 as a range test.

## Substeps per cell tick (design 3): the physics frame runs at 60 Hz, the
## tick every sixth frame (CellsSandbox.TICK_FRAMES), two substeps per
## frame, so 6 * 2 = 12. A rate per second divides by TICK_HZ *
## SUBSTEPS_PER_TICK = 120 as an integer rational.
const SUBSTEPS_PER_TICK := 12

## The particle struct (design 4): 16 int32 words, 64 bytes, at the offsets
## below; the GPU buffer and the twin's PackedInt32Array share the layout,
## so an offset is the same number in GLSL.
const PARTICLE_WORDS := 16
## Position, POS_ONE, inside the grid (0 to width * POS_ONE).
const W_POS_X := 0
const W_POS_Y := 1
## Velocity, POS_ONE per tick, signed, at most VEL_CAP_Q in each axis.
const W_VEL_X := 2
const W_VEL_Y := 3
## Substance id (1 to 255) and kind (KIND_LIQUID, KIND_GAS, KIND_SEDIMENT).
const W_SUBSTANCE := 4
const W_KIND := 5
## Amount, FRAC_ONE, 1 to FRAC_ONE; 0 is dead and compacted away. A
## particle never holds more than a cell (ruling R75 of 2026-11-10):
## LiquidState asserts the range where an amount is stored
## (amount_in_range), and the merge takes no pair whose sum passes
## SPAWN_AMOUNT_Q (ruling R78).
const W_AMOUNT := 6
## Energy, ENERGY_ONE, at most the per-cell ceiling (exact 4.4).
const W_ENERGY := 7
## Two dissolved slots, a substance id and an amount at FRAC_ONE each.
const W_SOLUTE_A := 8
const W_SOLUTE_AMT_A := 9
const W_SOLUTE_B := 10
const W_SOLUTE_AMT_B := 11
## The advection remainders of stage 14 (design 6.1), POS_ONE, under
## SUBSTEPS_PER_TICK in magnitude, kept as the powder and gas passes keep
## their carries.
const W_CARRY_X := 12
const W_CARRY_Y := 13
## Two reserved words, zero; the hash covers them.
const W_RESERVED_0 := 14
const W_RESERVED_1 := 15

## The speed cap (design 4): 10 cells per tick in each axis, 10 * POS_ONE =
## 10 * 65_536.
const VEL_CAP_Q := 655_360

## Gravity per substep (design 4, exact R4): 60 cells per second squared as
## POS_ONE per tick, per substep: (60 * POS_ONE) / (TICK_HZ * TICK_HZ *
## SUBSTEPS_PER_TICK) = (60 * 65_536) / (10 * 10 * 12) = 3_932_160 / 1200 =
## 3276.8, floor 3276. Stage 6 adds it to every v face with a fluid side;
## stage 14 applies the same quantum to a particle in an AIR cell (design
## 6.2), so free flight and the pool share one gravity.
const GRAVITY_SUBSTEP_Q := 3276

## The bilinear weight quantum (design B2): a weight is the product of two
## POS_ONE fractions (each 0 to 65_536) shifted down by WEIGHT_SHIFT, so a
## full weight is (65_536 * 65_536) >> 16 = 65_536 = WEIGHT_ONE and a
## particle's four weights sum to WEIGHT_ONE up to their floors. vel *
## weight is at most VEL_CAP_Q * WEIGHT_ONE = 42_949_672_960, one 64-bit
## product; 32 particles at the cap on one face sum to 1_374_389_534_720,
## past 2^31, the two-word accumulator of B3 (hi word 320, lo word 0).
const WEIGHT_SHIFT := 16
const WEIGHT_ONE := 65_536

## The inverse density of a cell (design 6.3, B4): inv_rho = (FRAC_ONE <<
## INV_RHO_SHIFT) / rho = 2^36 / rho with rho at FRAC_ONE, so water (2^20)
## gives 2^16 = 65_536, mercury (14_155_776) 4854 and steam (629)
## 109_251_950; four steam weights in a Jacobi row sum to 437_007_800,
## under 2^31. The lightest density a solver's table may hold is not
## steam's but the edge this sum sets (LiquidTableRange.DENSITY_MIN_Q =
## 131, ruling R148 of 2026-11-12): a FLUID cell's rho is then at least
## 129, its inv_rho at most 532_709_121 and four of them 2_130_836_484, the
## last sum a positive signed word holds. No 32-bit word holds 2^36, so the
## GPU forms the quotient as udiv64_32(16, 0, rho) and the twin the same.
## Pressure is in water-velocity quanta: the gradient stage subtracts (dp *
## inv_rho_face) >> INV_RHO_SHIFT from a face, so a difference of one
## across a water face (inv_rho 2^16) moves it by one velocity quantum,
## water's hydrostatic step per row is GRAVITY_SUBSTEP_Q itself and
## mercury's is (3276 << 16) / 4854 = 44_230; liquid_range_pressure_bound
## (test_liquid_constants.gd) pins the bound of B4 from these.
const INV_RHO_SHIFT := 16

## A cell is FLUID when its fill_all reaches half a cell (design 6.1 stage
## 3): FRAC_ONE / 2 = 524_288.
const FLUID_FILL_Q := 524_288

## The viscosity rate's denominator (design 6.1 stage 11, 6.5; exact R4;
## ruling R15 of 2026-11-02): stage 11 adds (visc_face * laplacian) /
## (VISC_RATE_DEN * FRAC_ONE) to a face, visc_face the face's
## amount-weighted viscosity_q (FRAC_ONE), so the diffusion coefficient
## per substep is visc_face / FRAC_ONE / VISC_RATE_DEN. The float solver's
## stage added visc * 10 * dt * laplacian (pflip_viscosity.glsl's
## VISCOSITY_SCALE), 10 per second; over TICK_HZ * SUBSTEPS_PER_TICK =
## 120 substeps per second that is 10 / 120 = 1 / 12 per substep, so 12.
## The explicit-diffusion stability bound, a coefficient per substep
## of at most 1 / 4, admits a visc_face up to 3 * FRAC_ONE (3 cells), far
## above any authored value (water's 314_572 gives 314_572 / 12_582_912,
## a 1 / 40 per substep), and LiquidTableRange holds every liquid of a
## solver's table to it (VISCOSITY_MAX_Q, ruling R152 of 2026-11-12); the
## raw fraction the plan first had, a shift by 20, would have applied 0.3
## per substep for water, past the bound.
const VISC_RATE_DEN := 12

## The PIC/FLIP blend (design 6.1 stage 13): 19 / 20, the float solver's
## 0.95 as an integer rational, a numerical constant the same for every
## liquid.
const FLIP_NUM := 19
const FLIP_DEN := 20

## The pressure stopping rule (design 6.3): a Jacobi write is kept only when
## it differs from the current value by more than one quantum, so a
## converged solve reproduces itself exactly and is a fixed point.
const P_SETTLE_Q := 1

## The merge's slots per cell (design 7.2): up to 4 keyed by (substance,
## kind); a fifth is an error the build logs with nothing dropped.
const MERGE_SLOTS := 4

## Merging and splitting at the tick boundary (design 5): a cell holding
## more than MERGE_ABOVE particles merges its two lowest-index matching
## particles whose summed amount is within the spawn amount,
## SPAWN_AMOUNT_Q (rulings R75 and R78 of 2026-11-10: the lowest index
## that has such a partner, with its lowest-index such partner; the
## merge mends fragments and builds no particle the split would
## divide); a cell under SPLIT_BELOW splits a particle above FRAC_ONE /
## 8 (SPAWN_AMOUNT_Q) in two at the same position offset by
## SPLIT_OFFSET_Q = POS_ONE / 8 = 8192 on the axis the hash chooses,
## forward where that stays in the particle's cell and backward where
## it does not (ruling R91).
const MERGE_ABOVE := 16
const SPLIT_BELOW := 4
const SPLIT_OFFSET_Q := 8192

## The amount of a spawned particle (design 5, 6.7): eight per cell is the
## target density (CellWorld.PARTICLES_PER_CELL), so FRAC_ONE / 8 =
## 131_072; chemistry may shrink any particle below it.
const SPAWN_AMOUNT_Q := 131_072

## Cell types (design 6.1 stage 3): WALL from the obstacle mask, FLUID
## where fill_all >= FLUID_FILL_Q, else AIR.
const TYPE_AIR := 0
const TYPE_FLUID := 1
const TYPE_WALL := 2

## Particle kinds (design 5), the cell world's (core 4.3) re-exported so
## the solver, the bridge and the GLSL name one set.
const KIND_LIQUID := CellWorld.KIND_LIQUID
const KIND_GAS := CellWorld.KIND_GAS
const KIND_SEDIMENT := CellWorld.KIND_SEDIMENT

## Jacobi iterations per substep (design 6.3, exact S2; the builder's,
## design 13): the float solver's 40, kept by probe 1 of design 10
## (tests/perf/liquids/twin_probe.gd and REPORT.md, plan Task 9, 2026-11-08):
## on the 16x16 pool of eleven water rows the solve at 40 sweeps holds max
## |p| within 4 percent of the hydrostatic 36_036 after the cold-start
## transient (50_907 at its peak) with a residual divergence of 45 to 130
## quanta after the gradient, and tripped no guard at the steam-to-mercury
## contrast (max |p| 133_871 with a pure steam cell beside water); 80
## sweeps lower the residual to 4 to 69 at 1.2 times the substep's cost
## and change no row and no verdict, so the probe's failed gates (a
## one-in-eight tracer does not sort under the projection alone) are not
## the Jacobi's to fix.
const JACOBI_ITERATIONS := 40

## The rest rule's speed (design 6.4; the builder's, design 13): a hundredth
## of a cell per tick, POS_ONE / 100 = 655.36, floor 655, pinned by probe 2
## of design 10 (twin_probe.gd and REPORT.md, plan Task 9, 2026-11-08) among
## 164, 328, 655, 1311 and 2621: the 16x16 pool rests (the changed flag
## clears) at substep 1 from the hand-set hydrostatic p at every candidate,
## and from p = 0 at substep 47, 41, 31, 29 and 27 in that order. At rest
## the stopping rule's one-quantum slack per cell (P_SETTLE_Q), accumulated
## over the eleven rows, leaves the v faces an upward imbalance of at most
## 26 quanta per substep, which 655 zeroes with a 25-fold margin; the slack
## grows with the column (about 170 per face for a 72-row cauldron), which
## rules out 164 and 328, and 1311 and 2621 rest two to four substeps
## sooner only by zeroing real flows of 2 to 4 percent of a cell per tick.
## The sediment rest handoff reads under 8 * REST_SPEED_Q, a tenth of a
## cell per tick (design 7.5).
const REST_SPEED_Q := 655

## The density correction's stiffness (design 6.1 stage 7; the builder's):
## a fluid cell with fill_all above FRAC_ONE adds (fill_all - FRAC_ONE) *
## DENSITY_STIFFNESS_Q >> 20 to its divergence, so the constant is the
## FRAC_ONE fraction of the excess fed back per substep: 2^15, a 1 / 32
## (the float solver's 500 becomes this quantum rational), pinned by the
## twin probe's part (c) (twin_probe.gd and REPORT.md, plan Task 9,
## 2026-11-08) among 8192, 32_768 and 131_072: a cell of the 16x16 pool
## overfilled to twelve particles (fill_all 3 * FRAC_ONE / 2) holds under
## nine at substep 20 of the 24 allowed at 32_768, with the faces around
## it at 3800 to 6000 quanta and max |p| within 10 percent of the
## hydrostatic; at 8192 it still holds twelve at substep 24; at 131_072 it
## is under nine at substep 6 but overshoots to six and swings between
## seven and nine with the faces at a quarter of a cell per tick.
const DENSITY_STIFFNESS_Q := 32_768

## The spigot's cone (design 6.7; the builder's, design 13): the
## perpendicular perturbation as a FRAC_ONE fraction of the aim speed, a
## tenth, 2^20 / 10 = 104_857.6 rounded to 104_858, as the starting value;
## the sandbox tunes it by eye (plan Task 23) and spigot_spread_perpendicular
## (plan Task 8) holds the value in force.
const SPIGOT_SPREAD_Q := 104_858

## Erosion (core 6.3 as integer rationals, design 7.5; the builder's):
## EROSION_K = 8 cells per second as POS_ONE per tick, 8 * 65_536 / 10 =
## 52_428.8, floor 52_428, the critical speed being isqrt(EROSION_K_Q *
## EROSION_K_Q * (rho_p - rho_l) / rho_l); EROSION_RATE = half a cell per
## second as a FRAC_ONE amount per tick, 2^20 / 2 / 10 = 52_428.8, floor
## 52_428. Both are starting values pinned by handoff_erosion_quanta (plan
## Task 14: v_crit 64_210 and 53_718 eroded for sand in water at a speed
## of 130_000) and tuned by eye in the sandbox.
const EROSION_K_Q := 52_428
const EROSION_RATE_TICK_Q := 52_428
