extends SceneTree
## Exact-arithmetic research, probe 2: integer and float semantics of this
## Godot build, measured at runtime. Operands live in variables so that the
## analyzer cannot fold them at compile time. Prints facts only; not a unit
## test. Usage:
##   godot --path . --headless --script tests/perf/exact_arith/cpu_overflow.gd

const INT64_MAX := 9223372036854775807


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	print("=== exact_arith probe 2: cpu_overflow ===")
	var v: Dictionary = Engine.get_version_info()
	print("Godot %s | debug build %s | arch %s | cpu %s" % [v["string"], OS.is_debug_build(), Engine.get_architecture_name(), OS.get_processor_name()])
	_int64_wrap()
	_int32_store()
	_division_and_modulo()
	_shifts()
	_float32_storage()
	_float_precision()
	_untyped_path()
	quit(0)


func _int64_wrap() -> void:
	print("--- (a) int64 overflow, typed int operands ---")
	var max_int: int = INT64_MAX
	var one: int = 1
	print("  9223372036854775807 + 1 = %d" % (max_int + one))
	var two_62: int = 2 ** 62
	var four: int = 4
	print("  2**62 * 4 = %d" % (two_62 * four))
	var neg_max: int = -INT64_MAX
	var two: int = 2
	print("  -9223372036854775807 - 2 = %d" % (neg_max - two))
	var min_int: int = neg_max - one
	print("  INT64_MIN = %d | absi(INT64_MIN) = %d | -INT64_MIN = %d" % [min_int, absi(min_int), -min_int])
	print("  INT64_MAX * INT64_MAX = %d | INT64_MAX * 2 = %d" % [max_int * max_int, max_int * two])
	var ints_are_64 := int(two_62) == 4611686018427387904
	print("  2**62 round-trips through int: %s (GDScript int is 64-bit)" % ints_are_64)


func _int32_store() -> void:
	print("--- (b) PackedInt32Array store: int64 value written to an int32 slot ---")
	var values: Array[int] = [2 ** 40 + 5, -(2 ** 31) - 1, 2 ** 31, 2 ** 31 - 1, -(2 ** 31), 2 ** 32 + 7, -1, 2 ** 63 - 1]
	var p := PackedInt32Array()
	for value in values:
		p.append(value)
	for i in range(values.size()):
		var note := "unchanged" if p[i] == values[i] else "CHANGED"
		print("  append %d -> read back %d (%s)" % [values[i], p[i], note])
	var q := PackedInt32Array([0])
	q[0] = 2 ** 40 + 5
	print("  index assignment of 2**40 + 5 -> read back %d" % q[0])
	var bytes := PackedByteArray()
	bytes.append(300)
	print("  PackedByteArray append 300 -> read back %d" % bytes[0])


func _division_and_modulo() -> void:
	print("--- (c) integer division and modulo with negative operands ---")
	print("  (typed int / int emits the INTEGER_DIVISION analyzer warning, so the")
	print("   dividend and divisor below are Variant-typed; the engine evaluates")
	print("   typed int division through the same general operator path)")
	var m7: Variant = -7
	var p7: Variant = 7
	var p2: Variant = 2
	var m2: Variant = -2
	print("  -7 / 2 = %s" % (m7 / p2))
	print("  -7 %% 2 = %s" % (m7 % p2))
	print("  7 / -2 = %s" % (p7 / m2))
	print("  7 %% -2 = %s" % (p7 % m2))
	print("  -7 / -2 = %s | -7 %% -2 = %s" % [m7 / m2, m7 % m2])
	print("  posmod(-7, 2) = %d | posmod(7, -2) = %d | posmod(-7, -2) = %d" % [posmod(-7, 2), posmod(7, -2), posmod(-7, -2)])
	var t7: int = -7
	var t2: int = 2
	print("  typed -7 %% 2 = %d (typed modulo does not warn)" % (t7 % t2))
	print("  -7.0 / 2.0 = %s | fmod(-7.0, 2.0) = %s | fposmod(-7.0, 2.0) = %s" % [-7.0 / 2.0, fmod(-7.0, 2.0), fposmod(-7.0, 2.0)])
	var f := -3.5
	print("  int(-3.5) = %d | floori(-3.5) = %d | roundi(-3.5) = %d | roundi(-2.5) = %d" % [int(f), floori(f), roundi(f), roundi(f + 1.0)])


