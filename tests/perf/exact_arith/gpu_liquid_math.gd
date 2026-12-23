extends SceneTree
## Exact-arithmetic probe 4: the liquids' shared integer routines on the GPU
## (liquids design 2026-11-02, B6; exact design 3.3 and T7). A local
## RenderingDevice needs a real driver, so this probe is NOT headless: it
## opens a window briefly and quits itself. Not a unit test. Usage:
##   godot --path . -d --script tests/perf/exact_arith/gpu_liquid_math.gd
##   godot --path . -d --rendering-driver vulkan --script tests/perf/exact_arith/gpu_liquid_math.gd
## The driver kernel below (DRIVER, with Godot's #[compute] header) carries
## an `#include "liquid_math.glslinc"` line that this script splices with
## the text of res://src/shaders/liquids/liquid_math.glslinc (the file was
## liquid_math.glsl until 2026-11-11: it is an include, and it now has an
## extension Godot does not import), as the loader of plan Task 17,
## LiquidShaders, does; the header line is stripped and the text compiled
## from source so that the compile error text, if any, is printed. One
## dispatch runs every row, the row's op choosing the routine, and every
## output word is compared with LiquidMath on the CPU:
##   (a) the edge set of test_liquid_math.gd through udiv64_32 and umod64_32
##   (b) the 4096 hashed pairs of the same test
##   (c) mul_div_u on the test's 1024 hashed triples and its full-range row
##   (d) div_oriented and mul_div_oriented on the mirror rows and 1024
##       hashed signed rows each
##   (e) mul64 on the pinned products and 1024 hashed signed pairs
##   (f) add64 on 1024 carry cases: the pinned rows and hashed terms with
##       signed high words, the negative-term carry among them (plan Review
##       Focus 5)
##   (g) hash32 (plan Task 20: FixedMath.hash32, the one random source, on
##       64-bit values held as two words each) with its two parts: umul64_low
##       on the unit test's pinned products and 1024 hashed pairs of 64-bit
##       words, hash_fold on SplitMix64's two published outputs and 1024
##       hashed folds, and hash32 on the golden values, the ten mixed draws
##       and the 1024 hashed rows of test_liquid_math.gd; hash32's words are
##       compared with FixedMath.hash32 itself on the joined values
##   (h) div_oriented64 (ruling R8 of 2026-11-02) on the pinned two-word rows
##       of test_liquid_math.gd and 1024 hashed numerators of both signs, the
##       GLSL's negation across the words and udiv64_32 against the twin's
##       native law on the joined value
##   (i) shr64 (in the routines since Task 18's fix round 1, 2026-11-11: the
##       stages' two-word shift) on the pinned rows of test_liquid_math.gd and
##       its 1024 hashed rows, the high word under 2^s
##   (j) mul_shr (the stages' multiply-shift, moved with it) on the pinned
##       rows of the same test and its 1024 hashed rows
##   (k) thermal_mass_fine and ambient_energy_of (plan Task 20: the energy
##       the spigot's water arrives with) on the unit test's rows by hand
##       and on the fixture's nine substances at its 263 amounts each
##   (l) carry_of (the carry of a two-word sum kept by atomic adds, in the
##       routines since plan Task 20) on the unit test's eight rows and its
##       1024 hashed pairs
##   (m) less64 (the settle stage's compare of two two-word values, in the
##       routines since the settling plan's Task 19) on the sixteen rows by
##       hand of test_liquid_math.gd's liquid_math_less64_sub64 and its 1024
##       drawn rows
##   (n) sub64 (the settle stage's two-word difference, the same task) on
##       the ten rows by hand of the same test and its 1024 drawn rows
##   (o) mul64_32 (the settle stage's product of a two-word value by a
##       word, the same task) on the sixteen rows by hand of
##       liquid_math_mul64_32_edges and its 1024 drawn rows
## Prints `RESULT liquid_math: <n> of <n> equal | driver <name>`, counting
## the words each routine produces; every word is expected equal under both
## drivers.

