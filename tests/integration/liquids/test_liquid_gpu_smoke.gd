class_name TestLiquidGpuSmoke
extends RefCounted
## Integration test, windowed (liquids design 2026-11-02, sections 8 and 9,
## T8; plan Task 17): the GPU solver's frame and the shader loader over a
## real RenderingDevice. Headless there is no device and the test is
## skipped with a counted SKIP line (LiquidParity.device_or_skip), never a
## silent pass. No stage of the solver runs here (the stages against the
## twin are test_liquid_parity_stages.gd's): the frame is the buffers, and
## what is held is that a state goes up and comes back word for word, that
## the hash, the save and the load the solver reads through its buffers
## are the twin's, and that what must fail fails loudly.
##
## The quiet part: from the first setup to the last release the engine
## logs nothing (an ErrorCounter keeps no line: no error, no warning, no
## RID leaked when a device was freed).
## 1. The round trip. The twin's state of the golden scene
##    (LiquidTestHelpers.golden_scene, whatever its figures are: none is
##    pinned here) is uploaded and downloaded: LiquidParity.compare reads
##    "equal", the solver's live count is the state's, and the scene holds
##    particles (the vacuity guard).
## 2. The hash. state_hash() of the GPU solver equals the twin's (P7).
## 3. Every buffer told apart. A scene leaves some buffers at zero (a
##    scene without a bubble has empty escaped sums), and zeros come back
##    from a buffer that was never written, so a pattern state
##    (LiquidParity.pattern_state: every word a hash of its array and its
##    index, 37 particles and a list of 41 on a 5x3 grid) is uploaded and
##    compared, then a second, smaller one (2 particles, a list of 1,
##    another seed) over it: the particle buffer and the lists shrink to
##    what the second state holds.
## 4. Save and load (P6). A fresh GPU solver loads the twin's save and a
##    fresh twin loads it too: their states compare equal, the GPU's save
##    equals the twin's key for key, and its hash is the twin's; a save
##    whose tick is five later comes back with that tick.
## 5. The obstacle mask. set_obstacles with the mask's first and last
##    cells flipped changes the obstacle buffer to that mask and nothing
##    else.
## 6. cleanup() frees every buffer and the device: the solver is not
##    available after it.
## 7. A solver deleted without cleanup() gives its device back: the device
##    it made (read by its member's name, the test reaching behind the
##    solver) is a valid object before the last reference goes and is not
##    one after, and no RID is left on it (a leak is a logged warning).
## 8. A stage compiled from a text (LiquidShaders.compile_stage, the seam
##    the stages' tests use): GOOD_STAGE includes the shared routines and
##    reads the solver's push constant block; dispatched over 32 rows it
##    writes word i of the block plus udiv64_32(0, 100 * i, 7) = 100 * i /
##    7, so the splice compiles on the device and the block of 128 bytes
##    is the one the kernel declares.
##
## The loud part: each failure is an error the engine logs (the run prints
## them: they are the test's own) and a neutral return, counted line by
## line.
## 9. The method that is not built yet (layer_bytes; the readback is
##    built since plan Task 21a and the apply since Task 21b, each with
##    a parity of its own) is the base class's error with a device, one
##    line, never a silent default.
##    And the three that are built refuse loudly what they cannot run
##    (plan Tasks 18 to 20): run_stage of a name that is no stage and of
##    a substep index that is negative, run_substeps with a negative
##    index, a negative count or an index past a signed word (the
##    spigot's draws are keyed by the index, as one word) and run_jacobi
##    with a negative count of sweeps, each log one error and run
##    nothing, a count of 0 of either runs nothing and logs nothing, and
##    the state read back after the eight calls is the state uploaded.
## 10. The loader. A stage that does not compile (BROKEN_STAGE, an
##    undeclared name on its line 9) gives no shader and one error that
##    carries the compiler's text with the stage's own line number, 0:9; a
##    stage that compiles and computes in floats without naming one
##    (FLOAT_STAGE: mix on integer operands, the static guard's
##    float_by_mix fixture as a text) gives no shader and one error that
##    names the float type its module declares (plan Task 18: the loader
##    refuses what the guard refuses, so no float stage runs); a
##    text with no source in it (the empty text, a header line alone: the
##    device compiles nothing from it, reports nothing and would make a
##    shader with no stage), a stage that is no file, a stage that
##    includes a file that is not there (GOOD_STAGE with its include
##    named no_such_include.glslinc: the loader reads every file a stage
##    names on an include line, Task 18's fix round 1, and names the one
##    it cannot read), a stage that includes a file which holds an
##    #include of its own (GOOD_STAGE with its include named
##    res://tests/unit/shader_fixtures/nested_include.glslinc: the loader
##    names both files and compiles nothing, Task 19's fix round 1, where
##    it once left the nested line to the compiler's error), a name that
##    is a path ("../pflip_advect",
##    "sub/liq_x": only a plain name is a stage of the walked directory)
##    and a missing device each give no shader and one error.
## 11. A read that fails. A buffer of a set-up solver is freed behind its
##    back: download_state hands out no state, state_hash answers 0 and
##    save an empty save, the solver names the method that read and the
##    buffer it could not read (the device returned no word of it: the
##    frame's check of a read, ruling R140 of 2026-11-12, by which the
##    solver is lost from that read on; test_liquid_lost_read.gd holds a
##    read that comes back whole and is not the device's answer), and
##    nothing stops on a script error (a state with an empty array would
##    stop the hash's fold).
## 12. A state out of the stages' range (plan Task 20; the review of Task
##    18's M1). The round trip's own fixture is one: every word of a
##    pattern state is a hash draw, so its particles lie outside the grid.
##    Uploaded, it comes back equal (the frame takes it), the solver names
##    the fault it found (range_fault: a particle's position) and says by
##    it that it cannot be used (unusable: ruling R154 (5) of 2026-11-15,
##    so that a tick over it does not run), and
##    run_stage, run_substeps, run_jacobi and readback each log one error
##    that names the method and that fault and run nothing: the state read
##    back after the four is still the pattern state. A state in range uploaded over
##    it clears the fault, and a stage then runs in silence. And load: a
##    save whose first particle lies at x = -1 logs one error that names
##    the particle and changes nothing, the state read back being the one
##    the solver held.
## 13. Nothing is left on the test's own device (Task 17's fix round 2,
##    N5). The device has no call that lists what it still holds; what it
##    does is log a warning for every kind of RID left on it when it is
##    freed. The loud part logs errors alone, so from the first setup to
##    the moment after the last solver is cleaned up and the test's
##    device is freed the counter holds no warning: every shader, buffer,
##    uniform set and pipeline the clauses 8 and 10 made on that device
##    was freed, and so was everything on the solvers' devices.
## Break: skip an array in the upload or the download, read the particle
## buffer by the capacity, leave the scalars on the CPU side, hash the
## download with another fold, let load keep the old pressure, leave a
## buffer unfreed, drop the release on delete, make an unbuilt method
## silent, return a shader for a stage that did not compile, for a float
## stage or for an empty text, or a state after a failed read, load a
## stage by a path, leave a buffer of clause 8 on the test's device, run a
## stage on a state whose particle lies outside the grid, or load such a
## save.

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const TEST_NAME := "liquid_gpu_smoke"