func _shifts() -> void:
	print("--- (extra) shifts, typed int operands ---")
	var m7: int = -7
	var one: int = 1
	print("  -7 >> 1 = %d" % (m7 >> one))
	var m1: int = -1
	var s63: int = 63
	print("  -1 >> 63 = %d | -1 >> 64 = %d" % [m1 >> s63, m1 >> (s63 + one)])
	print("  1 << 63 = %d" % (one << s63))
	var s64: int = 64
	print("  1 << 64 = %d | 1 << 65 = %d | 1 << -1 = %d" % [one << s64, one << (s64 + one), one << -one])
	var seven: int = 7
	var mul: int = 52429
	var sh: int = 18
	print("  (7 * 52429) >> 18 = %d | (-7 * 52429) >> 18 = %d" % [(seven * mul) >> sh, (m7 * mul) >> sh])
	var p7: Variant = 7
	var vm7: Variant = -7
	var five: Variant = 5
	print("  7 / 5 = %s | -7 / 5 = %s" % [p7 / five, vm7 / five])


func _float32_storage() -> void:
	print("--- (e) float32 storage ---")
	var p := PackedFloat32Array()
	p.append(0.1)
	print("  store 0.1 in PackedFloat32Array, read back %.10f (%.17f); float64 0.1 is %.17f" % [p[0], p[0], 0.1])
	var p64 := PackedFloat64Array([0.1])
	print("  store 0.1 in PackedFloat64Array, read back %.17f" % p64[0])
	var a := 0.1
	var b := 0.2
	var s := a + b
	print("  float64: 0.1 + 0.2 == 0.3 is %s (0.1 + 0.2 = %.17f)" % [s == 0.3, s])
	var f32 := PackedFloat32Array([0.1, 0.2, 0.3])
	var s32 := PackedFloat32Array([f32[0] + f32[1]])
	print("  float32: 0.1f + 0.2f stored == 0.3f stored is %s (%.10f vs %.10f)" % [s32[0] == f32[2], s32[0], f32[2]])
	var big := PackedFloat32Array([16777217.0, 0.2 * 3.0])
	print("  store 16777217.0 (2^24 + 1) in float32, read back %.1f" % big[0])
	print("  store 0.2 * 3.0 in float32, read back %.17f; float64 value %.17f" % [big[1], 0.2 * 3.0])


func _float_precision() -> void:
	print("--- (f) int64 -> float above 2^53 ---")
	var a: int = 2 ** 53 + 1
	var fa := float(a)
	print("  2**53 + 1 = %d | float(2**53 + 1) = %.1f | int(float(2**53 + 1)) = %d | round trip equal: %s" % [a, fa, int(fa), int(fa) == a])
	var b: int = 1
	print("  float(a) / float(b) with b = 1: %.1f | == float(2**53): %s" % [fa / float(b), fa == float(2 ** 53)])
	var c: int = 2 ** 53 + 3
	var three: Variant = 3
	var exact: int = c / three
	print("  (2**53 + 3) / 3: int = %d | float(2**53 + 3) / 3.0 = %.4f" % [exact, float(c) / 3.0])
	var d: int = 2 ** 60 + 1
	print("  float(2**60 + 1) == float(2**60): %s | int(float(2**60 + 1)) = %d" % [float(d) == float(2 ** 60), int(float(d))])
	var e: int = INT64_MAX
	print("  float(INT64_MAX) = %.1f | int(float(INT64_MAX)) = %d" % [float(e), int(float(e))])


func _untyped_path() -> void:
	print("--- (extra) untyped operator path (Expression, Variant::evaluate), same build ---")
	print("  '7 >> 1' -> %s" % _expr("7 >> 1"))
	print("  '-7 >> 1' -> %s" % _expr("-7 >> 1"))
	print("  '1 << 64' -> %s" % _expr("1 << 64"))
	print("  '7 / 0' -> %s" % _expr("7 / 0"))
	print("  '7 %% 0' -> %s" % _expr("7 % 0"))
	print("  '-7 / 2' -> %s | '-7 %% 2' -> %s" % [_expr("-7 / 2"), _expr("-7 % 2")])
	print("  '9223372036854775807 + 1' -> %s" % _expr("9223372036854775807 + 1"))
	print("  '(-9223372036854775807 - 1) / -1' -> %s" % _expr("(-9223372036854775807 - 1) / -1"))
	print("  '(-9223372036854775807 - 1) %% -1' -> %s" % _expr("(-9223372036854775807 - 1) % -1"))


func _expr(text: String) -> String:
	## Evaluates text through Expression with error printing off, so a failing
	## operation is reported as text instead of an engine error line.
	var e := Expression.new()
	var perr := e.parse(text)
	if perr != OK:
		return "parse error: %s" % e.get_error_text()
	var r: Variant = e.execute([], null, false)
	if e.has_execute_failed():
		return "execute failed: '%s'" % e.get_error_text()
	return str(r)
