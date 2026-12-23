# Exact arithmetic probes: measured facts

Date: 2026-10-20. Scope: integer and float arithmetic in Godot 4.6.2 GDScript and
in Godot compute shaders on this machine, measured by the three probe scripts in
this directory. Numbers only; the "Facts established" list at the end states each
measured fact once. Nothing outside this directory was modified.

## Environment

| Item | Value |
| --- | --- |
| Godot | 4.6.2.stable.official (71f334935), `Engine.get_version_info().string` = `4.6.2-stable (official)` |
| Build | `OS.is_debug_build()` = true (the editor binary; export templates were not measured) |
| CPU / OS | Apple M5 Max, arm64, macOS 27.0.1 (Darwin 27.0.0), 18 cores, 128 GB |
| Rendering method | `forward_plus` |
| Rendering driver (default run) | `metal`; engine banner "Metal 4.0 - Forward+ - Using Device #0: Apple - Apple M5 Max (Apple9)" |
| Rendering driver (second run) | `vulkan` via `--rendering-driver vulkan`; banner "Vulkan 1.2.283 - Forward+ - Using Device #0: Apple - Apple M5 Max" (MoltenVK) |
| Project settings | `rendering/rendering_device/driver` = `vulkan`, `rendering/rendering_device/driver.macos` = `metal` (neither is set in project.godot; these are the engine defaults) |
| Video adapter | name `Apple M5 Max (Apple9)` (Metal) / `Apple M5 Max` (Vulkan), vendor `Apple`, type 1 (integrated), API version `4.0` (Metal) |
| Driver info | `RenderingServer.get_video_adapter_driver_info()` does not exist in 4.6.2 (parse error "Static function not found"); `OS.get_video_adapter_driver_info()` returns `[]` on macOS |
| Local RenderingDevice | created on the first try under both drivers; `--rendering-driver metal` fallback was not needed |

Files: `cpu_throughput.gd`, `cpu_overflow.gd`, `gpu_integer.gd`, `int32_ops.glsl`,
`int64_ops_ext.glsl`, `int64_ops_arb.glsl`, `diffuse_int32.glsl`; probe 4 (2026-11-02):
`gpu_liquid_math.gd`, whose routines are `src/shaders/liquids/liquid_math.glslinc` (named
`liquid_math.glsl` until 2026-11-11, see probe 4); probe 5 (2026-11-16):
`gpu_reread_forms.gd`, whose forms are held in the script, and beside it
`STAGES_REREAD.md`, a record and no probe (the liquid stages read against the
rule probe 5 measures the ground of). The import step
created `.uid` files next to the scripts and `.import` files next to the GLSL
(the latter are git-ignored). All three scripts run under `-d` with no WARNING
and no SCRIPT ERROR line, as do the scripts of probes 4 and 5; no script uses
`@warning_ignore`.

One structural note that affects every probe: typed `int / int` in GDScript emits
the INTEGER_DIVISION analyzer warning, so every integer division in these scripts
has a Variant-typed divisor (`var divisor: Variant = 5`). The result is identical
(see probe 2 (c)). The engine compiles typed int division and modulo through the
general operator opcode rather than the validated evaluator (so the zero check
runs), which is the same opcode the Variant-typed form uses; this equivalence is
from the engine source (gdscript_byte_codegen.cpp), not independently measured.

## Probe 1: CPU throughput (`cpu_throughput.gd`, headless)

96x72 = 6912 cells, 4-neighbour links, 200 ticks per run, 3 runs per variant,
snapshot (`duplicate()`) -> flux into a delta array -> apply. Initial state: 1.0
(float) / 2^20 (int) everywhere, +8.0 / +8 * 2^20 in the central 17x17 cells.
Total "mass" 9224.0 = 9672065024 units of 2^-20.

| Variant | State | Flux | ms/tick median, plain run | ms/tick median, `-d` run | Sum before | Sum after 200 ticks | Drift |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A | PackedFloat32Array | `0.2 * diff` (float multiply) | **1.153** (runs 1.149 / 1.153 / 1.159) | 1.193 | 9224.000000000 | 9223.999652147 | -0.000347853 (-3.8e-8 relative), identical in all 3 runs |
| B | PackedInt64Array | `diff / 5` (integer division, truncation toward zero) | **1.339** (1.331 / 1.339 / 1.352) | 1.388 | 9672065024 | 9672065024 | 0 (exact) |
| C | PackedInt64Array | `(diff * 52429) >> 18` (multiply, arithmetic shift) | **1.207** (1.218 / 1.200 / 1.207) | 1.262 | 9672065024 | 9670074215 | -1990809 units = -1.899 (-2.1e-4 relative), identical in all 3 runs |

Totals per run (plain): A 229.7 / 230.6 / 231.8 ms; B 266.2 / 267.8 / 270.3 ms;
C 243.7 / 239.9 / 241.4 ms. Ratios of the plain medians: B / A = 1.16, C / A = 1.05.
An earlier plain run of the same script (before a print-format fix) gave
A 1.155, B 1.317, C 1.200 ms/tick. The `-d` runs are 3-4 % slower.

Final states after 200 ticks (units of 2^-20):

| Comparison | Cells differing (of 6912) | Max abs difference |
| --- | --- | --- |
| A (float32) vs B (int division) | 6385 | 28 units (2.7e-5) |
| B (int division) vs C (shift) | 6912 | 428 units (4.1e-4) |

Centre cell: A 4.463489056 (= 4680308 units), B 4680336, C 4679908.

Micro-benchmark, 1,000,000 iterations of one operation each, `v = i - 500000`
(half the operands negative), plain run:

| Loop body | ms total | ns per iteration | Cost over baseline |
| --- | --- | --- | --- |
| `acc += v` (baseline) | 8.2 | 8.2 | - |
| `acc += (v * 52429) >> 18` (typed int) | 11.9 | 11.9 | +3.7 ns |
| `q: int = v / divisor` (Variant divisor), `acc += q` | 18.2 | 18.2 | +10.0 ns |
| `facc += v * 0.2` (typed float) | 10.3 | 10.3 | +2.1 ns |
| `facc += float(v) / 5.0` (typed float) | 13.2 | 13.2 | +5.0 ns |

## Probe 2: CPU semantics (`cpu_overflow.gd`, headless)

All operands are runtime variables (no compile-time folding). "Typed" means both
operands are declared `int`; "untyped" means `Expression.execute`, which goes
through `Variant::evaluate` with error printing off.

