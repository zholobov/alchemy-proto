extends SceneTree
## Exact-arithmetic research, probe 1: CPU throughput of one diffusion-like
## pass over the 96x72 grid (4-neighbour links, snapshot -> flux -> apply) in
## three arithmetic forms of identical loop shape:
##   A  PackedFloat32Array state, flux = 0.2 * diff             (float multiply)
##   B  PackedInt64Array state,   flux = diff / 5               (integer division)
##   C  PackedInt64Array state,   flux = (diff * 52429) >> 18   (multiply and shift)
## Prints per-run totals, the median ms per tick, the sum of the state before
## and after the ticks (float64 accumulator for A, exact for B and C), a
## comparison of the final states, and a micro-benchmark of the bare
## operations. Not a unit test. Usage:
##   godot --path . --headless --script tests/perf/exact_arith/cpu_throughput.gd

const W := 96
const H := 72
const N := W * H
const CX := W >> 1
const CY := H >> 1
const TICKS := 200
const RUNS := 3
## The fixed-point unit of the integer variants: 1.0 is 2^20.
const ONE := 1 << 20
## Cells within BUMP_HALF of the centre start BUMP_HEIGHT above the base.
const BUMP_HALF := 8
const BUMP_HEIGHT := 8
const RATE := 0.2
const DIVISOR := 5
## 52429 / 2^18 = 0.2000007629...
const SHIFT_MUL := 52429
const SHIFT_BITS := 18
const MICRO_ITERS := 1000000


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	print("=== exact_arith probe 1: cpu_throughput ===")
	var v: Dictionary = Engine.get_version_info()
	print("Godot %s | debug build %s | arch %s | cpu %s" % [v["string"], OS.is_debug_build(), Engine.get_architecture_name(), OS.get_processor_name()])
	print("grid %dx%d = %d cells | %d ticks per run | %d runs | fixed-point unit 2^20" % [W, H, N, TICKS, RUNS])
	var nbs := _neighbours()
	var final_a := _variant_a(nbs)
	var final_b := _variant_b(nbs)
	var final_c := _variant_c(nbs)
	_compare(final_a, final_b, final_c)
	_micro()
	quit(0)


func _neighbours() -> PackedInt32Array:
	## Four neighbour indices per cell (left, right, up, down), -1 out of bounds.
	var nbs := PackedInt32Array()
	nbs.resize(N * 4)
	for y in range(H):
		for x in range(W):
			var cell := y * W + x
			var base := cell * 4
			nbs[base] = cell - 1 if x > 0 else -1
			nbs[base + 1] = cell + 1 if x < W - 1 else -1
			nbs[base + 2] = cell - W if y > 0 else -1
			nbs[base + 3] = cell + W if y < H - 1 else -1
	return nbs


func _in_bump(x: int, y: int) -> bool:
	return absi(x - CX) <= BUMP_HALF and absi(y - CY) <= BUMP_HALF


func _init_float() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(N)
	for y in range(H):
		for x in range(W):
			var value := 1.0
			if _in_bump(x, y):
				value += float(BUMP_HEIGHT)
			s[y * W + x] = value
	return s


func _init_int() -> PackedInt64Array:
	var s := PackedInt64Array()
	s.resize(N)
	for y in range(H):
		for x in range(W):
			var value := ONE
			if _in_bump(x, y):
				value += BUMP_HEIGHT * ONE
			s[y * W + x] = value
	return s


func _sum_float(s: PackedFloat32Array) -> float:
	## float64 accumulator over the float32 slots.
	var acc := 0.0
	for value in s:
		acc += value
	return acc


func _sum_int(s: PackedInt64Array) -> int:
	var acc := 0
	for value in s:
		acc += value
	return acc


func _median(values: Array[float]) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[sorted.size() >> 1]


# --- variant A: float32 state, float multiply -------------------------------

func _tick_a(state: PackedFloat32Array, delta: PackedFloat32Array, nbs: PackedInt32Array, rate: float) -> void:
	var snap := state.duplicate()
	for cell in range(N):
		var sc := snap[cell]
		var base := cell * 4
		var acc := 0.0
		for k in range(4):
			var nb := nbs[base + k]
			if nb < 0:
				continue
			acc += rate * (snap[nb] - sc)
		delta[cell] = acc
	for cell in range(N):
		state[cell] = state[cell] + delta[cell]