const GLSL_PATH := "res://src/shaders/liquids/liquid_math.glslinc"
const INCLUDE_LINE := "#include \"liquid_math.glslinc\""
const NROWS_TOKEN := "NROWS_TOKEN"
const LOCAL := 64
const MASK32 := 0xFFFFFFFF
const TWO32 := 0x100000000
const I32_MIN := -0x80000000
const I32_MAX := 0x7FFFFFFF
const HASHED := 1024
const HASHED_PAIRS := 4096
## The ops of the driver kernel, one per routine; the same numbers in DRIVER.
const OP_UDIVMOD := 0
const OP_MUL_DIV_U := 1
const OP_DIV_ORIENTED := 2
const OP_MUL_DIV_ORIENTED := 3
const OP_ADD64 := 4
const OP_MUL64 := 5
const OP_DIV_ORIENTED64 := 6
const OP_SHR64 := 7
const OP_MUL_SHR := 8
const OP_UMUL64_LOW := 9
const OP_HASH_FOLD := 10
const OP_HASH32 := 11
const OP_THERMAL_MASS_FINE := 12
const OP_AMBIENT_ENERGY := 13
const OP_CARRY_OF := 14
const OP_LESS64 := 15
const OP_SUB64 := 16
const OP_MUL64_32 := 17
## The output words each op produces: a quotient and a remainder, a sum or
## a product as two words, or one quotient, shifted word, draw, mass,
## energy or carry; less64's answer (1 or 0) in one word, sub64's
## difference and mul64_32's product in two.
const WORDS_OF_OP: Array[int] = [2, 1, 1, 1, 2, 2, 1, 1, 1, 2, 2, 1, 1, 1, 1, 1, 2, 2]
## The sections whose line carries a count: (f)'s negative-term carries and
## (h)'s negative numerators.
const SECTION_ADD64 := 5
const SECTION_DIV64 := 7
const H := preload("res://tests/unit/cell_test_helpers.gd")
const SECTION_NAMES: Array[String] = [
	"(a) edge set, udiv64_32 and umod64_32",
	"(b) 4096 hashed pairs, udiv64_32 and umod64_32",
	"(c) mul_div_u, 1024 hashed triples and the full-range row",
	"(d) div_oriented and mul_div_oriented, mirror rows and 1024 hashed each",
	"(e) mul64, pinned products and 1024 hashed signed pairs",
	"(f) add64, 1024 carry cases with signed high words",
	"(g) hash32 with umul64_low and hash_fold, pinned rows and 1024 hashed rows each",
	"(h) div_oriented64, pinned two-word rows and 1024 hashed signed numerators",
	"(i) shr64, pinned rows and 1024 hashed two-word values",
	"(j) mul_shr, pinned rows and 1024 hashed products",
	"(k) thermal_mass_fine and ambient_energy_of, rows by hand and the fixture's substances",
	"(l) carry_of, eight rows by hand and 1024 hashed pairs",
	"(m) less64, sixteen rows by hand and 1024 drawn pairs",
	"(n) sub64, ten rows by hand and 1024 drawn pairs",
	"(o) mul64_32, sixteen rows by hand and 1024 drawn rows",
]

## The driver kernel: one row per invocation, op picking the routine, a, b,
## c and e its inputs as 32-bit patterns (and f, g, h and j the four more
## hash32 takes), o its two output words. NROWS_TOKEN is replaced by the row
## count and the #include line by the routines.
const DRIVER := """#[compute]
#version 450

layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer InOp { uint op[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer InA { uint a[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer InB { uint b[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer InC { uint c[]; };
layout(set = 0, binding = 4, std430) restrict readonly buffer InE { uint e[]; };
layout(set = 0, binding = 5, std430) restrict readonly buffer InF { uint f[]; };
layout(set = 0, binding = 6, std430) restrict readonly buffer InG { uint g[]; };
layout(set = 0, binding = 7, std430) restrict readonly buffer InH { uint h[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer InJ { uint j[]; };
layout(set = 0, binding = 9, std430) restrict writeonly buffer Out { uint o[]; };

const uint NROWS = NROWS_TOKENu;
const uint OP_UDIVMOD = 0u;
const uint OP_MUL_DIV_U = 1u;
const uint OP_DIV_ORIENTED = 2u;
const uint OP_MUL_DIV_ORIENTED = 3u;
const uint OP_ADD64 = 4u;
const uint OP_MUL64 = 5u;
const uint OP_DIV_ORIENTED64 = 6u;
const uint OP_SHR64 = 7u;
const uint OP_MUL_SHR = 8u;
const uint OP_UMUL64_LOW = 9u;
const uint OP_HASH_FOLD = 10u;
const uint OP_HASH32 = 11u;
const uint OP_THERMAL_MASS_FINE = 12u;
const uint OP_AMBIENT_ENERGY = 13u;
const uint OP_CARRY_OF = 14u;
const uint OP_LESS64 = 15u;
const uint OP_SUB64 = 16u;
const uint OP_MUL64_32 = 17u;

#include "liquid_math.glslinc"

void main() {
    uint i = gl_GlobalInvocationID.x;
    if (i >= NROWS) {
        return;
    }
    uint x = a[i];
    uint y = b[i];
    uint z = c[i];
    uint w = e[i];
    uint hi = 0u;
    uint lo = 0u;
    switch (op[i]) {
        case OP_UDIVMOD: {
            hi = udiv64_32(x, y, z);
            lo = umod64_32(x, y, z);
            break;
        }
        case OP_MUL_DIV_U: {
            hi = mul_div_u(x, y, z);
            break;
        }
        case OP_DIV_ORIENTED: {
            hi = uint(div_oriented(int(x), int(y)));
            break;
        }
        case OP_MUL_DIV_ORIENTED: {
            hi = uint(mul_div_oriented(int(x), int(y), int(z)));
            break;
        }
        case OP_ADD64: {
            int sum_hi;
            uint sum_lo;
            add64(int(x), y, int(z), w, sum_hi, sum_lo);
            hi = uint(sum_hi);
            lo = sum_lo;
            break;
        }
        case OP_MUL64: {
            int prod_hi;
            uint prod_lo;
            mul64(int(x), int(y), prod_hi, prod_lo);
            hi = uint(prod_hi);
            lo = prod_lo;
            break;
        }
        case OP_DIV_ORIENTED64: {
            hi = uint(div_oriented64(int(x), y, int(z)));
            break;
        }
        case OP_SHR64: {
            hi = shr64(x, y, z);
            break;
        }
        case OP_MUL_SHR: {
            hi = mul_shr(x, y, z);
            break;
        }
        case OP_UMUL64_LOW: {
            umul64_low(x, y, z, w, hi, lo);
            break;
        }
        case OP_HASH_FOLD: {
            hash_fold(x, y, z, w, hi, lo);
            break;
        }
        case OP_HASH32: {
            hi = hash32(x, y, z, w, f[i], g[i], h[i], j[i]);
            break;
        }
        case OP_THERMAL_MASS_FINE: {
            hi = thermal_mass_fine(x, y, z);
            break;
        }
        case OP_AMBIENT_ENERGY: {
            hi = uint(ambient_energy_of(int(x), int(y), int(z), int(w)));
            break;
        }
        case OP_CARRY_OF: {
            hi = uint(carry_of(x, y));
            break;
        }
        case OP_LESS64: {
            hi = less64(int(x), y, int(z), w) ? 1u : 0u;
            break;
        }
        case OP_SUB64: {
            int diff_hi;
            uint diff_lo;
            sub64(int(x), y, int(z), w, diff_hi, diff_lo);
            hi = uint(diff_hi);
            lo = diff_lo;
            break;
        }
        case OP_MUL64_32: {
            int prod_hi;
            uint prod_lo;
            mul64_32(int(x), y, int(z), prod_hi, prod_lo);
            hi = uint(prod_hi);
            lo = prod_lo;
            break;
        }
    }
    o[i * 2u] = hi;
    o[i * 2u + 1u] = lo;
}
"""