## The rows GOOD_STAGE writes and the words of the push constant block.
const ROWS := 32
## A stage as its text: the header, the shared routines by their include
## and the solver's push constant block as 32 words.
const GOOD_STAGE := """#[compute]
#version 450

layout(local_size_x = 4, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Out { int o[]; };

layout(push_constant, std430) uniform Constants {
    int words[32];
} k;

#include "liquid_math.glslinc"

void main() {
    uint i = gl_GlobalInvocationID.x;
    if (i >= 32u) {
        return;
    }
    o[i] = k.words[i] + int(udiv64_32(0u, 100u * i, 7u));
}
"""
## A stage that does not compile: the undeclared name is on its line 9.
const BROKEN_STAGE := """#[compute]
#version 450

layout(local_size_x = 4, local_size_y = 1, local_size_z = 1) in;

#include "liquid_math.glslinc"

void main() {
    uint i = not_declared_anywhere;
}
"""
## A stage that compiles and computes in floats without naming one: the
## three-argument mix with an integer weight converts its integer
## operands to float.
const FLOAT_STAGE := """#[compute]
#version 450

layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict buffer Out { int o[]; };

void main() {
    o[0] = int(mix(o[1], o[2], o[3]));
}
"""
## An include that holds an #include of its own (a fixture of the unit
## suite's directory, named by its whole path).
const NESTED_INCLUDE := "res://tests/unit/shader_fixtures/nested_include.glslinc"
## The texts with no source in them: each splices to the empty text.
const EMPTY_STAGES: PackedStringArray = ["", "#[compute]"]
## The methods that are not built yet, in the order the test calls them.
const UNBUILT: PackedStringArray = ["layer_bytes"]
## The solver's member that holds its frame, and the frame's that hold the
## device and the buffers: clauses 7 and 11 reach behind the solver
## through them.
const FRAME_MEMBER := "_frame"
const DEVICE_MEMBER := "_rd"
const BUFFERS_MEMBER := "_buf"