func _variant_a(nbs: PackedInt32Array) -> PackedFloat32Array:
	print("--- A: PackedFloat32Array, flux = %.1f * diff ---" % RATE)
	var state := PackedFloat32Array()
	var per_tick: Array[float] = []
	for run in range(RUNS):
		state = _init_float()
		var delta := PackedFloat32Array()
		delta.resize(N)
		var sum_before := _sum_float(state)
		var t0 := Time.get_ticks_usec()
		for _tick in range(TICKS):
			_tick_a(state, delta, nbs, RATE)
		var total_ms := (Time.get_ticks_usec() - t0) / 1000.0
		per_tick.append(total_ms / TICKS)
		var sum_after := _sum_float(state)
		print("  run %d: total %.1f ms | %.3f ms/tick | sum before %.9f after %.9f (drift %.9f)" % [run + 1, total_ms, total_ms / TICKS, sum_before, sum_after, sum_after - sum_before])
	print("RESULT A float32 multiply: median %.3f ms/tick" % _median(per_tick))
	return state


# --- variant B: int64 state, integer division --------------------------------

func _tick_b(state: PackedInt64Array, delta: PackedInt64Array, nbs: PackedInt32Array, divisor: Variant) -> void:
	## `divisor` is Variant-typed on purpose: a typed int / int division emits
	## the INTEGER_DIVISION analyzer warning and this project never suppresses
	## warnings. The engine compiles typed int division through the same
	## general operator opcode (gdscript_byte_codegen.cpp skips the validated
	## evaluator for int division and modulo, so the zero check runs), so the
	## cost measured here is representative of typed `diff / 5`.
	var snap := state.duplicate()
	for cell in range(N):
		var sc := snap[cell]
		var base := cell * 4
		var acc := 0
		for k in range(4):
			var nb := nbs[base + k]
			if nb < 0:
				continue
			var flux: int = (snap[nb] - sc) / divisor
			acc += flux
		delta[cell] = acc
	for cell in range(N):
		state[cell] = state[cell] + delta[cell]


func _variant_b(nbs: PackedInt32Array) -> PackedInt64Array:
	print("--- B: PackedInt64Array, flux = diff / %d (integer division, truncation toward zero) ---" % DIVISOR)
	var divisor: Variant = DIVISOR
	var state := PackedInt64Array()
	var per_tick: Array[float] = []
	for run in range(RUNS):
		state = _init_int()
		var delta := PackedInt64Array()
		delta.resize(N)
		var sum_before := _sum_int(state)
		var t0 := Time.get_ticks_usec()
		for _tick in range(TICKS):
			_tick_b(state, delta, nbs, divisor)
		var total_ms := (Time.get_ticks_usec() - t0) / 1000.0
		per_tick.append(total_ms / TICKS)
		var sum_after := _sum_int(state)
		print("  run %d: total %.1f ms | %.3f ms/tick | sum before %d after %d (drift %d)" % [run + 1, total_ms, total_ms / TICKS, sum_before, sum_after, sum_after - sum_before])
	print("RESULT B int64 division: median %.3f ms/tick" % _median(per_tick))
	return state


# --- variant C: int64 state, multiply and shift ------------------------------

func _tick_c(state: PackedInt64Array, delta: PackedInt64Array, nbs: PackedInt32Array) -> void:
	var snap := state.duplicate()
	for cell in range(N):
		var sc := snap[cell]
		var base := cell * 4
		var acc := 0
		for k in range(4):
			var nb := nbs[base + k]
			if nb < 0:
				continue
			acc += ((snap[nb] - sc) * SHIFT_MUL) >> SHIFT_BITS
		delta[cell] = acc
	for cell in range(N):
		state[cell] = state[cell] + delta[cell]


