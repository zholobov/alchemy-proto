class_name LiquidParity
extends RefCounted
## The parity harness of the GPU tests (liquids design 2026-11-02, section
## 9, T8: "the twin and the GPU hash-identical at every tick boundary ...
## a debugging switch reads back and compares every buffer after every
## substep"; exact S6; plan Task 17). compare tells whether two
## LiquidStates, the twin's and the one LiquidGpuSolver.download_state
## read back, are the same word for word, and names the first difference;
## copy_of is the copy a twin's stage runs on while the GPU's runs on the
## upload (plan Task 18); device_or_skip is the gate of every GPU test,
## the counted SKIP of a headless run; pattern_state is the fixture that
## tells every buffer and every index apart. All four walk the one list
## the GPU solver's buffers are built from (LiquidGpuSolver.buffer_rows,
## SCALARS, SPIGOT_KEYS and SHAPE), so an array the state gains is
## compared and copied as soon as it has its line there. Not a test: no
## test_ prefix, and tests/unit/test_liquid_gpu_frame.gd proves compare on
## states it must tell apart and copy_of on a state it must not share.

## The SKIP result's msg: it begins with SKIP, the integration runner's
## rule, and says how to run the test.
const SKIP_MSG := "SKIP: no local RenderingDevice (a headless run, or a machine without one); run windowed: godot --path . -d --script tests/integration/run_integration_tests.gd"


static func compare(twin: LiquidState, gpu: LiquidState) -> String:
	## "equal" when the two states hold the same shape, the same scalars
	## and the same words in every array of the list, else the first
	## difference, looked for in that order: the shape (SHAPE), the scalars
	## (SCALARS, then the spigot's keys, on read as 0 or 1), the arrays in
	## the list's order, each by its size and then by its lowest differing
	## index. A difference reads "name: twin a, gpu b" for a scalar,
	## "name: size twin n, gpu m" for a size and "name[index]: twin a, gpu
	## b" for a word; a state that is missing, a spigot without one of its
	## keys and a listed name the state has no array for are named too.
	if twin == null:
		return "twin: no state"
	if gpu == null:
		return "gpu: no state"
	for key in LiquidGpuSolver.SHAPE:
		var a: int = twin.get(key)
		var b: int = gpu.get(key)
		if a != b:
			return "%s: twin %d, gpu %d" % [key, a, b]
	for key in LiquidGpuSolver.SCALARS:
		var a: int = twin.get(key)
		var b: int = gpu.get(key)
		if a != b:
			return "%s: twin %d, gpu %d" % [key, a, b]
	for key in LiquidGpuSolver.SPIGOT_KEYS:
		if not twin.spigot.has(key):
			return "spigot.%s: missing from twin" % key
		if not gpu.spigot.has(key):
			return "spigot.%s: missing from gpu" % key
		var a := LiquidGpuSolver.spigot_word(twin, key)
		var b := LiquidGpuSolver.spigot_word(gpu, key)
		if a != b:
			return "spigot.%s: twin %d, gpu %d" % [key, a, b]
	for row in LiquidGpuSolver.buffer_rows(twin.width, twin.height, twin.sub_cap, LiquidGpuSolver.capacity_of(twin.width, twin.height)):
		var array_name: String = row[0]
		var held_a: Variant = twin.get(array_name)
		var held_b: Variant = gpu.get(array_name)
		if not held_a is PackedInt32Array or not held_b is PackedInt32Array:
			return "%s: not an array of the state" % array_name
		var a: PackedInt32Array = held_a
		var b: PackedInt32Array = held_b
		if a.size() != b.size():
			return "%s: size twin %d, gpu %d" % [array_name, a.size(), b.size()]
		if a != b:
			for i in range(a.size()):
				if a[i] != b[i]:
					return "%s[%d]: twin %d, gpu %d" % [array_name, i, a[i], b[i]]
	return "equal"


static func copy_of(s: LiquidState) -> LiquidState:
	## A state equal to s that shares nothing with it (plan Task 18: "run
	## the twin's stage on a copy and the GPU's on the uploaded copy"): the
	## shape, every array of the one list duplicated (a PackedInt32Array
	## assigned whole would be the same array, and the copy would follow
	## every later store of the original), the scalars, and the spigot's
	## dictionary duplicated. compare(s, copy_of(s)) reads "equal", and a
	## stage run on the copy leaves s as it was.
	var c := LiquidState.new(s.width, s.height, s.sub_cap)
	for row in LiquidGpuSolver.buffer_rows(s.width, s.height, s.sub_cap, LiquidGpuSolver.capacity_of(s.width, s.height)):
		var array_name: String = row[0]
		var held: PackedInt32Array = s.get(array_name)
		c.set(array_name, held.duplicate())
	for key in LiquidGpuSolver.SCALARS:
		c.set(key, s.get(key))
	c.spigot = s.spigot.duplicate()
	return c


static func device_or_skip() -> Dictionary:
	## The gate of a GPU test (design 9: skipped headless with a printed
	## SKIP line that the runner counts, never a silent pass): {} when this
	## run can make a local RenderingDevice, the device made to find out
	## freed at once (the solver under test makes its own); else the SKIP
	## result, {name: "", pass: false, msg: SKIP_MSG}, whose name the test
	## fills in before it returns it. pass is false: a skip is not a pass,
	## and a runner that did not know the SKIP rule would count it as a
	## failure.
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null:
		return {"name": "", "pass": false, "msg": SKIP_MSG}
	rd.free()
	return {}


static func pattern_state(width: int, height: int, sub_cap: int, live: int, listed: int, pattern_seed: int) -> LiquidState:
	## A state for round-trip tests in which every word says where it
	## belongs: the array at place k of the list holds FixedMath.hash32(
	## pattern_seed, k, i, 0) at index i, stored as its 32-bit pattern (so
	## both signs occur), the particle buffer live * PARTICLE_WORDS words
	## and cell_particles `listed` words (a list's length is its own: after
	## a compaction it is not the live count), every other array the words
	## the state gives it. live is live, flag 1, the spigot on, and the
	## spigot's seven integers and the two spigot sums are the hash's draws
	## 1 to 9 of place -1 as signed words, 0 replaced by 1, so no scalar is
	## at its default. The words are a pattern, not a scene: an amount here
	## is any word, and no stage is meant to run on it.
	var s := LiquidState.new(width, height, sub_cap)
	var rows := LiquidGpuSolver.buffer_rows(width, height, sub_cap, LiquidGpuSolver.capacity_of(width, height))
	for k in range(rows.size()):
		var array_name: String = rows[k][0]
		var held: PackedInt32Array = s.get(array_name)
		var values := PackedInt32Array()
		values.resize(LiquidGpuSolver.used_words(array_name, held.size(), live, listed))
		for i in range(values.size()):
			values[i] = FixedMath.hash32(pattern_seed, k, i, 0)
		s.set(array_name, values)
	s.live = live
	s.flag = 1
	s.spigot_amount = _draw(pattern_seed, 1)
	s.spigot_energy = _draw(pattern_seed, 2)
	var draw := 3
	for key in LiquidGpuSolver.SPIGOT_KEYS:
		if key == "on":
			s.spigot[key] = true
		else:
			s.spigot[key] = _draw(pattern_seed, draw)
			draw += 1
	return s


static func _draw(pattern_seed: int, draw: int) -> int:
	## The hash's draw for a scalar as a signed word that is not 0.
	var word := PackedInt32Array([FixedMath.hash32(pattern_seed, -1, draw, 0)])[0]
	return 1 if word == 0 else word