static func run_test(_tree: SceneTree) -> Dictionary:
	var skip := LiquidParity.device_or_skip()
	if not skip.is_empty():
		skip["name"] = TEST_NAME
		return skip
	var t := L.golden_scene()
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state

	var counter := ErrorCounter.new()
	OS.add_logger(counter)

	# 1 and 2: the golden twin state up and back, and its hash.
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, t.props, t.run_seed)
	var made := gpu.available()
	gpu.upload_state(s)
	var round_trip := LiquidParity.compare(s, gpu.download_state())
	var live := gpu.live_count()
	var counted := live == s.live and s.live > 0
	var hashed := gpu.state_hash() == twin.state_hash()

	# 3: two pattern states through one solver.
	var shaped := LiquidGpuSolver.new()
	shaped.setup(5, 3, t.props, 9)
	var large := LiquidParity.pattern_state(5, 3, t.props.size(), 37, 41, 3)
	shaped.upload_state(large)
	var pattern := LiquidParity.compare(large, shaped.download_state())
	var small := LiquidParity.pattern_state(5, 3, t.props.size(), 2, 1, 4)
	shaped.upload_state(small)
	var shrunk := LiquidParity.compare(small, shaped.download_state())
	var apart := LiquidParity.compare(large, small) != "equal"

	# 4: the twin's save into a fresh GPU solver and a fresh twin.
	var data := twin.save()
	var loaded := LiquidGpuSolver.new()
	loaded.setup(s.width, s.height, t.props, t.run_seed)
	loaded.load(data)
	var twin_loaded := LiquidTwinSolver.new()
	twin_loaded.setup(s.width, s.height, t.props, t.run_seed)
	twin_loaded.load(data)
	var load_state := LiquidParity.compare(twin_loaded.state, loaded.download_state())
	var save_keys := _save_difference(data, loaded.save())
	var load_hash := loaded.state_hash() == twin.state_hash() and loaded.live_count() == s.live
	var later := data.duplicate(true)
	var tick: int = data["tick"]
	later["tick"] = tick + 5
	loaded.load(later)
	var ticked := _save_difference(later, loaded.save())

	# 5: the mask alone changes.
	var mask := s.obstacle.duplicate()
	mask[0] = 1 - mask[0]
	mask[mask.size() - 1] = 1 - mask[mask.size() - 1]
	gpu.set_obstacles(mask)
	s.obstacle = mask
	var masked := LiquidParity.compare(s, gpu.download_state())

	# 6: nothing is left on the devices of the solvers cleaned up.
	shaped.cleanup()
	loaded.cleanup()
	var released := not shaped.available() and shaped.download_state() == null

	# 7 and 8: a solver dropped without cleanup; a stage from a text.
	var dropped := _dropped_frees_device(t.props)
	var rd := RenderingServer.create_local_rendering_device()
	var good := _good_stage_runs(rd)
	var quiet := counter.logged()

	# 9 to 12: what must fail, fails loudly.
	var unbuilt := _unbuilt_are_loud(gpu, counter)
	var refused := _stages_refuse_loudly(gpu, s, counter)
	var loader := _loader_is_loud(rd, counter)
	var failed_read := _failed_read_is_loud(s, t.props, counter)
	var out_of_range := _out_of_range_is_loud(data, s, t.props, counter)
	gpu.cleanup()
	rd.free()

	# 13: no device was freed with a RID left on it.
	var leaks := counter.warnings()
	OS.remove_logger(counter)

	var ok := (made and round_trip == "equal" and counted and hashed and pattern == "equal" and shrunk == "equal" and apart
		and load_state == "equal" and save_keys == "" and load_hash and ticked == "" and masked == "equal" and released
		and dropped == "ok" and good == "ok" and quiet.is_empty() and unbuilt == "ok" and refused == "ok" and loader == "ok"
		and failed_read == "ok" and out_of_range == "ok" and leaks == 0)
	var msg := "expected a device, the golden twin state back equal with its live count above 0, equal hashes, the two pattern states back equal and unlike each other, the loaded state equal to a twin's that loaded the same save, the save equal key for key (and again five ticks later), the hash and live of the loaded solver the twin's, the mask alone changed, the solvers released, a dropped solver's device freed, a stage compiled from a text reading the push block, nothing logged up to there, then the methods not built yet, a stage that is none or at a negative substep, substeps of a negative index or count or past a signed word and a solve of a negative count of sweeps, the loader's failures, a failed read and a state or a save out of the stages' range each loud, and no warning logged to the end, the test's device freed with nothing left on it; got device %s, round trip `%s`, live %d against %d, hashes equal %s, patterns `%s` and `%s` (apart %s), load `%s`, save `%s`, loaded hash and live %s, later save `%s`, mask `%s`, released %s, dropped `%s`, stage `%s`, logged in the quiet part %s, unbuilt `%s`, refused `%s`, loader `%s`, failed read `%s`, out of range `%s`, %d warning(s)" % [
		str(made), round_trip, live, s.live, str(hashed), pattern, shrunk, str(apart), load_state, save_keys,
		str(load_hash), ticked, masked, str(released), dropped, good, str(quiet), unbuilt, refused, loader, failed_read, out_of_range, leaks]
	return {"name": TEST_NAME, "pass": ok, "msg": msg}


