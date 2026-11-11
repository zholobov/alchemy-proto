class_name TestLiquidGpuFrame
extends RefCounted
## Unit tests for the GPU solver's frame, the parts that need no device
## (liquids design 2026-11-02, sections 4, 8, 9 and 13; exact S6, T8; plan
## Task 17): the one list of LiquidState's arrays that LiquidGpuSolver's
## buffers and LiquidParity.compare are both built from, the push constant
## block, the upload's refusals, the solver without a device, the shader
## loader's splice, its rule for a stage's name and its reading of a
## compile's result, the parity harness
## proving itself on states it must tell apart and on a copy that must
## share nothing (as the static guards prove themselves on fixtures), the
## tests' error counter and the integration runner's SKIP accounting
## and its list. The round trip through a real device is
## tests/integration/liquids/test_liquid_gpu_smoke.gd, windowed.
## Every expected value is an integer or a string, compared by equality
## and derived by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const RUNNER := preload("res://tests/integration/run_integration_tests.gd")

const MATH_PATH := "res://src/shaders/liquids/liquid_math.glslinc"
const SHADER_DIR := "res://src/shaders/liquids/"
const INTEGRATION_DIR := "res://tests/integration/"
const LEGACY_TEST := "res://tests/integration/test_rb_obstacle_mask.gd"
const SMOKE_TEST := "res://tests/integration/liquids/test_liquid_gpu_smoke.gd"


static func run_tests() -> Array:
	return [
		_test_buffer_rows_cover_state(),
		_test_push_words_layout(),
		_test_upload_refusals(),
		_test_no_device_noop(),
		_test_error_counter_reads_under_lock(),
		_test_shaders_splice_text(),
		_test_shaders_stage_name_plain(),
		_test_shaders_compile_fault(),
		_test_shaders_bindings_of(),
		_test_shaders_stage_texts_agree(),
		_test_dispatches_and_groups(),
		_test_parity_pattern_state_distinct(),
		_test_parity_compare_first_difference(),
		_test_parity_copy_shares_nothing(),
		_test_parity_device_or_skip_result(),
		_test_integration_runner_counts_skips(),
		_test_integration_runner_lists_every_test(),
	]


static func _device_exists() -> bool:
	## Whether this run can make a local RenderingDevice: false headless,
	## where the unit suite runs; the probe device is freed at once.
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null:
		return false
	rd.free()
	return true


static func _rows_by_name(rows: Array[Array]) -> Dictionary:
	## The rows of LiquidGpuSolver.buffer_rows as name -> words.
	var by_name := {}
	for row in rows:
		var array_name: String = row[0]
		var words: int = row[1]
		by_name[array_name] = words
	return by_name