| Item | Expression | Result |
| --- | --- | --- |
| (a) int64 wrap | `9223372036854775807 + 1` | `-9223372036854775808` |
| | `2**62 * 4` | `0` |
| | `-9223372036854775807 - 2` | `9223372036854775807` |
| | `absi(INT64_MIN)`, `-INT64_MIN` | `-9223372036854775808` both |
| | `INT64_MAX * INT64_MAX`, `INT64_MAX * 2` | `1`, `-2` |
| (b) PackedInt32Array store | append `2**40 + 5` | reads back `5` |
| | append `-2**31 - 1` | reads back `2147483647` |
| | append `2**31` | reads back `-2147483648` |
| | append `2**32 + 7`, `2**63 - 1` | `7`, `-2` |
| | append `2**31 - 1`, `-2**31`, `-1` | unchanged |
| | index assignment `q[0] = 2**40 + 5` | reads back `5` |
| | PackedByteArray append `300` | reads back `44` |
| (c) division, modulo | `-7 / 2`, `-7 % 2` | `-3`, `-1` |
| | `7 / -2`, `7 % -2` | `-3`, `1` |
| | `-7 / -2`, `-7 % -2` | `3`, `-1` |
| | `posmod(-7, 2)`, `posmod(7, -2)`, `posmod(-7, -2)` | `1`, `-1`, `-1` |
| | typed `-7 % 2` | `-1` (typed modulo emits no warning) |
| | `-7.0 / 2.0`, `fmod(-7.0, 2.0)`, `fposmod(-7.0, 2.0)` | `-3.5`, `-1.0`, `1.0` |
| | `int(-3.5)`, `floori(-3.5)`, `roundi(-3.5)`, `roundi(-2.5)` | `-3`, `-4`, `-4`, `-3` |
| (extra) shifts, typed | `-7 >> 1` | `-4` |
| | `-1 >> 63`, `-1 >> 64` | `-1`, `-1` |
| | `1 << 63` | `-9223372036854775808` |
| | `1 << 64`, `1 << 65`, `1 << -1` | `1`, `2`, `-9223372036854775808` |
| | `(7 * 52429) >> 18`, `(-7 * 52429) >> 18` | `1`, `-2` |
| | `7 / 5`, `-7 / 5` (Variant operands) | `1`, `-1` |
| (e) float32 storage | store `0.1` in PackedFloat32Array | reads back `0.1000000015` (`0.10000000149011612`); float64 `0.1` is `0.10000000000000001` |
| | float64 `0.1 + 0.2 == 0.3` | `false` (`0.30000000000000004`) |
| | float32 `0.1f + 0.2f` stored == `0.3f` stored | `true` (`0.3000000119` both) |
| | store `16777217.0` (2^24 + 1) | reads back `16777216.0` |
| | store `0.2 * 3.0` | reads back `0.60000002384185791` (float64 `0.60000000000000009`) |
| (f) int64 -> float | `float(2**53 + 1)` | `9007199254740992.0`; `int(float(2**53 + 1))` = `9007199254740992`; round trip equal `false` |
| | `float(a) / float(1)` for a = 2^53 + 1 | `9007199254740992.0`, equal to `float(2**53)` |
| | `(2**53 + 3) / 3` | int `3002399751580331`; `float(2**53 + 3) / 3.0` = `3002399751580332.0` |
| | `float(2**60 + 1) == float(2**60)` | `true` |
| | `float(INT64_MAX)`, `int(float(INT64_MAX))` | `9223372036854775808.0`, `9223372036854775807` |
| (extra) untyped path | `7 >> 1` | `3` |
| | `-7 >> 1` | execute failed: `Invalid operands to operator >>, int and int.` |
| | `1 << 64` | `1` |
| | `7 / 0`, `7 % 0` | execute failed: `Invalid operands to operator /, int and int.` / `... %, int and int.` (no crash, no engine error line) |
| | `-7 / 2`, `-7 % 2` | `-3`, `-1` |
| | `9223372036854775807 + 1` | `-9223372036854775808` |
| | `(INT64_MIN) / -1`, `(INT64_MIN) % -1` | `-9223372036854775808`, `0` (no trap) |

Warning behaviour measured with a scratch script (not kept): a typed `int / int`
produced `WARNING: Integer division. Decimal part will be discarded.` under `-d`;
the same division with Variant-typed operands produced no warning and the same
result.

## Probe 3: GPU integer arithmetic (`gpu_integer.gd`, windowed)

Shaders are compiled from source at run time (`shader_compile_spirv_from_source`
after stripping the `#[compute]` line). SPIR-V sizes differ slightly by driver:
int32_ops 4584 (Metal) / 4588 (Vulkan) bytes, int64_ops_ext 2344 / 2348,
diffuse_int32 2652 / 2660.

### (a) 32-bit integer ops, 4096 pairs x 16 ops = 65536 comparisons

Pairs: all 256 pairs of 16 edge patterns (0, 1, 2, 3, 5, 7, 0x7FFFFFFF, 0x80000000,
0x80000001, 0xFFFFFFFF, 0xFFFFFFFE, 0xFFFFFFF9, 0x40000000, 0x12345678, 0xDEADBEEF,
0x00010000), then 3840 pairs of `RandomNumberGenerator.randi()` with seed 12345.
CPU reference: GDScript int64; unsigned view `v & 0xFFFFFFFF`, signed view
sign-extends bit 31; every result reduced to its low 32 bits before comparison;
a zero divisor is replaced by 1 on both sides; the 64-bit unsigned product is
built from 16-bit limbs; the signed high word is `(prod - (prod & 0xFFFFFFFF)) / 2^32`;
`s >> 3` reference is the floor division `(ia - posmod(ia, 8)) / 8`.

| Op | Mismatches, Metal | Mismatches, Vulkan (MoltenVK) |
| --- | --- | --- |
| u add, u sub, u mul low, u div, u mod | 0, 0, 0, 0, 0 | 0, 0, 0, 0, 0 |
| umulExtended msb, lsb | 0, 0 | 0, 0 |
| s add, s sub, s mul low, s div | 0, 0, 0, 0 | 0, 0, 0, 0 |
| s mod | **1995** (first: a = 1, b = 0x80000000: gpu 0x80000001 = -2147483647, cpu 1) | 0 |
| imulExtended msb, lsb | 0, 0 | 0, 0 |
| u >> 3, s >> 3 | 0, 0 | 0, 0 |
| Total | 1995 of 65536 | 0 of 65536 |

Signed modulo characterisation (same 4096 pairs): under Metal the GPU result
equals the floored modulo (`posmod`, sign of the divisor) in 4096 of 4096 pairs and
the truncated remainder (`%`, sign of the dividend) in 2101 of 4096; under Vulkan
it equals the truncated remainder in 4096 of 4096 and the floored modulo in 2101
of 4096; "neither" is 0 in both. (The 2101 are the pairs where both conventions
agree: same signs or zero remainder.) `INT_MIN / -1` (pair of 0x80000000 and
0xFFFFFFFF) matched the CPU value 0x80000000 under both drivers.

### (b) 64-bit integers in the shader, 1024 pairs x 4 ops = 4096 comparisons

`GL_EXT_shader_explicit_arithmetic_types_int64` compiled and ran under both drivers
(2344 / 2348 bytes of SPIR-V); the `GL_ARB_gpu_shader_int64` variant was therefore
not exercised. Pairs: all 324 pairs of 18 edge values (0, 1, -1, 2, 3, -3,
0x7FFFFFFF, -0x80000000, 0xFFFFFFFF, 2^32 + 1, 2^53 + 1, -(2^53 + 1), 2^62, -2^62,
INT64_MAX, 3 * 2^40, -2^35, 0x123456789ABCDEF; INT64_MIN excluded), then 700
seeded random values of magnitude up to 2^63 - 1 with random sign.