var rd: RenderingDevice
## The rows: one op and four input words each, as 32-bit patterns.
var ops := PackedInt32Array()
var in_a := PackedInt32Array()
var in_b := PackedInt32Array()
var in_c := PackedInt32Array()
var in_e := PackedInt32Array()
var in_f := PackedInt32Array()
var in_g := PackedInt32Array()
var in_h := PackedInt32Array()
var in_j := PackedInt32Array()
## The first row of each section, in order, and the row count after the last.
var section_starts: Array[int] = []
## Rows of section (f) whose terms include a negative one and whose low
## words carried: the case of Review Focus 5.
var negative_term_carries := 0
## Rows of section (h) with a negative numerator, and those among them
## whose low word is 0, the negation without a borrow.
var negative_numerators := 0
var borrow_free_negatives := 0


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	print("=== exact_arith probe 4: gpu_liquid_math ===")
	_print_env()
	rd = RenderingServer.create_local_rendering_device()
	if rd == null:
		print("RESULT local RenderingDevice: NOT created (null) | rendering method '%s' | driver '%s'" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()])
		quit(1)
		return
	print("RESULT local RenderingDevice: created | device '%s' | vendor '%s'" % [rd.get_device_name(), rd.get_device_vendor_name()])
	_build_rows()
	var all_equal := _probe()
	rd.free()
	rd = null
	print("=== done ===")
	quit(0 if all_equal else 1)


func _print_env() -> void:
	var v: Dictionary = Engine.get_version_info()
	print("Godot %s | debug build %s | arch %s | OS %s %s | cpu %s" % [v["string"], OS.is_debug_build(), Engine.get_architecture_name(), OS.get_name(), OS.get_version(), OS.get_processor_name()])
	print("rendering method '%s' | rendering driver '%s'" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()])
	print("command line args: %s" % " ".join(OS.get_cmdline_args()))


# --- helpers -----------------------------------------------------------------

func _u32(value: int) -> int:
	## The low 32 bits of value as a non-negative number.
	return value & MASK32


func _s32(value: int) -> int:
	## The low 32 bits of value read as a two's-complement int32.
	var u := value & MASK32
	return u - TWO32 if u >= 0x80000000 else u


func _load_source(rows: int) -> String:
	## The driver kernel with the routines spliced in place of the #include
	## line and the row count in place of its token, without Godot's
	## #[compute] marker line.
	var f := FileAccess.open(GLSL_PATH, FileAccess.READ)
	if f == null:
		print("cannot open %s: %s" % [GLSL_PATH, error_string(FileAccess.get_open_error())])
		return ""
	var routines := f.get_as_text()
	var spliced := DRIVER.replace(INCLUDE_LINE, routines).replace(NROWS_TOKEN, str(rows))
	var kept := PackedStringArray()
	for line in spliced.split("\n"):
		if not line.begins_with("#["):
			kept.append(line)
	return "\n".join(kept)


func _compile(source: String) -> RID:
	## Compiles the GLSL from source; prints the compile error text, if any.
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = source
	var spirv := rd.shader_compile_spirv_from_source(src)
	var err := spirv.compile_error_compute
	if err != "":
		print("COMPILE liquid_math driver: FAILED with:\n%s" % err)
		return RID()
	var shader := rd.shader_create_from_spirv(spirv, "liquid_math_driver")
	if not shader.is_valid():
		print("COMPILE liquid_math driver: SPIR-V ok (%d bytes) but shader_create_from_spirv failed" % spirv.bytecode_compute.size())
		return RID()
	print("COMPILE liquid_math driver (liquid_math.glslinc spliced): ok (%d bytes of compute SPIR-V)" % spirv.bytecode_compute.size())
	return shader


func _buffer(bytes: PackedByteArray) -> RID:
	return rd.storage_buffer_create(bytes.size(), bytes)


func _uniform_set(shader: RID, buffers: Array[RID]) -> RID:
	var uniforms: Array[RDUniform] = []
	for binding in range(buffers.size()):
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = binding
		u.add_id(buffers[binding])
		uniforms.append(u)
	return rd.uniform_set_create(uniforms, shader, 0)


func _groups(threads: int) -> int:
	return (threads + LOCAL - 1) / LOCAL