static func _save_difference(expected: Dictionary, got: Dictionary) -> String:
	## "" when the two saves hold the same keys with equal values, else the
	## first key (in expected's order, then got's) that is missing or
	## differs.
	for key: String in expected:
		if not got.has(key):
			return "%s is missing" % key
		if got[key] != expected[key]:
			return "%s differs" % key
	for key: String in got:
		if not expected.has(key):
			return "%s is not in the twin's save" % key
	return ""


static func _dropped_frees_device(props: CellProps) -> String:
	## Clause 7: "ok" when the device a solver made is a valid object while
	## the solver lives and is freed with it, else what was seen. The
	## device is read by the members' names, the solver's _frame and the
	## frame's _rd; the frame is let go before the solver is, so that the
	## solver's is the last reference to it.
	var dropped := LiquidGpuSolver.new()
	dropped.setup(4, 4, props, 1)
	var frame: Variant = dropped.get(FRAME_MEMBER)
	var device: Variant = frame.get(DEVICE_MEMBER) if frame is LiquidGpuFrame else null
	var held := device is RenderingDevice and is_instance_valid(device)
	frame = null
	dropped = null
	var freed := held and not is_instance_valid(device)
	return "ok" if held and freed else "the device was held %s and freed with the solver %s" % [str(held), str(freed)]


static func _good_stage_runs(rd: RenderingDevice) -> String:
	## Clause 8: "ok" when GOOD_STAGE compiles from its text and its 32
	## rows read the push constant block of a 5x3 grid of 9 ids with the
	## seed 77 and add udiv64_32(0, 100 * i, 7), else the first row that
	## differs or the step that failed. Every RID made is freed.
	var stage := LiquidParity.text_stage(rd, "smoke_good", GOOD_STAGE, [ROWS])
	if stage.is_empty():
		return "the stage did not compile"
	var words := LiquidGpuFrame.push_words(5, 3, 9, LiquidGpuFrame.capacity_of(5, 3), 77)
	var buffers: Array[RID] = stage["buffers"]
	LiquidParity.dispatch_text_stage(rd, stage, words.to_byte_array(), ROWS / 4)
	var got := rd.buffer_get_data(buffers[0]).to_int32_array()
	LiquidParity.free_text_stage(rd, stage)
	if words.size() != ROWS or got.size() != ROWS:
		return "the block holds %d words and %d rows came back, not %d" % [words.size(), got.size(), ROWS]
	for i in range(ROWS):
		if got[i] != words[i] + (100 * i) / 7:
			return "row %d: expected %d, got %d" % [i, words[i] + (100 * i) / 7, got[i]]
	return "ok"


static func _unbuilt_are_loud(gpu: LiquidGpuSolver, counter: ErrorCounter) -> String:
	## Clause 9: "ok" when the unbuilt method, called on a solver with a
	## device, logs the base class's error, one line, and returns the
	## base's neutral value; else what was logged.
	var from := counter.count()
	var neutral := gpu.layer_bytes().is_empty()
	var said := counter.logged(from)
	var named := said.size() == UNBUILT.size()
	for k in range(mini(said.size(), UNBUILT.size())):
		named = named and said[k].begins_with("LiquidSolver.%s: not implemented" % UNBUILT[k])
	return "ok" if named and neutral else "neutral returns %s, logged %s" % [str(neutral), str(said)]