| Op | Mismatches, Metal | Mismatches, Vulkan |
| --- | --- | --- |
| mul (wrapping) | 0 | 0 |
| div | 0 | 0 |
| mod | **449** (first: a = 1, b = -3: gpu -2, cpu 1) | 0 |
| add | 0 | 0 |

Modulo characterisation: Metal equals floored modulo in 1024 of 1024, truncated in
575 of 1024; Vulkan equals truncated in 1024 of 1024, floored in 575 of 1024;
neither 0.

### (c) Dispatch cost, int32 diffusion kernel, 96x72, 108 workgroups of 64

100 dispatches each, 27648-byte buffers, 4 warm-up dispatches first, ping-pong
between two buffers.

| Variant | Metal, run 1 | Metal, run 2 (`-d`) | Vulkan |
| --- | --- | --- | --- |
| dispatch + submit + sync + `buffer_get_data` each | 0.356 ms | 0.328 ms | 0.375 ms |
| dispatch + submit + sync each, no readback | 0.136 ms | 0.145 ms | 0.142 ms |
| one compute list of 100 dispatches (barrier between), one submit + sync, one readback | 0.005 ms | 0.006 ms | 0.005 ms |
| `buffer_get_data` alone (27648 bytes) | 0.171 ms | 0.154 ms | 0.165 ms |

All values are per dispatch (total / 100). Bad reads: 0.

### (d) Determinism, 50 ticks of the int32 kernel

| | Metal | Vulkan | CPU (GDScript int64 wrapped to int32) |
| --- | --- | --- | --- |
| sum before | 9672065024 | 9672065024 | 9672065024 |
| sum after 50 ticks | 9672065024 | 9672065024 | 9672065024 |
| centre cell | 8509272 | 8509272 | 8509272 |
| `hash()` of bytes | 2823973229 | 2823973229 | 2823973229 |
| FNV-1a 64 of bytes | 330eed4f14fdf9c1 | 330eed4f14fdf9c1 | 330eed4f14fdf9c1 |
| cells differing from CPU | 0 of 6912 | 0 of 6912 | - |

`PackedByteArray == PackedByteArray` was true for GPU vs CPU under both drivers.

### (e) Readback cost of `buffer_get_data` (liquids design 10.3)

Date: 2026-11-11 (liquids plan Task 17), the same machine and build, macOS 27.2.1
by then. A storage buffer of each size is filled with a pattern (int32 word `i`
holds `i`) and read back whole with `buffer_get_data`, 20 timed reads after one
untimed read, each read compared with the bytes written outside the timing (bad
reads: 0 in every row). Nothing else is submitted between the reads, so a row is
the cost of the call on an idle device. Two rows beside the three sizes: a 256 KB
range read out of the 4 MB buffer (`buffer_get_data(buffer, 1_048_576, 262_144)`),
and one megabyte held as 16 buffers of 65_536 bytes, read one after another (the
row is the 16 reads together).

| Read | Metal (`-d`), mean / max ms | Vulkan (MoltenVK), mean / max ms |
| --- | --- | --- |
| 262_144 bytes (256 KB), one buffer | 0.204 / 0.213 | 0.191 / 0.303 |
| 1_048_576 bytes (1 MB), one buffer | 0.270 / 0.310 | 0.217 / 0.268 |
| 4_194_304 bytes (4 MB), one buffer | 0.490 / 0.679 | 0.278 / 0.472 |
| 262_144 bytes at offset 1_048_576 of the 4 MB buffer | 0.265 / 0.291 | 0.167 / 0.257 |
| 1_048_576 bytes as 16 buffers of 65_536, the 16 reads together | 2.356 / 2.841 | 2.209 / 2.765 |

```
GATE readback of 1048576 bytes within 1.0 ms (mean): PASS (mean 0.270 ms, max 0.310 ms)   (Metal)
GATE readback of 1048576 bytes within 1.0 ms (mean): PASS (mean 0.217 ms, max 0.268 ms)   (Vulkan)
```

The load average (1, 5 and 15 minutes) was 2.21 14.30 14.48 at both runs: the
machine had been busy over the quarter of an hour before (another job's headless
Godot runs, a load of 20 to 30 at its peak) and was quiet for the two runs, no
other Godot process using a core. Two runs before them, at a load of 3.8 (Metal)
and 4.6 (Vulkan) with that job holding about one of the 18 cores, read 0.188 /
0.239, 0.258 / 0.314, 0.555 / 0.786, 0.267 / 0.283 and 2.480 / 2.629 on Metal and
0.177 / 0.239, 0.208 / 0.290, 0.279 / 0.507, 0.162 / 0.213 and 2.643 / 2.770 on
Vulkan; two runs thirteen minutes after them, at 1.56 2.21 6.51, read 0.219 /
0.233, 0.288 / 0.339, 0.487 / 0.666, 0.268 / 0.283 and 2.373 / 2.882 on Metal and
0.194 / 0.213, 0.221 / 0.248, 0.235 / 0.408, 0.151 / 0.232 and 2.215 / 2.498 on
Vulkan. The rows agree to within a fifth across the three pairs of runs and are
not to be leaned on more closely than that.

What the rows say. The 1 MB read is about a quarter of a millisecond, a quarter
of the bound of design 10.3, so the bytes of the tick's readback call for no
fallback (fewer merge fields per tick). The cost is in the call, not in the
bytes: a read costs about 0.15 ms whatever it reads (2.356 ms / 16 = 0.147 ms
for 64 KB on Metal, 0.138 ms on Vulkan; 0.154 to 0.171 ms for 27 KB in section
(c)) and 0.07 to 0.09 ms more per megabyte on Metal ((0.490 - 0.270) / 3 MB and
(0.270 - 0.204) / 0.75 MB), about 0.02 ms on Vulkan; a megabyte in sixteen
buffers costs 8.7 times (Metal) and 10.2 times (Vulkan) the megabyte in one,
8.2 to 12.7 times across the three pairs of runs. A tick's readback of one
`buffer_get_data` per field (design 7.2: the merge's slot arrays, the velocity
field, the escaped sums, the spigot sums and the flag, some fifteen buffers)
would cost about 2.2 ms, above the 2 ms G6 allows the readback and the merge
together, where the same fields in one buffer of a megabyte cost about 0.3 ms:
the per-tick readback is best packed into one buffer by its last GPU stage
(liquids plan Task 21). A range of a large buffer does not read for the price
of a buffer of the range's size on Metal: 256 KB out of the 4 MB buffer cost
0.265 ms where a whole 256 KB buffer cost 0.204 ms, 22 to 42 percent dearer
across the three pairs of runs and about the price of the whole 1 MB read; on
Vulkan the range was the cheaper in all three (0.167 ms against 0.191 ms). It
is still about half the 4 MB read on Metal, so the particle buffer is read by
its live count and not whole.

## Probe 4: the liquids' 64-by-32 routine (gpu_liquid_math.gd, windowed)