func _run(pipeline: RID, uset: RID, groups: int) -> void:
	## One dispatch, submitted and waited for.
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, pipeline)
	rd.compute_list_bind_uniform_set(cl, uset, 0)
	rd.compute_list_dispatch(cl, groups, 1, 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()


func _free_all(rids: Array[RID]) -> void:
	## Uniform sets and pipelines first, then shaders, then buffers (the
	## caller orders the list that way).
	for rid in rids:
		if rid.is_valid():
			rd.free_rid(rid)


# --- rows --------------------------------------------------------------------

func _row(op: int, x: int, y: int, z: int = 0, w: int = 0) -> void:
	## One row; each input is stored as its 32-bit pattern.
	ops.append(op)
	in_a.append(x)
	in_b.append(y)
	in_c.append(z)
	in_e.append(w)
	in_f.append(0)
	in_g.append(0)
	in_h.append(0)
	in_j.append(0)


func _hash_row(a: int, b: int, c: int, d: int) -> void:
	## One hash32 row of four 64-bit values, each as its high and low words.
	_row(OP_HASH32, a >> 32, a, b >> 32, b)
	var at := ops.size() - 1
	in_f[at] = c >> 32
	in_g[at] = c
	in_h[at] = d >> 32
	in_j[at] = d


func _begin_section() -> void:
	section_starts.append(ops.size())


func _build_rows() -> void:
	## Sections (a) to (o); the hashed draws are the unit test's where it has
	## them (seeds 7, 11, 29, 31, 37, 41 and 43) and the design's hash
	## elsewhere (exact P2).
	# (a) the edge set, with the three inv_rho rows of design B4.
	_begin_section()
	var edge_hi: Array[int] = [0, 0, 0, 0, 0x7FFFFFFF, 2, 0xFFFF, 0xFFFFFFFE, 1, 0xFFFF, 16, 16, 16]
	var edge_lo: Array[int] = [0, 1, MASK32, MASK32, MASK32, MASK32, MASK32, MASK32, 0, MASK32, 0, 0, 0]
	var edge_d: Array[int] = [1, 1, 1, MASK32, 0x80000000, 3, 0x10000, MASK32, 2, 0x10000, 1_048_576, 14_155_776, 629]
	for i in range(edge_hi.size()):
		_row(OP_UDIVMOD, edge_hi[i], edge_lo[i], edge_d[i])
	# (b) the 4096 hashed pairs, hi reduced below d so the quotient fits.
	_begin_section()
	for i in range(HASHED_PAIRS):
		var d := FixedMath.hash32(7, i, 2, 0) | 1
		_row(OP_UDIVMOD, FixedMath.hash32(7, i, 0, 0) % d, FixedMath.hash32(7, i, 1, 0), d)
	# (c) mul_div_u: the 1024 triples with the quotient under 2^32, then the
	# full-range row (2^32 - 1)^2 / (2^32 - 1).
	_begin_section()
	for i in range(HASHED):
		var a := FixedMath.hash32(11, i, 0, 0) >> 1
		var b := FixedMath.hash32(11, i, 1, 0) >> 1
		var c := maxi(FixedMath.hash32(11, i, 2, 0), (a * b) / TWO32 + 1)
		_row(OP_MUL_DIV_U, a, b, c)
	_row(OP_MUL_DIV_U, MASK32, MASK32, MASK32)
	# (d) the oriented divisions: the mirror rows, the extremes of the signed
	# word, then hashed rows; den and c odd and positive, the factors of
	# mul_div_oriented halved so that the quotient's bound keeps c a signed
	# word.
	_begin_section()
	var mirror_num: Array[int] = [-7, 7, -1, 1, I32_MIN, I32_MIN, I32_MAX, I32_MAX, I32_MIN]
	var mirror_den: Array[int] = [2, 2, 2, 2, 2, 1, 1, 2, I32_MAX]
	for i in range(mirror_num.size()):
		_row(OP_DIV_ORIENTED, mirror_num[i], mirror_den[i])
	for i in range(HASHED):
		_row(OP_DIV_ORIENTED, _s32(FixedMath.hash32(13, i, 0, 0)), (FixedMath.hash32(13, i, 1, 0) >> 1) | 1)
	var mirror_a: Array[int] = [-1000, 1000, -7, 7, -7, I32_MIN, I32_MAX, I32_MIN]
	var mirror_b: Array[int] = [19, 19, -19, 19, 19, 1, I32_MAX, I32_MAX]
	var mirror_c: Array[int] = [20, 20, 20, 20, 20, 1, I32_MAX, I32_MAX]
	for i in range(mirror_a.size()):
		_row(OP_MUL_DIV_ORIENTED, mirror_a[i], mirror_b[i], mirror_c[i])
	for i in range(HASHED):
		var a := _s32(FixedMath.hash32(13, i, 2, 0)) / 2
		var b := _s32(FixedMath.hash32(13, i, 3, 0)) / 2
		var bound := absi(a) * absi(b) / 0x80000000 + 1
		var c := maxi((FixedMath.hash32(13, i, 4, 0) >> 1) | 1, bound)
		_row(OP_MUL_DIV_ORIENTED, a, b, c)
	# (e) mul64: the pinned products, the extremes, then hashed signed pairs.
	_begin_section()
	var prod_a: Array[int] = [655_360, -655_360, -3, 65_536, -1, I32_MIN, I32_MIN, I32_MAX]
	var prod_b: Array[int] = [65_536, 65_536, 1, 65_536, -1, I32_MIN, I32_MAX, I32_MAX]
	for i in range(prod_a.size()):
		_row(OP_MUL64, prod_a[i], prod_b[i])
	for i in range(HASHED):
		_row(OP_MUL64, _s32(FixedMath.hash32(17, i, 0, 0)), _s32(FixedMath.hash32(17, i, 1, 0)))
	# (f) add64: the pinned carry rows, then hashed terms whose high words
	# are quartered so that the sum stays a signed high word.
	_begin_section()
	var sum_hi_a: Array[int] = [0, 0, 0, -1, -1, I32_MAX]
	var sum_lo_a: Array[int] = [MASK32, 5, 1, MASK32, MASK32, MASK32]
	var sum_hi_b: Array[int] = [0, -1, -1, 0, -1, I32_MIN]
	var sum_lo_b: Array[int] = [1, 0xFFFFFFFD, 0xFFFFFFFE, 1, MASK32, 1]
	for i in range(sum_hi_a.size()):
		_add_row(sum_hi_a[i], sum_lo_a[i], sum_hi_b[i], sum_lo_b[i])
	for i in range(HASHED):
		_add_row(_s32(FixedMath.hash32(19, i, 0, 0)) / 4, FixedMath.hash32(19, i, 1, 0),
			_s32(FixedMath.hash32(19, i, 2, 0)) / 4, FixedMath.hash32(19, i, 3, 0))
	# (g) hash32 and its parts. umul64_low: the unit test's seven products,
	# then 1024 pairs of 64-bit words drawn by the hash. hash_fold: the folds
	# of 0 and of 1 from 0 (SplitMix64's published first outputs), then 1024
	# hashed folds. hash32: the golden values of fixed_math_hash32_golden, the
	# ten mixed draws of fixed_math_hash32 and the unit test's 1024 rows of
	# four full 64-bit values.
	_begin_section()
	var low_a_hi: Array[int] = [0, 0, 1, 1, MASK32, 0x80000000, 0x9E3779B9]
	var low_a_lo: Array[int] = [3, MASK32, 0, 0, MASK32, 0, 0x7F4A7C15]
	var low_b_hi: Array[int] = [0, 0, 1, 0, MASK32, 0, 0]
	var low_b_lo: Array[int] = [5, MASK32, 0, 2, MASK32, 2, 3]
	for i in range(low_a_hi.size()):
		_row(OP_UMUL64_LOW, low_a_hi[i], low_a_lo[i], low_b_hi[i], low_b_lo[i])
	for i in range(HASHED):
		_row(OP_UMUL64_LOW, FixedMath.hash32(47, i, 0, 0), FixedMath.hash32(47, i, 1, 0), FixedMath.hash32(47, i, 2, 0), FixedMath.hash32(47, i, 3, 0))
	_row(OP_HASH_FOLD, 0, 0, 0, 0)
	_row(OP_HASH_FOLD, 0, 0, 0, 1)
	for i in range(HASHED):
		_row(OP_HASH_FOLD, FixedMath.hash32(53, i, 0, 0), FixedMath.hash32(53, i, 1, 0), FixedMath.hash32(53, i, 2, 0), FixedMath.hash32(53, i, 3, 0))
	var int_max := (1 << 62) - 1 + (1 << 62)
	var int_min := -int_max - 1
	var draws: Array[int] = [
		1, 2, 3, 4,
		0, 0, 0, 0,
		-1, 2, 3, 4,
		1, -2, 3, 4,
		int_min, int_max, -1, 0,
		42, 0, 0, 0,
		42, 1, 0, 0,
		42, 1, 6911, 0,
		42, 1, 6911, 1,
		-7, -8, -9, -10,
	]
	for i in range(0, draws.size(), 4):
		_hash_row(draws[i], draws[i + 1], draws[i + 2], draws[i + 3])
	for i in range(HASHED):
		var values: Array[int] = []
		for n in range(4):
			values.append((FixedMath.hash32(37, i, 2 * n, 0) << 32) | FixedMath.hash32(37, i, 2 * n + 1, 0))
		_hash_row(values[0], values[1], values[2], values[3])
	# (h) div_oriented64: the pinned two-word rows of the unit test's mirror
	# test (the normalise face at B3's bound and its mirror, the
	# floor-by-orientation pair, the borrow-free negations (-1, 0) and (-5,
	# 0), the quotient's extremes (0, 0xFFFFFFFF) / 2, (1, 0xFFFFFFFF) / 4,
	# (2^31 - 1)^2 = (0x3FFFFFFF, 1) over 2^31 - 1 and its negative, 0 / 1
	# and -1 / 1), then 1024 hashed numerators of both signs with |hi| under
	# 2^29 and the divisor at least 2 * (|hi| + 1), so that |v| < (|hi| + 1)
	# * 2^32 <= den * 2^31 and the quotient fits a signed word.
	_begin_section()
	var d64_hi: Array[int] = [320, -320, 320, -321, -1, -1, 0, 1, 0, -1, 0x3FFFFFFF, -0x40000000, -5]
	var d64_lo: Array[int] = [0, 0, 2_097_151, 4_292_870_145, 0, 0, MASK32, MASK32, 0, MASK32, 1, MASK32, 0]
	var d64_den: Array[int] = [2_097_152, 2_097_152, 2_097_152, 2_097_152, 2, 3, 2, 4, 1, 1, I32_MAX, I32_MAX, 11]
	for i in range(d64_hi.size()):
		_div64_row(d64_hi[i], d64_lo[i], d64_den[i])
	for i in range(HASHED):
		var mag_hi := FixedMath.hash32(23, i, 0, 0) >> 3
		var mag_lo := FixedMath.hash32(23, i, 1, 0)
		var negative := (FixedMath.hash32(23, i, 2, 0) & 1) == 1
		var den := maxi((FixedMath.hash32(23, i, 3, 0) >> 1) | 1, 2 * (mag_hi + 1))
		var value := mag_hi * TWO32 + mag_lo
		var words := LiquidMath.from_i64(-value if negative else value)
		_div64_row(words[0], words[1], den)
	# (i) shr64: the unit test's pinned rows (the weight product of 2^32, the
	# mass sums of normalise_mass_exact_sum_range, the largest value at s =
	# 31, 2^32 >> 1, a small value, the density correction's product), then
	# its 1024 hashed rows: s from 1 to 31, the high word under 2^s.
	_begin_section()
	var shr_hi: Array[int] = [1, 9887, 0, I32_MAX, 1, 0, 0, 16_375]
	var shr_lo: Array[int] = [0, 2_986_344_448, 34_469_200, MASK32, 0, 5, MASK32, 4_294_934_528]
	var shr_s: Array[int] = [16, 20, 20, 31, 1, 1, 31, 20]
	for i in range(shr_hi.size()):
		_row(OP_SHR64, shr_hi[i], shr_lo[i], shr_s[i])
	for i in range(HASHED):
		var s := 1 + FixedMath.hash32(29, i, 0, 0) % 31
		_row(OP_SHR64, FixedMath.hash32(29, i, 1, 0) >> (32 - s), FixedMath.hash32(29, i, 2, 0), s)
	# (j) mul_shr: the unit test's pinned rows (the bilinear weights, the
	# density correction at the largest fill, the product at the top of the
	# range), then its 1024 hashed rows: the factors halved, the shift from
	# the bits of the product's high word up to 31.
	_begin_section()
	var mul_a: Array[int] = [65_536, 32_768, 30_000, 2_146_435_071, MASK32, 0]
	var mul_b: Array[int] = [65_536, 32_768, 35_536, 32_768, I32_MAX, 12_345]
	var mul_s: Array[int] = [16, 16, 16, 20, 31, 1]
	for i in range(mul_a.size()):
		_row(OP_MUL_SHR, mul_a[i], mul_b[i], mul_s[i])
	for i in range(HASHED):
		var a := FixedMath.hash32(31, i, 0, 0) >> 1
		var b := FixedMath.hash32(31, i, 1, 0) >> 1
		var least := maxi(1, _bits((a * b) >> 32))
		_row(OP_MUL_SHR, a, b, least + FixedMath.hash32(31, i, 2, 0) % (32 - least))
	# (k) thermal_mass_fine and ambient_energy_of: the unit test's rows by
	# hand (water, air, mercury, steam, the massless ones and the range row
	# at a density-capacity product just under 2^42), then the fixture's
	# nine substances at the unit test's 263 amounts each, both routines.
	_begin_section()
	var t_ambient := CellWorld.T_AMBIENT_Q
	var hand: Array[Array] = [[FixedMath.FRAC_ONE, 1_048_576, 1_048_576], [131_072, 1_048_576, 1_048_576], [43_690, 1_048_576, 1_048_576],
		[43_691, 1_048_576, 1_048_576], [FixedMath.FRAC_ONE, 1258, 251_658], [100_000, 1258, 251_658], [FixedMath.FRAC_ONE, 14_155_776, 34_603],
		[131_072, 14_155_776, 34_603], [FixedMath.FRAC_ONE, 629, 524_288], [131_072, 629, 524_288], [131_072, 0, 1_048_576],
		[131_072, 1_048_576, 0], [131_072, 0, 0], [FixedMath.FRAC_ONE, 4_194_303, 1_048_575], [1, 4_194_303, 1_048_575]]
	for row in hand:
		var amount: int = row[0]
		var density: int = row[1]
		var capacity: int = row[2]
		_row(OP_THERMAL_MASS_FINE, amount, density, capacity)
		_row(OP_AMBIENT_ENERGY, amount, density, capacity, t_ambient)
	var props := H.make_props()
	var amounts: Array[int] = [0, 1, 43_690, 43_691, 100_000, LiquidConstants.SPAWN_AMOUNT_Q, FixedMath.FRAC_ONE]
	for i in range(256):
		amounts.append(FixedMath.hash32(41, i, 0, 0) % (FixedMath.FRAC_ONE + 1))
	for sub in range(props.size()):
		for amount in amounts:
			_row(OP_THERMAL_MASS_FINE, amount, props.density_q[sub], props.heat_capacity_q[sub])
			_row(OP_AMBIENT_ENERGY, amount, props.density_q[sub], props.heat_capacity_q[sub], t_ambient)
	# (l) carry_of: the unit test's eight rows, then its 1024 hashed pairs.
	_begin_section()
	var was: Array[int] = [MASK32, 0xFFFFFFFE, 0, 0x80000000, 5, 1, MASK32, 0xFFFFFFFE]
	var term: Array[int] = [1, 1, 0, 0x80000000, 0xFFFFFFFD, 0xFFFFFFFE, 1, 1]
	for i in range(was.size()):
		_row(OP_CARRY_OF, was[i], term[i])
	for i in range(HASHED):
		_row(OP_CARRY_OF, FixedMath.hash32(43, i, 0, 0), FixedMath.hash32(43, i, 1, 0))
	# (m) less64 and (n) sub64 on liquid_math_less64_sub64's rows: by hand, then the 1024 drawn pairs (seed 47), a in four drawn with
	# b's high word and one in sixteen b itself, as the unit test draws them.
	var top := 0x7FFFFFFFFFFFFFFF
	var bottom := -top - 1
	var less_rows: Array = [
		[bottom, top], [top, bottom], [top, top], [bottom, bottom], [0, 0], [-1, -1], [MASK32, TWO32], [TWO32, MASK32], [-1, 0], [0, -1],
		[0x7FFFFFFF, 0x80000000], [0x80000000, 0x7FFFFFFF], [-0x80000001, -0x80000000], [-0x80000000, -0x80000001], [-TWO32 + 5, 5],
		[5, -TWO32 + 5],
	]
	var drawn: Array = []
	for i in range(HASHED):
		var b_value := _draw64(47, i, 1, 62)
		var a_value := _draw64(47, i, 0, 62)
		var sort := FixedMath.hash32(47, i, 2, 0) % 16
		if sort == 0:
			a_value = b_value
		elif sort < 5:
			a_value = (b_value - (b_value & MASK32)) + (a_value & MASK32)
		drawn.append([a_value, b_value])
	_begin_section()
	for row: Array in less_rows + drawn:
		_row(OP_LESS64, row[0] >> 32, row[0], row[1] >> 32, row[1])
	var sub_rows: Array = [
		[0, 1], [TWO32, 1], [5, -3], [-3, 5], [top, 0], [bottom, 0], [top, top], [-1, top], [0, -top],
		[(1 << 53) - 1, (1 << 53) - 1 + (1 << 41)],
	]
	_begin_section()
	for row: Array in sub_rows + drawn:
		_row(OP_SUB64, row[0] >> 32, row[0], row[1] >> 32, row[1])
	# (o) mul64_32 on liquid_math_mul64_32_edges' rows: by hand, then the 1024 drawn rows (seed 53), v of up to 62 - k bits by b of up to
	# k bits.
	var mul_rows: Array = [
		[0x7FFFFFFF, 0x7FFFFFFF], [MASK32, 2], [-1, 3], [TWO32, -1], [TWO32 + 1, -1], [5, -0x80000000], [-((1 << 53) - 1), 512], [top, 1],
		[top, -1], [-top, -1], [-top - 1, 1], [1 << 62, -2], [0, -5], [2_148_532_223, 1_048_575], [1_653_562_408_704, -1_048_576],
		[(1 << 53) + (1 << 41), 512],
	]
	for i in range(HASHED):
		var bits := 1 + FixedMath.hash32(53, i, 3, 0) % 31
		mul_rows.append([_draw64(53, i, 0, 62 - bits), _draw64(53, i, 1, bits)])
	_begin_section()
	for row: Array in mul_rows:
		_row(OP_MUL64_32, row[0] >> 32, row[0], row[1])
	section_starts.append(ops.size())


func _draw64(row_seed: int, i: int, k: int, bits: int) -> int:
	## test_liquid_math.gd's draw: a signed value of up to `bits` bits
	## (bits at most 62), two hashed words joined and cut to bits, the
	## sign a third draw.
	var mag := ((FixedMath.hash32(row_seed, i, k, 0) << 31) | FixedMath.hash32(row_seed, i, k, 1)) & ((1 << bits) - 1)
	return -mag if FixedMath.hash32(row_seed, i, k, 2) % 2 == 1 else mag


func _bits(value: int) -> int:
	## The number of bits of a non-negative value: 0 for 0, 1 for 1, 3 for 4.
	var n := 0
	var v := value
	while v > 0:
		n += 1
		v = v >> 1
	return n


func _add_row(hi_a: int, lo_a: int, hi_b: int, lo_b: int) -> void:
	## One add64 row, counted when a term is negative and the low words
	## carry.
	if (hi_a < 0 or hi_b < 0) and _u32(lo_a) + _u32(lo_b) > MASK32:
		negative_term_carries += 1
	_row(OP_ADD64, hi_a, lo_a, hi_b, lo_b)


func _div64_row(hi: int, lo: int, den: int) -> void:
	## One div_oriented64 row, counted when the numerator is negative and
	## again when its negation needs no borrow.
	if hi < 0:
		negative_numerators += 1
		if _u32(lo) == 0:
			borrow_free_negatives += 1
	_row(OP_DIV_ORIENTED64, hi, lo, den)


func _joined(hi: int, lo: int) -> int:
	## The 64-bit int whose high and low words are the two patterns.
	return (_u32(hi) << 32) | _u32(lo)


func _cpu_words(op: int, row: int) -> PackedInt64Array:
	## The words LiquidMath gives for one row, as unsigned patterns; the
	## inputs are read unsigned for the unsigned routines and signed for the
	## signed ones, as the kernel reads them. hash32's word is FixedMath's
	## own, on the four 64-bit values the row's eight words join to.
	var x := in_a[row]
	var y := in_b[row]
	var z := in_c[row]
	var w := in_e[row]
	match op:
		OP_UDIVMOD:
			return PackedInt64Array([LiquidMath.udiv64_32(_u32(x), _u32(y), _u32(z)), LiquidMath.umod64_32(_u32(x), _u32(y), _u32(z))])
		OP_MUL_DIV_U:
			return PackedInt64Array([LiquidMath.mul_div_u(_u32(x), _u32(y), _u32(z))])
		OP_DIV_ORIENTED:
			return PackedInt64Array([_u32(LiquidMath.div_oriented(_s32(x), _s32(y)))])
		OP_MUL_DIV_ORIENTED:
			return PackedInt64Array([_u32(LiquidMath.mul_div_oriented(_s32(x), _s32(y), _s32(z)))])
		OP_ADD64:
			var s := LiquidMath.add64(_s32(x), _u32(y), _s32(z), _u32(w))
			return PackedInt64Array([_u32(s[0]), _u32(s[1])])
		OP_MUL64:
			var p := LiquidMath.mul64(_s32(x), _s32(y))
			return PackedInt64Array([_u32(p[0]), _u32(p[1])])
		OP_DIV_ORIENTED64:
			return PackedInt64Array([_u32(LiquidMath.div_oriented64(_s32(x), _u32(y), _s32(z)))])
		OP_SHR64:
			return PackedInt64Array([LiquidMath.shr64(_u32(x), _u32(y), _u32(z))])
		OP_MUL_SHR:
			return PackedInt64Array([LiquidMath.mul_shr(_u32(x), _u32(y), _u32(z))])
		OP_UMUL64_LOW:
			return LiquidMath.umul64_low(_u32(x), _u32(y), _u32(z), _u32(w))
		OP_HASH_FOLD:
			return LiquidMath.hash_fold(_u32(x), _u32(y), _u32(z), _u32(w))
		OP_HASH32:
			return PackedInt64Array([FixedMath.hash32(_joined(x, y), _joined(z, w), _joined(in_f[row], in_g[row]), _joined(in_h[row], in_j[row]))])
		OP_THERMAL_MASS_FINE:
			return PackedInt64Array([LiquidMath.thermal_mass_fine(_s32(x), _s32(y), _s32(z))])
		OP_AMBIENT_ENERGY:
			return PackedInt64Array([LiquidMath.ambient_energy_of(_s32(x), _s32(y), _s32(z), _s32(w))])
		OP_CARRY_OF:
			return PackedInt64Array([LiquidMath.carry_of(_u32(x), _u32(y))])
		OP_LESS64:
			return PackedInt64Array([1 if LiquidMath.less64(_s32(x), _u32(y), _s32(z), _u32(w)) else 0])
		OP_SUB64:
			var d := LiquidMath.sub64(_s32(x), _u32(y), _s32(z), _u32(w))
			return PackedInt64Array([_u32(d[0]), _u32(d[1])])
		OP_MUL64_32:
			var m := LiquidMath.mul64_32(_s32(x), _u32(y), _s32(z))
			return PackedInt64Array([_u32(m[0]), _u32(m[1])])
	return PackedInt64Array()


# --- the probe ---------------------------------------------------------------

func _probe() -> bool:
	## Compiles the spliced driver, runs every row in one dispatch and
	## compares each produced word with the twin; true when all are equal.
	var rows := ops.size()
	print("--- %d rows in %d sections, one dispatch of %d workgroups of %d ---" % [rows, SECTION_NAMES.size(), _groups(rows), LOCAL])
	var source := _load_source(rows)
	if source.is_empty():
		print("RESULT liquid_math: not run (no source)")
		return false
	var shader := _compile(source)
	if not shader.is_valid():
		print("RESULT liquid_math: not run (no shader)")
		return false
	var out_bytes := PackedByteArray()
	out_bytes.resize(rows * 2 * 4)
	var buf_op := _buffer(ops.to_byte_array())
	var buf_a := _buffer(in_a.to_byte_array())
	var buf_b := _buffer(in_b.to_byte_array())
	var buf_c := _buffer(in_c.to_byte_array())
	var buf_e := _buffer(in_e.to_byte_array())
	var buf_f := _buffer(in_f.to_byte_array())
	var buf_g := _buffer(in_g.to_byte_array())
	var buf_h := _buffer(in_h.to_byte_array())
	var buf_j := _buffer(in_j.to_byte_array())
	var buf_o := _buffer(out_bytes)
	var uset := _uniform_set(shader, [buf_op, buf_a, buf_b, buf_c, buf_e, buf_f, buf_g, buf_h, buf_j, buf_o])
	var pipeline := rd.compute_pipeline_create(shader)
	_run(pipeline, uset, _groups(rows))
	var got := rd.buffer_get_data(buf_o).to_int32_array()
	_free_all([uset, pipeline, shader, buf_op, buf_a, buf_b, buf_c, buf_e, buf_f, buf_g, buf_h, buf_j, buf_o])
	if got.size() != rows * 2:
		print("RESULT liquid_math: size mismatch, gpu %d words cpu %d" % [got.size(), rows * 2])
		return false
	var equal := 0
	var total := 0
	for s in range(SECTION_NAMES.size()):
		var section_equal := 0
		var section_total := 0
		var first := ""
		for i in range(section_starts[s], section_starts[s + 1]):
			var expected := _cpu_words(ops[i], i)
			for k in range(expected.size()):
				section_total += 1
				var g := _u32(got[i * 2 + k])
				if g == expected[k]:
					section_equal += 1
				elif first.is_empty():
					first = " | first at row %d (op %d, inputs 0x%08x 0x%08x 0x%08x 0x%08x) word %d: gpu 0x%08x cpu 0x%08x" % [
						i, ops[i], _u32(in_a[i]), _u32(in_b[i]), _u32(in_c[i]), _u32(in_e[i]), k, g, expected[k]]
		var extra := ""
		if s == SECTION_ADD64:
			extra = " | negative-term carries %d" % negative_term_carries
		elif s == SECTION_DIV64:
			extra = " | negative numerators %d, %d of them with a zero low word" % [negative_numerators, borrow_free_negatives]
		print("  %s: %d of %d words equal%s%s" % [SECTION_NAMES[s], section_equal, section_total, extra, first])
		equal += section_equal
		total += section_total
	print("RESULT liquid_math: %d of %d equal | driver %s" % [equal, total, RenderingServer.get_current_rendering_driver_name()])
	return equal == total and total > 0
