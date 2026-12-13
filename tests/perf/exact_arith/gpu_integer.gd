extends SceneTree
## Exact-arithmetic research, probe 3: integer arithmetic on the GPU through a
## local RenderingDevice. A local device needs a real driver, so this probe is
## NOT headless: it opens a window briefly and quits itself. Not a unit test.
## Usage:
##   godot --path . --script tests/perf/exact_arith/gpu_integer.gd
## The GLSL lives next to this script (*.glsl with Godot's #[compute] header).
## The header line is stripped and the text compiled from source so that the
## compile error text, if any, is printed.
##   (a) 32-bit integer ops on 4096 pairs against a GDScript int64 reference
##   (b) 64-bit integer ops (GL_EXT_shader_explicit_arithmetic_types_int64,
##       then GL_ARB_gpu_shader_int64) on 1024 pairs
##   (c) dispatch cost of the int32 diffusion kernel on 96x72
##   (d) determinism: 50 GPU ticks against the same kernel in GDScript
##   (e) readback cost (liquids design 2026-11-02, 10.3; plan Task 17):
##       buffer_get_data of 256 KB, 1 MB and 4 MB buffers, of a 256 KB
##       range of the 4 MB one, and of 1 MB held as 16 buffers of 64 KB,
##       20 reads each, mean and max, with a GATE line for the 1 MB read
##       against 1 ms

const DIR := "res://tests/perf/exact_arith/"
const NPAIRS32 := 4096
const SLOTS32 := 16
const NPAIRS64 := 1024
const SLOTS64 := 4
const W := 96
const H := 72
const N := W * H
const CX := W >> 1
const CY := H >> 1
const LOCAL := 64
const DIVISOR := 5
const DISPATCHES := 100
const DET_TICKS := 50
const MASK32 := 0xFFFFFFFF
const TWO32 := 0x100000000
const SEED := 12345
const ONE := 1 << 20
const BUMP_HALF := 8
const BUMP_HEIGHT := 8
## FNV-1a 64-bit: offset basis 0xcbf29ce484222325 as a signed int64, prime
## 0x100000001b3.
const FNV_OFFSET := -3750763034362895579
const FNV_PRIME := 1099511628211
const SLOT_NAMES32: Array[String] = [
	"u add", "u sub", "u mul low", "u div", "u mod", "umulExtended msb",
	"umulExtended lsb", "s add", "s sub", "s mul low", "s div", "s mod",
	"imulExtended msb", "imulExtended lsb", "u >> 3", "s >> 3",
]
const SLOT_NAMES64: Array[String] = ["mul", "div", "mod", "add"]
## Section (e): the buffer sizes read back, in bytes, the reads timed per
## size, the size the gate judges with its bound in milliseconds (liquids
## design 10.3: above it the tick reads fewer merge fields), the range
## read out of the largest buffer, and the number of buffers the gate's
## size is split into for the last row (a tick's readback is one read per
## buffer, design 7.2, so the cost of a read that is not its bytes shows
## there).
const READ_SIZES: Array[int] = [262_144, 1_048_576, 4_194_304]
const READS := 20
const READ_GATE_BYTES := 1_048_576
const READ_GATE_MS := 1.0
const RANGE_BYTES := 262_144
const RANGE_OFFSET := 1_048_576
const SPLIT_BUFFERS := 16

var rd: RenderingDevice


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	print("=== exact_arith probe 3: gpu_integer ===")
	_print_env()
	rd = RenderingServer.create_local_rendering_device()
	if rd == null:
		print("RESULT local RenderingDevice: NOT created (null) | rendering method '%s' | driver '%s'" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()])
		quit(1)
		return
	print("RESULT local RenderingDevice: created | device '%s' | vendor '%s'" % [rd.get_device_name(), rd.get_device_vendor_name()])
	_probe_int32()
	_probe_int64()
	_probe_dispatch_and_determinism()
	_probe_readback()
	rd.free()
	rd = null
	print("=== done ===")
	quit(0)