static func _stages_refuse_loudly(gpu: LiquidGpuSolver, s: LiquidState, counter: ErrorCounter) -> String:
	## Clause 9's second half: "ok" when run_stage of a name that is no
	## stage and of a negative substep, run_substeps with a negative
	## index, with a negative count and with substeps past a signed word
	## and run_jacobi with a negative count of sweeps each log exactly one
	## error that says what was refused, a count of 0 of either logs
	## nothing, and the state read back after the eight calls compares
	## equal to s, the state the solver holds; else what was seen.
	var wrong := PackedStringArray()
	var from := counter.count()
	gpu.run_stage("liq_no_such_stage")
	if not _one_error(counter.logged(from), ["LiquidGpuSolver.run_stage", "`liq_no_such_stage` is no stage of the solver"]):
		wrong.append("a stage that is none (logged %s)" % str(counter.logged(from)))
	for pair: Array in [[-1, 1], [0, -1]]:
		from = counter.count()
		var first: int = pair[0]
		var count: int = pair[1]
		gpu.run_substeps(first, count)
		if not _one_error(counter.logged(from), ["LiquidGpuSolver.run_substeps", "a negative index or count (%d, %d)" % [first, count]]):
			wrong.append("substeps %d, %d (logged %s)" % [first, count, str(counter.logged(from))])
	from = counter.count()
	gpu.run_substeps(LiquidMath.I32_MAX, 2)
	if not _one_error(counter.logged(from), ["LiquidGpuSolver.run_substeps", "the substeps 2147483647 to 2147483648 pass a signed word"]):
		wrong.append("substeps past a signed word (logged %s)" % str(counter.logged(from)))
	from = counter.count()
	gpu.run_stage(LiquidDispatchPlan.SPIGOT, -1)
	if not _one_error(counter.logged(from), ["LiquidGpuSolver.run_stage", "the substep -1 is negative or past a signed word"]):
		wrong.append("a stage at a negative substep (logged %s)" % str(counter.logged(from)))
	from = counter.count()
	gpu.run_substeps(0, 0)
	if counter.count() != from:
		wrong.append("no substep (logged %s)" % str(counter.logged(from)))
	from = counter.count()
	gpu.run_jacobi(-1)
	if not _one_error(counter.logged(from), ["LiquidGpuSolver.run_jacobi", "a negative count of sweeps (-1)"]):
		wrong.append("a solve of -1 sweeps (logged %s)" % str(counter.logged(from)))
	from = counter.count()
	gpu.run_jacobi(0)
	if counter.count() != from:
		wrong.append("a solve of no sweep (logged %s)" % str(counter.logged(from)))
	var kept := LiquidParity.compare(s, gpu.download_state())
	if kept != "equal":
		wrong.append("the state after the refused calls: %s" % kept)
	return "ok" if wrong.is_empty() else "not refused loudly: " + "; ".join(wrong)


static func _one_error(said: PackedStringArray, parts: PackedStringArray) -> bool:
	## Whether exactly one line was logged and it holds every part.
	if said.size() != 1:
		return false
	for part in parts:
		if not said[0].contains(part):
			return false
	return true