static func _test_buffer_rows_cover_state() -> Dictionary:
	## The one list (plan Task 17): LiquidGpuSolver.buffer_rows names every
	## PackedInt32Array of LiquidState with the words of its buffer, and
	## with SCALARS, SPIGOT_KEYS and SHAPE it accounts for every member of
	## the state, so the buffers, the upload, the download and the parity
	## compare cannot leave one out: a member the state gains fails here
	## until it has its line. A 3x2 state with 2 substance ids: 6 cells, u
	## (3 + 1) * 2 = 8 faces, v 3 * (2 + 1) = 9, cell_start 6 + 1 = 7, the
	## per-substance arrays 6 * 2 = 12, the merge scratch 12 * MERGE_KINDS =
	## 36, changed 2, a substance column 2. The capacity is every cell at
	## MERGE_ABOVE, 6 * 16 = 96 particle slots: the particle buffer 96 * 16
	## = 1536 words and cell_particles 96, the two buffers sized by the
	## capacity and not by the state (used_words gives what a state fills:
	## live * 16 and the lists' length; 5 particles and 7 listed give 80 and
	## 7, and any other array its own words). Every other row's words are
	## the size the state's own array has. Read by reflection: every script
	## variable of the state is a row (an array), one of SCALARS (an int),
	## the spigot (a Dictionary whose keys are SPIGOT_KEYS in order), one of
	## SHAPE (an int) or cell_count, which the shape gives; no row names
	## anything else, and no name is listed twice. The scalars buffer has
	## room for what it holds, the scalars, the spigot's keys and the lists'
	## length (4 + 8 + 1 = 13 words today) within its SCALAR_WORDS. No
	## count of arrays, scalars or keys is pinned, so a member added with
	## its line passes. Break: leave an array out of the list (it is named
	## as uncovered), list one the state has not (stale), size the u faces
	## by the cells (miscounted), or size the particle buffer by the live
	## count.
	var s := LiquidState.new(3, 2, 2)
	var capacity := LiquidGpuSolver.capacity_of(3, 2)
	var rows := LiquidGpuSolver.buffer_rows(3, 2, 2, capacity)
	var by_name := _rows_by_name(rows)
	var uncovered := PackedStringArray()
	var arrays := 0
	for prop in s.get_property_list():
		var usage: int = prop["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var member: String = prop["name"]
		var member_type: int = prop["type"]
		var covered := false
		if member_type == TYPE_PACKED_INT32_ARRAY:
			arrays += 1
			covered = by_name.has(member)
		elif member_type == TYPE_INT:
			covered = LiquidGpuSolver.SCALARS.has(member) or LiquidGpuSolver.SHAPE.has(member) or member == "cell_count"
		elif member_type == TYPE_DICTIONARY:
			covered = member == "spigot"
		if not covered:
			uncovered.append(member)
	var stale := PackedStringArray()
	var miscounted := PackedStringArray()
	for row in rows:
		var array_name: String = row[0]
		var words: int = row[1]
		var member: Variant = s.get(array_name)
		if not member is PackedInt32Array:
			stale.append(array_name)
			continue
		var held: PackedInt32Array = member
		if array_name != "particles" and array_name != "cell_particles" and held.size() != words:
			miscounted.append("%s %d against %d" % [array_name, words, held.size()])
	var ints := PackedStringArray()
	for key in LiquidGpuSolver.SCALARS:
		if not s.get(key) is int:
			ints.append(key)
	for key in LiquidGpuSolver.SHAPE:
		if not s.get(key) is int:
			ints.append(key)
	var spigot_keys := PackedStringArray()
	for key: String in s.spigot.keys():
		spigot_keys.append(key)
	var sized: Array[int] = [capacity, int(by_name.get("particles", -1)), int(by_name.get("cell_particles", -1)),
		int(by_name.get("u", -1)), int(by_name.get("v", -1)), int(by_name.get("cell_start", -1)),
		int(by_name.get("cell_sub_amount", -1)), int(by_name.get("merge_amount", -1)), int(by_name.get("changed", -1)),
		int(by_name.get("substance_density", -1)),
		LiquidGpuSolver.used_words("particles", 1536, 5, 7), LiquidGpuSolver.used_words("cell_particles", 96, 5, 7),
		LiquidGpuSolver.used_words("p", 6, 5, 7)]
	var expected_sized: Array[int] = [96, 1536, 96, 8, 9, 7, 12, 36, 2, 2, 80, 7, 6]
	var scalar_words := LiquidGpuSolver.SCALARS.size() + LiquidGpuSolver.SPIGOT_KEYS.size() + 1
	var ok := (uncovered.is_empty() and stale.is_empty() and miscounted.is_empty() and ints.is_empty()
		and rows.size() == arrays and by_name.size() == arrays and arrays > 0
		and spigot_keys == LiquidGpuSolver.SPIGOT_KEYS and not spigot_keys.is_empty() and sized == expected_sized
		and scalar_words <= LiquidGpuSolver.SCALAR_WORDS)
	var msg := "expected every member of LiquidState mirrored (no uncovered member, no stale row, no miscounted row, no listed scalar that is not an int), one row per array with no name twice, the spigot's keys %s in order, [capacity, particles, cell_particles, u, v, cell_start, cell_sub_amount, merge_amount, changed, substance_density, the used words of particles, cell_particles and p for 5 live and 7 listed] = %s and the scalar words within the buffer's %d; got uncovered %s, stale %s, miscounted %s, not ints %s, %d rows and %d names for %d arrays, keys %s, %s, %d scalar words" % [
		str(LiquidGpuSolver.SPIGOT_KEYS), str(expected_sized), LiquidGpuSolver.SCALAR_WORDS, str(uncovered), str(stale), str(miscounted), str(ints),
		rows.size(), by_name.size(), arrays, str(spigot_keys), str(sized), scalar_words]
	return H.result("gpu_buffer_rows_cover_state", ok, msg)


static func _test_push_words_layout() -> Dictionary:
	## The push constant block (design 13: the builder's; plan Task 17): the
	## constants every stage reads as 28 int32 words in a fixed order, the
	## order of the GLSL block in LiquidGpuSolver's header: the shape (width,
	## height, sub_cap, capacity), the run seed as its low and high words
	## (FixedMath.hash32 folds 64-bit words, a GLSL word holds 32), the
	## substep's laws (SUBSTEPS_PER_TICK, VEL_CAP_Q, GRAVITY_SUBSTEP_Q,
	## WEIGHT_SHIFT, INV_RHO_SHIFT, FLUID_FILL_Q, DENSITY_STIFFNESS_Q,
	## P_SETTLE_Q, VISC_RATE_DEN, FLIP_NUM, FLIP_DEN, REST_SPEED_Q and the
	## cell world's LIQ_MIN_Q), the spigot's (SPAWN_AMOUNT_Q, SPIGOT_SPREAD_Q
	## and the cell world's T_AMBIENT_Q), the boundary's (MERGE_SLOTS,
	## MERGE_ABOVE, SPLIT_BELOW, SPLIT_OFFSET_Q) and two zero words that
	## round the block to a multiple of 16 bytes: 28 words, 112 bytes, under
	## the 128 bytes every Vulkan device grants a push constant block. The
	## values are LiquidConstants' own (test_liquid_constants.gd pins each),
	## so a re-pinned constant reaches the block with no edit here; this
	## test pins the order. For a 3x2 grid of 9 ids, capacity 96, and the
	## seed 2^32 + 2 the first six words are 3, 2, 9, 96, 2, 1; the seed -2
	## (all ones but the lowest bit) gives the words -2 and -1, and 2^31 the
	## pattern of 2^31 in a signed word, -2147483648, over 0. Break: swap
	## two constants, drop the padding (26 words, 104 bytes, not a multiple
	## of 16), or pass the seed's low word twice.
	var words := LiquidGpuSolver.push_words(3, 2, 9, 96, (1 << 32) + 2)
	var expected := PackedInt32Array([3, 2, 9, 96, 2, 1,
		LiquidConstants.SUBSTEPS_PER_TICK, LiquidConstants.VEL_CAP_Q, LiquidConstants.GRAVITY_SUBSTEP_Q,
		LiquidConstants.WEIGHT_SHIFT, LiquidConstants.INV_RHO_SHIFT, LiquidConstants.FLUID_FILL_Q,
		LiquidConstants.DENSITY_STIFFNESS_Q, LiquidConstants.P_SETTLE_Q, LiquidConstants.VISC_RATE_DEN,
		LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.REST_SPEED_Q, CellWorld.LIQ_MIN_Q,
		LiquidConstants.SPAWN_AMOUNT_Q, LiquidConstants.SPIGOT_SPREAD_Q, CellWorld.T_AMBIENT_Q,
		LiquidConstants.MERGE_SLOTS, LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, LiquidConstants.SPLIT_OFFSET_Q,
		0, 0])
	var negative := LiquidGpuSolver.push_words(3, 2, 9, 96, -2)
	var high_bit := LiquidGpuSolver.push_words(3, 2, 9, 96, 1 << 31)
	var seeds: Array[int] = []
	if negative.size() == 28 and high_bit.size() == 28:
		seeds = [negative[4], negative[5], high_bit[4], high_bit[5]]
	var bytes := words.to_byte_array().size()
	var ok := words == expected and words.size() == 28 and bytes == 112 and bytes % 16 == 0 and bytes <= 128 and seeds == [-2, -1, -2147483648, 0]
	var msg := "expected the 28 words %s (112 bytes, a multiple of 16, at most 128) and the seed words of -2 and 2^31 = [-2, -1, -2147483648, 0]; got %d words %s (%d bytes), seed words %s" % [
		str(expected), words.size(), str(words), bytes, str(seeds)]
	return H.result("gpu_push_words_layout", ok, msg)


static func _fresh(width: int, height: int) -> LiquidState:
	## A state of the fixture's nine ids with its substance table and
	## nothing else, the state a twin holds after setup.
	var props := L.props()
	var s := LiquidState.new(width, height, props.size())
	s.set_substance_table(props)
	return s


static func _test_upload_refusals() -> Dictionary:
	## upload_state takes a state only when every buffer can hold it, and
	## upload_refusal says why not, in words, before anything is written, so
	## a refused upload leaves the GPU state as it was (plan Task 17; design
	## B1). A solver set up for the fixture's nine ids on a 3x2 grid
	## (capacity 6 * 16 = 96; the shape is the solver's whether or not this
	## run has a device) against states with one fault each: none (""),
	## another width (4x2), live 97 with its 97 * 16 words (over the
	## capacity), live 1 with an empty particle buffer (16 words missing),
	## 97 listed particles (over the capacity), p resized to 5 words (the
	## buffer holds 6), a spigot sum of 2^31 = 2_147_483_648 (no signed
	## word), the spigot without its carry, a rate of -2^31 - 1 =
	## -2_147_483_649; then no state at all, a state at the capacity (96
	## particles and 96 listed: taken), a solver never set up, whose shape
	## is 0x0 with 0 ids, and the shape's two other figures, another height
	## (3x3) and another number of ids (2). Break: check the width alone
	## (the last two are taken), compare live with the capacity by >= (96
	## is refused), or leave a check out (its fault is taken).
	var g := LiquidGpuSolver.new()
	g.setup(3, 2, L.props(), 7)
	var states: Array[LiquidState] = []
	for _k in range(9):
		states.append(_fresh(3, 2))
	states[1] = _fresh(4, 2)
	states[2].live = 97
	states[2].particles.resize(97 * 16)
	states[3].live = 1
	states[4].cell_particles.resize(97)
	states[5].p.resize(5)
	states[6].spigot_energy = 1 << 31
	states[7].spigot.erase("carry")
	states[8].spigot["rate_q"] = -(1 << 31) - 1
	var full := _fresh(3, 2)
	full.live = 96
	full.particles.resize(96 * 16)
	full.cell_particles.resize(96)
	var got := PackedStringArray()
	for s in states:
		got.append(g.upload_refusal(s))
	got.append(g.upload_refusal(null))
	got.append(g.upload_refusal(full))
	got.append(LiquidGpuSolver.new().upload_refusal(_fresh(3, 2)))
	got.append(g.upload_refusal(_fresh(3, 3)))
	got.append(g.upload_refusal(LiquidState.new(3, 2, 2)))
	g.cleanup()
	var expected := PackedStringArray([
		"",
		"the state is 4x2 with 9 substances, the solver 3x2 with 9",
		"live 97 is outside 0 to the capacity 96",
		"particles holds 0 words, not live * 16 = 16",
		"cell_particles holds 97 words, over the capacity 96",
		"p holds 5 words, the buffer 6",
		"spigot_energy 2147483648 does not fit int32",
		"the spigot lacks carry",
		"spigot.rate_q -2147483649 does not fit int32",
		"no state",
		"",
		"the state is 3x2 with 9 substances, the solver 0x0 with 0",
		"the state is 3x3 with 9 substances, the solver 3x2 with 9",
		"the state is 3x2 with 2 substances, the solver 3x2 with 9",
	])
	var ok := got == expected
	var msg := "expected the refusals %s (a clean state, eight faults, no state, a state at the capacity, a solver never set up and the two other shapes); got %s" % [str(expected), str(got)]
	return H.result("gpu_upload_refusals", ok, msg)


static func _neutral(g: LiquidGpuSolver) -> Array[int]:
	## What a solver without a device answers, as [available, the download
	## is null, the hash, the save's size, live, the readback is null, the
	## three counters, the layer's bytes].
	return [1 if g.available() else 0, 1 if g.download_state() == null else 0, g.state_hash(), g.save().size(), g.live_count(),
		1 if g.readback() == null else 0, g.substeps_run(), g.substeps_skipped(), g.readbacks_run(), g.layer_bytes().size()]


static func _test_no_device_noop() -> Dictionary:
	## Without a local RenderingDevice (a headless run, a machine with no
	## GPU) the solver is not available and every method is a no-op (plan
	## Task 17): nothing is created, nothing errors, and what returns a
	## value returns the neutral one, null for a state or a readback, 0 for
	## the hash and the counters, an empty save and an empty layer. Read on
	## a solver never set up, which has no device whatever the run, before
	## and after the calls that return nothing (upload_state, set_obstacles,
	## load, apply, run_substeps, cleanup), and on a solver set up in this
	## run: available() then equals whether the run can make a device (false
	## in the headless suite), and without one the answers are the same
	## neutral ones, the push constant block alone being there (28 words,
	## 112 bytes: it is the shape's, not the device's). And nothing is
	## logged: an ErrorCounter registered around every call keeps no line,
	## so a method that fell through to the base class's error, or reached
	## for the device and stopped on a null call, fails here although it
	## returns the same neutral value. Break: let a method reach the device
	## (a null call, a script error), or return the base class's error for
	## a method the frame has not built.
	var s := _fresh(3, 2)
	var no_spawns: Array[Dictionary] = []
	var exists := _device_exists()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var bare := LiquidGpuSolver.new()
	var before := _neutral(bare)
	bare.upload_state(s)
	bare.set_obstacles(s.obstacle)
	bare.load({})
	bare.apply(LiquidEdits.new(), no_spawns, {}, 0)
	bare.run_substeps(0, 2)
	bare.cleanup()
	var after := _neutral(bare)
	var bare_push := bare.push_constants().size()
	var g := LiquidGpuSolver.new()
	g.setup(3, 2, L.props(), 7)
	var available := g.available()
	var push := g.push_constants().size()
	var set_up: Array[int] = []
	if not available:
		g.upload_state(s)
		g.set_obstacles(s.obstacle)
		g.load({})
		g.apply(LiquidEdits.new(), no_spawns, {}, 0)
		g.run_substeps(0, 2)
		set_up = _neutral(g)
	g.cleanup()
	OS.remove_logger(counter)
	var neutral: Array[int] = [0, 1, 0, 0, 0, 1, 0, 0, 0, 0]
	var ok := (before == neutral and after == neutral and bare_push == 0 and available == exists and push == 112
		and (available or set_up == neutral) and not g.available() and counter.count() == 0)
	var msg := "expected [available, null download, hash, save size, live, null readback, substeps run, skipped, readbacks, layer bytes] = %s for a solver never set up, before and after the calls, with no push block; available() equal to whether the run has a device (%s), a push block of 112 bytes and the same answers without one; and nothing logged; got %s and %s, push %d, available %s, push %d, %s, logged %s" % [
		str(neutral), str(exists), str(before), str(after), bare_push, str(available), push, str(set_up), str(counter.logged())]
	return H.result("gpu_no_device_noop", ok, msg)


static func _test_error_counter_reads_under_lock() -> Dictionary:
	## The tests' Logger (ErrorCounter; Task 17's fix round 2, N7): the
	## lines the engine logs are kept under a lock and read under it,
	## through accessors that hand back a copy or a number, so that a line
	## the engine logs from another thread cannot race a test's read. A
	## counter that is not registered is given four entries by hand, as
	## the engine would give them (nothing is logged: this suite prints no
	## error): an error with a rationale ("why", from f at a.gd line 3,
	## its code left out), a warning without one (its code is the text), a
	## script error and a second warning. The lines read "why (f,
	## a.gd:3)", "leaked (g, b.cpp:7)", "stopped (h, c.gd:9)" and "again
	## (g, b.cpp:8)"; count is 4, warnings 2 and script errors 1;
	## logged(2) is the last two and logged(9) nothing; and a line
	## appended to the array logged() hands back is not the counter's
	## (count stays 4). A counter given nothing reads 0, 0, 0 and no line.
	## Break: count the errors among the warnings (the smoke test's leak
	## clause then fails on its own loud part), hand out the array itself
	## (the appended line is kept), or slice from the end.
	var counter := ErrorCounter.new()
	var none: Array[ScriptBacktrace] = []
	var empty: Array[int] = [counter.count(), counter.warnings(), counter.script_errors(), counter.logged().size()]
	counter._log_error("f", "a.gd", 3, "code", "why", false, Logger.ERROR_TYPE_ERROR, none)
	counter._log_error("g", "b.cpp", 7, "leaked", "", false, Logger.ERROR_TYPE_WARNING, none)
	counter._log_error("h", "c.gd", 9, "stopped", "", false, Logger.ERROR_TYPE_SCRIPT, none)
	counter._log_error("g", "b.cpp", 8, "again", "", false, Logger.ERROR_TYPE_WARNING, none)
	var copy := counter.logged()
	copy.append("not the counter's")
	var lines := counter.logged()
	var tail := counter.logged(2)
	var counts: Array[int] = [counter.count(), counter.warnings(), counter.script_errors(), counter.logged(9).size()]
	var expected := PackedStringArray(["why (f, a.gd:3)", "leaked (g, b.cpp:7)", "stopped (h, c.gd:9)", "again (g, b.cpp:8)"])
	var ok := empty == [0, 0, 0, 0] and lines == expected and tail == expected.slice(2) and counts == [4, 2, 1, 0] and copy.size() == 5
	var msg := "expected [count, warnings, script errors, lines] = [0, 0, 0, 0] of a counter given nothing, then the lines %s, the last two from index 2, [count, warnings, script errors, lines from index 9] = [4, 2, 1, 0] and a copy of 5 lines after one was appended to it; got %s, %s, %s, %s, a copy of %d" % [
		str(expected), str(empty), str(lines), str(tail), str(counts), copy.size()]
	return H.result("error_counter_reads_under_lock", ok, msg)


static func _test_shaders_splice_text() -> Dictionary:
	## The loader's text (plan Task 17; the exactness probe's splice): the
	## line `#include "liquid_math.glslinc"` of a stage is replaced by the
	## routines' text and Godot's #[compute] header line is blanked, the
	## rest kept line for line, so the compiler's line numbers are the
	## stage file's own: the routines are bracketed by `#line 1 1` (they
	## are source string 1, counted from their own line 1) and `#line N 0`
	## with N the stage's line after the include (the stage is string 0),
	## and the header leaves an empty line rather than none. A stage of six
	## lines, the header on 1, #version on 2, a comment that quotes the
	## include on 3, the include on 4 and main on 5 and 6, with routines of
	## two lines: the splice is the empty line, #version, the comment as it
	## was (a mention is not an include: only a line that is the directive
	## is replaced), `#line 1 1`, the two routines, `#line 5 0`, main. An
	## indented include is one too (the stage of two lines gives `#line 3
	## 0`); a text with neither line comes back as it was; and the real
	## routines are spliced once, udiv64_32's definition appearing once in a
	## stage that includes them and names them in a comment. Break: replace
	## the directive wherever it is quoted (the comment line is spliced as
	## well), drop the header line (main moves to line 4), or leave the
	## #line directives out.
	var stage := "#[compute]\n#version 450\n// the routines: #include \"liquid_math.glslinc\" is spliced by the loader\n#include \"liquid_math.glslinc\"\nvoid main() {\n}\n"
	var routines := "uint one() { return 1u; }\nuint two() { return 2u; }\n"
	var expected := "\n#version 450\n// the routines: #include \"liquid_math.glslinc\" is spliced by the loader\n#line 1 1\nuint one() { return 1u; }\nuint two() { return 2u; }\n#line 5 0\nvoid main() {\n}\n"
	var got := LiquidShaders.splice(stage, routines)
	var indented := LiquidShaders.splice("#version 450\n    #include \"liquid_math.glslinc\"  \nvoid main() {}", "int k;")
	var indented_expected := "#version 450\n#line 1 1\nint k;\n#line 3 0\nvoid main() {}"
	var plain := "#version 450\nvoid main() {\n}\n"
	var real := LiquidShaders.splice(stage, FileAccess.get_file_as_string(MATH_PATH))
	var definitions := real.count("uint udiv64_32(uint hi, uint lo, uint d) {")
	var headers := 0
	for line in real.split("\n"):
		if line.begins_with("#["):
			headers += 1
	var ok := (got == expected and indented == indented_expected and LiquidShaders.splice(plain, routines) == plain
		and definitions == 1 and real.count("#line 5 0") == 1 and headers == 0)
	var msg := "expected the splice %s, the indented include's %s, a text with neither line unchanged, and the real routines spliced once (udiv64_32 defined once, one `#line 5 0`, no line that begins a header); got %s, %s, unchanged %s, %d definitions, %d `#line 5 0`, %d header lines" % [
		JSON.stringify(expected), JSON.stringify(indented_expected), JSON.stringify(got), JSON.stringify(indented),
		str(LiquidShaders.splice(plain, routines) == plain), definitions, real.count("#line 5 0"), headers]
	return H.result("shaders_splice_text", ok, msg)


static func _test_shaders_stage_name_plain() -> Dictionary:
	## A stage is a file of src/shaders/liquids named by a plain name
	## (Task 17's fix round 1, the review's M5): load_stage appends the
	## name to that directory, and the float guard walks that directory
	## alone, so a name that is a path would load a file the guard never
	## reads ("../pflip_advect" is the legacy float solver's advection).
	## LiquidShaders.is_stage_name takes letters, digits and underscores,
	## not beginning with a digit, and nothing else: liq_p2g, liq_clear,
	## _scratch and LiqP2g are names; the empty string, a parent path, a
	## subdirectory, a backslash, a drive or scheme, a file name with its
	## extension, a blank, a hyphen, a leading digit and the two points
	## are not. load_stage refuses such a name loudly, which the windowed
	## smoke test holds (an error cannot be raised in this suite, which
	## must print none). Break: refuse a slash alone (the two points, the
	## backslash and the extension pass), or take any name.
	var names: PackedStringArray = ["liq_p2g", "liq_clear", "_scratch", "LiqP2g", "", "../pflip_advect", "sub/liq_x", "sub\\liq_x",
		"res://src/shaders/pflip_advect", "liq_p2g.glsl", "liq p2g", "liq-p2g", "2g", ".."]
	var expected: Array[bool] = [true, true, true, true, false, false, false, false, false, false, false, false, false, false]
	var got: Array[bool] = []
	for stage_name in names:
		got.append(LiquidShaders.is_stage_name(stage_name))
	var ok := got == expected and names.size() == expected.size()
	var msg := "expected the names %s to be stage names %s; got %s" % [str(names), str(expected), str(got)]
	return H.result("shaders_stage_name_plain", ok, msg)


static func _compiled(bytecode: PackedByteArray, compile_error: String) -> RDShaderSPIRV:
	## What a compile hands back, built by hand: a compute module's bytes
	## and the compiler's error text.
	var spirv := RDShaderSPIRV.new()
	spirv.bytecode_compute = bytecode
	spirv.compile_error_compute = compile_error
	return spirv


static func _module(float_types: int) -> PackedByteArray:
	## A SPIR-V module by hand: the header's five words (the magic number,
	## version 1.0, generator 0, bound 10, schema 0), an OpTypeInt (4 << 16
	## | 21 with its id, width 32 and signedness 1) and `float_types`
	## OpTypeFloat instructions (3 << 16 | 22 with an id and the width 32).
	var words := PackedInt32Array([LiquidShaders.SPIRV_MAGIC, 0x00010000, 0, 10, 0, (4 << 16) | 21, 1, 32, 1])
	for n in range(float_types):
		words.append_array(PackedInt32Array([(3 << 16) | LiquidShaders.SPIRV_OP_TYPE_FLOAT, 2 + n, 32]))
	return words.to_byte_array()


static func _test_shaders_compile_fault() -> Dictionary:
	## What compile_stage makes a shader of (Task 17's fix round 1, the
	## review's M2): a compiled compute module and nothing else.
	## LiquidShaders.compile_fault reads the compile's result: a module and
	## no error is no fault, ""; an error is the fault, the compiler's text
	## after "does not compile:", whether or not bytes came with it; and
	## neither an error nor a module is a fault too, "compiled to no compute
	## module: its source text is empty". The last is the case the device
	## does not report: it compiles nothing from an empty source text, says
	## nothing and makes a valid shader with no stage of the result
	## (measured windowed, where the smoke test holds that compile_stage
	## gives no shader for such a text and says so). And the module must
	## be integer (design P8; plan Task 18): the loader refuses what the
	## static guard refuses, by the guard's own scan
	## (LiquidShaders.spirv_float_types), so that a stage compiled at run
	## time from any text cannot run float arithmetic. Modules by hand
	## (_module: the header's five words, an OpTypeInt and as many
	## OpTypeFloat as asked): none is no fault; one reads "declares 1 float
	## type(s) (OpTypeFloat) in its SPIR-V: a stage of the solver is
	## integer GLSL", two "declares 2"; four bytes that are no module read
	## "compiled to bytes that are no SPIR-V module" (a float type cannot
	## be ruled out of what cannot be walked); and an error comes first
	## whatever the bytes hold. The two texts with no
	## source in them, the empty text and a header line alone, splice to
	## the empty text; a header line with its line break splices to that
	## break, which the compiler is given and rejects. The compiler's text
	## here is a made-up one without the word the compiler leads its lines
	## with: this test's message quotes it, and a passing line of the
	## suite's log must not hold that word, so that a search of the log for
	## it finds errors alone (Task 17's fix round 2, N6). Break: test the
	## error alone (an empty text is a shader), test the bytes first (a
	## module with an error passes), leave the compiler's text out, or
	## leave the float scan out of the loader (a float module is a shader).
	var module := _module(0)
	var compiler := "Failed parse:\n0:9: 'y' : undeclared identifier \n"
	var got: PackedStringArray = [
		LiquidShaders.compile_fault(_compiled(module, "")),
		LiquidShaders.compile_fault(_compiled(PackedByteArray(), compiler)),
		LiquidShaders.compile_fault(_compiled(module, compiler)),
		LiquidShaders.compile_fault(_compiled(PackedByteArray(), "")),
		LiquidShaders.compile_fault(_compiled(_module(1), "")),
		LiquidShaders.compile_fault(_compiled(_module(2), "")),
		LiquidShaders.compile_fault(_compiled(PackedByteArray([3, 2, 35, 7]), "")),
		LiquidShaders.compile_fault(_compiled(_module(1), compiler)),
	]
	var expected: PackedStringArray = ["", "does not compile:\n" + compiler, "does not compile:\n" + compiler,
		"compiled to no compute module: its source text is empty",
		"declares 1 float type(s) (OpTypeFloat) in its SPIR-V: a stage of the solver is integer GLSL",
		"declares 2 float type(s) (OpTypeFloat) in its SPIR-V: a stage of the solver is integer GLSL",
		"compiled to bytes that are no SPIR-V module", "does not compile:\n" + compiler]
	var routines := "uint one() { return 1u; }\n"
	var spliced: PackedStringArray = [LiquidShaders.splice("", routines), LiquidShaders.splice("#[compute]", routines),
		LiquidShaders.splice("#[compute]\n", routines)]
	var expected_spliced: PackedStringArray = ["", "", "\n"]
	var ok := got == expected and spliced == expected_spliced
	var msg := "expected the faults %s of an integer module, an error, a module with an error, neither, a module with one float type, with two, four bytes that are no module and a float module with an error, and the texts `` and `#[compute]` spliced to the empty text and the header line with its break to the break, %s; got %s and %s" % [
		JSON.stringify(expected), JSON.stringify(expected_spliced), JSON.stringify(got), JSON.stringify(spliced)]
	return H.result("shaders_compile_fault", ok, msg)


static func _stage_files_on_disk() -> PackedStringArray:
	## The names, without the extension, of the stage files (.glsl) of the
	## solver's shader directory, sorted.
	var names := PackedStringArray()
	var dir := DirAccess.open(SHADER_DIR)
	if dir == null:
		return names
	for file_name in dir.get_files():
		if file_name.ends_with(LiquidShaders.STAGE_EXTENSION):
			names.append(file_name.trim_suffix(LiquidShaders.STAGE_EXTENSION))
	names.sort()
	return names


static func _test_shaders_bindings_of() -> Dictionary:
	## What a stage binds is read from its own text (plan Task 18): the
	## solver builds a stage's uniform set from LiquidShaders.bindings_of,
	## so the stage's declarations are the one list of its buffers. A
	## buffer is declared on one line of one of two shapes: an array,
	## `layout(set = 0, binding = N, std430) restrict [readonly ]buffer
	## Name { int array_name[]; };`, bound under the array's name, and the
	## scalars' block, whose first line is `layout(set = 0, binding = N,
	## std430) restrict [readonly ]buffer Scalars {`, bound under
	## "scalars". A text with the scalars at binding 0, cell_start at 2 and,
	## indented and read-only, the particles at 1, its push block, its
	## local size and a declaration inside a comment: the names by binding
	## are scalars, particles, cell_start and there is no fault. The
	## faults, one text each: a declaration without std430 (its line, 2, is
	## named and quoted), a uint array, two arrays in one block and set 1
	## (none is one of the two shapes); binding 1 declared twice; cell_start
	## bound twice; bindings 0 and 2 with 1 missing; no buffer at all; each
	## gives no names. And the real stages: every file of the solver's
	## STAGE_FILES reads without a fault, binds only arrays the solver has
	## a buffer for (the names of buffer_rows and "scalars"), and those
	## files are exactly the .glsl files of src/shaders/liquids, so the
	## solver compiles every stage there is and the guards walk every
	## stage the solver compiles. Break: read a declaration inside a
	## comment, take the block's name for the array's, accept any line
	## that names a binding (a float buffer is bound), or let two
	## bindings share a number.
	var head := "#[compute]\n#version 450\nlayout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;\nlayout(push_constant, std430) uniform Constants {\n    int width;\n} k;\n"
	var scalars := "layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {\n    int live; int flag;\n} sc;\n"
	var cells := "layout(set = 0, binding = 2, std430) restrict buffer CellStart { int cell_start[]; };\n"
	var particles := "    layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };  \n"
	var body := "void main() {}\n"
	var good := head + scalars + "// layout(set = 0, binding = 9, std430) restrict buffer Old { int old[]; };\n" + cells + particles + body
	var shape := "declares a buffer on its line %d in neither of the shapes the loader reads: `%s`"
	var texts: Array[String] = [
		good,
		"#version 450\nlayout(set = 0, binding = 0) buffer P { int particles[]; };\n",
		"layout(set = 0, binding = 0, std430) restrict buffer P { uint particles[]; };\n",
		"layout(set = 0, binding = 0, std430) restrict buffer P { int a[]; int b[]; };\n",
		"layout(set = 1, binding = 0, std430) restrict buffer P { int particles[]; };\n",
		head + scalars + cells.replace("binding = 2", "binding = 1") + particles + body,
		head + scalars + cells + cells.replace("binding = 2", "binding = 1") + body,
		head + scalars + cells + body,
		head + body,
	]
	var expected_faults: Array[String] = [
		"",
		shape % [2, "layout(set = 0, binding = 0) buffer P { int particles[]; };"],
		shape % [1, "layout(set = 0, binding = 0, std430) restrict buffer P { uint particles[]; };"],
		shape % [1, "layout(set = 0, binding = 0, std430) restrict buffer P { int a[]; int b[]; };"],
		shape % [1, "layout(set = 1, binding = 0, std430) restrict buffer P { int particles[]; };"],
		"declares binding 1 twice (line 11)",
		"binds `cell_start` twice (line 11)",
		"declares 2 buffers whose bindings are not 0 to 1: binding 1 is missing",
		"declares no buffer",
	]
	var faults: Array[String] = []
	var named: Array[int] = []
	for text in texts:
		faults.append(LiquidShaders.binding_fault(text))
		named.append(LiquidShaders.bindings_of(text).size())
	var good_names := LiquidShaders.bindings_of(good)
	var buffers := {LiquidShaders.SCALARS_NAME: true}
	for row in LiquidGpuSolver.buffer_rows(3, 2, 2, LiquidGpuSolver.capacity_of(3, 2)):
		buffers[row[0]] = true
	var wrong := PackedStringArray()
	var bound := 0
	for file_name in LiquidGpuSolver.STAGE_FILES:
		var text := FileAccess.get_file_as_string(SHADER_DIR + file_name + LiquidShaders.STAGE_EXTENSION)
		var fault := LiquidShaders.binding_fault(text)
		if text.is_empty() or fault != "":
			wrong.append("%s: %s" % [file_name, "cannot be read" if text.is_empty() else fault])
		for array_name in LiquidShaders.bindings_of(text):
			bound += 1
			if not buffers.has(array_name):
				wrong.append("%s binds `%s`, which is no buffer of the solver" % [file_name, array_name])
	var listed := PackedStringArray(LiquidGpuSolver.STAGE_FILES)
	listed.sort()
	var ok := (faults == expected_faults and named == [3, 0, 0, 0, 0, 0, 0, 0, 0] and good_names == PackedStringArray(["scalars", "particles", "cell_start"])
		and wrong.is_empty() and bound > 0 and listed == _stage_files_on_disk() and listed.size() > 0)
	var msg := "expected the names [scalars, particles, cell_start] of the text that declares them at bindings 0, 1 and 2, the faults %s of the nine texts with 3 names for the first and none for the others, every stage file of the solver read without a fault and binding only the solver's buffers, and the solver's stage files to be the .glsl files of %s; got %s, faults %s, names %s, wrong %s, %d buffers bound by the stages, the solver's files %s and the directory's %s" % [
		JSON.stringify(expected_faults), SHADER_DIR, str(good_names), JSON.stringify(faults), str(named), str(wrong), bound, str(listed),
		str(_stage_files_on_disk())]
	return H.result("shaders_bindings_of", ok, msg)


static func _block_names(text: String, opening: String, closing: String) -> PackedStringArray:
	## The `int name;` members between the line that begins with `opening`
	## (blanks aside) and the line that begins with `closing`, in order;
	## empty when the text has no such block.
	var names := PackedStringArray()
	var member := RegEx.create_from_string("\\bint (\\w+);")
	var inside := false
	for line in text.split("\n"):
		var stripped := line.strip_edges()
		if not inside:
			inside = stripped.begins_with(opening)
			continue
		if stripped.begins_with(closing):
			return names
		for found in member.search_all(stripped):
			names.append(found.get_string(1))
	return PackedStringArray()


static func _stage_text_faults(text: String, known: Dictionary, local_size: String, parts: int) -> PackedStringArray:
	## What a stage's text holds that is not the solver's (the checks of
	## shaders_stage_texts_agree on one text): a push block whose members
	## are not PUSH_FIELDS in order; a scalars' block, when there is one,
	## whose members are not the scalars' buffer's words in order; a
	## constant that is not written `const int NAME = <integer>;`, or whose
	## name is no constant of `known`, or whose value is not that
	## constant's; a local size that is not `local_size`; and a file of
	## more than one part that never reads k.part, or one of a single part
	## that does.
	var faults := PackedStringArray()
	if _block_names(text, "layout(push_constant, std430) uniform Constants {", "} k;") != LiquidGpuSolver.PUSH_FIELDS:
		faults.append("the push block's members are not the solver's")
	var scalars := PackedStringArray(LiquidGpuSolver.SCALARS)
	for key in LiquidGpuSolver.SPIGOT_KEYS:
		scalars.append("spigot_" + key)
	scalars.append("listed")
	var declared := false
	for line in text.split("\n"):
		declared = declared or line.contains("buffer Scalars {")
	if declared and _block_names(text, "layout(set = 0, binding", "} sc;") != scalars:
		faults.append("the scalars' block's members are not the scalars' buffer's words")
	var literal := RegEx.create_from_string("^const int (\\w+) = (-?\\d+);$")
	var size_line := RegEx.create_from_string("^layout\\(local_size_x = (\\d+), local_size_y = (\\d+), local_size_z = 1\\) in;$")
	var sizes := PackedStringArray()
	for line in text.split("\n"):
		var stripped := line.strip_edges()
		var size_found := size_line.search(stripped)
		if size_found != null:
			sizes.append("%s, %s" % [size_found.get_string(1), size_found.get_string(2)])
		if not stripped.begins_with("const "):
			continue
		var found := literal.search(stripped)
		if found == null:
			faults.append("`%s` is not `const int NAME = <integer>;`" % stripped)
		elif not known.has(found.get_string(1)):
			faults.append("%s is no constant of the solver" % found.get_string(1))
		elif int(known[found.get_string(1)]) != int(found.get_string(2)):
			faults.append("%s is %s, the solver's is %d" % [found.get_string(1), found.get_string(2), int(known[found.get_string(1)])])
	if sizes != PackedStringArray([local_size]):
		faults.append("the local size is %s, its dispatches cover %s" % [str(sizes), local_size])
	if text.contains("k.part") != (parts > 1):
		faults.append("it has %d part(s) and %s k.part" % [parts, "reads" if text.contains("k.part") else "does not read"])
	return faults


static func _test_shaders_stage_texts_agree() -> Dictionary:
	## Every stage file declares the solver's words as the solver has them
	## (plan Task 18). GLSL has no way to share a declaration between the
	## stages but an include, and the stages' one include holds routines;
	## so each stage declares the push block, the scalars' block and the
	## scales and offsets it uses, and this test holds every such line to
	## the one place the solver keeps it: the push block's members are
	## LiquidGpuSolver.PUSH_FIELDS in order (28, the words of push_words);
	## the scalars' block, where a stage has one, lists the scalars'
	## buffer's words in order (SCALARS, the spigot's keys as spigot_<key>,
	## listed); every constant is written `const int NAME = <integer>;`
	## and NAME is a constant of FixedMath, LiquidConstants or LiqP2g with
	## that value, so that an offset or a scale cannot differ between the
	## twin and a stage; the local size is the one its dispatches cover
	## (16, 16 for a stage over the nodes, 64, 1 for one over particles,
	## entries or one group: LiquidGpuSolver.dispatches_of, GRID_GROUP and
	## LINE_GROUP); a file reads k.part exactly when it holds more than
	## one part; and the word a dispatch sets for its part (PUSH_PART_WORD)
	## is the field named part, 0 in push_words. The checker proves itself
	## on a text that is right and on
	## that text with one fault at a time: a member of the push block
	## renamed, the scalars' block cut short, POS_ONE written 65535, a
	## constant the solver does not have, a constant written as an
	## expression, the local size of the other shape, k.part read by a
	## file of one part. Break: declare the push block's words in another
	## order in one stage, give a stage another W_AMOUNT, or dispatch a
	## 16 by 16 stage in rows of 64.
	var known := {}
	for source: Script in [FixedMath, LiquidConstants, LiqP2g]:
		var constants := source.get_script_constant_map()
		for constant_name: String in constants:
			if constants[constant_name] is int:
				known[constant_name] = constants[constant_name]
	var fields := "    int " + "; int ".join(LiquidGpuSolver.PUSH_FIELDS) + ";\n"
	var right := ("#[compute]\n#version 450\nlayout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;\n"
		+ "layout(push_constant, std430) uniform Constants {\n" + fields + "} k;\n"
		+ "layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {\n    int live; int flag; int spigot_amount; int spigot_energy;\n"
		+ "    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;\n"
		+ "    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;\n} sc;\n"
		+ "const int POS_ONE = 65536;\nconst int W_AMOUNT = 6;\nvoid main() {}\n")
	var mutated: Array[String] = [
		right,
		right.replace("int height;", "int tall;"),
		right.replace(" int listed;", ""),
		right.replace("POS_ONE = 65536", "POS_ONE = 65535"),
		right.replace("W_AMOUNT = 6", "W_WEIGHT = 6"),
		right.replace("POS_ONE = 65536", "POS_ONE = 1 << 16"),
		right.replace("local_size_x = 16, local_size_y = 16", "local_size_x = 64, local_size_y = 1"),
		right.replace("void main() {}", "void main() { int n = k.part; }"),
	]
	var expected: Array[String] = [
		"",
		"the push block's members are not the solver's",
		"the scalars' block's members are not the scalars' buffer's words",
		"POS_ONE is 65535, the solver's is 65536",
		"W_WEIGHT is no constant of the solver",
		"`const int POS_ONE = 1 << 16;` is not `const int NAME = <integer>;`",
		"the local size is [\"64, 1\"], its dispatches cover 16, 16",
		"it has 1 part(s) and reads k.part",
	]
	var proven: Array[String] = []
	for text in mutated:
		proven.append("; ".join(_stage_text_faults(text, known, "16, 16", 1)))
	var names := PackedStringArray(LiquidGpuSolver.SUBSTEP_STAGES)
	names.append_array(PackedStringArray(["liq_cell_scatter", "liq_cell_sort"]))
	var parts := {}
	var covers := {}
	for stage_name in names:
		for row in LiquidGpuSolver.dispatches_of(stage_name):
			var file_name: String = row[0]
			var part: int = row[1]
			var over: int = row[2]
			parts[file_name] = maxi(int(parts.get(file_name, 0)), part + 1)
			var size := "%d, %d" % [LiquidGpuSolver.GRID_GROUP, LiquidGpuSolver.GRID_GROUP] if over == LiquidGpuSolver.OVER_NODES else "%d, 1" % LiquidGpuSolver.LINE_GROUP
			if covers.has(file_name) and covers[file_name] != size:
				size = "two shapes"
			covers[file_name] = size
	var wrong := PackedStringArray()
	var constants_read := 0
	for file_name in LiquidGpuSolver.STAGE_FILES:
		var text := FileAccess.get_file_as_string(SHADER_DIR + file_name + LiquidShaders.STAGE_EXTENSION)
		constants_read += text.count("\nconst int ")
		for fault in _stage_text_faults(text, known, str(covers.get(file_name, "no dispatch")), int(parts.get(file_name, 0))):
			wrong.append("%s: %s" % [file_name, fault])
	var part_word := LiquidGpuSolver.PUSH_FIELDS.find("part")
	var ok := (proven == expected and wrong.is_empty() and constants_read > 0 and known.size() > 0
		and LiquidGpuSolver.PUSH_FIELDS.size() == LiquidGpuSolver.push_words(3, 2, 9, 96, 1).size()
		and part_word == LiquidGpuSolver.PUSH_PART_WORD and LiquidGpuSolver.push_words(3, 2, 9, 96, 1)[part_word] == 0)
	var msg := "expected the checker's faults %s on a right text and seven wrong ones, as many push fields as push words, the field `part` at the word a dispatch sets (%d) and 0 there in push_words, and no fault in the %d stage files of the solver (%d constants read against %d of the twin's); got %s, %d fields for %d words, `part` at %d, wrong %s" % [
		JSON.stringify(expected), LiquidGpuSolver.PUSH_PART_WORD, LiquidGpuSolver.STAGE_FILES.size(), constants_read, known.size(),
		JSON.stringify(proven), LiquidGpuSolver.PUSH_FIELDS.size(), LiquidGpuSolver.push_words(3, 2, 9, 96, 1).size(), part_word, str(wrong)]
	return H.result("shaders_stage_texts_agree", ok, msg)


static func _test_dispatches_and_groups() -> Dictionary:
	## The stages as dispatches (plan Task 18; exact S1). The stages of a
	## substep that are built, LiquidGpuSolver.SUBSTEP_STAGES, are the
	## twin's first ten classes in the driver's order: clear, the cell
	## lists, particle to grid, normalise, mass (3b), density (3c), wall
	## zero, save, gravity, divergence. dispatches_of gives each its
	## dispatches as [stage file, part, what the dispatch covers]: the cell
	## lists are five, the file liq_cell_lists' four parts (the entries of
	## cell_start zeroed, the particles counted, the prefix sum by one
	## group, the particles scattered) and liq_cell_sort over the nodes;
	## the mass is part 1 of liq_p2g over the particles and the density
	## part 1 of liq_normalise over the nodes, the two classes ruling R24
	## split off sharing the files they came from; the scatter and the
	## sort are stages of their own for the parity harness; a name that is
	## no stage has no dispatch. Every stage file is dispatched and
	## nothing else is, and every part is one the solver has a push block
	## for (under PARTS). groups_of: the nodes of a 16x12 grid are 17 by 13,
	## two groups of 16 by one; of 96x72, 97 by 73, seven by five; of
	## 15x15, 16 by 16, one group; 61 particles are one group of 64, 64 one,
	## 65 two and none still one (the device refuses a dispatch of no
	## group); the 193 entries of a 16x12 grid's cell_start are four
	## groups, the 64 of a 9x7 grid one and the 65 of an 8x8 grid two; a
	## serial walk is one group. Break: run the density before the mass,
	## dispatch the sort before the scatter, cover the cells instead of
	## the nodes (the last row of v faces is never written), or round a
	## group count down.
	var expected_stages := PackedStringArray(["liq_clear", "liq_cell_lists", "liq_p2g", "liq_normalise", "liq_mass", "liq_density",
		"liq_wall_zero", "liq_save_vel", "liq_gravity", "liq_divergence"])
	var nodes := LiquidGpuSolver.OVER_NODES
	var particles := LiquidGpuSolver.OVER_PARTICLES
	var entries := LiquidGpuSolver.OVER_ENTRIES
	var one := LiquidGpuSolver.OVER_ONE
	var scatter := [["liq_cell_lists", 0, entries], ["liq_cell_lists", 1, particles], ["liq_cell_lists", 2, one], ["liq_cell_lists", 3, particles]]
	var expected_rows := {
		"liq_clear": [["liq_clear", 0, nodes]], "liq_cell_scatter": scatter, "liq_cell_sort": [["liq_cell_sort", 0, nodes]],
		"liq_cell_lists": scatter + [["liq_cell_sort", 0, nodes]], "liq_p2g": [["liq_p2g", 0, particles]],
		"liq_normalise": [["liq_normalise", 0, nodes]], "liq_mass": [["liq_p2g", 1, particles]], "liq_density": [["liq_normalise", 1, nodes]],
		"liq_wall_zero": [["liq_wall_zero", 0, nodes]], "liq_save_vel": [["liq_save_vel", 0, nodes]], "liq_gravity": [["liq_gravity", 0, nodes]],
		"liq_divergence": [["liq_divergence", 0, nodes]], "liq_no_such_stage": [], "": [],
	}
	var wrong := PackedStringArray()
	var files := {}
	for stage_name: String in expected_rows:
		var rows := LiquidGpuSolver.dispatches_of(stage_name)
		if rows != expected_rows[stage_name]:
			wrong.append("%s: %s" % [stage_name, str(rows)])
		for row in rows:
			files[row[0]] = true
			var part: int = row[1]
			if part < 0 or part >= LiquidGpuSolver.PARTS:
				wrong.append("%s: part %d is not one of the solver's %d push blocks" % [stage_name, part, LiquidGpuSolver.PARTS])
	var dispatched := PackedStringArray(files.keys())
	dispatched.sort()
	var listed := PackedStringArray(LiquidGpuSolver.STAGE_FILES)
	listed.sort()
	var groups: Array = [
		LiquidGpuSolver.groups_of(nodes, 16, 12, 61), LiquidGpuSolver.groups_of(nodes, 96, 72, 0), LiquidGpuSolver.groups_of(nodes, 15, 15, 0),
		LiquidGpuSolver.groups_of(particles, 16, 12, 61), LiquidGpuSolver.groups_of(particles, 16, 12, 64),
		LiquidGpuSolver.groups_of(particles, 16, 12, 65), LiquidGpuSolver.groups_of(particles, 16, 12, 0),
		LiquidGpuSolver.groups_of(entries, 16, 12, 61), LiquidGpuSolver.groups_of(entries, 9, 7, 0), LiquidGpuSolver.groups_of(entries, 8, 8, 0),
		LiquidGpuSolver.groups_of(one, 16, 12, 61),
	]
	var expected_groups: Array = [PackedInt32Array([2, 1]), PackedInt32Array([7, 5]), PackedInt32Array([1, 1]),
		PackedInt32Array([1, 1]), PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1]),
		PackedInt32Array([4, 1]), PackedInt32Array([1, 1]), PackedInt32Array([2, 1]), PackedInt32Array([1, 1])]
	var ok := (LiquidGpuSolver.SUBSTEP_STAGES == expected_stages and wrong.is_empty() and dispatched == listed and listed.size() > 0
		and groups == expected_groups)
	var msg := "expected the substep's stages %s, the dispatches of the fourteen names as written, every stage file dispatched and no other (%s), and the groups %s; got the stages %s, wrong %s, dispatched %s, groups %s" % [
		str(expected_stages), str(listed), str(expected_groups), str(LiquidGpuSolver.SUBSTEP_STAGES), str(wrong), str(dispatched), str(groups)]
	return H.result("gpu_dispatches_and_groups", ok, msg)