func _print_env() -> void:
	var v: Dictionary = Engine.get_version_info()
	print("Godot %s | debug build %s | arch %s | OS %s %s | cpu %s" % [v["string"], OS.is_debug_build(), Engine.get_architecture_name(), OS.get_name(), OS.get_version(), OS.get_processor_name()])
	print("rendering method '%s' | rendering driver '%s'" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()])
	print("project setting rendering/rendering_device/driver = '%s' | driver.macos = '%s'" % [ProjectSettings.get_setting("rendering/rendering_device/driver", "(unset)"), ProjectSettings.get_setting("rendering/rendering_device/driver.macos", "(unset)")])
	print("video adapter name '%s' | vendor '%s' | type %d | api version '%s' | driver info %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_api_version(), OS.get_video_adapter_driver_info()])
	print("command line args: %s" % " ".join(OS.get_cmdline_args()))


# --- helpers -----------------------------------------------------------------

func _u32(value: int) -> int:
	## The low 32 bits of value as a non-negative number.
	return value & MASK32


func _s32(value: int) -> int:
	## The low 32 bits of value read as a two's-complement int32.
	var u := value & MASK32
	return u - TWO32 if u >= 0x80000000 else u


func _hex64(value: int) -> String:
	return "%08x%08x" % [(value >> 32) & MASK32, value & MASK32]


func _fnv1a(bytes: PackedByteArray) -> int:
	## FNV-1a 64-bit over the bytes; the multiply wraps in int64.
	var h := FNV_OFFSET
	for b in bytes:
		h = (h ^ b) * FNV_PRIME
	return h


func _load_glsl(file_name: String) -> String:
	## The file text without Godot's #[compute] marker line.
	var f := FileAccess.open(DIR + file_name, FileAccess.READ)
	if f == null:
		print("cannot open %s: %s" % [file_name, error_string(FileAccess.get_open_error())])
		return ""
	var kept := PackedStringArray()
	for line in f.get_as_text().split("\n"):
		if not line.begins_with("#["):
			kept.append(line)
	return "\n".join(kept)


func _compile(file_name: String) -> RID:
	## Compiles the GLSL from source; prints the compile error text, if any.
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = _load_glsl(file_name)
	var spirv := rd.shader_compile_spirv_from_source(src)
	var err := spirv.compile_error_compute
	if err != "":
		print("COMPILE %s: FAILED with:\n%s" % [file_name, err])
		return RID()
	var shader := rd.shader_create_from_spirv(spirv, file_name)
	if not shader.is_valid():
		print("COMPILE %s: SPIR-V ok (%d bytes) but shader_create_from_spirv failed" % [file_name, spirv.bytecode_compute.size()])
		return RID()
	print("COMPILE %s: ok (%d bytes of compute SPIR-V)" % [file_name, spirv.bytecode_compute.size()])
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
	return ceili(float(threads) / LOCAL)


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


# --- (a) 32-bit integer ops --------------------------------------------------

func _fill_pairs32(a: PackedInt32Array, b: PackedInt32Array) -> void:
	## Every pair of the edge patterns first, then random 32-bit patterns from
	## a seeded generator. Stored as int32 bit patterns.
	var edges: Array[int] = [
		0, 1, 2, 3, 5, 7, 0x7FFFFFFF, 0x80000000, 0x80000001, 0xFFFFFFFF,
		0xFFFFFFFE, 0xFFFFFFF9, 0x40000000, 0x12345678, 0xDEADBEEF, 0x00010000,
	]
	for x in edges:
		for y in edges:
			a.append(_s32(x))
			b.append(_s32(y))
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	while a.size() < NPAIRS32:
		a.append(_s32(rng.randi()))
		b.append(_s32(rng.randi()))


func _umul64(ua: int, ub: int) -> PackedInt64Array:
	## The 64-bit product of two unsigned 32-bit values as [low 32, high 32],
	## from 16-bit limbs so that no intermediate exceeds 2^34.
	var al := ua & 0xFFFF
	var ah := ua >> 16
	var bl := ub & 0xFFFF
	var bh := ub >> 16
	var ll := al * bl
	var mid := al * bh + ah * bl + (ll >> 16)
	var lo := ((mid & 0xFFFF) << 16) | (ll & 0xFFFF)
	var hi := ah * bh + (mid >> 16)
	return PackedInt64Array([lo, hi])


func _expected32(a: PackedInt32Array, b: PackedInt32Array) -> PackedInt32Array:
	## The CPU reference in GDScript int64. Masking: the unsigned view of a
	## slot is `value & 0xFFFFFFFF`, the signed view sign-extends bit 31
	## (_s32); every result is reduced to its low 32 bits by _s32 before it is
	## stored. Division truncates toward zero and modulo takes the sign of the
	## dividend (GDScript semantics; what GLSL's / and % give where the GLSL
	## spec defines them). Zero divisors are replaced by 1 as in the shader.
	var out := PackedInt32Array()
	out.resize(a.size() * SLOTS32)
	var eight: Variant = 8
	var two32: Variant = TWO32
	for i in range(a.size()):
		var ua := _u32(a[i])
		var ub := _u32(b[i])
		var ia := _s32(a[i])
		var ib := _s32(b[i])
		var ubnz: Variant = 1 if ub == 0 else ub
		var ibnz: Variant = 1 if ib == 0 else ib
		var base := i * SLOTS32
		var mul := _umul64(ua, ub)
		out[base] = _s32(ua + ub)
		out[base + 1] = _s32(ua - ub)
		out[base + 2] = _s32(mul[0])
		var udiv: int = ua / ubnz
		out[base + 3] = _s32(udiv)
		var umod: int = ua % ubnz
		out[base + 4] = _s32(umod)
		out[base + 5] = _s32(mul[1])
		out[base + 6] = _s32(mul[0])
		out[base + 7] = _s32(ia + ib)
		out[base + 8] = _s32(ia - ib)
		var prod := ia * ib
		out[base + 9] = _s32(prod)
		var sdiv: int = ia / ibnz
		out[base + 10] = _s32(sdiv)
		var smod: int = ia % ibnz
		out[base + 11] = _s32(smod)
		var lsb := prod & MASK32
		var msb: int = (prod - lsb) / two32
		out[base + 12] = _s32(msb)
		out[base + 13] = _s32(lsb)
		out[base + 14] = _s32(ua >> 3)
		var sshr: int = (ia - posmod(ia, 8)) / eight
		out[base + 15] = _s32(sshr)
	return out


func _report_mismatches32(a: PackedInt32Array, b: PackedInt32Array, got: PackedInt32Array, expected: PackedInt32Array) -> int:
	var total := 0
	for slot in range(SLOTS32):
		var mismatches := 0
		var first := -1
		for i in range(NPAIRS32):
			var k := i * SLOTS32 + slot
			if got[k] != expected[k]:
				mismatches += 1
				if first < 0:
					first = i
		total += mismatches
		var line := "  %-18s mismatches %4d" % [SLOT_NAMES32[slot], mismatches]
		if first >= 0:
			var k := first * SLOTS32 + slot
			line += " | first at pair %d: a=0x%08x (u %d, s %d) b=0x%08x (u %d, s %d) gpu=0x%08x cpu=0x%08x" % [first, _u32(a[first]), _u32(a[first]), _s32(a[first]), _u32(b[first]), _u32(b[first]), _s32(b[first]), _u32(got[k]), _u32(expected[k])]
		print(line)
	return total


func _mod_semantics32(a: PackedInt32Array, b: PackedInt32Array, got: PackedInt32Array) -> void:
	## Characterises the signed modulo slot: how many GPU results equal the
	## truncated remainder (sign of the dividend; C and GDScript `%`) and how
	## many equal the floored modulo (sign of the divisor; GDScript posmod).
	var truncated := 0
	var floored := 0
	var neither := 0
	for i in range(NPAIRS32):
		var ia := _s32(a[i])
		var ib := _s32(b[i])
		var ibnz := 1 if ib == 0 else ib
		var g := got[i * SLOTS32 + 11]
		var t := _s32(ia % ibnz)
		var f := _s32(posmod(ia, ibnz))
		if g == t:
			truncated += 1
		if g == f:
			floored += 1
		if g != t and g != f:
			neither += 1
	print("  s mod semantics: gpu equals truncated remainder (sign of dividend) in %d, floored modulo (posmod, sign of divisor) in %d, neither in %d of %d pairs" % [truncated, floored, neither, NPAIRS32])


func _probe_int32() -> void:
	print("--- (a) 32-bit integer ops: %d pairs x %d ops (256 edge pairs, then seeded random, seed %d) ---" % [NPAIRS32, SLOTS32, SEED])
	var shader := _compile("int32_ops.glsl")
	if not shader.is_valid():
		print("RESULT int32 ops: not run")
		return
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	_fill_pairs32(a, b)
	var out_bytes := PackedByteArray()
	out_bytes.resize(NPAIRS32 * SLOTS32 * 4)
	var buf_a := _buffer(a.to_byte_array())
	var buf_b := _buffer(b.to_byte_array())
	var buf_o := _buffer(out_bytes)
	var uset := _uniform_set(shader, [buf_a, buf_b, buf_o])
	var pipeline := rd.compute_pipeline_create(shader)
	_run(pipeline, uset, _groups(NPAIRS32))
	var got := rd.buffer_get_data(buf_o).to_int32_array()
	var expected := _expected32(a, b)
	if got.size() != expected.size():
		print("RESULT int32 ops: size mismatch, gpu %d cpu %d" % [got.size(), expected.size()])
	else:
		var total := _report_mismatches32(a, b, got, expected)
		_mod_semantics32(a, b, got)
		print("RESULT int32 ops: %d mismatches in %d comparisons" % [total, got.size()])
	_free_all([uset, pipeline, shader, buf_a, buf_b, buf_o])


# --- (b) 64-bit integer ops --------------------------------------------------

func _fill_pairs64(a: PackedInt64Array, b: PackedInt64Array) -> void:
	## Every pair of the edge values first (INT64_MIN left out: INT64_MIN / -1
	## is undefined on both sides), then seeded random values of magnitude up
	## to 2^63 - 1 with a random sign.
	var edges: Array[int] = [
		0, 1, -1, 2, 3, -3, 0x7FFFFFFF, -0x80000000, 0xFFFFFFFF, 0x100000001,
		2 ** 53 + 1, -(2 ** 53 + 1), 2 ** 62, -(2 ** 62), 9223372036854775807,
		3 * (2 ** 40), -(2 ** 35), 0x123456789ABCDEF,
	]
	for x in edges:
		for y in edges:
			a.append(x)
			b.append(y)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	while a.size() < NPAIRS64:
		a.append(_random64(rng))
		b.append(_random64(rng))


func _random64(rng: RandomNumberGenerator) -> int:
	var hi := rng.randi() >> 1
	var lo := rng.randi()
	var value := hi * TWO32 + lo
	if rng.randi() & 1 == 1:
		value = -value
	return value


func _expected64(a: PackedInt64Array, b: PackedInt64Array) -> PackedInt64Array:
	## GDScript int64: multiply and add wrap, division truncates toward zero,
	## modulo takes the sign of the dividend. Zero divisors replaced by 1.
	var out := PackedInt64Array()
	out.resize(a.size() * SLOTS64)
	for i in range(a.size()):
		var x := a[i]
		var y := b[i]
		var ynz: Variant = 1 if y == 0 else y
		var base := i * SLOTS64
		out[base] = x * y
		var q: int = x / ynz
		out[base + 1] = q
		var r: int = x % ynz
		out[base + 2] = r
		out[base + 3] = x + y
	return out


func _mod_semantics64(a: PackedInt64Array, b: PackedInt64Array, got: PackedInt64Array) -> void:
	## The same characterisation for the 64-bit modulo slot.
	var truncated := 0
	var floored := 0
	var neither := 0
	for i in range(NPAIRS64):
		var x := a[i]
		var y := b[i]
		var ynz := 1 if y == 0 else y
		var g := got[i * SLOTS64 + 2]
		var t := x % ynz
		var f := posmod(x, ynz)
		if g == t:
			truncated += 1
		if g == f:
			floored += 1
		if g != t and g != f:
			neither += 1
	print("  mod semantics: gpu equals truncated remainder (sign of dividend) in %d, floored modulo (posmod, sign of divisor) in %d, neither in %d of %d pairs" % [truncated, floored, neither, NPAIRS64])


func _probe_int64() -> void:
	print("--- (b) 64-bit integer ops in the shader: %d pairs x %d ops (324 edge pairs, then seeded random) ---" % [NPAIRS64, SLOTS64])
	var used := "int64_ops_ext.glsl (GL_EXT_shader_explicit_arithmetic_types_int64)"
	var shader := _compile("int64_ops_ext.glsl")
	if not shader.is_valid():
		used = "int64_ops_arb.glsl (GL_ARB_gpu_shader_int64)"
		shader = _compile("int64_ops_arb.glsl")
	if not shader.is_valid():
		print("RESULT int64 shader: neither extension form produced a shader; not run")
		return
	print("  int64 shader in use: %s" % used)
	var a := PackedInt64Array()
	var b := PackedInt64Array()
	_fill_pairs64(a, b)
	var out_bytes := PackedByteArray()
	out_bytes.resize(NPAIRS64 * SLOTS64 * 8)
	var buf_a := _buffer(a.to_byte_array())
	var buf_b := _buffer(b.to_byte_array())
	var buf_o := _buffer(out_bytes)
	var uset := _uniform_set(shader, [buf_a, buf_b, buf_o])
	var pipeline := rd.compute_pipeline_create(shader)
	_run(pipeline, uset, _groups(NPAIRS64))
	var got := rd.buffer_get_data(buf_o).to_int64_array()
	var expected := _expected64(a, b)
	if got.size() != expected.size():
		print("RESULT int64 ops: size mismatch, gpu %d cpu %d" % [got.size(), expected.size()])
	else:
		var total := 0
		for slot in range(SLOTS64):
			var mismatches := 0
			var first := -1
			for i in range(NPAIRS64):
				var k := i * SLOTS64 + slot
				if got[k] != expected[k]:
					mismatches += 1
					if first < 0:
						first = i
			total += mismatches
			var line := "  %-4s mismatches %4d" % [SLOT_NAMES64[slot], mismatches]
			if first >= 0:
				var k := first * SLOTS64 + slot
				line += " | first at pair %d: a=%d b=%d gpu=%d (0x%s) cpu=%d (0x%s)" % [first, a[first], b[first], got[k], _hex64(got[k]), expected[k], _hex64(expected[k])]
			print(line)
		_mod_semantics64(a, b, got)
		print("RESULT int64 ops: %d mismatches in %d comparisons" % [total, got.size()])
	_free_all([uset, pipeline, shader, buf_a, buf_b, buf_o])


# --- (c) dispatch cost and (d) determinism -----------------------------------

func _in_bump(x: int, y: int) -> bool:
	return absi(x - CX) <= BUMP_HALF and absi(y - CY) <= BUMP_HALF


func _init_state() -> PackedInt32Array:
	## Probe 1's initial pattern in int32: 2^20 everywhere, 9 * 2^20 in the
	## central 17x17 bump.
	var s := PackedInt32Array()
	s.resize(N)
	for y in range(H):
		for x in range(W):
			var value := ONE
			if _in_bump(x, y):
				value += BUMP_HEIGHT * ONE
			s[y * W + x] = value
	return s


func _sum32(s: PackedInt32Array) -> int:
	var acc := 0
	for value in s:
		acc += value
	return acc


func _cpu_ticks(initial: PackedInt32Array, ticks: int) -> PackedInt32Array:
	## diffuse_int32.glsl in GDScript int64, every stored value wrapped to
	## int32 by _s32; division through a Variant divisor (see probe 1).
	var divisor: Variant = DIVISOR
	var state := initial.duplicate()
	var next := initial.duplicate()
	for _tick in range(ticks):
		for y in range(H):
			for x in range(W):
				var i := y * W + x
				var c := state[i]
				var acc := 0
				if x > 0:
					var fl: int = (state[i - 1] - c) / divisor
					acc += fl
				if x < W - 1:
					var fr: int = (state[i + 1] - c) / divisor
					acc += fr
				if y > 0:
					var fu: int = (state[i - W] - c) / divisor
					acc += fu
				if y < H - 1:
					var fd: int = (state[i + W] - c) / divisor
					acc += fd
				next[i] = _s32(c + acc)
		var swap := state
		state = next
		next = swap
	return state


func _probe_dispatch_and_determinism() -> void:
	print("--- (c) dispatch cost: int32 diffusion kernel on %dx%d, %d workgroups of %d ---" % [W, H, _groups(N), LOCAL])
	var shader := _compile("diffuse_int32.glsl")
	if not shader.is_valid():
		print("RESULT dispatch: not run")
		print("RESULT determinism: not run")
		return
	var initial := _init_state()
	var bytes := initial.to_byte_array()
	var buf_a := _buffer(bytes)
	var buf_b := _buffer(bytes)
	var set_ab := _uniform_set(shader, [buf_a, buf_b])
	var set_ba := _uniform_set(shader, [buf_b, buf_a])
	var pipeline := rd.compute_pipeline_create(shader)
	var groups := _groups(N)
	for k in range(4):
		_run(pipeline, set_ab if k % 2 == 0 else set_ba, groups)

	# 1. dispatch + submit + sync + readback, each tick.
	var t0 := Time.get_ticks_usec()
	var bad_reads := 0
	for k in range(DISPATCHES):
		var ab := k % 2 == 0
		_run(pipeline, set_ab if ab else set_ba, groups)
		var data := rd.buffer_get_data(buf_b if ab else buf_a)
		if data.size() != bytes.size():
			bad_reads += 1
	var ms_each := (Time.get_ticks_usec() - t0) / 1000.0

	# 2. dispatch + submit + sync each tick, no readback.
	t0 = Time.get_ticks_usec()
	for k in range(DISPATCHES):
		_run(pipeline, set_ab if k % 2 == 0 else set_ba, groups)
	var ms_sync := (Time.get_ticks_usec() - t0) / 1000.0

	# 3. one compute list of DISPATCHES dispatches, one submit + sync, one readback.
	t0 = Time.get_ticks_usec()
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, pipeline)
	for k in range(DISPATCHES):
		rd.compute_list_bind_uniform_set(cl, set_ab if k % 2 == 0 else set_ba, 0)
		rd.compute_list_dispatch(cl, groups, 1, 1)
		rd.compute_list_add_barrier(cl)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	var batched := rd.buffer_get_data(buf_a)
	var ms_batch := (Time.get_ticks_usec() - t0) / 1000.0

	# 4. readback alone.
	t0 = Time.get_ticks_usec()
	for _k in range(DISPATCHES):
		var data := rd.buffer_get_data(buf_a)
		if data.size() != bytes.size():
			bad_reads += 1
	var ms_read := (Time.get_ticks_usec() - t0) / 1000.0
	print("  %d dispatches, %d bytes per readback, bad reads %d, batched readback %d bytes" % [DISPATCHES, bytes.size(), bad_reads, batched.size()])
	print("  dispatch + submit + sync + readback each: %.3f ms per dispatch" % (ms_each / DISPATCHES))
	print("  dispatch + submit + sync each, no readback: %.3f ms per dispatch" % (ms_sync / DISPATCHES))
	print("  one list of %d dispatches, one sync, one readback: %.3f ms per dispatch" % [DISPATCHES, ms_batch / DISPATCHES])
	print("  readback alone (buffer_get_data): %.3f ms each" % (ms_read / DISPATCHES))
	print("RESULT dispatch: readback-each %.3f ms | sync-each %.3f ms | batched %.3f ms | readback-only %.3f ms (per dispatch)" % [ms_each / DISPATCHES, ms_sync / DISPATCHES, ms_batch / DISPATCHES, ms_read / DISPATCHES])

	print("--- (d) determinism: %d ticks, GPU int32 kernel vs GDScript int64 wrapped to int32 ---" % DET_TICKS)
	var err := rd.buffer_update(buf_a, 0, bytes.size(), bytes)
	var uploaded := rd.buffer_get_data(buf_a)
	print("  state re-uploaded: %s, verified by readback: %s" % [error_string(err), uploaded == bytes])
	for k in range(DET_TICKS):
		_run(pipeline, set_ab if k % 2 == 0 else set_ba, groups)
	var gpu_bytes := rd.buffer_get_data(buf_a if DET_TICKS % 2 == 0 else buf_b)
	var gpu_state := gpu_bytes.to_int32_array()
	var cpu_state := _cpu_ticks(initial, DET_TICKS)
	var cpu_bytes := cpu_state.to_byte_array()
	var differing := 0
	var max_diff := 0
	for i in range(N):
		var d := absi(gpu_state[i] - cpu_state[i])
		if d > 0:
			differing += 1
		max_diff = maxi(max_diff, d)
	var centre := CY * W + CX
	print("  sum before %d | gpu sum after %d | cpu sum after %d | centre gpu %d cpu %d" % [_sum32(initial), _sum32(gpu_state), _sum32(cpu_state), gpu_state[centre], cpu_state[centre]])
	print("  cells differing: %d of %d, max |diff| %d" % [differing, N, max_diff])
	var gpu_fnv := _fnv1a(gpu_bytes)
	var cpu_fnv := _fnv1a(cpu_bytes)
	print("  hash(): gpu %d cpu %d | FNV-1a 64: gpu %s cpu %s" % [hash(gpu_bytes), hash(cpu_bytes), _hex64(gpu_fnv), _hex64(cpu_fnv)])
	print("RESULT determinism: hashes %s, bytes equal %s" % ["MATCH" if gpu_fnv == cpu_fnv and hash(gpu_bytes) == hash(cpu_bytes) else "DIFFER", gpu_bytes == cpu_bytes])
	_free_all([set_ab, set_ba, pipeline, shader, buf_a, buf_b])