static func _loader_is_loud(rd: RenderingDevice, counter: ErrorCounter) -> String:
	## Clause 10: "ok" when each of the loader's failures gives an invalid
	## RID and exactly one logged error that says what failed: a stage
	## that does not compile (the stage's name and the compiler's line), a
	## stage whose module declares a float type (the stage's name and the
	## count), a text with no source (twice), no file, an include that is
	## no file, an include that includes, a name that is a path (twice)
	## and no device; else the failures that did not.
	var wrong := PackedStringArray()
	var from := counter.count()
	var broken := LiquidShaders.compile_stage(rd, "smoke_broken", BROKEN_STAGE)
	if broken.is_valid() or not _one_error(counter.logged(from), ["smoke_broken", "0:9: 'not_declared_anywhere' : undeclared identifier"]):
		wrong.append("a stage that does not compile (valid %s, logged %s)" % [str(broken.is_valid()), str(counter.logged(from))])
	from = counter.count()
	var floating := LiquidShaders.compile_stage(rd, "smoke_float", FLOAT_STAGE)
	if floating.is_valid() or not _one_error(counter.logged(from), ["smoke_float", "declares 1 float type(s) (OpTypeFloat) in its SPIR-V"]):
		wrong.append("a stage that computes in floats (valid %s, logged %s)" % [str(floating.is_valid()), str(counter.logged(from))])
	for empty_text in EMPTY_STAGES:
		from = counter.count()
		var nothing := LiquidShaders.compile_stage(rd, "smoke_empty", empty_text)
		if nothing.is_valid() or not _one_error(counter.logged(from), ["smoke_empty", "compiled to no compute module"]):
			wrong.append("the text `%s`, which holds no source (valid %s, logged %s)" % [empty_text, str(nothing.is_valid()), str(counter.logged(from))])
		if nothing.is_valid():
			rd.free_rid(nothing)
	from = counter.count()
	var missing := LiquidShaders.load_stage(rd, "no_such_stage")
	if missing.is_valid() or not _one_error(counter.logged(from), ["cannot read res://src/shaders/liquids/no_such_stage.glsl"]):
		wrong.append("a stage that is no file (valid %s, logged %s)" % [str(missing.is_valid()), str(counter.logged(from))])
	from = counter.count()
	var no_include := LiquidShaders.compile_stage(rd, "smoke_no_include", GOOD_STAGE.replace("liquid_math.glslinc", "no_such_include.glslinc"))
	if no_include.is_valid() or not _one_error(counter.logged(from), ["cannot read res://src/shaders/liquids/no_such_include.glslinc"]):
		wrong.append("a stage that includes a file that is not there (valid %s, logged %s)" % [str(no_include.is_valid()), str(counter.logged(from))])
	from = counter.count()
	var nested := LiquidShaders.compile_stage(rd, "smoke_nested", GOOD_STAGE.replace("liquid_math.glslinc", NESTED_INCLUDE))
	if nested.is_valid() or not _one_error(counter.logged(from), ["smoke_nested",
			"includes %s, which includes liquid_math.glslinc: an include holds no #include of its own" % NESTED_INCLUDE]):
		wrong.append("a stage whose include includes (valid %s, logged %s)" % [str(nested.is_valid()), str(counter.logged(from))])
	for path_name: String in ["../pflip_advect", "sub/liq_x"]:
		from = counter.count()
		var outside := LiquidShaders.load_stage(rd, path_name)
		if outside.is_valid() or not _one_error(counter.logged(from), ["`%s` is not a stage name" % path_name]):
			wrong.append("the name %s (valid %s, logged %s)" % [path_name, str(outside.is_valid()), str(counter.logged(from))])
		if outside.is_valid():
			rd.free_rid(outside)
	from = counter.count()
	var no_device := LiquidShaders.compile_stage(null, "smoke_good", GOOD_STAGE)
	if no_device.is_valid() or not _one_error(counter.logged(from), ["no RenderingDevice", "smoke_good"]):
		wrong.append("no device (valid %s, logged %s)" % [str(no_device.is_valid()), str(counter.logged(from))])
	for made: RID in [broken, floating, missing, no_include, nested]:
		if made.is_valid():
			rd.free_rid(made)
	return "ok" if wrong.is_empty() else "not loud: " + "; ".join(wrong)


static func _failed_read_is_loud(s: LiquidState, props: CellProps, counter: ErrorCounter) -> String:
	## Clause 11: "ok" when, with the pressure buffer of a set-up solver freed
	## behind its back (the device and the buffers are read by the members'
	## names, the solver's _frame and the frame's _rd and _buf),
	## download_state returns no state, state_hash 0 and save an empty save,
	## the solver's own error names the buffer, and no script error is logged;
	## else what was seen. The solver is cleaned up after (the device logs the
	## freed buffer once more, and once each the uniform sets of the stages
	## that bind the pressure, which it freed with the buffer: part of the
	## fault).
	var broken := LiquidGpuSolver.new()
	broken.setup(s.width, s.height, props, 1)
	broken.upload_state(s)
	var frame: LiquidGpuFrame = broken.get(FRAME_MEMBER)
	var device: RenderingDevice = frame.get(DEVICE_MEMBER)
	var buffers: Dictionary = frame.get(BUFFERS_MEMBER)
	device.free_rid(buffers["p"])
	var from := counter.count()
	var stops := counter.script_errors()
	var state := broken.download_state()
	var folded := broken.state_hash()
	var saved := broken.save()
	var said := counter.logged(from)
	stops = counter.script_errors() - stops
	var named := false
	for line in said:
		named = named or (line.begins_with("LiquidGpuSolver.download_state: the read of") and line.contains(" of `p` returned 0 words"))
	broken.cleanup()
	if state == null and folded == 0 and saved.is_empty() and named and stops == 0:
		return "ok"
	return "a state %s, hash %d, %d save keys, the buffer named %s, %d script errors, logged %s" % [
		str(state != null), folded, saved.size(), str(named), stops, str(said)]