static func _test_parity_pattern_state_distinct() -> Dictionary:
	## The harness's fixture (plan Task 17): LiquidParity.pattern_state fills
	## every array of the one list with FixedMath.hash32(seed, the array's
	## place in the list, the index, 0) stored as its 32-bit pattern, so a
	## word says which buffer and which index it belongs to, a round trip
	## that swaps two buffers, shifts one or drops its tail is seen, and
	## both signs occur. A 3x2 state of 2 ids with 5 particles and 7 listed
	## (a list length that is not the live count, as after a compaction):
	## the particle buffer holds 5 * 16 = 80 words and cell_particles 7;
	## every listed array is non-empty and no two are equal; the particle
	## words hold negative and positive values; live is 5, flag 1, the
	## spigot on, and its seven integers and the two spigot sums are not 0;
	## the same call again builds an equal state and another seed a
	## different one. Break: fill every array from index
	## alone (two arrays of one size are equal), leave the scalars at their
	## defaults, or draw from an engine random source (the second call
	## differs).
	var a := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var b := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var c := LiquidParity.pattern_state(3, 2, 2, 5, 7, 12)
	var rows := LiquidGpuSolver.buffer_rows(3, 2, 2, LiquidGpuSolver.capacity_of(3, 2))
	var empty := PackedStringArray()
	var twins := PackedStringArray()
	for k in range(rows.size()):
		var array_name: String = rows[k][0]
		var values: PackedInt32Array = a.get(array_name)
		if values.is_empty():
			empty.append(array_name)
		for j in range(k):
			var other_name: String = rows[j][0]
			var other: PackedInt32Array = a.get(other_name)
			if other == values:
				twins.append("%s = %s" % [array_name, other_name])
	var negative := 0
	var positive := 0
	for word in a.particles:
		if word < 0:
			negative += 1
		elif word > 0:
			positive += 1
	var unset := PackedStringArray()
	for key in LiquidGpuSolver.SPIGOT_KEYS:
		if LiquidGpuSolver.spigot_word(a, key) == 0:
			unset.append("spigot." + key)
	if a.spigot_amount == 0 or a.spigot_energy == 0:
		unset.append("the spigot sums")
	var sizes: Array[int] = [a.particles.size(), a.cell_particles.size(), a.live, a.flag, 1 if a.spigot["on"] is bool else 0]
	var ok := (rows.size() > 0 and empty.is_empty() and twins.is_empty() and negative > 0 and positive > 0 and unset.is_empty()
		and sizes == [80, 7, 5, 1, 1] and LiquidParity.compare(a, b) == "equal" and LiquidParity.compare(a, c) != "equal"
		and a.particles != c.particles)
	var msg := "expected no empty array, no two equal arrays, negative and positive particle words, no scalar at 0, [particle words, listed, live, flag, on is a bool] = [80, 7, 5, 1, 1], the same call equal and another seed not; got empty %s, equal pairs %s, %d negative and %d positive, unset %s, %s, the same call %s, another seed %s" % [
		str(empty), str(twins), negative, positive, str(unset), str(sizes), LiquidParity.compare(a, b), LiquidParity.compare(a, c)]
	return H.result("parity_pattern_state_distinct", ok, msg)