# --- (e) readback cost --------------------------------------------------------

func _pattern_bytes(size: int) -> PackedByteArray:
	## size bytes of int32 words, word i holding i, so that a read of
	## another range or of stale data differs from what was written.
	var words := PackedInt32Array()
	words.resize(size / 4)
	for i in range(words.size()):
		words[i] = i
	return words.to_byte_array()


func _time_reads(buffer: RID, offset: int, size: int, expected: PackedByteArray) -> Array:
	## READS timed buffer_get_data calls of size bytes at offset, after one
	## untimed call: [mean ms, max ms, min ms, bad reads]. Every read is
	## compared with the bytes written, outside the timing.
	var bad := 0 if rd.buffer_get_data(buffer, offset, size) == expected else 1
	var total := 0
	var worst := 0
	var best := -1
	for _k in range(READS):
		var t0 := Time.get_ticks_usec()
		var data := rd.buffer_get_data(buffer, offset, size)
		var dt := Time.get_ticks_usec() - t0
		total += dt
		worst = maxi(worst, dt)
		best = dt if best < 0 else mini(best, dt)
		if data != expected:
			bad += 1
	return [total / 1000.0 / READS, worst / 1000.0, best / 1000.0, bad]


func _time_split_reads() -> Array:
	## READS timed rounds, after one untimed round, of one buffer_get_data
	## per buffer over SPLIT_BUFFERS buffers that hold READ_GATE_BYTES
	## between them: [mean ms, max ms, min ms, bad reads] per round.
	var part_size := READ_GATE_BYTES / SPLIT_BUFFERS
	var bytes := _pattern_bytes(part_size)
	var buffers: Array[RID] = []
	for _b in range(SPLIT_BUFFERS):
		buffers.append(_buffer(bytes))
	var bad := 0
	var total := 0
	var worst := 0
	var best := -1
	for k in range(READS + 1):
		var t0 := Time.get_ticks_usec()
		var datas: Array[PackedByteArray] = []
		for buffer in buffers:
			datas.append(rd.buffer_get_data(buffer))
		var dt := Time.get_ticks_usec() - t0
		for data in datas:
			if data != bytes:
				bad += 1
		if k > 0:
			total += dt
			worst = maxi(worst, dt)
			best = dt if best < 0 else mini(best, dt)
	_free_all(buffers)
	return [total / 1000.0 / READS, worst / 1000.0, best / 1000.0, bad]


