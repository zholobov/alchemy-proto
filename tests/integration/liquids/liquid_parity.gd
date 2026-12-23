class_name LiquidParity
extends RefCounted
## The parity harness of the GPU tests (liquids design 2026-11-02, section
## 9, T8: "the twin and the GPU hash-identical at every tick boundary ...
## a debugging switch reads back and compares every buffer after every
## substep"; exact S6; plan Task 17). compare tells whether two
## LiquidStates, the twin's and the one LiquidGpuSolver.download_state
## read back, are the same word for word, and names the first difference;
## differing names every scalar and array in which two states differ;
## copy_of is the copy a twin's stage runs on while the GPU's runs on the
## upload (plan Task 18); twin_copy is the copy of a twin solver, state
## and substep driver, that a test drives beside the device, twin_over a
## fresh twin over a state laid by hand, and stand_at puts the device
## where a twin stands (plan Task 20; through the apply since plan Task
## 21b); stale_fill is a state's copy with words in every particle slot up
## to the capacity, uploaded before the state so that the device's slots
## past `live` hold words (Task 20's fix round 1), and stale_words reads
## those slots back, the shape's own premise (its fix round 2), and
## gathered_words the compaction's scratch (Task 21b's fix round 1); counts_of
## and grown read a solver's two counts of substeps, count is the tallies'
## counter, and text_stage, dispatch_text_stage and free_text_stage run a
## stage compiled from a text on a device of the test's own (each written
## once here since Task 20's fix round 1: two tests held a copy of each);
## compare_readbacks is compare for two BridgeReadbacks, the twin's and
## the device's, over every field the class declares (plan Task 21a);
## device_or_skip is the gate of every GPU test, the counted SKIP of a
## headless run; pattern_state is the fixture that tells every buffer
## and every index apart. The first three and the fixture walk the one
## list the GPU solver's buffers are built from (LiquidGpuFrame.
## buffer_rows, SCALARS, SPIGOT_KEYS and SHAPE), so an array the state
## gains is compared and copied as soon as it has its line there. Not a
## test: no test_ prefix, and tests/unit/test_liquid_gpu_frame.gd proves
## compare and differing on states they must tell apart, copy_of on a
## state it must not share and twin_copy on twins it must drive alike.

## The SKIP result's msg: it begins with SKIP, the integration runner's
## rule, and says how to run the test.
const SKIP_MSG := "SKIP: no local RenderingDevice (a headless run, or a machine without one); run windowed: godot --path . -d --script tests/integration/run_integration_tests.gd"
## The fields of LiquidTwinSolver that its substep driver reads and writes
## beside the state (run_substeps, _run_substep, set_obstacles): the test
## switch, the run seed and the tick the spigot's draws are keyed by, the
## verdict (_asleep), the wake (_woken) and the two counts. The twin keeps
## them to itself; twin_copy and the tests that put the device where a
## twin stands read them by name, here and nowhere else.
const TWIN_DRIVER: PackedStringArray = ["skip_enabled", "_run_seed", "_tick", "_asleep", "_woken", "_substeps_run", "_substeps_skipped"]
const TWIN_TICK := "_tick"
const TWIN_ASLEEP := "_asleep"
const TWIN_WOKEN := "_woken"
## The two fields of the twin solver that an apply leaves for the next
## readback (LiquidTwinSolver.apply): how many spawn entries it took, and
## whether it carried an edit, a merge or a split. A test that needs a
## count the scene's own applies do not give sets the first by name on
## the twin and brings it to the device through a load of the twin's
## save; the boundary's parity reads the second at a hash point to tell a
## tick whose apply merged or split from one that did not.
const TWIN_SPAWNS_TAKEN := "_spawns_taken"
const TWIN_EDITED := "_edited"
## The GPU solver's member that holds its frame (LiquidGpuFrame, whose
## read is the door for the words of a buffer): stale_words reads the
## particle buffer past the live count through it, which no method of the
## solver does.
const SOLVER_FRAME := "_frame"
## The state's array of the slabs' order, which pattern_state fills with a
## permutation of the table's ids and not with draws.
const SLAB_ORDER := "slab_order"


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
	for key in LiquidGpuFrame.SHAPE:
		var a: int = twin.get(key)
		var b: int = gpu.get(key)
		if a != b:
			return "%s: twin %d, gpu %d" % [key, a, b]
	for key in LiquidGpuFrame.SCALARS:
		var a: int = twin.get(key)
		var b: int = gpu.get(key)
		if a != b:
			return "%s: twin %d, gpu %d" % [key, a, b]
	for key in LiquidGpuFrame.SPIGOT_KEYS:
		if not twin.spigot.has(key):
			return "spigot.%s: missing from twin" % key
		if not gpu.spigot.has(key):
			return "spigot.%s: missing from gpu" % key
		var a := LiquidGpuFrame.spigot_word(twin, key)
		var b := LiquidGpuFrame.spigot_word(gpu, key)
		if a != b:
			return "spigot.%s: twin %d, gpu %d" % [key, a, b]
	for row in LiquidGpuFrame.buffer_rows(twin.width, twin.height, twin.sub_cap, LiquidGpuFrame.capacity_of(twin.width, twin.height)):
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