static func _test_parity_compare_first_difference() -> Dictionary:
	## The parity compare proves itself (design 9, T8; plan Task 17): it
	## answers "equal" for two equal states and otherwise names the first
	## difference in a fixed order, the shape, then the scalars (SCALARS,
	## then the spigot's keys), then the arrays in the list's order, each
	## by size before content and by the lowest index: "name[index]: twin
	## a, gpu b", "name: size twin n, gpu m", "name: twin a, gpu b". By
	## hand on 2x2 states of 2 ids, everything 0: p[3] set to 5 on the gpu
	## side reads "p[3]: twin 0, gpu 5"; live 2 reads "live: twin 0, gpu 2"
	## and comes before p[3]; the spigot switched on reads "spigot.on: twin
	## 0, gpu 1"; u cut from its (2 + 1) * 2 = 6 words to 5 reads "u: size
	## twin 6, gpu 5"; a 3x2 state against the 2x2 reads "width: twin 2,
	## gpu 3"; u[1] = 9 with p[0] = 4 reads u's (u is listed before p), and
	## u[4] = 1 with u[1] = 9 reads index 1; a spigot without its carry is
	## named on either side; a missing state is named. Then on two pattern
	## states (3x2, 2 ids, 5 particles, 7 listed, seed 11) every array of
	## the list in turn has its last word's lowest bit flipped on the gpu
	## side and every scalar and spigot key is raised by one (on is
	## switched off): each is reported by its own name with the two values,
	## and with the word restored the states compare equal again. Break:
	## skip an array or a scalar (its flip reads "equal"), compare sizes
	## alone, report the last difference, or swap the two values.
	var a := LiquidState.new(2, 2, 2)
	var cases: Array[Array] = []
	var b := LiquidState.new(2, 2, 2)
	cases.append(["equal", LiquidParity.compare(a, b)])
	b.p[3] = 5
	cases.append(["p[3]: twin 0, gpu 5", LiquidParity.compare(a, b)])
	b.live = 2
	cases.append(["live: twin 0, gpu 2", LiquidParity.compare(a, b)])
	b = LiquidState.new(2, 2, 2)
	b.spigot["on"] = true
	cases.append(["spigot.on: twin 0, gpu 1", LiquidParity.compare(a, b)])
	b = LiquidState.new(2, 2, 2)
	b.u.resize(5)
	cases.append(["u: size twin 6, gpu 5", LiquidParity.compare(a, b)])
	cases.append(["width: twin 2, gpu 3", LiquidParity.compare(a, LiquidState.new(3, 2, 2))])
	b = LiquidState.new(2, 2, 2)
	b.u[1] = 9
	b.p[0] = 4
	cases.append(["u[1]: twin 0, gpu 9", LiquidParity.compare(a, b)])
	b.u[4] = 1
	cases.append(["u[1]: twin 0, gpu 9", LiquidParity.compare(a, b)])
	b = LiquidState.new(2, 2, 2)
	b.spigot.erase("carry")
	cases.append(["spigot.carry: missing from gpu", LiquidParity.compare(a, b)])
	cases.append(["spigot.carry: missing from twin", LiquidParity.compare(b, a)])
	cases.append(["gpu: no state", LiquidParity.compare(a, null)])
	cases.append(["twin: no state", LiquidParity.compare(null, a)])
	var x := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var y := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var rows := LiquidGpuSolver.buffer_rows(3, 2, 2, LiquidGpuSolver.capacity_of(3, 2))
	for row in rows:
		var array_name: String = row[0]
		var values: PackedInt32Array = y.get(array_name)
		var last := values.size() - 1
		if last < 0:
			cases.append(["%s holds a word to flip" % array_name, "%s is empty" % array_name])
			continue
		var kept := values[last]
		values[last] = kept ^ 1
		y.set(array_name, values)
		cases.append(["%s[%d]: twin %d, gpu %d" % [array_name, last, kept, kept ^ 1], LiquidParity.compare(x, y)])
		values[last] = kept
		y.set(array_name, values)
	for key in LiquidGpuSolver.SCALARS:
		var kept: int = y.get(key)
		y.set(key, kept + 1)
		cases.append(["%s: twin %d, gpu %d" % [key, kept, kept + 1], LiquidParity.compare(x, y)])
		y.set(key, kept)
	for key in LiquidGpuSolver.SPIGOT_KEYS:
		var kept: Variant = y.spigot[key]
		var word := LiquidGpuSolver.spigot_word(y, key)
		if key == "on":
			y.spigot[key] = false
			cases.append(["spigot.on: twin 1, gpu 0", LiquidParity.compare(x, y)])
		else:
			y.spigot[key] = word + 1
			cases.append(["spigot.%s: twin %d, gpu %d" % [key, word, word + 1], LiquidParity.compare(x, y)])
		y.spigot[key] = kept
	cases.append(["equal", LiquidParity.compare(x, y)])
	var wrong := PackedStringArray()
	for pair in cases:
		var expected: String = pair[0]
		var got: String = pair[1]
		if got != expected:
			wrong.append("expected `%s`, got `%s`" % [expected, got])
	var ok := wrong.is_empty() and cases.size() == 12 + rows.size() + LiquidGpuSolver.SCALARS.size() + LiquidGpuSolver.SPIGOT_KEYS.size() + 1 and rows.size() > 0
	var msg := "expected the %d cases (twelve by hand, one per array of the list, one per scalar, one per spigot key, and equal again at the end) each reported as written; got %d cases, %d wrong: %s" % [
		12 + rows.size() + LiquidGpuSolver.SCALARS.size() + LiquidGpuSolver.SPIGOT_KEYS.size() + 1, cases.size(), wrong.size(), "; ".join(wrong)]
	return H.result("parity_compare_first_difference", ok, msg)