static func _out_of_range_is_loud(data: Dictionary, s: LiquidState, props: CellProps, counter: ErrorCounter) -> String:
	## Clause 12: "ok" when a pattern state (5x3, 37 particles, a list of 41,
	## seed 3) uploaded to a solver of its shape comes back equal, the solver
	## names a particle's position as its fault and unusable() is that
	## fault behind "the state uploaded is out of the stages' range: " (and
	## "" again once a state in range is up), run_stage, run_substeps,
	## run_jacobi and readback each log exactly one error holding the method's
	## name, "out of the stages' range" and the fault (the readback handing
	## back no readback), the state read back after them is still the pattern
	## state, a state in range uploaded over it clears the fault and a stage
	## then runs with nothing logged; and a solver of the golden scene's shape
	## that holds its state s, asked to load the scene's save `data` with its
	## first particle moved to x = -1, logs one error naming that particle and
	## holds s still; else what was seen.
	var wrong := PackedStringArray()
	var pattern := LiquidParity.pattern_state(5, 3, props.size(), 37, 41, 3)
	var g := LiquidGpuSolver.new()
	g.setup(5, 3, props, 9)
	g.upload_state(pattern)
	var fault := g.range_fault()
	if not fault.begins_with("particle 0 lies at ("):
		wrong.append("the fault of the pattern state is `%s`" % fault)
	if g.unusable() != "the state uploaded is out of the stages' range: " + fault or g.lost() != "":
		wrong.append("the solver that holds the pattern state says `%s` of itself and is lost `%s`" % [g.unusable(), g.lost()])
	if LiquidParity.compare(pattern, g.download_state()) != "equal":
		wrong.append("the pattern state did not come back equal")
	for method: String in ["run_stage", "run_substeps", "run_jacobi", "readback"]:
		var from := counter.count()
		match method:
			"run_stage":
				g.run_stage("liq_clear")
			"run_substeps":
				g.run_substeps(0, 1)
			"run_jacobi":
				g.run_jacobi(1)
			"readback":
				if g.readback() != null:
					wrong.append("a readback was handed out of the pattern state")
		if not _one_error(counter.logged(from), ["LiquidGpuSolver.%s" % method, "out of the stages' range", fault]):
			wrong.append("%s on the pattern state (logged %s)" % [method, str(counter.logged(from))])
	var kept := LiquidParity.compare(pattern, g.download_state())
	if kept != "equal":
		wrong.append("the pattern state after the refused stages: %s" % kept)
	var fresh := LiquidState.new(5, 3, props.size())
	fresh.set_substance_table(props)
	g.upload_state(fresh)
	var before := counter.count()
	g.run_stage("liq_clear")
	if g.range_fault() != "" or counter.count() != before or g.unusable() != "":
		wrong.append("a state in range after it: fault `%s`, unusable `%s`, logged %s" % [g.range_fault(), g.unusable(), str(counter.logged(before))])
	g.cleanup()
	var holder := LiquidGpuSolver.new()
	holder.setup(s.width, s.height, props, 1)
	holder.upload_state(s)
	var bad := data.duplicate(true)
	var words: PackedInt32Array = bad["particles"]
	words[LiquidConstants.W_POS_X] = -1
	bad["particles"] = words
	var from_load := counter.count()
	holder.load(bad)
	if not _one_error(counter.logged(from_load), ["LiquidGpuSolver.load", "particle 0 lies at (-1, "]):
		wrong.append("a save out of range (logged %s)" % str(counter.logged(from_load)))
	var held := LiquidParity.compare(s, holder.download_state())
	if held != "equal":
		wrong.append("the state after the refused load: %s" % held)
	holder.cleanup()
	return "ok" if wrong.is_empty() else "not loud: " + "; ".join(wrong)