static func differing(a: LiquidState, b: LiquidState) -> PackedStringArray:
	## The names of the scalars and the arrays in which two states of one
	## shape differ, in the order compare looks: the scalars (SCALARS, then
	## the spigot's keys as spigot.<key>), then the arrays of the one list.
	## Empty when compare reads "equal".
	var names := PackedStringArray()
	for key in LiquidGpuFrame.SCALARS:
		if a.get(key) != b.get(key):
			names.append(key)
	for key in LiquidGpuFrame.SPIGOT_KEYS:
		if LiquidGpuFrame.spigot_word(a, key) != LiquidGpuFrame.spigot_word(b, key):
			names.append("spigot." + key)
	for row in LiquidGpuFrame.buffer_rows(a.width, a.height, a.sub_cap, LiquidGpuFrame.capacity_of(a.width, a.height)):
		var array_name: String = row[0]
		var held_a: PackedInt32Array = a.get(array_name)
		var held_b: PackedInt32Array = b.get(array_name)
		if held_a != held_b:
			names.append(array_name)
	return names


static func compare_readbacks(twin: BridgeReadback, gpu: BridgeReadback) -> String:
	## "equal" when two readbacks hold the same value in every field, else
	## the first difference (plan Task 21a: the device's readback against
	## the twin's, field for field). The fields are the script's own
	## variables, read from the class itself in the order it declares
	## them, so a field BridgeReadback gains is compared as soon as it is
	## there. A difference reads "field: twin a, gpu b" for a scalar,
	## "field: size twin n, gpu m" for a size and "field[index]: twin a,
	## gpu b" for an entry of an array or of the overflow list; a readback
	## that is missing is named.
	if twin == null:
		return "twin: no readback"
	if gpu == null:
		return "gpu: no readback"
	for property in twin.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var field: String = property["name"]
		var a: Variant = twin.get(field)
		var b: Variant = gpu.get(field)
		if a is PackedInt32Array or a is PackedInt64Array or a is Array:
			if typeof(a) != typeof(b):
				return "%s: the two are not arrays of one kind" % field
			if a.size() != b.size():
				return "%s: size twin %d, gpu %d" % [field, a.size(), b.size()]
			if a != b:
				for i in range(a.size()):
					if a[i] != b[i]:
						return "%s[%d]: twin %s, gpu %s" % [field, i, str(a[i]), str(b[i])]
		elif a != b:
			return "%s: twin %s, gpu %s" % [field, str(a), str(b)]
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
	for row in LiquidGpuFrame.buffer_rows(s.width, s.height, s.sub_cap, LiquidGpuFrame.capacity_of(s.width, s.height)):
		var array_name: String = row[0]
		var held: PackedInt32Array = s.get(array_name)
		c.set(array_name, held.duplicate())
	for key in LiquidGpuFrame.SCALARS:
		c.set(key, s.get(key))
	c.spigot = s.spigot.duplicate()
	return c


static func twin_copy(twin: LiquidTwinSolver) -> LiquidTwinSolver:
	## A twin solver that stands where `twin` stands and shares nothing
	## with it (plan Task 20: the device is driven beside a twin through a
	## call pattern, and each pattern starts from the same place): its
	## state a copy (copy_of) and its substep driver's fields the
	## original's (TWIN_DRIVER), so that it runs the substeps the original
	## would, skips what it would skip and counts on from its counts. The
	## readback's fields are not carried: a copy is for substeps.
	var c := LiquidTwinSolver.new()
	c.state = copy_of(twin.state)
	for field in TWIN_DRIVER:
		c.set(field, twin.get(field))
	return c


static func sink_tracer(start: LiquidTwinSolver, label: String, failures: PackedStringArray) -> int:
	## The index of sink:1's tracer in the twin `start` built for it
	## (SettlingScenes.build_twin("sink:1")): the one mercury particle the
	## pool was laid with, as SettlingScenes.tracer finds it. When the
	## scene holds no such particle, or more than one, -1 and a failure
	## line under `label`.
	var found: Array[int] = SettlingScenes.tracer(start, "sink:1")["particles"]
	if found.size() != 1:
		failures.append("%s: sink:1 holds %d mercury particles, not the one tracer" % [label, found.size()])
		return -1
	return found[0]