static func _test_parity_copy_shares_nothing() -> Dictionary:
	## The copy a twin's stage runs on (plan Task 18: the twin's stage on a
	## copy, the GPU's on the uploaded copy): LiquidParity.copy_of gives a
	## state equal to its argument, shape, scalars, spigot and every array
	## of the one list, that shares no array and no dictionary with it. On
	## a pattern state (3x2, 2 ids, 5 particles, 7 listed, seed 11: no
	## array empty, no scalar at its default): the copy compares "equal";
	## then every array of the copy in turn has its last word's lowest bit
	## flipped, and the original still compares "equal" with a second
	## pattern state of the same seed while the copy reads that array's
	## name; the copy's live raised by one, its flag turned and its spigot
	## switched off and given another carry leave the original's as they
	## were. Break: assign the arrays instead of duplicating them (the
	## first flip is seen in the original), share the spigot's dictionary,
	## or leave an array or a scalar out of the copy.
	var x := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var same := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var y := LiquidParity.copy_of(x)
	var equal_at_first := LiquidParity.compare(x, y)
	var rows := LiquidGpuSolver.buffer_rows(3, 2, 2, LiquidGpuSolver.capacity_of(3, 2))
	var shared := PackedStringArray()
	var unseen := PackedStringArray()
	for row in rows:
		var array_name: String = row[0]
		var values: PackedInt32Array = y.get(array_name)
		var last := values.size() - 1
		if last < 0:
			unseen.append(array_name)
			continue
		var kept := values[last]
		values[last] = kept ^ 1
		y.set(array_name, values)
		if LiquidParity.compare(same, x) != "equal":
			shared.append(array_name)
		if not LiquidParity.compare(x, y).begins_with("%s[%d]:" % [array_name, last]):
			unseen.append(array_name)
		values[last] = kept
		y.set(array_name, values)
	y.live += 1
	y.flag = 1 - y.flag
	y.spigot["on"] = false
	y.spigot["carry"] = int(y.spigot["carry"]) + 1
	var scalars := LiquidParity.compare(same, x)
	var ok := equal_at_first == "equal" and shared.is_empty() and unseen.is_empty() and scalars == "equal" and rows.size() > 0
	var msg := "expected the copy of a pattern state to compare equal, a word flipped in each of the copy's %d arrays to be seen in the copy and not in the original, and the copy's live, flag and spigot changed with the original still equal to a second pattern state; got `%s`, arrays shared with the original %s, flips not seen in the copy %s, the original after the scalars `%s`" % [
		rows.size(), equal_at_first, str(shared), str(unseen), scalars]
	return H.result("parity_copy_shares_nothing", ok, msg)