func _variant_c(nbs: PackedInt32Array) -> PackedInt64Array:
	print("--- C: PackedInt64Array, flux = (diff * %d) >> %d (arithmetic shift, floors) ---" % [SHIFT_MUL, SHIFT_BITS])
	var state := PackedInt64Array()
	var per_tick: Array[float] = []
	for run in range(RUNS):
		state = _init_int()
		var delta := PackedInt64Array()
		delta.resize(N)
		var sum_before := _sum_int(state)
		var t0 := Time.get_ticks_usec()
		for _tick in range(TICKS):
			_tick_c(state, delta, nbs)
		var total_ms := (Time.get_ticks_usec() - t0) / 1000.0
		per_tick.append(total_ms / TICKS)
		var sum_after := _sum_int(state)
		print("  run %d: total %.1f ms | %.3f ms/tick | sum before %d after %d (drift %d)" % [run + 1, total_ms, total_ms / TICKS, sum_before, sum_after, sum_after - sum_before])
	print("RESULT C int64 multiply-shift: median %.3f ms/tick" % _median(per_tick))
	return state


# --- final states ------------------------------------------------------------

func _compare(a: PackedFloat32Array, b: PackedInt64Array, c: PackedInt64Array) -> void:
	print("--- final states after %d ticks (fixed-point units of 2^-20) ---" % TICKS)
	var max_ab := 0
	var max_bc := 0
	var differing_ab := 0
	var differing_bc := 0
	for cell in range(N):
		var a_fixed := roundi(a[cell] * ONE)
		var d_ab := absi(a_fixed - b[cell])
		var d_bc := absi(b[cell] - c[cell])
		if d_ab > 0:
			differing_ab += 1
		if d_bc > 0:
			differing_bc += 1
		max_ab = maxi(max_ab, d_ab)
		max_bc = maxi(max_bc, d_bc)
	var centre := CY * W + CX
	print("  centre cell: A %.9f (= %d fixed) | B %d | C %d" % [a[centre], roundi(a[centre] * ONE), b[centre], c[centre]])
	print("  A (float32) vs B (int div): %d of %d cells differ, max |diff| %d units" % [differing_ab, N, max_ab])
	print("  B (int div) vs C (shift):   %d of %d cells differ, max |diff| %d units" % [differing_bc, N, max_bc])


# --- micro-benchmark of the bare operations ----------------------------------

func _micro() -> void:
	print("--- micro-benchmark: %d iterations, v = i - %d (half the values negative) ---" % [MICRO_ITERS, MICRO_ITERS >> 1])
	var half := MICRO_ITERS >> 1
	var divisor: Variant = DIVISOR
	var acc := 0
	var t0 := Time.get_ticks_usec()
	for i in range(MICRO_ITERS):
		acc += i - half
	var ms_add := (Time.get_ticks_usec() - t0) / 1000.0
	print("  int add only (loop baseline):      %7.1f ms  (%.1f ns/iter)  acc %d" % [ms_add, ms_add * 1000000.0 / MICRO_ITERS, acc])
	acc = 0
	t0 = Time.get_ticks_usec()
	for i in range(MICRO_ITERS):
		acc += ((i - half) * SHIFT_MUL) >> SHIFT_BITS
	var ms_shift := (Time.get_ticks_usec() - t0) / 1000.0
	print("  int multiply + shift (typed):      %7.1f ms  (%.1f ns/iter)  acc %d" % [ms_shift, ms_shift * 1000000.0 / MICRO_ITERS, acc])
	acc = 0
	t0 = Time.get_ticks_usec()
	for i in range(MICRO_ITERS):
		var q: int = (i - half) / divisor
		acc += q
	var ms_div := (Time.get_ticks_usec() - t0) / 1000.0
	print("  int division (Variant divisor):    %7.1f ms  (%.1f ns/iter)  acc %d" % [ms_div, ms_div * 1000000.0 / MICRO_ITERS, acc])
	var facc := 0.0
	t0 = Time.get_ticks_usec()
	for i in range(MICRO_ITERS):
		facc += (i - half) * RATE
	var ms_fmul := (Time.get_ticks_usec() - t0) / 1000.0
	print("  float multiply (typed):            %7.1f ms  (%.1f ns/iter)  acc %.1f" % [ms_fmul, ms_fmul * 1000000.0 / MICRO_ITERS, facc])
	facc = 0.0
	t0 = Time.get_ticks_usec()
	for i in range(MICRO_ITERS):
		facc += float(i - half) / 5.0
	var ms_fdiv := (Time.get_ticks_usec() - t0) / 1000.0
	print("  float division (typed):            %7.1f ms  (%.1f ns/iter)  acc %.1f" % [ms_fdiv, ms_fdiv * 1000000.0 / MICRO_ITERS, facc])