Date: 2026-11-02 (liquids plan Task 2), the same machine and build, macOS 27.2.0
by then. The routines of `src/shaders/liquids/liquid_math.glslinc` (liquids design
B6: the restoring 64-by-32 division `udiv64_32` and `umod64_32`, `mul_div_u`,
`div_oriented`, `mul_div_oriented`, `add64`, `mul64`), spliced into a driver
kernel held in the script in place of its `#include "liquid_math.glslinc"` line and
compiled from source as probe 3 does (the file was `liquid_math.glsl`, and the
line named it so, when the runs of this section were made; see the note at the
section's end); one dispatch of 9261 rows (145 workgroups
of 64), the row's op choosing the routine, every produced word compared with the
GDScript twin `LiquidMath` (`src/liquids/liquid_math.gd`). SPIR-V 11040 bytes
(Metal) / 11032 (Vulkan). The hashed rows are drawn by `FixedMath.hash32`.

| Section | Rows | Words | Metal | Vulkan |
| --- | --- | --- | --- | --- |
| (a) the edge set of `test_liquid_math.gd` (the plan's ten rows and the three `inv_rho` quotients of design B4) through `udiv64_32` and `umod64_32` | 13 | 26 | 26 equal | 26 equal |
| (b) 4096 hashed pairs, `hi` reduced below `d` so the quotient fits, through both | 4096 | 8192 | 8192 equal | 8192 equal |
| (c) `mul_div_u` on 1024 hashed triples with the quotient under 2^32 and the full-range row (2^32 - 1)^2 / (2^32 - 1) | 1025 | 1025 | 1025 equal | 1025 equal |
| (d) `div_oriented` and `mul_div_oriented`: the mirror rows, the extremes of the signed word (-2^31 among them) and 1024 hashed signed rows each | 2065 | 2065 | 2065 equal | 2065 equal |
| (e) `mul64`: the pinned products, the extremes and 1024 hashed signed pairs | 1032 | 2064 | 2064 equal | 2064 equal |
| (f) `add64`: the pinned carry rows and 1024 hashed terms with signed high words, 396 of them a negative term with a low-word carry (plan Review Focus 5) | 1030 | 2060 | 2060 equal | 2060 equal |
| (h) `div_oriented64` (added 2026-11-02, Task 3, ruling R8): 13 pinned two-word rows and 1024 hashed numerators of both signs, 508 negative, 4 of them with a zero low word (the negation without a borrow) | 1037 | 1037 | 1037 equal | 1037 equal |

```
RESULT liquid_math: 15432 of 15432 equal | driver metal
RESULT liquid_math: 15432 of 15432 equal | driver vulkan
```

Both runs under `-d` printed no WARNING and no SCRIPT ERROR line and exited 0.

Section (h) (liquids plan Task 3, 2026-11-02, ruling R8): `div_oriented64`, the
two-word oriented division the normalise stage divides a face accumulator by its
weight sum with (the sign from the high word, the magnitude by negation across
the words with the borrow a non-zero low word costs, `udiv64_32` on it, the sign
restored), against the twin's native law on the joined value
(`LiquidMath.div_oriented_i64` after `to_i64`). The pinned rows: the normalise
face at B3's bound (320, 0) over 2_097_152 = 655_360 and its mirror; the
floor-by-orientation pair (320, 2_097_151) and (-321, 0xFFE00001) = ±655_360;
the borrow-free negations (-1, 0) over 2 and 3 and (-5, 0) over 11; the
quotient's extremes (0, 0xFFFFFFFF) / 2, (1, 0xFFFFFFFF) / 4, (0x3FFFFFFF, 1) /
0x7FFFFFFF = 2^31 - 1 and its negative; 0 / 1 and -1 / 1. The hashed rows (seed
23): |hi| under 2^29, the divisor at least 2 (|hi| + 1), so the quotient fits a
signed word. The dispatch is now 10298 rows in 7 sections (161 workgroups of
64), SPIR-V 12488 bytes (Metal) / 12480 (Vulkan); the whole probe, the six
sections of Task 2 re-run unchanged and (h):

```
RESULT liquid_math: 16469 of 16469 equal | driver metal
RESULT liquid_math: 16469 of 16469 equal | driver vulkan
```

Both runs under `-d` printed no WARNING and no SCRIPT ERROR line and exited 0.

The include's name (2026-11-11, liquids plan Task 17's fix round 1). The
routines' file was `src/shaders/liquids/liquid_math.glsl` when the runs above
were made. Godot imports every `.glsl` of a project as a shader file, and this
one, an include that holds no stage, failed that import with an engine ERROR on
every fresh import (`Text was found that does not belong to a valid section`).
It is now `liquid_math.glslinc`, an extension no importer claims, its text
unchanged but for its header comment; the probe's kernel names it so. The probe
was run again under the new name on Metal with `-d` (macOS 27.2.1): the same
10298 rows, the same 12488 bytes of SPIR-V, no WARNING and no SCRIPT ERROR:

```
RESULT liquid_math: 16469 of 16469 equal | driver metal
```

It was not run again on Vulkan: the text the driver compiles is the same.