static func _test_parity_device_or_skip_result() -> Dictionary:
	## The GPU tests' gate (design 9: "skipped headless with a printed SKIP
	## line that the runner counts and reports, never a silent pass"):
	## LiquidParity.device_or_skip returns nothing to skip ({}) when the run
	## can make a local RenderingDevice, and otherwise the SKIP result, a
	## msg that begins with SKIP (the runner's rule) and says how to run
	## windowed, an empty name for the test to fill in, and pass false: a
	## skip is not a pass, so a runner that did not know the rule would read
	## it as a failure and never as a silent pass. The unit suite runs
	## headless, where no device can be made; the test reads which case the
	## run is in and holds either. Break: return {} without a device (the
	## smoke test then fails headless where it must skip), mark the skip as
	## a pass, or word the msg so that it does not begin with SKIP.
	var exists := _device_exists()
	var skip := LiquidParity.device_or_skip()
	var shape := "nothing to skip"
	if not skip.is_empty():
		var keys := skip.keys()
		keys.sort()
		shape = "%s name `%s` pass %s begins %s windowed %s" % [str(keys), str(skip.get("name")), str(skip.get("pass")),
			str(str(skip.get("msg")).begins_with("SKIP")), str(str(skip.get("msg")).contains("run_integration_tests.gd"))]
	var expected := "nothing to skip" if exists else "[\"msg\", \"name\", \"pass\"] name `` pass false begins true windowed true"
	var ok := shape == expected
	var msg := "expected %s (this run %s make a local RenderingDevice); got %s" % [expected, "can" if exists else "cannot", shape]
	return H.result("parity_device_or_skip_result", ok, msg)