static func twin_over(s: LiquidState, props: CellProps, run_seed: int, tick: int) -> LiquidTwinSolver:
	## A fresh twin solver over the state s itself, not a copy, at the
	## given run seed and tick: awake and not woken, its counts 0, as a
	## twin is after setup; for a state laid by hand, which no apply
	## brought to its tick.
	var twin := LiquidTwinSolver.new()
	twin.setup(s.width, s.height, props, run_seed)
	twin.state = s
	twin.set(TWIN_TICK, tick)
	return twin


static func stand_at(gpu: LiquidGpuSolver, twin: LiquidTwinSolver) -> void:
	## Puts the device where a twin solver stands, for the two to be driven
	## side by side: the tick, the skip's switch, then every array and
	## scalar of the twin's state with the driver's verdict and wake as
	## the twin has them. The tick is taken as a tick takes it, through an
	## apply (plan Task 21b: the spigot's draws, the spawns' and the
	## split's are keyed by it): a state of the twin's shape with no
	## particle goes up, an apply that hands nothing and an event that is
	## off takes the tick over it, and the twin's state goes up over that.
	## The count of spawn entries the twin's last apply took is not
	## carried (the apply stores 0): a test that compares it makes the
	## applies on both sides or loads the twin's save. The run seed is
	## setup's: the solver must have been set up at the twin's.
	var none: Array[Dictionary] = []
	var tick: int = twin.get(TWIN_TICK)
	gpu.upload_state(LiquidState.new(twin.state.width, twin.state.height, twin.state.sub_cap))
	gpu.apply(LiquidEdits.new(), none, CellTick.spigot_off(), tick)
	gpu.skip_enabled = twin.skip_enabled
	var asleep: bool = twin.get(TWIN_ASLEEP)
	var woken: bool = twin.get(TWIN_WOKEN)
	gpu.upload_state(twin.state, asleep, woken)


static func stale_fill(s: LiquidState, fill_seed: int) -> LiquidState:
	## A copy of s whose particle buffer is filled up to the capacity
	## (Task 20's fix round 1, the tests review's I1): the particles of s,
	## then, in every slot from s.live on, sixteen words that are none of
	## them 0, drawn by FixedMath.hash32(fill_seed, slot, word, 0) with
	## its lowest bit set. Uploaded before s, it leaves the device's slots
	## past s.live holding words: an upload writes the particles a state
	## has and nothing beyond them, as the boundary's compaction will
	## leave particles that look alive past the live count. A stage that
	## runs on slots past `live`, or appends without writing every word of
	## its slot, then differs from the twin. The filler lies outside any
	## grid and is no state for a stage: it is only uploaded.
	var filled := copy_of(s)
	var capacity := LiquidGpuFrame.capacity_of(s.width, s.height)
	var words := LiquidConstants.PARTICLE_WORDS
	filled.particles.resize(capacity * words)
	for slot in range(s.live, capacity):
		for word in range(words):
			filled.particles[slot * words + word] = FixedMath.hash32(fill_seed, slot, word, 0) | 1
	filled.live = capacity
	return filled


static func stale_words(gpu: LiquidGpuSolver, from: int, to: int) -> PackedInt32Array:
	## The words the device holds in the particle slots `from` to `to - 1`
	## whatever its live count, read from the particle buffer itself,
	## behind the solver (download_state hands out the slots under `live`
	## and no other). The premise of the stale-slot shape (Task 20's fix
	## round 2, the re-review's M6): the shape leans on an upload that
	## writes the particles a state has and leaves the slots past them as
	## they were, so a test that leans on it reads those slots back after
	## its last upload, and an upload that cleared them fails the test
	## where it would have passed it in silence. Empty when `to` is not
	## above `from` or the device fails the read.
	var frame: LiquidGpuFrame = gpu.get(SOLVER_FRAME)
	var words := frame.read(LiquidGpuFrame.PARTICLES, to * LiquidConstants.PARTICLE_WORDS)
	return words.slice(from * LiquidConstants.PARTICLE_WORDS)


static func gathered_words(gpu: LiquidGpuSolver, from: int, to: int) -> PackedInt32Array:
	## The words the device holds in the slots `from` to `to - 1` of
	## `moved`, the buffer the boundary's compaction gathers its survivors
	## in before it copies them back (LiquidApplyLayout.MOVED: a particle a
	## slot of the pool), read behind the solver as stale_words reads the
	## particle buffer. No state holds them: a test reads them to hold
	## that a compaction gathers its survivors and nothing else (plan Task
	## 21b's fix round 1, the source review's M2). Empty when `to` is not
	## above `from` or the device fails the read.
	var frame: LiquidGpuFrame = gpu.get(SOLVER_FRAME)
	var words := frame.read(LiquidApplyLayout.MOVED, to * LiquidConstants.PARTICLE_WORDS)
	return words.slice(from * LiquidConstants.PARTICLE_WORDS)