Sections (i) and (j) (2026-11-11, liquids plan Task 18's fix round 1): `shr64`,
the low word of a two-word value shifted right by 1 to 31, and `mul_shr`, the
product of two unsigned words shifted the same way. Three stages held a copy of
the first and two of the second; both are in `liquid_math.glslinc` now, with
twins in `LiquidMath` that take the words' road and assert the range (the high
word under 2^s), where the twin's stages shift a value they hold in one int. The
rows are those of `liquid_math_shr64_mul_shr` in `test_liquid_math.gd`. (i): 8
pinned rows (the weight product of 2^32 shifted by 16, the mass sums of
`normalise_mass_exact_sum_range`, (2^63 - 1) >> 31 = 2^32 - 1, 2^32 >> 1, a
small value, a low word of 0xFFFFFFFF, the density correction's product) and
1024 hashed rows (seed 29: the shift 1 to 31, the high word under 2^s). (j): 6
pinned rows (the bilinear weights 65_536, 16_384 and 16_267, the density
correction of a cell whose fill is the largest word, (2^32 - 1) (2^31 - 1) >> 31
= 2^32 - 3, a product of 0) and 1024 hashed rows (seed 31: the factors under
2^31, the shift from the bits of the product's high word up to 31). The dispatch
is now 12360 rows in 9 sections (194 workgroups of 64), SPIR-V 13808 bytes
(Metal) / 13800 (Vulkan); the whole probe, the seven sections above re-run
unchanged, (i) 1032 of 1032 words and (j) 1030 of 1030 on both drivers (macOS
27.2.1):

```
RESULT liquid_math: 18531 of 18531 equal | driver metal
RESULT liquid_math: 18531 of 18531 equal | driver vulkan
```

Both runs under `-d` printed no WARNING and no ERROR line and exited 0.

Sections (g), (k) and (l) (2026-11-11, liquids plan Task 20): the spigot's
routines. (g) `hash32`, `FixedMath.hash32` (the one random source, SplitMix64
over 64-bit words) on values held as two words each, with its two parts:
`umul64_low`, the low 64 bits of a product of two 64-bit words (the wrapping
multiply), on 7 pinned products (the golden gamma times 3 among them) and 1024
hashed pairs of words (seed 47); `hash_fold`, one fold, on the folds of 0 and
of 1 from 0, which are SplitMix64's published first outputs for those seeds
(0xE220A8397B1DCDAF and 0x910A2DEC89025CC1), and 1024 hashed folds (seed 53);
and `hash32` on the two golden values of `fixed_math_hash32_golden`, the ten
mixed draws of `fixed_math_hash32` and the 1024 rows of four full 64-bit values
of `liquid_math_hash32_matches_fixed_math` (seed 37), its word compared with
`FixedMath.hash32` itself on the joined values. (k) `thermal_mass_fine` and
`ambient_energy_of`, the cell world's fine thermal mass and ambient energy on
the substance table's quanta: the 15 rows by hand of
`liquid_math_ambient_energy_matches_cell_world` (water, air, mercury, steam,
three massless rows and the range row at a density-capacity product of
4_398_041_268_225, just under 2^42, where a full cell's fine mass is above
2^31) and the fixture's nine substances at 263 amounts each, both routines.
(l) `carry_of`, the carry of a two-word sum kept by atomic adds (`liq_p2g`'s
own until this task; stage 15 keeps the escaped energy the same way), on 8
rows by hand and 1024 hashed pairs (seed 43). The driver kernel gained four
input words a row for `hash32`'s eight. The dispatch is now 21247 rows in 12
sections (332 workgroups of 64), SPIR-V 25080 bytes (Metal) / 25056 (Vulkan);
the whole probe, the nine sections above re-run unchanged, (g) 5148 of 5148
words, (k) 4764 of 4764 and (l) 1032 of 1032 on both drivers (macOS 27.2.1):

```
RESULT liquid_math: 29475 of 29475 equal | driver metal
RESULT liquid_math: 29475 of 29475 equal | driver vulkan
```

Both runs under `-d` printed no WARNING and no ERROR line and exited 0.

Sections (m), (n) and (o) (2026-12-23, the settling plan's Task 19): the
settle stage's routines, in the include since that task (their twins since its
Task 18). (m) `less64`, the compare of two two-word signed values, on the 16
rows by hand of `liquid_math_less64_sub64` (the ends of two words, equal
values, high words that decide, low words compared unsigned) and its 1024
drawn pairs (seed 47; a in four drawn with b's high word, one in sixteen b
itself); (n) `sub64`, their difference, on that test's 10 rows by hand and the
same 1024 pairs; (o) `mul64_32`, a two-word value by a signed word, on the 16
rows by hand of `liquid_math_mul64_32_edges` (the most negative word, the ends
of two words, the stage's own figures) and its 1024 drawn rows (seed 53). The
dispatch is now 24361 rows in 15 sections (381 workgroups of 64), SPIR-V 29500
bytes (Metal) / 29476 (Vulkan); the twelve sections above re-run unchanged,
(m) 1040 of 1040 words, (n) 2068 of 2068 and (o) 2080 of 2080 on both drivers
(logs `tests/perf/liquids/settling/logs/device/exact_probe_metal_task19.log`
and `exact_probe_vulkan_task19.log`):

```
RESULT liquid_math: 34663 of 34663 equal | driver metal
RESULT liquid_math: 34663 of 34663 equal | driver vulkan
```

Both runs went through `tests/godot_safe.sh` under `-d`, printed no WARNING
and no ERROR line, and the wrapper reported no script error (exit status 0).

## Probe 5: a value formed from a buffer read, used behind a store (`gpu_reread_forms.gd`, windowed)

Date: 2026-11-16 (the liquids plan's safety item, part 3, fix rounds 1 and 1b;
rulings R162 and R165), the same machine and build, macOS 27.2.1. The 24 forms are
the ones that item's source review put on a device on 2026-11-15; its rows were
the rows below.

What it measures. A liquid stage is integer GLSL that must equal its GDScript twin
word for word on both drivers. Plan Task 21b found a stage that was right GLSL,
right on Metal and wrong on Vulkan: it read an amount from a buffer into a local,
called a function that stored to that word, and used the local behind the call; on
Vulkan the local read what the store had left. The stages' rule since, as ruling
R165 words it to the rows below:

- **Subject**: a value formed from a buffer read, directly, by an expression or
  through a function that stores nothing, that the source assigns once. Outside
  the rule: a local assigned more than once (a running sum, a counter, a value
  assigned on several paths: a variable in every translation, F16), a parameter
  passed by value (F07), the result of a function that itself stores (F15).
- **Rule**: such a value is not used behind a store to its word.
- **Exception**, only where no order of statements removes the use: one of the
  value's uses stands, in the text, behind a plain store of the function's own
  text to that buffer (the path then keeps the value for every use, a loop's next
  turn among them: F04, F19, F20, F26); named in the stage's header with the
  parity row that holds it.
- **Never an exception**: a value none of whose uses stands behind such a store in
  the text (F05); a store through a call (F01, F02, F02b, F08, F10, F12); a store
  by an atomic (F06).

This probe measures the rule's ground: what a driver path makes of each form of
such a use. Each form is a compute shader of one invocation over buffers of eight
words (`a` and `b` declared `restrict`, `c` not; `a` starts as 5, 9, 8, 0...),
compiled from its text by `LiquidShaders.compile_stage` as a stage is, dispatched
once and read back; what its source says `b` holds is worked by hand in the
script. No form holds a float and no loop runs more than two turns.

Two sets. **LEAN**, 16 forms the stages lean on: each must equal its source on
every driver, the probe's GATE line reads FAIL and its exit code is 1 when one
does not. **NEVER**, 8 forms no stage may hold: reported as equal or differing,
never a failure.

| Run | Command (from the project's directory) | Forms that differ from their source | GATE |
| --- | --- | --- | --- |
| Metal | `godot --path . -d --script tests/perf/exact_arith/gpu_reread_forms.gd` | 0 of 24 | PASS, 16 of 16 |
| Vulkan (MoltenVK) | `godot --path . -d --rendering-driver vulkan --script tests/perf/exact_arith/gpu_reread_forms.gd` | 8 of 24: F01, F02, F02b, F05, F06, F08, F10, F12, the whole NEVER set | PASS, 16 of 16 |
| Vulkan, the engine's step off | `godot --path . -d --rendering-driver vulkan --generate-spirv-debug-info --script tests/perf/exact_arith/gpu_reread_forms.gd` | 0 of 24 | PASS, 16 of 16 |

Each run printed no WARNING and no ERROR line and exited 0.

The rows. "By the source" is what `b` holds from its first word on; 7 is what a
store through `put` leaves in `a[0]`, so a 7 where the source says 5 is the word
read again behind the store. `put(v)` stores `a[0] = v`, `put1(v)` stores
`a[1] = v`, `get()` returns `a[0]`, `amount_of(p)` returns `a[p]`, `take()` stores
`b[3] = 1` and returns `a[0]`, `putc` and `getc` are `put` and `get` on `c`, and
`use(v)` is `put(7); b[0] = v;`.

| Form | Set | main's body | By the source | Metal | Vulkan | Vulkan, step off |
| --- | --- | --- | --- | --- | --- | --- |
| F01 | NEVER | `int x = a[0]; put(7); b[0] = x;` | 5 | = | **7** | = |
| F02 | NEVER | `int x = get(); put(7); b[0] = x;` | 5 | = | **7** | = |
| F02b | NEVER | `int x = amount_of(0); put(7); b[0] = x;` | 5 | = | **7** | = |
| F03 | LEAN | `int x = get(); put(7); b[0] = x; b[1] = x;` | 5, 5 | = | = | = |
| F04 | LEAN | `int x = a[0]; a[0] = 7; b[0] = x;` | 5 | = | = | = |
| F05 | NEVER | `int x = a[0]; for (int n = 0; n < 2; n++) { b[n] = x; a[0] = 7; }` | 5, 5 | = | **5, 7** | = |
| F06 | NEVER | `int x = a[0]; atomicAdd(a[0], 2); b[0] = x;` | 5 | = | **7** | = |
| F07 | LEAN | `use(a[0]);` | 5 | = | = | = |
| F08 | NEVER | `int x = a[0] + 1; put(7); b[0] = x;` | 6 | = | **8** | = |
| F09 | LEAN | `int x = a[0] + 1; put(7); b[0] = x; b[1] = x;` | 6, 6 | = | = | = |
| F10 | NEVER | `int x = a[0]; put(7); b[0] = x; b[1] = x;` | 5, 5 | = | **7, 7** | = |
| F11 | LEAN | `int x = a[0] + 1; for (int n = 0; n < 2; n++) { b[n] = x; put(7); }` | 6, 6 | = | = | = |
| F12 | NEVER | `int x = a[0]; for (int n = 0; n < 2; n++) { b[n] = x; put(7); }` | 5, 5 | = | **5, 7** | = |
| F13 | LEAN | `int x = get(); a[0] = 7; b[0] = x;` | 5 | = | = | = |
| F14 | LEAN | `int x = get(); for (int n = 0; n < 2; n++) { b[n] = x; put(7); }` | 5, 5 | = | = | = |
| F15 | LEAN | `int x = take(); put(7); b[0] = x;` | 5 (and `b[3]` = 1) | = | = | = |
| F16 | LEAN | `int x = a[0]; x += 0; put(7); b[0] = x;` | 5 | = | = | = |
| F17 | LEAN | `int x = a[0]; put1(7); b[0] = x;` | 5 | = | = | = |
| F19 | LEAN | `int largest = a[0]; a[0] = a[1]; a[1] = largest; b[0] = a[0]; b[1] = a[1];` | 9, 5 | = | = | = |
| F20 | LEAN | `int value = a[0]; int at = 0; for (int n = 1; n < 3; n++) { if (a[n] <= value) { break; } a[at] = a[n]; at = n; } a[at] = value; b[0] = a[0]; b[1] = a[1]; b[2] = a[2];` | 9, 8, 5 | = | = | = |
| F23 | LEAN | `int x = c[0]; putc(7); b[0] = x;` (`c` is not `restrict`) | 5 | = | = | = |
| F24 | LEAN | `int x = getc(); putc(7); b[0] = x;` (`c` is not `restrict`) | 5 | = | = | = |
| F26 | LEAN | `int x = a[0]; a[1] = 3; put(7); b[0] = x;` | 5 | = | = | = |
| F27 | LEAN | `int first = a[0]; for (int n = 0; n < 2; n++) { put1(first + n); } a[0] = first + 2; b[0] = a[0]; b[1] = a[1];` | 7, 6 | = | = | = |

What the Vulkan path of this machine does with a value that the source assigns
once from a buffer read, as the rows show it:

- **Evaluated where it is used**, unless the third list keeps it: a bare read,
  however often it is used (F01, F10) and at any loop depth (F12, F05), behind an
  atomic too (F06); an expression over reads (F08), or the result of a function
  that stores nothing (F02, F02b), used once at the depth where it was formed.
- **Not seen as a store**: a store in a called function to a `restrict` buffer
  (F01, F02, F02b, F08, F10, F12; without `restrict` the call is taken for a
  store, F23 and F24); an atomic of the function's own text (F06); a plain store
  of the function's own text behind which, in the text, none of the value's uses
  stands, so that a loop's next turn reads the word it left (F05).
- **Kept**: a value one of whose uses stands, in the text, behind a plain store of
  the function's own text to its buffer, whichever word of the buffer that store
  names (F04, F13, F19, F26), and then for every use, a loop's next turn among
  them: F20 is the sort's walk, where the entry's last use stands behind the
  walk's store in the text, and the walk's test, which stands before that store in
  the text and runs behind it from the second turn on, reads the kept entry (the
  form's three words come out as its source's only so). Kept as well, and no
  ground of the rule: an expression or a function's result used twice (F09, F03),
  or formed before a loop and used in it (F11, F14).
- **Outside the rule, and kept by what they are in the source**: a local assigned
  more than once (F16); a parameter by value (F07); the result of a function that
  itself stores (F15).

What each row means for a stage's text:

- F01, F10, F12: a local read from a buffer is not named behind a call that
  stores to its word, once or often, in a loop or out of one. Use it before the
  call, or read the word again behind the call and say so.
- F02, F02b: a function that reads the word is no shelter: its result named once
  behind the call is the call made there.
- F08: nor is arithmetic over the read.
- F05: a value none of whose uses stands behind the loop's own store in the text
  is not kept by that store: the next turn reads the word it left. Read the word
  in the turn, before the turn's store.
- F06: an atomic counts as a store for the rule and keeps nothing.
- F03, F09, F11, F14: values of the rule's subject that this path keeps because of
  how often or where they are named. The rule does not except them, and the stages
  hold their shapes only with a store to another word or another buffer between
  (`liq_spigot`'s energy is F14's shape, a solute's share F03's), which is right
  by word whatever a path keeps; the gate holds them so that a change of the path
  is seen before a stage comes to lean on one for its own word.
- F07, F16, F15: outside the rule by its subject: a parameter by value, a local
  assigned more than once and the result of a function that itself stores are kept
  by what they are in the source. What a stage carries across a store, it carries
  in one of the first two (the merge's count and least amount, a running sum, a
  counter, `liq_advect`'s six).
- F17, F27: a store, through a call too, to another word of the buffer changes
  nothing a read again would read: the stages are read by word (`liq_spigot`'s
  order is F27).
- F04, F19, F20, F26: the rule's one exception, `liq_cell_sort`'s two values (an
  exchange in place keeps an entry while its word is overwritten): each has a use
  that stands, in the text, behind a plain store of its function's own text to the
  buffer, and the path then keeps it for every use, the walk's test at the next
  turn among them (F20). They are right on this path by these four rows and by no
  other reason.
- F23, F24: no stage declares a buffer without `restrict`; the rows say what the
  qualifier changes, and that dropping it is no cure the rule allows.

Where the wrong step is. The engine's Vulkan driver optimizes a module before it
creates a shader of it, unless the container holds debug info, which is what
`--generate-spirv-debug-info` sets (the engine's source at its tag `4.6.2-stable`,
`drivers/vulkan/rendering_device_driver_vulkan.cpp`: `RESPV_ENABLED`, and
`respv::Optimizer::run` at a shader's creation; `thirdparty/re-spirv`'s "single
store load elimination": a variable stored to once has its loads replaced by the
value stored; the Metal driver names no such step). Measured on 2026-11-15 from
MoltenVK's own dump of what it was handed: over the 28 liquid stages the modules
as compiled hold 2004 function variables and the modules as received 1487, one
store less for each variable less. So a local assigned once reaches the
translator as the load itself. That module is right by SPIR-V's own reading: the
load is executed where it stands, whatever is stored behind it. The translator
under the driver here (MoltenVK's, to Metal's shading language) then writes the
load out where it is used, and keeps it in a temporary only where it sees a store
between. So the wrong step is the translator's, and the third run says the same
from the other side: with the engine's step off every local is a declared local
and every form equals its source. A driver that takes the module as it is should
compute every form as its source says. That last sentence is by reading: no
native Vulkan driver ran this probe.

No parity of record is run with `--generate-spirv-debug-info`. A windowed run on
Vulkan with the switch passes every form of the NEVER set, and so every stage
that held one: the liquids' windowed runner is run on Vulkan without it, first,
and then on Metal, at every change of a stage's text.

## Commands run

```
godot --headless --import --path .
godot --path . --headless -d --script tests/perf/exact_arith/cpu_overflow.gd
godot --path . --headless -d --script tests/perf/exact_arith/cpu_throughput.gd
godot --path . --headless --script tests/perf/exact_arith/cpu_throughput.gd
godot --path . -d --script tests/perf/exact_arith/gpu_integer.gd
godot --path . --rendering-driver vulkan --script tests/perf/exact_arith/gpu_integer.gd
godot --path . -d --script tests/perf/exact_arith/gpu_liquid_math.gd
godot --path . -d --rendering-driver vulkan --script tests/perf/exact_arith/gpu_liquid_math.gd
godot --path . -d --script tests/perf/exact_arith/gpu_reread_forms.gd
godot --path . -d --rendering-driver vulkan --script tests/perf/exact_arith/gpu_reread_forms.gd
godot --path . -d --rendering-driver vulkan --generate-spirv-debug-info --script tests/perf/exact_arith/gpu_reread_forms.gd
```

Run from `/Users/zholobov/src/gd-alchemy-proto`. The `-d` runs are the
warning-cleanliness runs; the plain `cpu_throughput.gd` run is the timing of
record. The GPU probes open a window and quit themselves (exit 0); the two
`gpu_liquid_math.gd` lines are probe 4's, run on 2026-11-02. The two
`gpu_integer.gd` lines were run again on 2026-11-11 for section (e) of probe 3
(sections (a) to (d) repeated their results: 1995 and 449 modulo mismatches on
Metal, none on Vulkan, the determinism hashes equal); the `-d` run printed no
WARNING and no SCRIPT ERROR line. The first `gpu_liquid_math.gd` line was run
again the same day after the include's rename, and both again for sections
(i) and (j), then for (g), (k) and (l), and then, through `tests/godot_safe.sh`, for
(m), (n) and (o) (probe 4's last paragraphs). The three
`gpu_reread_forms.gd` lines are probe 5's, run on 2026-11-16; run headless the
script prints one SKIP line and exits 0.

## Facts established

Each line is one measurement on this machine (Apple M5 Max, macOS 27.0.1) with
this build (Godot 4.6.2.stable.official editor binary, a debug build).

1. GDScript `int` is 64-bit and typed add, subtract and multiply wrap modulo 2^64: INT64_MAX + 1 = INT64_MIN, 2^62 * 4 = 0, INT64_MAX * INT64_MAX = 1.
2. `absi(INT64_MIN)` and `-INT64_MIN` both return INT64_MIN.
3. PackedInt32Array keeps the low 32 bits of a stored int64 (2^40 + 5 -> 5, -2^31 - 1 -> 2^31 - 1, 2^31 -> -2^31, 2^63 - 1 -> -2), on append and on index assignment; PackedByteArray keeps the low 8 bits (300 -> 44).
4. Integer division truncates toward zero and `%` takes the sign of the dividend (-7 / 2 = -3, -7 % 2 = -1, 7 / -2 = -3, 7 % -2 = 1); `posmod` takes the sign of the divisor (posmod(-7, 2) = 1, posmod(7, -2) = -1).
5. Typed `int / int` emits the INTEGER_DIVISION warning; the same division with Variant-typed operands gives the same result and no warning; typed `%` gives no warning.
6. Typed `>>` on a negative operand is an arithmetic shift (-7 >> 1 = -4, -1 >> 63 = -1), so `(diff * 52429) >> 18` is not antisymmetric: 7 -> 1 but -7 -> -2; truncating `/ 5` is antisymmetric: 7 -> 1, -7 -> -1.
7. The untyped operator path (`Expression`, `Variant::evaluate`) in this debug build refuses `-7 >> 1` ("Invalid operands to operator >>") while the typed path returns -4; the two paths agree on `/`, `%`, `+` and non-negative shifts.
8. Shift counts outside 0..63 are taken modulo 64 on both paths: 1 << 64 = 1, 1 << 65 = 2, 1 << -1 = INT64_MIN, -1 >> 64 = -1.
9. Untyped division or modulo by zero reports a failed evaluation and no crash; INT64_MIN / -1 returns INT64_MIN and INT64_MIN % -1 returns 0 with no trap.
10. float32 storage rounds: 0.1 -> 0.10000000149011612, 2^24 + 1 -> 16777216, 0.2 * 3.0 -> 0.60000002384185791; float64 0.1 + 0.2 == 0.3 is false.
11. int64 -> float loses integers above 2^53: float(2^53 + 1) = 2^53 (round trip fails), (2^53 + 3) / 3 is 3002399751580331 in int and 3002399751580332.0 in float, float(2^60 + 1) == float(2^60); int(float(INT64_MAX)) = INT64_MAX.
12. Probe 1 plain medians: A float32 multiply 1.153 ms/tick, B int64 division 1.339 ms/tick (1.16x A), C int64 multiply-shift 1.207 ms/tick (1.05x A); the `-d` runs are 3-4 % slower (1.193 / 1.388 / 1.262).
13. Over 200 ticks the int64 division variant conserved the sum exactly (drift 0); float32 drifted by -3.48e-4 of 9224 (-3.8e-8 relative); the multiply-shift variant lost 1990809 units of 2^-20 (-2.1e-4 relative); each variant's drift was identical in all 3 runs.
14. After 200 ticks float32 differs from the int64 division state by at most 28 units of 2^-20 (6385 of 6912 cells differ); the shift state differs from it by at most 428 units (all cells).
15. One operation per loop iteration over an 8.2 ns baseline costs: typed int multiply + shift +3.7 ns, int division with a Variant divisor +10.0 ns, typed float multiply +2.1 ns, typed float division +5.0 ns.
16. `RenderingServer.create_local_rendering_device()` returned a device under the default driver (Metal 4.0) and under `--rendering-driver vulkan` (Vulkan 1.2.283 / MoltenVK) on the same GPU.
17. 32-bit GPU add, subtract, multiply (low word), unsigned divide and modulo, signed divide (including INT_MIN / -1 = 0x80000000), umulExtended, imulExtended, logical and arithmetic shifts matched the GDScript int64 reference in all 4096 pairs under both drivers.
18. Signed GPU modulo with operands of different sign is floored (sign of the divisor, equal to `posmod`) under Metal in 4096 of 4096 pairs and truncated (sign of the dividend, equal to `%`) under Vulkan in 4096 of 4096 pairs, from the same GLSL on the same GPU; this is the case GLSL leaves undefined.
19. A compute shader with `GL_EXT_shader_explicit_arithmetic_types_int64` compiled and ran under both drivers; int64 multiply (wrapping), divide and add matched GDScript int64 in 1024 of 1024 pairs including magnitudes above 2^32 and 2^53; int64 modulo shows the same driver-dependent sign convention as fact 18.
20. Dispatching the 96x72 int32 kernel with a submit, sync and readback every tick costs 0.33-0.38 ms per tick; without the readback 0.14 ms; 100 dispatches in one compute list with one sync and one readback cost 0.005-0.006 ms per dispatch; a 27648-byte `buffer_get_data` alone costs 0.15-0.17 ms.
21. 50 ticks of the int32 diffusion kernel produced byte-identical buffers on Metal, on Vulkan/MoltenVK and in GDScript (FNV-1a 64 330eed4f14fdf9c1, `hash()` 2823973229), with the sum exactly conserved.
22. `RenderingServer.get_video_adapter_driver_info()` is not a method in 4.6.2; `OS.get_video_adapter_driver_info()` returns an empty array on macOS.
23. (Probe 4, 2026-11-02.) The liquids' shared integer routines of `liquid_math.glslinc` (then `liquid_math.glsl`) (the 32-round restoring 64-by-32 division, the two-word multiply-then-divide, the oriented divisions, the two-word add with its carry test, and `imulExtended` as `mul64`) matched their GDScript twin `LiquidMath` word for word in 15432 of 15432 comparisons under both Metal and Vulkan/MoltenVK, the carry across words with a negative term included (396 rows).
24. (Probe 4, section (h), 2026-11-02, liquids plan Task 3.) `div_oriented64`, the two-word oriented division (the negation across the words with its borrow, then `udiv64_32`, the sign restored), matched the twin's native 64-bit law (`div_oriented_i64` on the joined value) in 1037 of 1037 words under both drivers, 508 negative numerators among the rows and the borrow-free negation (a zero low word) among them; the whole probe 16469 of 16469.
25. (Probe 3, section (e), 2026-11-11, liquids plan Task 17; macOS 27.2.1, the machine at a load average of 2.) `buffer_get_data` of a whole storage buffer on an idle local device costs, mean of 20 reads, 0.20 ms at 256 KB, 0.27 ms at 1 MB and 0.49 ms at 4 MB on Metal (max 0.21, 0.31 and 0.68) and 0.19, 0.22 and 0.28 ms on Vulkan/MoltenVK (max 0.30, 0.27 and 0.47); a 256 KB range of the 4 MB buffer reads in 0.27 ms (Metal) and 0.17 ms (Vulkan); every read returned the bytes written.
26. (The same section.) The cost of a read is mostly the call: one megabyte read as 16 buffers of 64 KB costs 2.36 ms on Metal and 2.21 ms on Vulkan for the 16 reads, 0.147 and 0.138 ms a read, 8.7 and 10.2 times the megabyte read as one buffer (8.2 to 12.7 times across the three pairs of runs).
27. (Probe 4, sections (g), (k) and (l), 2026-11-11, liquids plan Task 20.) `hash32`, SplitMix64 as two-word arithmetic with `umulExtended` (a 64-bit add with its carry, logical shifts across the words, the multiply modulo 2^64), gave `FixedMath.hash32`'s word in 1034 of 1034 rows of four 64-bit values under both drivers, its parts `umul64_low` and `hash_fold` their twins' words in 4114 of 4114; `thermal_mass_fine` and `ambient_energy_of` matched their twins in 4764 of 4764 words, a full cell's fine mass above 2^31 among them, and `carry_of` in 1032 of 1032; the whole probe 29475 of 29475.
28. (Probe 5, 2026-11-16, the liquids plan's safety item, part 3; macOS 27.2.1.) Of 24 forms of a value formed from a buffer read and used behind a store, each a one-invocation compute shader compiled from text, all 24 computed what their GLSL source says on Metal; on Vulkan/MoltenVK 8 did not (F01, F02, F02b, F05, F06, F08, F10, F12: the use read what the store had left) and 16 did; on Vulkan with `--generate-spirv-debug-info` all 24 did.
29. (The same probe.) On the Vulkan path a value that the source assigns once from a buffer read is evaluated where it is used, behind the store, unless fact 31's first clause keeps it, when it is a bare read (used once or twice, in a loop or out of one), or an expression over a read or the result of a function that stores nothing, used once at the depth where it was formed.
30. (The same probe.) The path does not take for a store: a store in a called function to a buffer declared `restrict` (to one that is not `restrict`, it does), an atomic of the function's own text, or a plain store of the function's own text behind which, in the text, none of the value's uses stands (a loop's next turn then reads the word that store left).
31. (The same probe.) The path keeps: a value one of whose uses stands, in the text, behind a plain store of the function's own text to its buffer, whichever word of the buffer the store names, and then for every use, a loop's next turn among them; an expression or a function's result used twice, or formed before a loop and used in it; a parameter by value; a local assigned more than once; the result of a function that itself stores.
32. (The same probe.) The engine hands a `--script` none of its own switches: `OS.get_cmdline_args()` held `--script` and the script's path alone in runs started with `--path`, `-d`, `--rendering-driver` and `--generate-spirv-debug-info`; the probe reads whether the last was given from the system's record of its command line (`ps`).
33. (Probe 4, sections (m), (n) and (o), 2026-12-23, the settling plan's Task 19.) `less64` (the high words compared signed, the low words unsigned), `sub64` (the low words' wrapping difference with its borrow) and `mul64_32` (the magnitudes by negation across the words, `umulExtended` on the low word, the wrapping product of the high word, the sign restored) gave LiquidMath's words in 1040 of 1040, 2068 of 2068 and 2080 of 2080 words on both drivers, the rows by hand and 1024 drawn rows of each of the two unit tests that hold the twins, the most negative word and the ends of two words among them.

## Not measured (stated for scope only)

- Release export templates (non-debug builds) were not run; the untyped-path
  checks in facts 7 and 9 are compiled under `DEBUG_ENABLED` in the engine source
  and may be absent there.
- x86-64 behaviour for `1 << 64`, INT64_MIN / -1 and `int(float(INT64_MAX))`
  was not measured; facts 8, 9 and 11 are arm64 results.
- The `GL_ARB_gpu_shader_int64` shader file exists but was not exercised because
  the EXT form compiled.
- Probe 5 on a native Vulkan driver (Windows, Linux): no such machine ran it.
  By reading, a driver that takes the module as the engine hands it computes
  every form as its source says; the 8 forms that differ here differ by the
  translator MoltenVK puts under the engine's Vulkan driver on macOS.
- Probe 5 on another engine or MoltenVK version: its rows are this build's
  (facts 28 to 31), which is why the probe is kept to be run again.