static func _test_integration_runner_counts_skips() -> Dictionary:
	## The integration runner's accounting (design 9 and 13; plan Task 17):
	## a result whose msg begins with SKIP is printed as SKIP and counted
	## as skipped, whatever its pass flag says, neither a pass nor a
	## failure; the summary line reads Total, Passed, Failed, Skipped; the
	## run fails when a test failed and only then. Five results: a pass, a
	## failure, the liquids gate's skip (pass false), the legacy test's
	## "SKIPPED" line with pass true (the silent pass the old runner
	## printed) and a pass whose msg names SKIP further on: the statuses
	## PASS, FAIL, SKIP, SKIP, PASS, the tally [5, 2, 1, 2] and the line
	## "Total: 5  Passed: 2  Failed: 1  Skipped: 2", exit code 1; without
	## the failure [4, 2, 0, 2] and exit code 0, and two skips alone [2, 0,
	## 0, 2], a run that fails nothing, exit code 0. Break: read pass
	## before the msg (the legacy line counts as a pass and the gate's as a
	## failure), count a skip as a pass or as a failure, match SKIP
	## anywhere in the msg, or exit 0 whatever failed.
	var passed := {"name": "a", "pass": true, "msg": "equal"}
	var failed := {"name": "b", "pass": false, "msg": "expected 1; got 2"}
	var gate := {"name": "c", "pass": false, "msg": "SKIP: no local RenderingDevice"}
	var legacy := {"name": "d", "pass": true, "msg": "SKIPPED — no GPU rendering device (headless mode)"}
	var late := {"name": "e", "pass": true, "msg": "passed where a headless run would SKIP"}
	var all: Array[Dictionary] = [passed, failed, gate, legacy, late]
	var clean: Array[Dictionary] = [passed, gate, legacy, late]
	var skips: Array[Dictionary] = [gate, legacy]
	var statuses := PackedStringArray()
	for r in all:
		statuses.append(RUNNER.status_of(r))
	var tally: Array[int] = RUNNER.tally_of(all)
	var clean_tally: Array[int] = RUNNER.tally_of(clean)
	var skip_tally: Array[int] = RUNNER.tally_of(skips)
	var line: String = RUNNER.summary_of(tally)
	var codes: Array[int] = [RUNNER.exit_code_of(tally), RUNNER.exit_code_of(clean_tally), RUNNER.exit_code_of(skip_tally)]
	var ok := (statuses == PackedStringArray(["PASS", "FAIL", "SKIP", "SKIP", "PASS"]) and tally == [5, 2, 1, 2]
		and clean_tally == [4, 2, 0, 2] and skip_tally == [2, 0, 0, 2] and line == "Total: 5  Passed: 2  Failed: 1  Skipped: 2"
		and codes == [1, 0, 0])
	var msg := "expected the statuses [PASS, FAIL, SKIP, SKIP, PASS], the tallies [total, passed, failed, skipped] = [5, 2, 1, 2], [4, 2, 0, 2] and [2, 0, 0, 2], the line `Total: 5  Passed: 2  Failed: 1  Skipped: 2` and the exit codes [1, 0, 0]; got %s, %s, %s, %s, `%s` and %s" % [
		str(statuses), str(tally), str(clean_tally), str(skip_tally), line, str(codes)]
	return H.result("integration_runner_counts_skips", ok, msg)


