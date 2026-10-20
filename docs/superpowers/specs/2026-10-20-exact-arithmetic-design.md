# Exact arithmetic foundation design

Status: 2026-10-20, brainstormed with the user; builder check done and its six questions settled (five as the author's calls, marked in the text; one by the user); probes measured (3.3); awaiting the user's approval. When approved it supersedes the sections of `2026-10-11-coarse-grid-core-design.md` listed in section 9.1 and closes the research item "exact arithmetic instead of float32" (vault TODO, 2026-10-18).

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
- G5 Simulation cycles per second on the CPU within 1.2 times the float version for the same pass shape, measured by the throughput probe (3.3 measured 1.16 for a division-heavy kernel).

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

The amount scale is the user's decision (2026-10-20, "take the millionths"), chosen over a thousandth because a thousandth leaves visible residue after a hundred steam puffs, stalls diffusion at a half-percent gradient, cannot express a slow process without smuggling resolution back in, and gives air a mass of one quantum per cell. The energy scale is also the user's decision ("2 to minus 14"), chosen after the edge values of section 4.4 were put in front of them. Its small side: one energy quantum is 0.21 degrees for a full cell of air (thermal mass 302 `FRAC` quanta), and under the conduction chain of 5.3 air-to-air conduction floors to nothing below a difference of 1.7 degrees and air-to-iron below 0.85, while water and iron resolve to a ten-thousandth of a degree. Heat moves through gas by advection, which carries energy in proportion to thermal mass (R2), so the stall touches only the conduction channel, which is already negligible for gas. The user confirmed the scale with these numbers in front of them ("keep 2 to 14th", 2026-10-20), against the finer alternatives of 2^-15 (air 0.10 degrees, ceiling 65,536) and 2^-16 (air 0.05 degrees, ceiling 32,768).

### 4.2 Absolute temperature

Temperatures are absolute (degrees above absolute zero). The cell world today holds degrees Celsius and adds 273 in the gas law; in integers that would make energy negative below zero Celsius and put negative operands into divisions that the GPU leaves unspecified. With an absolute scale every state quantity is non-negative: `T_AMBIENT` becomes 293, `T_ZERO` disappears, and the gas law's relative temperature is `T / T_AMBIENT`. Substance thresholds in data are absolute (section 4.5). This is the author's call, made for the rounding law of section 5.

### 4.3 Derived chains and intermediate scales

A law that multiplies two quantities produces a product at the sum of their scales, and a law that divides produces a quotient at the difference. The CPU holds these in 64 bits; the GPU holds 32-bit state and forms products with `umulExtended`. For the two to agree to the bit, each law states the scale of every intermediate and where it shifts down, and both implementations follow that sequence. The worked example is temperature:

```
mass_q     = (amount_q * density_q) >> 20          # FRAC scale, floor
cap_q      = sum over portions of (mass_q * heat_capacity_q) >> 20   # FRAC scale, floor
temp_q     = (energy_q << 22) / cap_q              # TEMP scale: 2^14 energy, 2^20 capacity, 2^16 temperature
```

The shifts are rounding steps and they are part of the law, not an implementation detail: the same floor happens on both platforms. A plan task that writes a law writes its chain in the code comment and in the spec's rules of record.

A cell whose thermal mass is zero (no portions and no wall) holds no energy and has no temperature; no exchange involves it, and the first matter to arrive brings its energy with it. `M_MIN` (the float clamp that stood in for this) is removed.

The second worked example is the gas law's relative temperature. A cell of air created at ambient holds `(302 * 293 * 2^16) >> 22 = 1382` energy quanta, the floor of 1382.6, so its derived temperature reads 292.87 degrees rather than 293 and a ratio `T / T_AMBIENT` would put every "cell at ambient" a fraction below pressure 1. The law therefore defines `tau` as the cell's energy over the energy its own thermal mass would hold at ambient:

```
e_amb_q = (cap_q * T_AMBIENT_q) >> 22       # the same floor the creation rule applies
tau_q   = (energy_q << 20) / e_amb_q         # FRAC scale
```

Physically identical to `T / T_AMBIENT`, and a cell created at ambient has `tau` exactly one whatever its substance. This is the author's call.

### 4.4 Range table

GDScript wraps silently, so every quantity has a documented maximum and a unit test that drives it there and one quantum past the law's assumptions. The maxima bind both platforms: a law multiplies two quantities, and the product must stay under 2^63 on the CPU and within one `umulExtended` on the GPU, so the 32-bit per-cell maximum is the real bound everywhere. The CPU's 64 bits are headroom for products and world totals, not for larger state.

| quantity | scale | maximum per cell | physical bound that keeps it there |
|---|---|---|---|
| room-taking amount | 2^20 | 2048 cells | room is at most 1 plus one tick of overfill |
| atmosphere gas quantity | 2^20 | 2048 cells of gas | the pressure law never compresses a cell beyond this; a range test pins it |
| energy | 2^14 | 131,072 units | the data rule of 4.5: no substance at the ceiling temperature exceeds it |
| temperature | 2^16 | 32,768 degrees | the ceiling of 10,000 degrees (4.5); derived, never stored |
| thermal mass | 2^20 | 2048 | follows from amount and the densest substance; derived |
| position | 2^16 | 32,768 cells | the grid is 96 by 72 |
| world totals | as the quantity | 64-bit sums on the CPU | 6912 cells times the per-cell maximum fits 2^44 |

The energy ceiling comes from the user's question about edge values. Energy per cell is density times heat capacity times temperature plus latent heats times density. In units of one cell of water warmed by one degree: water boiled away about 900; iron melted and boiled about 15,000; tungsten about 25,000; a cell of diamond vaporised 30,000 to 60,000 and taken to plasma at 10,000 degrees 110,000 to 130,000. At 2^-14 every real material fits through vaporisation, and diamond plasma fits too; plasma is not planned (user, 2026-10-20) but the margin is there.

### 4.5 Substance data

Every field the simulator reads becomes an integer export in a declared human unit, converted to its working scale at load by integer arithmetic. Reading a float such as `0.0012` from a resource and rounding it is a float operation in the replay path and is ruled out, however unlikely a parse to land on a rounding boundary.

Conventions:

- ratios and fractions (density, heat capacity, thermal conductivity, permeability, support strength, viscosity, flammability, burn rate, oxidiser and reducer strength, volatility, electrical conductivity, magnetic permeability): parts per million, water or 1.0 being 1,000,000;
- temperatures (melting, boiling, flash point): millidegrees absolute; a negative value means "no threshold";
- energies per unit mass (latent heats, energy density): thousandths of the energy unit;
- acidity: thousandths of a pH unit.

Load conversion is `value_ppm * FRAC_ONE / 1_000_000` with floor, and the equivalents, which is exact integer arithmetic and identical everywhere. Visual fields (colour, opacity, glow, luminosity) stay float; the renderer owns them.

The ceiling rule: for every substance, `density * (heat_capacity * T_CEILING + latent_heat_fusion + latent_heat_vaporisation)` must fit the per-cell energy maximum, with `T_CEILING = 10,000` degrees absolute. A unit test over the whole registry enforces it, and no heat source or reaction may create a temperature above the ceiling. The ceiling is enforced on data, never by a clamp at runtime: heat flows by temperature difference from a bounded source, so a cell cannot exceed its hottest source, and a reaction releases a bounded energy per unit of matter.

Existing `.tres` files are converted once by a script that may use floats, with the integer results committed; from then on data is authored in integers.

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

- R1 The giver keeps the remainder. When a quantity `q` is split among receivers with weights `w_i` of total `W`, receiver `i` gets `floor(q * w_i / W)` and the sum of the remainders stays with the giver. Nothing is redistributed by a largest-remainder or round-robin scheme: the remainder is ordinary matter that waits for the next tick. When several givers feed one transient pool, as pooling does, the receivers take their floored shares from the pool and the pool's remainder returns to the lowest-index giver; a pool is not a cell and holds nothing between ticks.
- R2 Energy follows matter in proportion to thermal mass. A cell has one energy `E` and one thermal mass `C`; a portion's share of the energy is its thermal mass over `C`. Moving an amount of a portion carries `floor(E * s / C)` where `s` is the thermal mass of the moved amount and `C` the cell's thermal mass before the move; moving everything in the cell carries all of `E`. The remainder stays with the source.
- R3 Nothing is deleted. There is no dust threshold, no `AMOUNT_EPS`, no `MOVE_EPS` as a floor on existence. A transfer that floors to zero is no transfer; a portion whose amount is zero is an empty slot and is compacted away. A portion too small to split stays where it is until something merges with it. Residue at a millionth per cell is invisible and is conserved.
- R4 Rate constants are rationals applied as multiply-then-divide: a fifth per second is `(x * 1) / (5 * TICK_HZ)`; a quarter is a shift; a constant that is not a power of two, such as `R_MIN` at one twentieth, is a floored quantum count. No constant is stored as a float and converted.
- R5 Thresholds that existed for float dust are removed. `PRESSURE_EPS` is physical and stays as integer quanta inside the pooling law, applied whether or not a chunk is visited. `HEAT_EPS` does not survive: in float the heat pass had to sleep approximately because an exchange never reached zero, so a sleeping chunk gave a different result from a visited one; in integers an exchange reaches exactly zero in finite ticks, so a chunk sleeps when no pair in it moved a quantum last tick, and sleeping is exact (P5). The tail before sleep is longer than the half-degree cut was, and the throughput probe reports it. The migration plan decides every other threshold against its spec rule.
- R6 A trace carries energy but not a usable temperature. One energy quantum in a millionth of a cell of gas reads as thousands of degrees. Rules act in energy and scale by amount: the conduction clamp (a quarter of the equalising energy, which is at most a quarter of the smaller thermal mass) already bounds what a trace can do to a neighbour; phase change and reaction rules compute their excess in energy and consume amount in proportion. No rule lets a temperature comparison alone trigger an effect that is not scaled by the amount present.

### 5.3 Worked example: conduction

The float law (core design 7.2) is `Q = min(k * dt, M_c * M_n / (4 * (M_c + M_n))) * (T_c - T_n)`. In integers, with the hotter cell `h` and the cooler `c` so that every operand is non-negative:

```
diff_q  = temp_q[h] - temp_q[c]                                  # TEMP scale, >= 0
k_q     = min(cond_q[h], cond_q[c]) / TICK_HZ                    # FRAC scale per tick, floor
cap_q   = mul_div(cap_q[h], cap_q[c], 4 * (cap_q[h] + cap_q[c])) # FRAC scale, floor
rate_q  = min(k_q, cap_q)                                        # FRAC scale
q_e     = (rate_q * diff_q) >> 22                                # 2^20 * 2^16 -> 2^14 energy, floor
energy_q[h] -= q_e;  energy_q[c] += q_e
```

Energy is conserved exactly because the same `q_e` leaves one cell and enters the other. The floor means the hotter cell keeps a sliver below one energy quantum, which is R1. The clamp keeps the hot cell above the cold one after the exchange for the same reason it did in float, and the proof is now an integer inequality that a unit test states for the extreme masses.

## 6. Reproducibility beyond arithmetic

Integers remove rounding; the rest of the replay promise is discipline. These rules bind every pass and every later design.

- P1 Pure function. The tick is `state × inputs → state`. No reads of wall time, frame rate, mouse position, window size or anything not in the input record. The sandbox samples input per tick, not per physics frame, and queues it as integer events (cell index, substance id, quanta, tick).
- P2 Own random source. A stateless integer hash of `(run_seed, tick, cell, draw)` with a published algorithm, the same on CPU and GPU, replaces `RandomNumberGenerator` in the update path. Being stateless it is parallel-safe and needs no sequencing between chunks.
- P3 Defined order. Iteration order is the array index order the code states. No pass iterates a `Dictionary` whose order could matter; a sort uses a total order with a documented tie-break (lowest index wins).
- P4 One thread. The tick runs synchronously on the main thread (user decision, plan 2). If a worker thread ever returns, it runs the same single sequence.
- P5 Exact no-ops. Sleeping and early-outs skip work only where the skipped work would have changed nothing; a chunk asleep must give the same state as a chunk visited. A test runs a scenario with sleeping on and off and compares hashes.
- P6 Integer save. State is packed integer arrays; a save writes them and a load reads them with no conversion. A save and load in the middle of a replay does not change its hash.
- P7 State hash. `CellWorld.state_hash()` is FNV-1a 64 over the state arrays in a fixed order, the replay signature used by every determinism test and committed for golden scenarios.
- P8 Engine independence. The update path uses only integer `Variant` operations and packed-array access, none of Godot's float helpers, physics, or random classes. A static guard (section 7) checks this.

## 7. Testing

- T1 Equality. Every assertion in the cell world's unit tests is `==` on integers. Law tests, one step or a few, derive their expected quanta by hand from the integer law and carry the derivation in a comment. Multi-tick scenario tests assert what can be stated exactly without replaying the law by hand: ledger equalities (T2), structural facts such as which cell holds the parcel or the tick a chunk sleeps, and pinned values or hashes (T4) labelled as pinned by replay, which detect change rather than prove the number. The migration replaces the 130 approximate and absolute-difference assertions in `tests/unit` that touch the cell world. A static guard fails the suite if an approximate comparison appears in a cell-world test file.
- T2 Conservation ledgers. Every scenario test sums per-substance amounts and total energy before and after, adds the booked sources and sinks, and asserts equality. The heat pass books burner and boundary energy in a ledger so the equality holds for heat scenarios.
- T3 Range tests. One per row of the range table: drive the quantity to its maximum under the law and assert no wrap; drive the data rule with a synthetic substance that just fits and one that does not.
- T4 Determinism. Run a scenario twice and compare hashes; run it with chunk sleeping on and off; save and load mid-run; compare to a golden hash committed in the test. A golden hash changes only when a law changes, and the commit that changes it says which rule and why.
- T5 Float-free guard. A test walks `src/cells/*.gd` and fails on `float(`, a float literal, `randf`, `randi`, `RandomNumberGenerator`, `PackedFloat32Array`, `PackedFloat64Array` or a `: float` parameter, outside an allowlist of renderer and inspector files. When shader sources exist it walks them for `float`, `vec` and `double`.
- T6 Every feature. `tests/COVERAGE.md` gains a row per rule in this document (sections 4 to 6), and the coverage audit task closes the plan.
- T7 Probes. `tests/perf/exact_arith/` holds the throughput probe (G5, printed as a PASS/FAIL gate against the float baseline recorded in REPORT.md) and the GPU exactness probe (windowed, run by hand on a new machine or Godot version). Neither is in the unit suite.
- T8 Parity, at port time. A ported pass runs on CPU and GPU over the golden scenarios and the hashes match.

## 8. Shader-readiness

The foundation makes the later port a transcription. Rules every pass follows now, on the CPU:

- S1 Snapshot, compute, apply, in work units. A pass is a fixed number of substeps. Each substep partitions the grid into work units no two of which write the same cell: single cells (the heat pass, pooling, diffusion and links, whose per-pair fluxes are listed from a snapshot and applied), columns (the powder pass's vertical phase and gas advection, which move matter only within a column), or column pairs (the powder pass's diagonal phase, with the pairing alternating by substep parity). Within a unit the order is fixed by the code; across units the order does not matter, and a test runs the units in reverse order to prove it. A GPU port runs one thread per unit. A move of several cells in one tick becomes several substeps of one cell each, the carry accumulating the fractional speed, so a column of grains still falls together within a substep (the unit walks its column bottom-up) and no block-automaton dilation appears. Amended 2026-10-20 at the user's request: the powder pass and gas advection are ported to this form in the migration (plan Tasks 6 and 9), not recorded as debt; the powder pass's random diagonal becomes the pair parity, so no randomness remains in the migrated passes and the hash of P2 waits for the designs that need it.
- S2 Fixed iteration counts. A law that relaxes toward a solution runs a stated number of iterations, never "until converged".
- S3 Per-cell state fits 32 bits (the range table) and per-cell intermediates are formed as 64-bit products of 32-bit values, so `umulExtended` covers them.
- S4 Reductions are integer and order-independent: sums by atomic add or by a fixed tree, never a float or a sequence-dependent integer operation such as a running minimum with ties resolved by order.
- S5 No per-cell dynamic allocation in a pass; scratch arrays are sized once.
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

Everything else in the core design stands.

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

## 11. Left to the builder

- The intermediate-scale chain of every law beyond the worked examples, written in the code and in the rules of record as each pass is migrated.
- The exact body of `FixedMath` and its tests, including the published hash algorithm for P2.
- Which float-era thresholds survive as integer quanta and which go (R5), decided per rule against the spec.
- The hand derivation of every expected value in the rewritten tests.
- The golden scenarios for T4 and the order of arrays in `state_hash`.
- The 64-by-32 division routine and the parity harness, at port time.