func _probe_readback() -> void:
	print("--- (e) readback cost: buffer_get_data, %d reads per size after one untimed read ---" % READS)
	var parts := PackedStringArray()
	var gate_mean := -1.0
	var gate_max := -1.0
	for size in READ_SIZES:
		var bytes := _pattern_bytes(size)
		var buf := _buffer(bytes)
		var whole := _time_reads(buf, 0, size, bytes)
		print("  %7d bytes: mean %.3f ms, max %.3f ms, min %.3f ms, bad reads %d" % [size, whole[0], whole[1], whole[2], whole[3]])
		parts.append("%d bytes mean %.3f max %.3f" % [size, whole[0], whole[1]])
		if size == READ_GATE_BYTES:
			gate_mean = whole[0]
			gate_max = whole[1]
		if size == READ_SIZES[READ_SIZES.size() - 1]:
			var part := _time_reads(buf, RANGE_OFFSET, RANGE_BYTES, bytes.slice(RANGE_OFFSET, RANGE_OFFSET + RANGE_BYTES))
			print("  %7d bytes at offset %d of the %d-byte buffer: mean %.3f ms, max %.3f ms, min %.3f ms, bad reads %d" % [
				RANGE_BYTES, RANGE_OFFSET, size, part[0], part[1], part[2], part[3]])
			parts.append("%d of %d bytes mean %.3f max %.3f" % [RANGE_BYTES, size, part[0], part[1]])
		_free_all([buf])
	var split := _time_split_reads()
	print("  %7d bytes as %d buffers of %d: mean %.3f ms, max %.3f ms, min %.3f ms for the %d reads, bad reads %d" % [
		READ_GATE_BYTES, SPLIT_BUFFERS, READ_GATE_BYTES / SPLIT_BUFFERS, split[0], split[1], split[2], SPLIT_BUFFERS, split[3]])
	parts.append("%d bytes in %d buffers mean %.3f max %.3f" % [READ_GATE_BYTES, SPLIT_BUFFERS, split[0], split[1]])
	print("RESULT readback: %s (ms)" % " | ".join(parts))
	print("GATE readback of %d bytes within %.1f ms (mean): %s (mean %.3f ms, max %.3f ms)" % [
		READ_GATE_BYTES, READ_GATE_MS, "PASS" if gate_mean >= 0.0 and gate_mean <= READ_GATE_MS else "FAIL", gate_mean, gate_max])