static func _integration_tests(dir_path: String) -> PackedStringArray:
	## The paths of every test_*.gd file under dir_path, its
	## subdirectories included, sorted.
	var paths := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return paths
	for file_name in dir.get_files():
		if file_name.begins_with("test_") and file_name.ends_with(".gd"):
			paths.append(dir_path + file_name)
	for sub in dir.get_directories():
		paths.append_array(_integration_tests(dir_path + sub + "/"))
	paths.sort()
	return paths


static func _test_integration_runner_lists_every_test() -> Dictionary:
	## The integration runner runs every integration test there is (ruling
	## R88 of the liquids plan's ledger, Task 17's fix round 1): "a runner
	## that leaves out a failing test reports a pass that is not one". Its
	## list, TEST_SCRIPTS, holds each test_*.gd file under
	## tests/integration, its subdirectories included, once, and names no
	## file that is not there; the legacy float scene's
	## test_rb_obstacle_mask.gd is among them, and
	## so is the liquids smoke test. A test added without its line, or a
	## line taken out to make a run pass, fails here, headless. Break:
	## take the legacy test out of the list, list a test twice, or add a
	## test file and leave it unlisted.
	var on_disk := _integration_tests(INTEGRATION_DIR)
	var listed := PackedStringArray(RUNNER.TEST_SCRIPTS)
	listed.sort()
	var ok := listed == on_disk and listed.has(LEGACY_TEST) and listed.has(SMOKE_TEST) and on_disk.size() >= 2
	var msg := "expected the runner's list to be the test_*.gd files under %s, each once, %s and %s among them; got the list %s and the files %s" % [
		INTEGRATION_DIR, LEGACY_TEST, SMOKE_TEST, str(listed), str(on_disk)]
	return H.result("integration_runner_lists_every_test", ok, msg)