static func counts_of(solver: LiquidSolver) -> Array[int]:
	## A solver's two counts, [substeps run, substeps skipped]; on the GPU
	## solver each read waits for the device.
	return [solver.substeps_run(), solver.substeps_skipped()]


static func grown(solver: LiquidSolver, base: Array[int]) -> Array[int]:
	## How far a solver's two counts have grown from `base`.
	return [solver.substeps_run() - base[0], solver.substeps_skipped() - base[1]]


static func count(seen: Dictionary, what: String) -> void:
	## One more of `what` in a tally.
	seen[what] = int(seen.get(what, 0)) + 1


static func text_stage(rd: RenderingDevice, stage_name: String, text: String, sizes: Array[int]) -> Dictionary:
	## A stage compiled from its text on rd (LiquidShaders.compile_stage)
	## with a storage buffer of zeros at each binding of set 0, `sizes`
	## the buffers' int32 words by binding: {"shader", "pipeline",
	## "uniform_set", "buffers": the RIDs by binding}; {} when the text
	## does not compile (the loader says why). For a stage a test holds as
	## a string and runs on a device of its own; free_text_stage frees
	## what this made.
	var shader := LiquidShaders.compile_stage(rd, stage_name, text)
	if not shader.is_valid():
		return {}
	var buffers: Array[RID] = []
	var uniforms: Array[RDUniform] = []
	for binding in range(sizes.size()):
		var zeros := PackedByteArray()
		zeros.resize(sizes[binding] * 4)
		zeros.fill(0)
		buffers.append(rd.storage_buffer_create(zeros.size(), zeros))
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = binding
		uniform.add_id(buffers[binding])
		uniforms.append(uniform)
	return {"shader": shader, "pipeline": rd.compute_pipeline_create(shader), "uniform_set": rd.uniform_set_create(uniforms, shader, 0),
		"buffers": buffers}


static func dispatch_text_stage(rd: RenderingDevice, stage: Dictionary, block: PackedByteArray, groups: int) -> void:
	## One dispatch of a text_stage over `groups` workgroups in a row with
	## the push constant block `block`, submitted and waited for.
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, stage["pipeline"])
	rd.compute_list_bind_uniform_set(list, stage["uniform_set"], 0)
	rd.compute_list_set_push_constant(list, block, block.size())
	rd.compute_list_dispatch(list, groups, 1, 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()


static func free_text_stage(rd: RenderingDevice, stage: Dictionary) -> void:
	## Frees what text_stage made on rd: the uniform set, the pipeline, the
	## shader and the buffers.
	rd.free_rid(stage["uniform_set"])
	rd.free_rid(stage["pipeline"])
	rd.free_rid(stage["shader"])
	var buffers: Array[RID] = stage["buffers"]
	for buffer in buffers:
		rd.free_rid(buffer)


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
	## the state gives it. One array is no draw: slab_order, an index of
	## the table that stage 3c walks the slabs by, holds the ids falling,
	## sub_cap - 1 - r at place r, a permutation of them (the settling
	## plan's Task 16b), so that the range check, which looks at the order
	## before the particles (LiquidStateRange.fault), names a particle's
	## fault on the fixture. live is live, flag 1, the spigot on, and the
	## spigot's seven integers and the two spigot sums are the hash's draws
	## 1 to 9 of place -1 as signed words, 0 replaced by 1, so no scalar is
	## at its default. The words are a pattern, not a scene: an amount here
	## is any word, and no stage is meant to run on it.
	var s := LiquidState.new(width, height, sub_cap)
	var rows := LiquidGpuFrame.buffer_rows(width, height, sub_cap, LiquidGpuFrame.capacity_of(width, height))
	for k in range(rows.size()):
		var array_name: String = rows[k][0]
		var held: PackedInt32Array = s.get(array_name)
		var values := PackedInt32Array()
		values.resize(LiquidGpuFrame.used_words(array_name, held.size(), live, listed))
		for i in range(values.size()):
			values[i] = FixedMath.hash32(pattern_seed, k, i, 0) if array_name != SLAB_ORDER else sub_cap - 1 - i
		s.set(array_name, values)
	s.live = live
	s.flag = 1
	s.spigot_amount = _draw(pattern_seed, 1)
	s.spigot_energy = _draw(pattern_seed, 2)
	var draw := 3
	for key in LiquidGpuFrame.SPIGOT_KEYS:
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
