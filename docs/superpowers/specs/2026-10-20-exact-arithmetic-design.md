# Exact arithmetic foundation design

Status: 2026-10-20, brainstormed with the user; builder check done and its six questions settled (five as the author's calls, marked in the text; one by the user); probes measured (3.3); approved by the user and implemented by the migration plan `docs/superpowers/plans/2026-10-20-exact-arithmetic-migration.md` on branch `feature/exact-arithmetic`, final commit ae0d273 (the commit before the one that amended this document, 2026-10-27). It supersedes the sections of `2026-10-11-coarse-grid-core-design.md` listed in section 9.1 (applied there on 2026-10-27) and closes the research item "exact arithmetic instead of float32" (vault TODO, 2026-10-18). Paragraphs headed "As built" record what the plan's execution settled, with the controller rulings that settled them.

## 1. Intent

Pure reproducibility is a founding principle of the game. A replay is an initial state plus tick-stamped inputs; run forward through the simulator it must reach the same state, to the bit, ten years from now on different hardware, a different OS, a different compiler and a different Godot build. The puzzle archive depends on it: a solution that worked must replay as solved. The second promise is conservation: matter and energy totals change only by booked sources and sinks, never by rounding.

Float32 cannot keep either promise. The operations are standardised but the surroundings are not: compilers fuse multiply-adds and reorder sums, maths libraries change their exponentials and square roots between versions, GPUs round division and the transcendentals differently per vendor. Plans 1 and 2 already paid for this in tolerances (relative 1e-5 and 1e-6 on totals, a drift bound of one part in a thousand on steam), in dust rules that delete slivers below a millionth, and in tests that pin six decimals of a float result and would fail on another CPU.

The decision: the simulator's state is integers, every operation in the update path is integer arithmetic with a stated rounding, every constant is an integer rational, and nothing in the update path is a float. The CPU keeps 64-bit integers, which GDScript has natively; the GPU, when a pass is ported, keeps 32-bit state per cell with wide intermediates. A replay is then a pure integer function of its inputs, identical everywhere integers are.

This document is the foundation. It fixes number formats, rounding law, the reproducibility rules beyond arithmetic, the test regime, and the consequences for liquids, bodies and the body-grid coupling, which get their own designs on top of it. It also records the research that led here (section 3), so the alternatives need not be re-argued.

## 2. Goals, non-goals, anti-goals

Goals:

- G1 Replay: the same initial state and inputs give the same state hash after any number of ticks, on any machine and build.
- G2 Conservation: per-substance amount totals and the energy total change only by booked sources and sinks, and the unit suite asserts this with equality.
- G3 Tests are equalities. No tolerance, no approximate comparison, no dust rule anywhere in the cell world or its tests.
- G4 Shader-ready: every pass is a fixed number of substeps over work units that share no writes (section 8, S1), in integer arithmetic, with per-cell state that fits 32 bits, so a later GPU port is a transcription and a parity test proves it bit-identical.
- G5 Simulation cycles per second on the CPU within 1.2 times the float version for the same pass shape, measured by the throughput probe (3.3 measured 1.16 for a division-heavy kernel). Not met as built; accepted as unmet for now by the user on 2026-11-02 (section 10).

Non-goals:

- Physical fidelity below the cell scale. A cell is a well-mixed node with no left and right; integers do not change that.
- Exactness in rendering, inspection or UI. These read the state and may convert to float at the boundary.
- Exact arithmetic as a runtime type: no big integers, decimals or rationals as values. Section 3 says why.
- The replay recorder and file format. Section 6 states what they must satisfy; the recorder is a later project.
- The liquid solver, body engine and coupling designs themselves. Section 9 fixes what this foundation decides for them; each gets its own design.

Anti-goals, a failure even if everything works:

- A rule that deletes matter or energy to tidy rounding.
- A clamp that hides an overflow.
- A float in the update path, however small: a `float` parameter, a `float()` conversion, a float constant, `randf`, a `Dictionary` keyed by float.
- A tolerance in a test, including a hidden one such as comparing after rounding.
- A rounding rule specific to one situation. Division has one law (section 5) and every rule obeys it.

## 3. Research: why 64-bit fixed-point integers

### 3.1 Candidates

| candidate | exact | identical across builds | native in GDScript | on the GPU | verdict |
|---|---|---|---|---|---|
| float32 (today) | no | no | yes | yes, worse | rejected |
| float64 | no, 1e-16 instead of 1e-7 | no, same reasons | yes (`float` is 64-bit) | not on Apple GPUs | rejected: smaller drift is still drift |
| float with compensated sums | sums only | no | yes | no | rejected: the first division breaks it |
| 64-bit integer fixed-point | yes | yes | yes, `int` is 64-bit | 32-bit state plus wide intermediates | chosen |
| big integers | yes | yes | no, an object per number | no | rejected: 100x slower and still rounds at division |
| decimals | yes for add, no for divide | yes | no | no | rejected |
| rationals | yes | yes | no | no | rejected: denominators grow without bound; every rate law needs a cut |

Fixed-point here means a plain integer count of quanta. There is no fixed-point type; a quantity is an `int` whose unit is a named constant (section 4). The arithmetic is ordinary integer arithmetic with the rounding law of section 5.

### 3.2 Facts about the two platforms

GDScript:

- `int` is 64-bit two's complement. Overflow wraps silently, without an error, which is why section 4.4 has a range table and section 7 has range tests.
- `PackedInt32Array` stores 32-bit values and silently truncates on store. The cell world uses `PackedInt64Array` for every quantity; 32-bit packed arrays remain for ids, masks and counts that never carry a quantity.
- Integer division truncates toward zero and `%` takes the sign of the dividend; `posmod` floors. The rounding law keeps every division's operands non-negative so truncation and floor coincide, and a helper covers the signed cases (section 5.1).
- Integer arithmetic costs about the same as float arithmetic: the probe in 3.3 measures a division-heavy pass at 1.16 times the float time and a multiply-and-shift pass at 1.05 times.
- A typed `int / int` raises the analyzer's `INTEGER_DIVISION` warning on every fixed-point division. The project forbids `@warning_ignore`, so the migration must either disable that one warning for the project in `project.godot` or give every division a Variant-typed divisor (same opcode, about 10 ns more per division, and the code reads worse). D5 records the choice.
- Shift counts are taken modulo 64; `>>` on a negative value is arithmetic in typed code but refused on the untyped path in the debug build; `int(float)` saturates at the integer limits on arm64 with x86-64 unmeasured. D1 and P8 keep all three out of the update path.

GLSL compute shaders in Godot (Vulkan on Windows and Linux, Metal on macOS):

- 32-bit integer add, subtract, multiply and divide are bit-exact and identical on every vendor; overflow wraps to the low 32 bits.
- Division by zero and `%` with a negative operand are unspecified, and the probe shows what that means: on the development Mac the same signed-modulo shader gives floored results under Metal and truncated results under Vulkan, 1995 of 4096 pairs differing between two drivers on one GPU. Every other 32-bit operation matched bit for bit under both, including `INT_MIN / -1`. The rounding law rules the unspecified cases out by construction.
- `umulExtended` and `imulExtended` are core: the full 64-bit product of two 32-bit values as two halves, exact under both drivers in the probe. A 64-bit intermediate divided by a 32-bit value is not core and is implemented once as a shared routine at port time.
- 64-bit integer types are an optional extension, emulated on Apple GPUs; 64-bit atomics are rarer still. On the development Mac the extension compiles and its multiply, divide and add are exact under both drivers (3.3), with the same driver-dependent signed modulo. The foundation still never stores 64-bit state on the GPU and never needs 64-bit atomics, because other machines give no such promise.
- Integer addition is associative, so an atomic add across threads gives the same sum in any scheduling order. Reductions on the GPU are integer or hierarchical, never float.
- Double precision does not exist on Apple GPUs and would not be exact anyway.

### 3.3 Measured on the development machine

Probe scripts live in `tests/perf/exact_arith/` with their report in `tests/perf/exact_arith/REPORT.md`. The GPU probe runs windowed and is kept as a permanent machine check: it answers "does this machine's GPU agree with the CPU on integer arithmetic", which is the question to ask on every new machine and Godot version.

Measured 2026-10-20 on an Apple M5 Max, macOS 27.0.1, Godot 4.6.2 stable editor build (debug), Metal 4.0 and, for the second GPU run, Vulkan 1.2 through MoltenVK. All CPU facts are arm64 and debug-build; x86-64 and release export templates were not measured.

| probe | measurement | result |
|---|---|---|
| CPU throughput, 96x72, 4-neighbour diffusion, 200 ticks, median of 3 | float32 multiply by 0.2 | 1.153 ms per tick |
| | int64 divide by 5 | 1.339 ms per tick (1.16x) |
| | int64 multiply and shift | 1.207 ms per tick (1.05x) |
| CPU conservation over 200 ticks | float32 sum drift | 3.8e-8 relative |
| | int64 divide | exactly 0 |
| | int64 multiply and arithmetic shift | 2.1e-4 relative lost: the shift floors toward minus infinity, so it is not antisymmetric on signed differences |
| CPU semantics | int64 overflow | wraps; `INT64_MAX + 1 = INT64_MIN`, `2^62 * 4 = 0` |
| | `PackedInt32Array` store | keeps the low 32 bits silently |
| | `/` and `%` | truncate toward zero; `%` takes the dividend's sign; `posmod` floors |
| | float32 store of 0.1 | reads back 0.1000000015; `2^53 + 1` does not survive a float round trip |
| GPU 32-bit exactness, 4096 pairs, 16 operations | Metal | 0 mismatches except signed `%` with a negative operand: 1995 |
| | Vulkan | 0 mismatches |
| GPU 64-bit extension, 1024 pairs | both drivers | compiles; multiply, divide, add exact; signed `%` driver-dependent as above |
| GPU dispatch cost, 96x72 int32 kernel, 108 workgroups | dispatch, submit, sync and read back each tick | 0.33 to 0.38 ms |
| | dispatch, submit, sync, no readback | 0.14 ms |
| | 100 dispatches in one list, one sync, one readback | 0.005 ms per dispatch |
| | reading back 27,648 bytes alone | 0.15 to 0.17 ms |
| GPU determinism, 50 ticks of the int32 kernel | Metal, Vulkan, GDScript | byte-identical, one hash, sum exactly conserved |

Facts established, stated for this machine and build:

- Integer passes cost 5 to 16 percent more than float passes of the same shape in GDScript; the division form conserves exactly and the shift form does not on signed values, which is why D1 keeps every operand non-negative.
- 32-bit integer shaders are bit-exact across Metal and Vulkan on one GPU for every operation except signed modulo with a negative operand, which the rounding law never uses.
- A GPU pass is bit-identical to its CPU twin over 50 ticks, which is the parity test T8 in miniature.
- A per-tick readback costs about a third of a millisecond; the port's cost is in the round trip, not the arithmetic, so a ported pipeline batches ticks between readbacks.

## 4. Number formats

### 4.1 Scales

Every simulated quantity is an integer count of quanta. Scales are powers of two so that conversions between scales are shifts, exact and free, and so that the quarter and half factors in the pass laws are shifts.

| quantity | constant | one unit is | quantum | where it lives |
|---|---|---|---|---|
| amount, room, coverage, and every dimensionless property or ratio | `FRAC_ONE = 2^20` | one full cell (for amounts), or 1.0 (for ratios) | about 9.5e-7 | 64-bit CPU, 32-bit GPU |
| energy | `ENERGY_ONE = 2^14` | one cell of water warmed by one degree | about 6.1e-5 | 64-bit CPU, 32-bit GPU |
| temperature (derived, never state) | `TEMP_ONE = 2^16` | one degree, absolute scale | about 1.5e-5 degree | computed from energy |
| position, length, velocity | `POS_ONE = 2^16` | one cell, or one cell per tick | about 1.5e-5 cell | particles and bodies |
| angle | `TURN_ONE = 2^16` | one full turn | about 20 arc-seconds | bodies; wraps for free |
| time | `TICK_HZ = 10` | ticks per second | one tick | rates in data are per second; a law divides by `TICK_HZ` |

Mass is derived: `amount * density`, with density a `FRAC_ONE` ratio to water. Thermal mass is derived: the sum over portions of `mass * heat_capacity`, with heat capacity a `FRAC_ONE` ratio to water. Temperature is derived: `energy / thermal_mass`. None of the three is state. Where a pass needs them repeatedly it computes them once into a scratch array at the start of the pass, from the state, so the scratch is a pure function of the snapshot.

The amount scale is the user's decision (2026-10-20, "take the millionths"), chosen over a thousandth because a thousandth leaves visible residue after a hundred steam puffs, stalls diffusion at a half-percent gradient, cannot express a slow process without smuggling resolution back in, and gives air a mass of one quantum per cell. The energy scale is also the user's decision ("2 to minus 14"), chosen after the edge values of section 4.4 were put in front of them. Its small side: one energy quantum is 0.21 degrees for a full cell of air (thermal mass 301 `FRAC` quanta, the floor of 301.9), and under the conduction chain of 5.3 air-to-air conduction floors to nothing below a difference of 1.7 degrees (the clamp 37 over 2^22: `heat_air_pair_below_floor` moves nothing one degree apart and `heat_air_pair_above_floor` one quantum two degrees apart) and air-to-iron below 0.85 (the clamp 75), while water and iron resolve to a ten-thousandth of a degree. Heat moves through gas by advection, which carries energy in proportion to thermal mass (R2), so the stall touches only the conduction channel, which is already negligible for gas. The user confirmed the scale with these numbers in front of them ("keep 2 to 14th", 2026-10-20), against the finer alternatives of 2^-15 (air 0.10 degrees, ceiling 65,536) and 2^-16 (air 0.05 degrees, ceiling 32,768).

### 4.2 Absolute temperature

Temperatures are absolute (degrees above absolute zero). The cell world today holds degrees Celsius and adds 273 in the gas law; in integers that would make energy negative below zero Celsius and put negative operands into divisions that the GPU leaves unspecified. With an absolute scale every state quantity is non-negative: `T_AMBIENT` becomes 293, `T_ZERO` disappears, and the gas law's relative temperature is `T / T_AMBIENT`. Substance thresholds in data are absolute (section 4.5). This is the author's call, made for the rounding law of section 5.

### 4.3 Derived chains and intermediate scales

A law that multiplies two quantities produces a product at the sum of their scales, and a law that divides produces a quotient at the difference. The CPU holds these in 64 bits; the GPU holds 32-bit state and forms products with `umulExtended`. For the two to agree to the bit, each law states the scale of every intermediate and where it shifts down, and both implementations follow that sequence. The worked example is temperature, the coarse thermal-mass chain (`CellWorld.mass_of`, `thermal_mass_of`, `thermal_mass`, `temperature_q`, `energy_at`, `e_ambient`):

```
mass_q       = (amount_q * density_q) >> 20                          # FRAC scale, floor, per portion
cap_q        = sum over portions of (mass_q * heat_capacity_q) >> 20  # FRAC scale, floor per portion, then summed;
               + (density_q[wall] * heat_capacity_q[wall]) >> 20      # a wall cell adds its material at one full cell
temp_q       = (energy_q << 22) / cap_q                               # TEMP scale: 2^14 energy, 2^20 capacity, 2^16 temperature
energy_at    = (cap_q * t_q) >> 22                                    # ENERGY scale: what thermal mass cap_q holds at temperature t_q
e_ambient    = (cap_q * T_AMBIENT_q) >> 22                            # the same at ambient; what a cell created at ambient holds
```

The shifts are rounding steps and they are part of the law, not an implementation detail: the same floor happens on both platforms, and it is taken per portion, so a cell's thermal mass is the sum of its portions' and a share can be partitioned exactly (ruling 2026-10-20). A plan task that writes a law writes its chain in the code comment and in the spec's rules of record. The coarse chain serves capacity and `tau` (below), the conduction clamp (5.3), the derived temperature, and the burner and boundary targets of the heat pass (`energy_at(cap, burner_temperature_q)` and `e_ambient(cap)`).

As built: energy transport with matter uses a second, fine thermal-mass chain at scale 2^30 (ruling 2026-10-20 during Task 8). The coarse chain reads 301 units for a full cell of air, so a share of a few thousand quanta of air floored to a thermal mass of 0 and carried no energy, and a pooled corner cell cooled from 353 to 188 degrees over sixty levellings. The fine chain keeps ten more bits (`thermal_mass_fine_of`, `thermal_mass_fine`, `energy_share`):

```
fine_q(amt, sub) = (amt * density_q[sub] * heat_capacity_q[sub]) >> 30   # 2^30 scale, floor per portion: a full cell of water is 2^30, of air 309_165
fine(cell)       = sum over portions of fine_q + fine_q(FRAC_ONE, wall)   # a wall cell's material at one full cell
share(cell, s)   = energy_q when s >= fine(cell), else mul_div(energy_q, s, fine(cell))   # R2: the energy fine mass s carries out; 0 when fine(cell) is 0
```

`energy_share` partitions a cell's energy exactly with the remainder staying (R1), and every move, swap, hand-off, exchange, flux, pool delivery and sky booking carries it. The triple product `amt * density_q * heat_capacity_q` stays in 64 bits on two bounds the data must meet, both enforced over the registry by `substance_energy_ceiling` with a fits-and-rejects pair per phase (final review, 2026-11-01): a gas may reach 2048 cells, 2^31 quanta, in one cell (the range table), so `density_q * heat_capacity_q` must stay under 2^32, which with the floored quanta of 4.5 is `density_ppm * heat_capacity_ppm` below 3_906_250_000 (10^12 / 2^8; at exactly 62_500 by 62_500 ppm the quanta are exactly 2^16 each and 2^31 * 2^32 wraps, so the bound is strict); room-taking matter stays under two cells, 2^21 quanta (one cell plus a tick of overfill), so its product must stay under 2^42, which is the ppm product below 4_000_000_000_000 (density 2.0 by heat capacity 2.0). Every registry substance is far inside: the flammable gas's product is 1_000_000_000, crystal's 2_650_000_000_000.

Amended (rulings R65 and R135 of the liquids plan, 2026-11-12): room-taking matter does not stay under two cells where the liquid solver piles it. A liquid portion, the solver's merge sum of one substance and kind in one cell, was measured at 7.75 cells under a stream, and its bound is stated once, `CellWorld.PORTION_MAX_Q` = 2^25 quanta, 32 cells: no law of the physics, but the amount up to which every line that takes a liquid portion is exact. The 64-bit triple product wrapped from eight cells of water (2^23 quanta against its 2^40) and from two of a substance at the data's bound, so the fine chain is now formed in two halves of `P = density_q * heat_capacity_q`, `amt * (P >> 30) + ((amt * (P & (2^30 - 1))) >> 30)`: the same floor, the same figure wherever the one product fitted, and exact for every amount a word holds. `energy_share` forms its quotient past 64 bits (`FixedMath.mul_div_wide`: mul_div's own figure where the product fits, the same floor by long multiplication past it), since a cell's energy times a fine mass at the bound reaches 77 bits; the solver's `SET_ENERGY` partition does the same. The two bounds on the data stand as rules of the registry: a gas's product under 2^32, and every other phase's under 2^42, the second now for what a solver's particle of one cell carries in words (`FRAC_ONE * P` under 2^62). Both liquid solvers ask `LiquidTableRange` where they take their substance table and refuse, by name and figure, a table holding a substance they may carry as a particle (liquid, powder or gas) whose density is 0 or less, whose portion at the bound would not weigh inside a signed word (`density_q` at most 67_108_863), or whose product is at or past 2^42; a solver that refused its table is not set up and runs nothing, and `substance_energy_ceiling` holds the registry to the same check. A portion above the bound is neither cut nor lost: the bridge's build reports it once a tick with its cell, key and amount.

Matter that enters at ambient (ambient air filling a sky body's deficit, the sky reset's air, the tick's paint inputs) brings

```
ambient_energy_of(amt, sub) = mul_div(e_ambient(cap_q(FRAC_ONE, sub)), fine_q(amt, sub), fine_q(FRAC_ONE, sub))   # ENERGY, floor; 0 for a massless substance
```

the fine proportion of a full cell's creation figure, so that an injection agrees with `set_ambient` to the quantum: a full cell of air brings exactly 1378, where the fine chain's own `(309_165 * T_AMBIENT_q) >> 32` would read 1382 and a coarse per-parcel figure floors small parcels cold (100_000 quanta of air bring 131 by the fine proportion, 128 by the coarse chain; ruling 2026-10-20 during Task 8).

A cell whose thermal mass is zero (no portions and no wall) holds no energy and has no temperature; no exchange involves it, and the first matter to arrive brings its energy with it. `M_MIN` (the float clamp that stood in for this) is removed. A trace whose coarse chain floors to 0 may still have a fine thermal mass and carry energy (sand of one quantum: coarse 0, fine 511).

The second worked example is the gas law's relative temperature. A cell of air created at ambient has coarse thermal mass `(1258 * 251_658) >> 20 = 301` and holds `(301 * 293 * 2^16) >> 22 = 1378` energy quanta, the floor of 1378.03, so its derived temperature reads `(1378 << 22) / 301 = 19_201_830` on the `TEMP` scale, 292.9967 degrees rather than 293, and a ratio `T / T_AMBIENT` would put every "cell at ambient" a fraction off pressure 1. The law therefore defines `tau` as the energy the cell's own thermal mass would hold at ambient over the energy it holds (ambient over actual, as `GasField.tau_of` and the gas design have it; an earlier draft of this section wrote the ratio the other way round, corrected 2026-10-27):

```
e_amb_q = (cap_q * T_AMBIENT_q) >> 22            # the same floor the creation rule applies
tau_q   = mul_div(e_amb_q, FRAC_ONE, energy_q)    # FRAC scale, floor; FRAC_ONE when cap_q or energy_q is 0 (the cell counts as ambient)
```

Physically `T_AMBIENT / T`: below `FRAC_ONE` for a hot cell (a cell at twice its ambient energy has `tau` exactly `FRAC_ONE / 2`), above it for a cold one, and a cell created at ambient has `tau` exactly one whatever its substance. Capacity is `(max(room, R_MIN_Q) * tau_q) >> 20` with `R_MIN_Q = FRAC_ONE / 20 = 52_428`, pressure `mul_div(Q, FRAC_ONE, capacity)`, and the density index `(mul_div(Σ mass_q, FRAC_ONE, Q) * tau_q) >> 20` with each portion's mass floored. This is the author's call.

### 4.4 Range table

GDScript wraps silently, so every quantity has a documented maximum and a unit test that drives it there and one quantum past the law's assumptions. The maxima bind both platforms: a law multiplies two quantities, and the product must stay under 2^63 on the CPU and within one `umulExtended` on the GPU, so the 32-bit per-cell maximum is the real bound everywhere. The CPU's 64 bits are headroom for products and world totals, not for larger state.

| quantity | scale | maximum per cell | physical bound that keeps it there |
|---|---|---|---|
| room-taking amount | 2^20 | 2048 cells | room is at most 1 plus one tick of overfill for powder and bodies; a liquid portion has its own row |
| liquid portion (one substance of one cell under `OWNER_LIQUID`) | 2^20 | 32 cells, `CellWorld.PORTION_MAX_Q` = 2^25 quanta | stated, not physical (rulings R65 and R135 of the liquids plan, 2026-11-12): the amount up to which every line that takes a liquid portion is exact for every substance a solver's table admits; the bridge's build reports a portion above it, whole; the largest measured is 8_126_465 quanta (7.75 cells) |
| fine thermal mass of a liquid portion | 2^30 | under 2^37 a portion, under 2^40 a cell of six | the portion's bound and the data's product bound 2^42 (4.3) |
| energy of a cell holding liquid portions | 2^14 | under 2^37 quanta (125_829_120_000: six portions at the bound of a substance at the data's product bound, at the ceiling temperature; under 2^39 were each of the 192 cells of fill at the energy row's 131,072 units) | the portion's bound and the ceiling of 4.5; the temperature chain shifts it by 22, inside 63 bits for any energy under 2^41, and `energy_share` divides past 64 bits |
| atmosphere gas quantity | 2^20 | 2048 cells of gas | the pressure law never compresses a cell beyond this; a range test pins it |
| energy | 2^14 | 131,072 units | the data rule of 4.5: no substance at the ceiling temperature exceeds it |
| temperature | 2^16 | 32,768 degrees | the ceiling of 10,000 degrees (4.5); derived, never stored |
| thermal mass | 2^20 | 2048 | follows from amount and the densest substance; derived |
| position | 2^16 | 32,768 cells | the grid is 96 by 72 |
| world totals | as the quantity | 64-bit sums on the CPU | 6912 cells times the per-cell maximum fits 2^44 |
| `tau` (derived, 4.3) | 2^20 | near `FRAC_ONE`; at most 2^43 for its products | `tau = e_ambient(C) * FRAC_ONE / energy`, so it grows as a cell cools; no law cools a cell below ambient beyond rounding (the boundary and the sky reset relax toward ambient, exchanges carry energy in proportion to thermal mass), so it stays near `FRAC_ONE`; the capacity product (at most `FRAC_ONE * tau`) and the density product (`mean * tau`, the mean at most `FRAC_ONE` for a gas no denser than water) overflow only with `tau` past 2^43, an energy under `e_ambient / 2^23`, about 3.5e-5 degrees absolute, unreachable; the range test drives a cell of water to one energy quantum (`tau` 5_033_701_670_912) and pins both products (`field_tau_range`; added 2026-10-27, Task 7's note) |

The energy ceiling comes from the user's question about edge values. Energy per cell is density times heat capacity times temperature plus latent heats times density. In units of one cell of water warmed by one degree: water boiled away about 900; iron melted and boiled about 15,000; tungsten about 25,000; a cell of diamond vaporised 30,000 to 60,000 and taken to plasma at 10,000 degrees 110,000 to 130,000. At 2^-14 every real material fits through vaporisation, and diamond plasma fits too; plasma is not planned (user, 2026-10-20) but the margin is there.

As built, the range tests of T3 (tests/COVERAGE.md, section 4.4 of the exact design): `world_range_amount` (2048 cells of gas in one cell and its thermal mass 618_331, mass first then capacity), `heat_range_iron_ceiling` (an iron wall at the 10,000-degree ceiling, 141_835_781 energy quanta, conducting without wrap), `substance_energy_ceiling` (the data rule over the registry, a synthetic substance that fits and one that does not), `field_tau_range` (the `tau` row). Position and angle have no state yet (the carries in `POS_ONE` are pinned by the pacing tests); the particle and body designs add their rows. The liquid portion's rows (rulings R65 and R135 of the liquids plan, 2026-11-12): `world_portion_bound` (the constant), `world_thermal_mass_fine_wide` (the fine chain at the last amount the 64-bit product held, one quantum past it and at the bound, for water, mercury, sand and a liquid at the data's bound, each figure held by an independent big-number model), `world_energy_share_wide` and `fixed_math_mul_div_wide` (the share past 63 bits), `world_range_liquid_portion` (the coarse chain, the temperature and the bridge's readers at the bound), `heat_range_liquid_portion` (the conduction clamp between two cells at the bound), `handoff_rest_at_the_portion_bound` (the draft law's raw masses), `apply_set_energy_past_63_bits` (the solver's partition) and the `table_range_*` rows with the third clause of `substance_energy_ceiling` (the data a solver refuses).

### 4.5 Substance data

Every field the simulator reads becomes an integer export in a declared human unit, converted to its working scale at load by integer arithmetic. Reading a float such as `0.0012` from a resource and rounding it is a float operation in the replay path and is ruled out, however unlikely a parse to land on a rounding boundary.

Conventions:

- ratios and fractions (density, heat capacity, thermal conductivity, permeability, support strength, viscosity, flammability, burn rate, oxidiser and reducer strength, volatility, electrical conductivity, magnetic permeability): parts per million, water or 1.0 being 1,000,000;
- temperatures (melting, boiling, flash point): millidegrees absolute; a negative value means "no threshold";
- energies per unit mass (latent heats, energy density): thousandths of the energy unit;
- acidity: thousandths of a pH unit.

Load conversion is `value_ppm * FRAC_ONE / 1_000_000` with floor, and the equivalents, which is exact integer arithmetic and identical everywhere. Visual fields (colour, opacity, glow, luminosity) stay float; the renderer owns them.

The ceiling rule: for every substance, `density * (heat_capacity * T_CEILING + latent_heat_fusion + latent_heat_vaporisation)` must fit the per-cell energy maximum, with `T_CEILING = 10,000` degrees absolute. A unit test over the whole registry enforces it, and no heat source or reaction may create a temperature above the ceiling. The ceiling is enforced on data, never by a clamp at runtime: heat flows by temperature difference from a bounded source, so a cell cannot exceed its hottest source, and a reaction releases a bounded energy per unit of matter.

Amended (rulings R65, R109 and R135 of the liquids plan, 2026-11-12): the same test holds the registry, built as a substance table, to what a liquid portion at its bound needs (`LiquidTableRange`, 4.3), and the two liquid solvers ask that check where they take their table, so data out of range fails as data and a table out of range is refused at setup, never carried into a run.

Existing `.tres` files are converted once by a script that may use floats, with the integer results committed; from then on data is authored in integers.

As built (Task 2, 2026-10-20): the conversion ran once through `tools/convert_substance_data.gd`, kept as the record of the mapping: ratios times a million; temperatures `celsius * 1000 + 273_000`, with a legacy threshold at or below 0 Celsius mapped to -1 (no threshold), which is what `reaction_rules.gd`'s `flash_point > 0` meant by flammable, no substance having had a flash point in (-273, 0] as a real threshold (ruling); latent heats, energy densities and acidity times a thousand. Two values the ceiling rule caught were defaults by omission and were set by hand: mercury's `heat_capacity_ppm` is 33_000 (0.14 J/gK over water's 4.18, the convention of lead 0.03 and iron 0.11; it had inherited water's 1.0 and overran the ceiling at 13.5 * 1.0 * 10_000) and iron filings' is 110_000, the iron ingot's (ruling; the legacy game gets the physically right, smaller thermal mass for both). `burn_products[].ratio` stays a float in the data for now: no pass of the integer world reads burn products; the chemistry design that makes the integer world read them converts the ratios to parts per million then (ruling). `CellProps` holds the five simulated properties as `FRAC` quanta only (`density_q`, `heat_capacity_q`, `conductivity_q`, `support_strength_q`, `permeability_q`, filled by `add_ppm`); its float columns went with the float world (Task 12).

The legacy simulation (`src/simulation`, `src/fields`, the receptacle, `reaction_rules.gd`, `main.tscn` and `tests/gameplay`) reads the float fields and stays until plan 4 removes it. `SubstanceDef` keeps those float properties as derived getters computed from the integer fields, outside the cell world's update path, so nothing legacy breaks and there is one authored representation. The threshold sentinel is equivalent for the existing data: air's melting point of minus 300 Celsius, always passed, becomes "no threshold", which is the same behaviour. This is the author's call.

## 5. The rounding law

Integer arithmetic is exact in addition, subtraction and multiplication. Every rounding in the simulator therefore happens at a division, and the law says what happens to what the division leaves behind.

### 5.1 Division

- D1 Every division in the update path has non-negative operands, so truncation and floor coincide and the GPU's unspecified cases never occur. A law that could produce a negative difference orients the pair first: the richer cell gives, the poorer receives, and the difference is formed in that order.
- D2 Where a signed division is unavoidable it goes through one helper, `FixedMath.div_floor(a, b)`, with floor semantics on both platforms; `%` on a possibly negative value never appears in a pass.
- D3 A ratio is compared by cross-multiplication, not by dividing: `q_a * c_b` against `q_b * c_a`, in 64 bits. Divisions happen only where a quantity must be split or a derived value such as thermal mass, temperature or `tau` is formed, and then as a floored chain step (4.3).
- D4 A multiply followed by a divide keeps the product in 64 bits before dividing (`FixedMath.mul_div(a, b, c)`); the GPU forms the product with `umulExtended` and divides with the shared routine. The two agree because both compute floor(a * b / c) exactly.
- D5 Integer division is the intended operation everywhere in the simulator, so the analyzer's `INTEGER_DIVISION` warning is disabled for the whole project in `project.godot` (`debug/gdscript/warnings/integer_division`), with the reason recorded in `CLAUDE.md` beside the warnings rule. `@warning_ignore` stays forbidden; the Variant-typed-divisor workaround is not used. User decision 2026-10-20.

### 5.2 Remainders

- R1 The giver keeps the remainder. When a quantity `q` is split among receivers with weights `w_i` of total `W`, receiver `i` gets `floor(q * w_i / W)` and the sum of the remainders stays with the giver. Nothing is redistributed by a largest-remainder or round-robin scheme: the remainder is ordinary matter that waits for the next tick. When several givers feed one transient pool, as pooling does, the receivers take their floored shares from the pool and the pool's remainder returns to the lowest-index giver; a pool is not a cell and holds nothing between ticks. As built (Task 8): a sealed body's pool returns what the floored shares leave, matter per substance and energy, to the lowest-index giver through `add_with_energy`; a substance that giver has no slot for goes to the next giver in index order and failing those to the eligible deficit cells, which the slot check proved can take every pool substance, so nothing is dropped (`pooling_return_fallback_chain`); energy the matter could not carry (shares whose fine thermal mass floored to 0) is flushed to the lowest-index giver as well. A sky body's remainder leaves the world: the pool's matter is booked as left with its energy share by thermal mass, substance by substance with the last taking what remains, and energy no matter could carry is booked as energy left; a sky deficit cell's ambient rest is its deficit less what the pool delivered, not less what it asked for, so the floors of a mixed delivery leave no cell short of its target (ruling 2026-10-20).
  - Exception (ruling R69, 2026-11-10, plan Task 14b): a giver that ceases to hold what it gives, the cell a liquid build closes, gives the remainder with its first share, by a fixed order (`GasDisplacement.run` at a keep of 0: the first downhill target, in the order up, down, left, right). R1 is for a giver that goes on, whose remainder waits for the next tick; a remainder left under liquid has no next tick as atmosphere, and the gas pass trapped it as a bubble of a quantum or two.
- R2 Energy follows matter in proportion to thermal mass. A cell has one energy `E` and one thermal mass `C`; a portion's share of the energy is its thermal mass over `C`. Moving an amount of a portion carries `floor(E * s / C)` where `s` is the thermal mass of the moved amount and `C` the cell's thermal mass before the move; moving everything in the cell carries all of `E`. The remainder stays with the source. As built: `s` and `C` are the fine thermal masses of 4.3 (`energy_share(cell, thermal_mass_fine_of(moved, sub))`); a swap forms both shares from the pre-swap state before either side moves (a simultaneous exchange: sequential moves would thermalise the pair order-dependently; ruling during Task 6), as does an advection exchange; a pool delivery carries `mul_div(pool_energy, s_given, pool_fine_mass)` with `s_given` the fine thermal mass of what the cell received and the pool's mass recomputed from its contents before each give (ruling 2026-10-20: by thermal mass, not by quantity, the pool being a mix whose composition the floors perturb). The floors carry a measured bias, accepted at the final review (2026-11-01): a cell that only gives warms, since each share floors and the remainder stays with the giver (R1); a cell painted with 62_916 quanta of steam every tick rose from 292.997 K to 294.613 K over about fifty ticks and held there. The unbiased alternative, shares rounded to nearest with `(2 * E * s + C) / (2 * C)`, stays exact and conserving if it ever matters.
- R3 Nothing is deleted. There is no dust threshold, no `AMOUNT_EPS`, no `MOVE_EPS` as a floor on existence. A transfer that floors to zero is no transfer; a portion whose amount is zero is an empty slot and is compacted away. A portion too small to split stays where it is until something merges with it. Residue at a millionth per cell is invisible and is conserved. One place deletes by construction and is noted for plan 2 (final review, 2026-11-01): `CellWorld.compact` drops an orphaned solute's amount when its solvent slot goes, unreachable until dissolution exists; the dissolution design must precipitate before compaction or keep the solute as a room-taking portion.
- R4 Rate constants are rationals applied as multiply-then-divide: a fifth per second is `(x * 1) / (5 * TICK_HZ)`; a quarter is a shift; a constant that is not a power of two, such as `R_MIN` at one twentieth, is a floored quantum count. No constant is stored as a float and converted.
- R5 Thresholds that existed for float dust are removed. `PRESSURE_EPS` is physical and stays as integer quanta inside the pooling law, applied whether or not a chunk is visited. `HEAT_EPS` does not survive: in float the heat pass had to sleep approximately because an exchange never reached zero, so a sleeping chunk gave a different result from a visited one; in integers an exchange reaches exactly zero in finite ticks, so a chunk sleeps when no pair in it moved a quantum last tick, and sleeping is exact (P5). The tail before sleep is longer than the half-degree cut was, and the throughput probe reports it. The migration plan decides every other threshold against its spec rule. As built: `GasField.PRESSURE_EPS_Q = 5242` (the floor of 0.005 * 2^20) is the link floor and pooling's trigger band, and also advection's lift floor `LIFT_EPS_Q` (a lift below it is 0, so a one-quantum temperature difference rests and a levelled body sleeps; ruling 2026-10-27 during Task 10: without it a levelled eighth-cell body never slept); the powder pass's rest rule (a cell's carry resets to 0 at a substep's end only when no powder portion of it has an exit below, down-left or down-right, whatever the parity; ruling during Task 6) is the other sleeping rule kept. `HEAT_EPS`, `MOVE_EPS`, `AMOUNT_EPS`, `M_MIN` and `TEMP_MARK_EPS` are gone: a cell is marked whenever its energy, an amount or a carry changed. The settled pile now sleeps 18 ticks after rest where the float slept 1, inside the 30-tick window.
- R6 A trace carries energy but not a usable temperature. One energy quantum in a millionth of a cell of gas reads as thousands of degrees. Rules act in energy and scale by amount: the conduction clamp (a quarter of the equalising energy, which is at most a quarter of the smaller thermal mass) already bounds what a trace can do to a neighbour; phase change and reaction rules compute their excess in energy and consume amount in proportion. No rule lets a temperature comparison alone trigger an effect that is not scaled by the amount present.

### 5.3 Worked example: conduction

The float law (core design 7.2) is `Q = min(k * dt, M_c * M_n / (4 * (M_c + M_n))) * (T_c - T_n)`. In integers, with the hotter cell `h` and the cooler `c` so that every operand is non-negative:

```
diff_q  = temp_q[h] - temp_q[c]                                  # TEMP scale, >= 0
k_q     = min(cond_q[h], cond_q[c]) / (TICK_HZ * substeps)       # FRAC scale per substep, floor
cap_q   = mul_div(cap_q[h], cap_q[c], 4 * (cap_q[h] + cap_q[c])) # FRAC scale, floor
rate_q  = min(k_q, cap_q)                                        # FRAC scale
q_e     = (rate_q * diff_q) >> 22                                # 2^20 * 2^16 -> 2^14 energy, floor
delta_q[h] -= q_e;  delta_q[c] += q_e                            # applied after every pair of the substep is listed (S1)
```

Energy is conserved exactly because the same `q_e` leaves one cell and enters the other. The floor means the hotter cell keeps a sliver below one energy quantum, which is R1. The clamp keeps the hot cell above the cold one after the exchange for the same reason it did in float, and the proof is now an integer inequality that a unit test states for the extreme masses (`heat_clamp_never_overshoots`, `heat_four_neighbours_no_overshoot`). As built (Task 5): the pass runs `substeps` snapshot-apply cycles per tick (default 1), each over `1 / substeps` of the tick with the quarter clamp applied per cycle, so a rate-limited pair conducts about the same per tick whatever the count and the dial changes only how far the clamp lets fast materials spread (ruling 2026-10-20, core design 7.2: the dial must not change a k-limited pair's rate); a tie, a thermal mass of 0 on either side or a flux that floors to 0 moves nothing; the burner sets each burner cell to `energy_at(cap, burner_temperature_q)` after conduction and the boundary moves a floored tenth of a cell's distance from `e_ambient(cap)`, both booked in the heat ledger (T2).

## 6. Reproducibility beyond arithmetic

Integers remove rounding; the rest of the replay promise is discipline. These rules bind every pass and every later design.

- P1 Pure function. The tick is `state × inputs → state`. No reads of wall time, frame rate, mouse position, window size or anything not in the input record. The sandbox samples input per tick, not per physics frame, and queues it as integer events (cell index, substance id, quanta, tick). As built (Task 11): events are stamped with the tick they belong to; `CellTick.apply_inputs` queues them and the tick applies those of its own index at its start, in arrival order: paint events `{tick, type: "paint", cell, substance, amount, owner}` (powder fills the room after the displacement law pushes the blob's gas out, gas adds its quantity, both at `ambient_energy_of`) and burner events `{tick, type: "burner", on}`, the burner being an input because a replay must reproduce a session that used it (ruling 2026-10-27). Every applied event is logged with the amount and the energy that entered, 0 included, and with `applied_for`, the `_paint_applies` figure at the event's turn (the first positive figure on a cell decided the blob's membership; a later event on the same cell logs its figure against the room the earlier add left, which cannot change a set): a paint refused by a cell with no free slot logs 0 entered beside the figure that shaped the blob, so a recorder replaying by `applied_for` reproduces the run where replaying the entered amount would not (the final review's edge of 2026-11-01, closed 2026-11-02; `tick_input_log_refused_add` builds the full cell with two authored powders), and the log replays exactly (`tick_input_log_complete`); an event for a tick already run is dropped with a message. The sandbox samples the mouse per physics frame into pending events and hands them over at the tick.
- P2 Own random source. A stateless integer hash of `(run_seed, tick, cell, draw)` with a published algorithm, the same on CPU and GPU, replaces `RandomNumberGenerator` in the update path. Being stateless it is parallel-safe and needs no sequencing between chunks. As built: `FixedMath.hash32` (SplitMix64 folds, the algorithm in its comment, golden values pinned by `fixed_math_hash32_golden`); nothing in the migrated passes draws from it, the powder pass's random diagonal having become the pair parity (S1), so `CellTick.run_seed` is carried unread until a design needs a draw (`tick_seed_inert`).
- P3 Defined order. Iteration order is the array index order the code states. No pass iterates a `Dictionary` whose order could matter; a sort uses a total order with a documented tie-break (lowest index wins). As built: spawn requests are sorted by (cell, substance, kind, amount, energy) by `CellWorld.sort_spawn_requests` at the end of every pass that appends them, so the list does not depend on unit order (ruling during Task 10); bodies are labelled by a flood fill in ascending cell order and pooled in that order; among equal lifts the lowest slot feeds the carry, among equally light powders the lowest slot is swapped; the ledger's dictionaries are read by key only.
- P4 One thread. The tick runs synchronously on the main thread (user decision, plan 2). If a worker thread ever returns, it runs the same single sequence.
- P5 Exact no-ops. Sleeping and early-outs skip work only where the skipped work would have changed nothing; a chunk asleep must give the same state as a chunk visited. A test runs a scenario with sleeping on and off and compares hashes. As built, the marking rules: pooling marks every cell whose quantity or energy it changed, the band being the trigger only (a trace delivered into a sleeping chunk must wake it or sleeping is not exact; ruling 2026-10-27 during Task 10); the heat pass marks every cell whose energy changed and keeps a chunk heat-active exactly when a pair in it moved a quantum or a burner cell in it changed; the powder and advection passes mark both cells of every move and every cell whose carry changed without a move, so a slow sink or a short lift keeps its chunk awake (a grain or parcel refused every substep by a full cell keeps its chunk awake, an accepted degenerate cost; rulings during Tasks 6 and 9); the advection walk visits a chunk row when its chunk is active or marked this tick, the marks read live during the substeps, so a parcel that crosses into a sleeping chunk mid-tick (the exchange marks it) is carried on within the tick as the all-awake run carries it, and the column list is taken from the same chunks (a chunk marked this tick is one a sleeping-off run would visit, so visiting it can only agree; before it the parcel stalled for the rest of the tick, exact only while no parcel crossed two chunk boundaries in a tick; `advection_crosses_into_sleeping_chunk`, `advection_lists_marked_chunk`; final review, 2026-11-01); an exchange also marks the cell below its origin, whose target now holds what came down and whose lift may have appeared in that substep, so a front sinking ten rows a tick (a pure steam column under air) reaches a chunk neither active nor marked only after marking it, and the live walk picks it up in the same substep (`advection_sinking_front_sleeping_exact`; the gap parked by the final review and closed 2026-11-01); the sky reset marks on any change; the sleeping rules kept under R5 (`LIFT_EPS_Q`, the three-direction rest rule) are what let levelled bodies and resting piles sleep. The tests compare the pour and puff scenes with sleeping on and off (`tick_sleep_exact`, with a burner-on pair, `powder_sleeping_exact`, `advection_sleeping_exact`, `heat_exact_sleeping`), each with a vacuity guard: a tick where the hash changed while some chunk slept (ruling 2026-10-27).
- P6 Integer save. State is packed integer arrays; a save writes them and a load reads them with no conversion. A save and load in the middle of a replay does not change its hash. As built: the carries (`fall_carry`, `rise_carry`, `rise_carry_sub`) are world arrays, not pass state; `CellWorld.copy_from` duplicates every state array; a save is the sixteen arrays plus `width`, `height`, `tick_index`, `run_seed` and the heat pass's `burner_on`, `burner_temperature_q` and `substeps`, the tick's scalar state, not part of `state_hash` (the input log carries the burner events for a replay from the start; the save carries the dials for a continuation; ruling 2026-11-01 at the final review, `substeps` added 2026-11-02 for the review's minor: `tick_save_load_substeps` pins that a save continued with the dial left at 1 ends elsewhere); `tick_save_load_mid_run` saves at tick 2 of the pour, with the burner off and with a burner event at tick 0 (the loaded tick given the burner state from the save; the same save continued with the burner left off ends at another hash, which the test pins as the Break), and at tick 3 of the puff, carries and gas in flight, on a 64x48 vessel where sleeping and change overlap (ruling 2026-10-27: a settled world cannot catch a pass-state leak).
- P7 State hash. `CellWorld.state_hash()` is FNV-1a 64 over the state arrays in a fixed order, the replay signature used by every determinism test and committed for golden scenarios. As built: the order is `substance`, `amount`, `owner`, `solvent`, `count`, `energy`, `mask`, `wall_substance`, `fall_carry`, `rise_carry_sub`, `rise_carry`, `settled`, `stamp_body`, `stamp_cell`, `stamp_cov`, `stamp_count`, element by element, then `width` and `height`, each value folded by `FixedMath.fnv1a64` from `FNV_OFFSET` (every fold pinned by `world_state_hash_all_arrays`); the golden scenarios are the four-column pour (100 ticks) and the centre puff (60 ticks) on the 32x16 vessel, `GOLDEN_POUR` and `GOLDEN_PUFF` in `test_cell_tick.gd`, pinned by replay at 367f2db.
- P8 Engine independence. The update path uses only integer `Variant` operations and packed-array access, none of Godot's float helpers, physics, or random classes. A static guard (section 7) checks this. As built: `vessel.gd` (the ellipse test cross-multiplied, the rows and radii floored integer divisions, the mask identical at every size in use) and `chunk_sleep.gd` (chunk indices by integer division) were converted so that the guard covers every file under `src/cells` but the three display files (ruling 2026-10-27); the tick's timings are integer microseconds, the display code dividing for milliseconds.

## 7. Testing

- T1 Equality. Every assertion in the cell world's unit tests is `==` on integers. Law tests, one step or a few, derive their expected quanta by hand from the integer law and carry the derivation in a comment. Multi-tick scenario tests assert what can be stated exactly without replaying the law by hand: ledger equalities (T2), structural facts such as which cell holds the parcel or the tick a chunk sleeps, and pinned values or hashes (T4) labelled as pinned by replay, which detect change rather than prove the number. The migration replaces the 130 approximate and absolute-difference assertions in `tests/unit` that touch the cell world. A static guard fails the suite if an approximate comparison appears in a cell-world test file. As built: the pinned-values allowance is used for the later runs of a few scenario tests (the 4x4 body's runs 2 to 5, the second runs of two pooling tests, the end states of the long scenes), each labelled "pinned by replay" in its comment; the guard `guard_no_tolerances_in_cell_tests` scans every suite but the legacy rasterizer's and the substance suite, whose one legacy-getter test compares the floats the legacy simulation reads; the float suites (`*_f.gd`) and the float columns of `CellProps` were deleted in Task 12.
- T2 Conservation ledgers. Every scenario test sums per-substance amounts and total energy before and after, adds the booked sources and sinks, and asserts equality. The heat pass books burner and boundary energy in a ledger so the equality holds for heat scenarios.
- T3 Range tests. One per row of the range table: drive the quantity to its maximum under the law and assert no wrap; drive the data rule with a synthetic substance that just fits and one that does not.
- T4 Determinism. Run a scenario twice and compare hashes; run it with chunk sleeping on and off; save and load mid-run; compare to a golden hash committed in the test. A golden hash changes only when a law changes, and the commit that changes it says which rule and why.
- T5 Float-free guard. A test walks `src/cells/*.gd` and fails on `float(`, a float literal, `randf`, `randi`, `RandomNumberGenerator`, `PackedFloat32Array`, `PackedFloat64Array` or a `: float` parameter, outside an allowlist of renderer and inspector files. When shader sources exist it walks them for `float`, `vec` and `double`. As built: `guard_no_floats_in_update_path` scans every `src/cells/*.gd` but `cell_renderer.gd`, `cell_inspector.gd` and `cells_sandbox.gd` for those patterns plus `-> float`, `is_equal_approx`, the engine `hash(` and Godot's float helpers (`sqrt`, `floor`, `ceil`, `round`, `lerp`, `pow`, `clampf`, `maxf`, `minf`, `absf`, `lerpf`, `floorf`, `ceilf`, `roundf`), with comment text and string literals stripped; `guard_integer_division_off_no_warning_ignore` pins D5's setting and the absence of `@warning_ignore`. The shader-source walk is deferred until shader sources exist in the simulator's update path: `cell_compose.gdshader` is display code (ruling 2026-10-27).
- T6 Every feature. `tests/COVERAGE.md` gains a row per rule in this document (sections 4 to 6), and the coverage audit task closes the plan. As built (Task 12, 2026-10-27): the matrix was rewritten in quanta with a row per rule of sections 4 to 8 and per rule of record of the amended core and gas designs, each naming its tests; the audit's rule is that a rule without a passing test is a plan defect fixed in the audit, not a gap, and it added `fixed_math_hash32_golden`, `field_tau_range`, `guard_integer_division_off_no_warning_ignore`, `tick_scratch_sized_once`, `powder_swap_lowest_slot_on_tie` and the mercury and iron filings pins.
- T7 Probes. `tests/perf/exact_arith/` holds the throughput probe (G5, printed as a PASS/FAIL gate against the float baseline recorded in REPORT.md) and the GPU exactness probe (windowed, run by hand on a new machine or Godot version). Neither is in the unit suite. As built: the G5 gate lives in the gas probe `tests/perf/gas_probe.gd` beside the gas design's idle, pour and puff gates, judging the tick-1 gas pass against 1.2 times the float baselines of core design 10.3 (9.2 and 13.4 ms); the GPU exactness probe is `godot --path . -d --script tests/perf/exact_arith/gpu_integer.gd`, listed in CLAUDE.md's key commands. Results in section 10.
- T8 Parity, at port time. A ported pass runs on CPU and GPU over the golden scenarios and the hashes match.

## 8. Shader-readiness

The foundation makes the later port a transcription. Rules every pass follows now, on the CPU:

- S1 Snapshot, compute, apply, in work units. A pass is a fixed number of substeps. Each substep partitions the grid into work units no two of which write the same cell: single cells (the heat pass, pooling, diffusion and links, whose per-pair fluxes are listed from a snapshot and applied), columns (the powder pass's vertical phase and gas advection, which move matter only within a column), or column pairs (the powder pass's diagonal phase, with the pairing alternating by substep parity). Within a unit the order is fixed by the code; across units the order does not matter, and a test runs the units in reverse order to prove it. A GPU port runs one thread per unit. A move of several cells in one tick becomes several substeps of one cell each, the carry accumulating the fractional speed, so a column of grains still falls together within a substep (the unit walks its column bottom-up) and no block-automaton dilation appears. Amended 2026-10-20 at the user's request: the powder pass and gas advection are ported to this form in the migration (plan Tasks 6 and 9), not recorded as debt; the powder pass's random diagonal becomes the pair parity, so no randomness remains in the migrated passes and the hash of P2 waits for the designs that need it. As built (Tasks 5, 6, 9, 10): the heat pass caches thermal mass, energy, temperature and conductivity per visited cell once per substep, lists every pair's flux from that snapshot and applies the summed deltas; its visit set (heat-active or transport-active chunks, cross pairs once) is fixed per tick, so with `substeps` above 1 a chunk flagged by a cross pair in an earlier substep has its interior pairs skipped later in the same tick, unreachable below ten substeps at the default of 1 (a per-substep visit set is the fix if ever closed). The powder pass runs `FALL_SUBSTEPS` = 3 substeps per tick, each a vertical phase over every column walked bottom-up and a diagonal phase over the column pairs `(x, x + 1)`, even `x` at global substep parity 0 and odd `x` at parity 1, an edge column left unpaired doing nothing. Its carry is the cell's and grows once per substep by `(f * POS_ONE) >> 20`, with `f` the straight-down factor when positive and otherwise the factor toward this substep's partner, fed by the first powder portion in slot order with a positive factor in the phase evaluated; that portion moves when the carry reaches `POS_ONE`, the destination inherits `carry - POS_ONE`, its cell-mates wait for a later substep, and the diagonal phase spends but never adds to a cell the vertical phase fed, so a portion moves at most one cell per substep and three per tick (rulings during Task 6; per-slot carries would be a world change outside the plan). Gas advection lists, once per tick, the columns holding a rising portion in an active chunk (a parcel never leaves its column, so the list is exact) and runs `RISE_SUBSTEPS` = 10 substeps, each walking every listed column top-down; its carry is the cell's, fed by the portion with the greatest lift (ties to the lowest slot: the most buoyant gas rises first, so steam does not wait behind warm air; ruling 2026-10-27), persisting when the feeder changes, the exchange happening at `POS_ONE`. Links, diffusion and pooling list their moves and apply them as fractions of the live source (a cell feeding several fluxes gives each its own). Both column passes expose `reverse_units`, and the tests run the units in reverse (`powder_unit_order_independent`, `advection_unit_order_independent`); the heat pass's units are cells and the snapshot makes their order irrelevant by construction.
- S2 Fixed iteration counts. A law that relaxes toward a solution runs a stated number of iterations, never "until converged".
- S3 Per-cell state fits 32 bits (the range table) and per-cell intermediates are formed as 64-bit products of 32-bit values, so `umulExtended` covers them.
- S4 Reductions are integer and order-independent: sums by atomic add or by a fixed tree, never a float or a sequence-dependent integer operation such as a running minimum with ties resolved by order.
- S5 No per-cell dynamic allocation in a pass; scratch arrays are sized once. As built: every pass keeps its scratch as members sized once to the world (`tick_scratch_sized_once`); the gas pass's flux lists and pooling's substance lists grow by doubling or by a slot's worth and never shrink.
- S6 The CPU implementation is the reference. The GPU port is checked against it by T8, so the unit suite covers both.

The body engine and the liquid solver are designed to these rules from the start (section 9).

## 9. Consequences for the rest of the design

### 9.1 What this supersedes in the coarse-grid core design

| core design | was | becomes |
|---|---|---|
| 2 Principles | GDScript, cells are the unit | adds: integer arithmetic throughout; reproducibility is a principle |
| 3 Architecture | Godot physics bodies, float GPU liquid solver, worker thread | own integer body engine (9.3), integer particle solver (9.2), synchronous tick |
| 4.2 Arrays | `amount` Float32, `temperature` Float32, `fall_carry` Float32, `stamp_cov` Float32, `remainders` Dictionary | Int64 quanta; `energy` replaces `temperature` as state with a derived temperature array; carries in `POS_ONE`; coverage in `FRAC_ONE`; no remainders dictionary (R1) |
| 6.1 Powder pass | a bottom-up sweep with a random diagonal and an alternating x scan | three column substeps per tick, diagonal rolls by column-pair parity, no randomness (S1) |
| 6.5 Advection | a top-down sweep walking each parcel several cells | ten column substeps per tick, one cell each, lift in the carry (S1) |
| 6.5 Gas law | `tau = (T + 273) / 293` | the energy ratio of 4.3, exactly one for a cell created at ambient |
| 6.7 Heat sleeping | a chunk sleeps below `HEAT_EPS` 0.5 degrees, approximately | a chunk sleeps when no pair moved a quantum last tick, exactly (R5, P5) |
| 6.7 Randomness | `RandomNumberGenerator` seeded per tick | stateless integer hash (P2) |
| 7.1 Energy accounting | `E = M * T` recomputed; `M_MIN` clamp | energy is the state; temperature derived; zero thermal mass means no exchange (4.3) |
| 7.2 to 7.4 | float laws | the same laws as integer chains (5.3 is the model) |
| 8 Bodies | `RigidBody2D`, Godot moves it | own engine, 9.3 |
| 9 The bridge | float particle layout, `temp_sum_fp * 256` | integer layout, 9.2 |
| 10.1, 10.2 | worker thread | synchronous, already decided in plan 2 |
| 13.1, 13.3 | "within 2 percent", "within the eighth-cell tolerance" | equality (T1, T2) |
| 16 Constants | floats per second | integer rationals per second, divided by `TICK_HZ` in the law |

Everything else in the core design stands. The table was applied to the core design on 2026-10-27 (plan Task 12): its sections 2, 3, 4.1, 4.2, 5, 6.1, 6.5, 6.7, 7.1 to 7.4, 8, 9, 10.1 to 10.3, 13.1, 13.3, 14 and 16 now read in integer terms, and the gas design's section 9 holds the gas rules of record in quanta and substeps.

### 9.2 Liquids: particles, in integers

User decision 2026-10-20: liquids stay particles because momentum matters for the feel of the game. The PIC/FLIP solver is rewritten in fixed-point for the GPU rather than adapted: positions and velocities in `POS_ONE`; bilinear weights as exact products of `POS_ONE` fractions; the pressure solve as a fixed number of integer Jacobi iterations (S2) with a stated headroom for pressure values; particle-to-grid transfers by integer atomic adds (S4); particle temperature carried as energy per particle in `ENERGY_ONE`; the merge readback counting particles and summing energies as integers; edits and spawns as integer quanta with no fractional remainders. Bubbles remain gas particles in the solver. The solver gets its own design document; this section binds it to sections 4 to 8. Its unit tests run windowed on a GPU, with a small CPU twin in GDScript for laws that can be checked on a few cells.

### 9.3 Bodies: an integer engine of cell clumps

User decisions 2026-10-20: every solid is a body (the vessel is a static body of infinite mass), bodies rotate smoothly, and the engine is ours. The foundation fixes:

- a body is a rigid set of cells, each cell a well-mixed node with the same portion list and energy as a grid cell, plus a pose: position and velocity in `POS_ONE`, angle and angular velocity in `TURN_ONE`; one body cell is one grid cell in size;
- sine and cosine come from a table indexed by the binary angle, square roots from integer Newton steps, both exact and identical everywhere; no transcendental call exists in the engine;
- collision is per cell, each cell a circle of half-cell radius, the test a squared-distance comparison; contacts are resolved from a snapshot in a fixed number of relaxation iterations (S1, S2) so the engine is GPU-shaped from the first line; contention is settled by lowest body id;
- forces on a body come from exact overlap areas of its cells with grid cells, a single polygon clip per cell in `FRAC_ONE`; the occupancy masks of 9.4 decide topology, never force magnitudes, so a floating body does not twitch between mask states;
- a body cell that loses all solid amount leaves the body; the pieces of a body are found by 4-connectivity and inherit the parent's velocities at their own centroids; bonds break by thermal shock first; load stress is deferred;
- a resting body sleeps and costs nothing.

The engine gets its own design document; this section binds it.

### 9.4 Coupling: occupancy masks

User decision 2026-10-20: masks, four by four. Every grid cell a body overlaps carries a 16-bit mask saying which sixteenths are solid, computed by transforming each sixteenth's centre into the body frame and looking it up in the body lattice (one rotation in `TURN_ONE`, one floor). Flow of liquid, gas or powder between two cells is allowed only where open sixteenths connect across the shared face; fluid inside a mixed cell is tagged with the open region it occupies and cannot cross a wall within the cell; a wall one cell thick is four sixteenths wide and always forms an unbroken barrier at any angle. When a wall moves through a cell and the region holding fluid vanishes, the fluid is displaced to the neighbour on its own side by the displacement law. Cells no body touches carry no mask and pay nothing. The mask resolution is a named constant; eight by eight fits a 64-bit integer and is the upgrade if a quarter-cell lip ever shows in play.

The acceptance scenario for the coupling is a thin improvised bowl, filled with water, tilted until it pours, with matter conserved to the quantum at every tick and a committed replay hash.

## 10. Migration of the existing cell world

This is the scope the next plan implements, before plan 3 (liquids), so that no more float code is written on the grid.

- Foundation: `FixedMath` (`mul_div`, `div_floor`, `isqrt`, the hash of P2), the scale constants, `CellWorld` arrays to `PackedInt64Array` with `energy` as state and `temperature` derived, `CellProps` in `FRAC_ONE`, `SubstanceDef` integer fields and the one-off `.tres` conversion, `state_hash`.
- Heat pass: energy state, the conduction chain of 5.3, burner power and boundary relaxation as integer rationals, the data ceiling test.
- Powder pass: column-parallel substeps (S1): three substeps per tick (30 cells per second over `TICK_HZ`), a vertical phase over columns and a diagonal phase over column pairs alternating by parity, the carry in `POS_ONE` accumulating the speed factor as a `FRAC_ONE` fraction, density comparisons by cross-multiplication, the displacement law in quanta, no randomness.
- Gas pass: every constant to quanta (`R_MIN`, `PRESSURE_EPS`, `DIFF_RATE`, `PORE_RATE`, `EQUALISE_FRACTION` as a shift), `tau` by the energy ratio of 4.3, pooling shares and the sky ledger by R1 and R2 with the pool remainder rule, advection as ten column substeps per tick (100 cells per second over `TICK_HZ`) with the lift accumulating in the carry (S1), the trigger and participation thresholds re-derived by R5.
- Sandbox: paint and steam in quanta, input sampled per tick (P1), the inspector converting to float for display only.
- Tests: T1 to T7, the coverage rows, the golden hashes, the removal of every dust rule and tolerance.
- Documents: the core design amended per 9.1, `tests/COVERAGE.md`, `CLAUDE.md` for the new probes, the vault TODO item closed.

Acceptance: the suite green with no approximate assertion in a cell-world test; conservation equal on every scenario; the determinism tests of T4 passing; the float-free guard passing; the throughput probe no slower than the float baseline; the sandbox running clean headless.

Acceptance as measured at the end of the plan (2026-10-27, commits e5245dc and the documents commit after ae0d273): the suite is green at 299 tests under `-d` with no `WARNING` line (301 after the final review's fix wave of 2026-11-01, which added `advection_lists_marked_chunk` and `pooling_take_all_without_mass_returns_energy`; 302 after the sinking-direction gap closed the same day with `advection_sinking_front_sleeping_exact`; 304 after the review's deferred minors closed on 2026-11-02 with `tick_save_load_substeps` and `tick_input_log_refused_add`), every cell-world assertion an integer equality; conservation closes to the quantum on every scenario (T2: `tick_conserves_exactly`, `gas_tick_conserves_quanta`, `heat_total_ledger_equality`, `powder_conserves_quanta`, `advection_conserves_quanta`); the determinism tests of T4 pass with the golden hashes -9110240023428160890 (pour) and -4113369301457242981 (puff); the float-free guard passes over every file under `src/cells` but the three display files; the sandbox runs clean headless (`godot --headless -d --quit-after 60 --path . src/cells/cells_sandbox.tscn` prints no `SCRIPT ERROR`, `WARNING` or `ERROR` line). The legacy scene's check is "no new line versus the base commit" (ruling 2026-10-20): the GPU scene `src/main.tscn` prints its `RenderingDevice` lines headless on this machine before and after the migration (28 lines on 2026-10-20; on 2026-10-27, with no RenderingDevice available headless, the same three lines in a fresh worktree of ae0d273 and in the migrated tree, after which the scene's own `SCRIPT ERROR` on the null device stops it under `-d`).

The throughput gate G5 is not met and the miss is recorded, not loosened in code (ruling 2026-10-27): tick-1 gas pour 13.989 ms against 11.04 (1.2 x the float 9.2 ms) and puff 44.506 ms against 16.08 (1.2 x 13.4), re-measured 13.521 and 41.020 ms at the documents commit; the probe's throughput gate lines stay FAIL. Cause: pooling spreads a puff body-wide in tick 0, as the float did, and with exact sleeping (P5, the marking ruling of Task 10) every chunk it touched wakes and advection walks 94 lifting columns for ten substeps while the spread steam rises out (about 28 ms of the 44); the float slept those cells because its marks stopped below the pressure band, which was inexact. The steady cost is about 0.4 ms per active chunk against the float's 0.25 for two reasons: the S1 column walk visits every cell of every active chunk in a listed column ten times per tick, the larger term, and the P5 marking widens the awake set; the named remedy below, per-column parcel lists so the walk visits parcels and not every cell, addresses the walk. P5 is a binding principle of this design and the cost is the true cost of simulating the spread steam's rise. The user accepted the G5 miss as unmet for now on 2026-11-02 ("accept throughput for now"), as the 8 ms gate before it; the probe's G5 lines stay FAIL as the record, and a bounded perf pass (per-column parcel lists so the walk visits parcels, not every cell) is the first remedy if the user reopens it. The gas design's 8 ms gate stays unmet as the user accepted it on 2026-10-20 ("accepted as-is for now"); the idle gate (whole tick 0.571 ms at most) and the sleep windows hold: the pour asleep 2 ticks after rest, the puff 3 after leaving, the settled pile 18 after rest.

## 11. Left to the builder

- The intermediate-scale chain of every law beyond the worked examples, written in the code and in the rules of record as each pass is migrated.
- The exact body of `FixedMath` and its tests, including the published hash algorithm for P2.
- Which float-era thresholds survive as integer quanta and which go (R5), decided per rule against the spec.
- The hand derivation of every expected value in the rewritten tests.
- The golden scenarios for T4 and the order of arrays in `state_hash`.
- The 64-by-32 division routine and the parity harness, at port time.
