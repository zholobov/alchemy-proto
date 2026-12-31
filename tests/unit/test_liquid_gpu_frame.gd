class_name TestLiquidGpuFrame
extends RefCounted
## Unit tests for the GPU solver's frame, the parts that need no device
## (liquids design 2026-11-02, sections 4, 8, 9 and 13; exact S6, T8; plan
## Task 17; the frame is a class of its own, LiquidGpuFrame, since plan
## Task 21a): the one list of LiquidState's arrays that the frame's
## buffers and LiquidParity.compare are both built from, the buffers that
## are no state, the push constant block, the upload's refusals, the
## solver without a device, the parity harness proving itself on states it
## must tell apart, on a copy that must share nothing and on a twin's copy
## that must drive as its original does (as the static guards prove
## themselves on fixtures), the tests' error counter and the integration
## runner's SKIP accounting and its list. The shader loader's tests are
## test_liquid_shaders.gd and the dispatch plan's
## test_liquid_dispatch_plan.gd (both were here until Task 18's fix round
## 1, 2026-11-11). The round trip through a real device is
## tests/integration/liquids/test_liquid_gpu_smoke.gd, windowed. Every
## expected value is an integer or a string, compared by equality and
## derived by hand in its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const RUNNER := preload("res://tests/integration/run_integration_tests.gd")

const INTEGRATION_DIR := "res://tests/integration/"
const LEGACY_TEST := "res://tests/integration/test_rb_obstacle_mask.gd"
const SMOKE_TEST := "res://tests/integration/liquids/test_liquid_gpu_smoke.gd"


static func run_tests() -> Array:
	return [
		_test_buffer_rows_cover_state(),
		_test_lost_read_counts_follow_buffer_rows(),
		_test_non_state_rows_no_state(),
		_test_push_words_layout(),
		_test_upload_refusals(),
		_test_seal_tells_a_failed_read(),
		_test_nonce_never_repeats(),
		_test_frame_one_read_one_write(),
		_test_seal_in_no_hash_or_save(),
		_test_no_device_noop(),
		_test_error_counter_reads_under_lock(),
		_test_parity_pattern_state_distinct(),
		_test_parity_compare_first_difference(),
		_test_parity_copy_shares_nothing(),
		_test_parity_differing_names(),
		_test_parity_twin_copy_drives_alike(),
		_test_parity_counts_and_stale_fill(),
		_test_parity_device_or_skip_result(),
		_test_integration_runner_counts_skips(),
		_test_integration_runner_lists_every_test(),
		_test_integration_runner_checks_what_a_test_returns(),
		_test_integration_runner_checks_every_return(),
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
	## The rows of LiquidGpuFrame.buffer_rows as name -> words.
	var by_name := {}
	for row in rows:
		var array_name: String = row[0]
		var words: int = row[1]
		by_name[array_name] = words
	return by_name


static func _work_faults(work: PackedStringArray, int32_members: PackedStringArray, by_name: Dictionary) -> PackedStringArray:
	## The faults of a list of stage work arrays (LiquidState.STAGE_WORK;
	## ruling R406) against the names of the state's PackedInt32Array
	## members and the buffer rows by name: a name that is no such member,
	## and a name that is also a buffer row (it would be uploaded,
	## downloaded and compared, which a work array is not). Empty for a
	## right list.
	var faults := PackedStringArray()
	for array_name in work:
		if not int32_members.has(array_name):
			faults.append("%s: no PackedInt32Array of the state" % array_name)
		if by_name.has(array_name):
			faults.append("%s: also a buffer row" % array_name)
	return faults


static func _test_buffer_rows_cover_state() -> Dictionary:
	## The one list (plan Task 17): LiquidGpuFrame.buffer_rows names every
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
	## SHAPE (an int) or cell_count or capacity, which the shape gives (the
	## particle pool, LiquidState.capacity_of: ruling R108 of 2026-11-11);
	## no row names anything else, and no name is listed twice. One kind of
	## array is accounted for without a row (settling amendment 3's plan,
	## decision 1 and ruling R406): a stage's working memory, a
	## PackedInt32Array member named in LiquidState.STAGE_WORK
	## (settle_orders, the settle stage's order words). It is not state:
	## all zero whenever no stage is running, in no hash, no save, no
	## upload, no download and no parity compare, so it has no buffer row
	## and is not counted among the rows' arrays; the list is held to the
	## state both ways (_work_faults: each name a PackedInt32Array member of
	## the state, none a buffer row), and the check proves itself on three
	## lists made by hand, a right one, one naming no member and one
	## naming a row; and each name of STAGE_WORK is a row of
	## LiquidGpuFrame.non_state_rows of the words the state's array has
	## (ruling R406: the device holds the stage's working memory in a
	## buffer of its own, which no upload, download or compare touches;
	## settle_orders, 6 * 96 = 576 words, since amendment 3's Task F8).
	## The scalars buffer has
	## room for what it holds, the scalars, the spigot's keys and the lists'
	## length (4 + 8 + 1 = 13 words today) within its SCALAR_WORDS. No
	## count of arrays, scalars or keys is pinned, so a member added with
	## its line passes. Break: leave an array out of the list (it is named
	## as uncovered), list one the state has not (stale), size the u faces
	## by the cells (miscounted), size the particle buffer by the live
	## count, add a work array to the state without its name in STAGE_WORK
	## (uncovered), name there what the state does not hold, name a
	## buffer row there, or leave a work array's row out of non_state_rows
	## or size it otherwise (a work fault each).
	var s := LiquidState.new(3, 2, 2)
	var capacity := LiquidGpuFrame.capacity_of(3, 2)
	var rows := LiquidGpuFrame.buffer_rows(3, 2, 2, capacity)
	var by_name := _rows_by_name(rows)
	var uncovered := PackedStringArray()
	var int32_members := PackedStringArray()
	var arrays := 0
	for prop in s.get_property_list():
		var usage: int = prop["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var member: String = prop["name"]
		var member_type: int = prop["type"]
		var covered := false
		if member_type == TYPE_PACKED_INT32_ARRAY:
			int32_members.append(member)
			if LiquidState.STAGE_WORK.has(member):
				covered = true
			else:
				arrays += 1
				covered = by_name.has(member)
		elif member_type == TYPE_INT:
			covered = (LiquidGpuFrame.SCALARS.has(member) or LiquidGpuFrame.SHAPE.has(member) or member == "cell_count"
				or member == "capacity")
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
	for key in LiquidGpuFrame.SCALARS:
		if not s.get(key) is int:
			ints.append(key)
	for key in LiquidGpuFrame.SHAPE:
		if not s.get(key) is int:
			ints.append(key)
	var spigot_keys := PackedStringArray()
	for key: String in s.spigot.keys():
		spigot_keys.append(key)
	var sized: Array[int] = [capacity, int(by_name.get("particles", -1)), int(by_name.get("cell_particles", -1)),
		int(by_name.get("u", -1)), int(by_name.get("v", -1)), int(by_name.get("cell_start", -1)),
		int(by_name.get("cell_sub_amount", -1)), int(by_name.get("merge_amount", -1)), int(by_name.get("changed", -1)),
		int(by_name.get("substance_density", -1)),
		LiquidGpuFrame.used_words("particles", 1536, 5, 7), LiquidGpuFrame.used_words("cell_particles", 96, 5, 7),
		LiquidGpuFrame.used_words("p", 6, 5, 7)]
	var expected_sized: Array[int] = [96, 1536, 96, 8, 9, 7, 12, 36, 2, 2, 80, 7, 6]
	var scalar_words := LiquidGpuFrame.SCALARS.size() + LiquidGpuFrame.SPIGOT_KEYS.size() + 1
	var work_faults := _work_faults(LiquidState.STAGE_WORK, int32_members, by_name)
	# Ruling R406's clause (amendment 3's Task F8): every stage work array is a buffer that is no state, of the state's own words.
	var non_state := _rows_by_name(LiquidGpuFrame.non_state_rows(3, 2))
	for array_name in LiquidState.STAGE_WORK:
		var held: Variant = s.get(array_name)
		var words := (held as PackedInt32Array).size() if held is PackedInt32Array else -1
		if int(non_state.get(array_name, -1)) != words:
			work_faults.append("%s: no row of non_state_rows of its %d words (%s)" % [array_name, words, str(non_state.get(array_name, "none"))])
	var made_members := PackedStringArray(["a", "b"])
	var made_rows := {"b": 1}
	var proof: Array = [
		Array(_work_faults(PackedStringArray(["a"]), made_members, made_rows)),
		Array(_work_faults(PackedStringArray(["c"]), made_members, made_rows)),
		Array(_work_faults(PackedStringArray(["b"]), made_members, made_rows)),
	]
	var proof_expected: Array = [[], ["c: no PackedInt32Array of the state"], ["b: also a buffer row"]]
	var ok := (uncovered.is_empty() and stale.is_empty() and miscounted.is_empty() and ints.is_empty()
		and work_faults.is_empty() and proof == proof_expected
		and rows.size() == arrays and by_name.size() == arrays and arrays > 0
		and spigot_keys == LiquidGpuFrame.SPIGOT_KEYS and not spigot_keys.is_empty() and sized == expected_sized
		and scalar_words <= LiquidGpuFrame.SCALAR_WORDS)
	var msg := "expected every member of LiquidState mirrored or named as stage work (no uncovered member, no stale row, no miscounted row, no listed scalar that is not an int, no fault of the stage work list %s, whose check on [a right list, one naming no member, one naming a row] gives %s), one row per array that is no stage work with no name twice, the spigot's keys %s in order, [capacity, particles, cell_particles, u, v, cell_start, cell_sub_amount, merge_amount, changed, substance_density, the used words of particles, cell_particles and p for 5 live and 7 listed] = %s and the scalar words within the buffer's %d; got uncovered %s, stale %s, miscounted %s, not ints %s, work faults %s, the check's %s, %d rows and %d names for %d arrays, keys %s, %s, %d scalar words" % [
		str(LiquidState.STAGE_WORK), str(proof_expected), str(LiquidGpuFrame.SPIGOT_KEYS), str(expected_sized), LiquidGpuFrame.SCALAR_WORDS,
		str(uncovered), str(stale), str(miscounted), str(ints), str(work_faults), str(proof),
		rows.size(), by_name.size(), arrays, str(spigot_keys), str(sized), scalar_words]
	return H.result("gpu_buffer_rows_cover_state", ok, msg)


static func _rows_holding_a_word(s: LiquidState) -> int:
	## The rows of LiquidGpuFrame.buffer_rows that hold a word on s
	## (LiquidGpuFrame.used_words above 0): the arrays a download of s
	## reads.
	var held := 0
	for row in LiquidGpuFrame.buffer_rows(s.width, s.height, s.sub_cap, LiquidGpuFrame.capacity_of(s.width, s.height)):
		var array_name: String = row[0]
		var words: int = row[1]
		if LiquidGpuFrame.used_words(array_name, words, s.live, s.cell_particles.size()) > 0:
			held += 1
	return held


static func _test_lost_read_counts_follow_buffer_rows() -> Dictionary:
	## The windowed test_liquid_lost_read.gd counts the reads of a
	## download and of the slow road in two constants, and every figure of
	## its clauses 8, 9, 15, 16 and 17 is formed from them. An array added
	## to LiquidState is a row of LiquidGpuFrame.buffer_rows and one read
	## more: at the settling plan's Task 14 (commit 4aee27a) five were
	## added (cell_sub_condensed, rest_liquid, cell_slab_amount, p_air,
	## slab_order), the constants still counted 49 and 48, and no headless
	## test showed it; the windowed runner, unequal for other reasons,
	## listed those lines past its eighth (ruling R304 of the settling
	## plan's Task 17). This holds the two constants to the list on the
	## clauses' own states: TestLiquidLostRead.DOWNLOAD_READS is the
	## driver's words, the scalars and one read per row that holds a word
	## on the pool with its lists built (TestLiquidLostRead.pool(), then
	## LiqCellLists.run), and TestLiquidLostRead.SLOW_READS is the
	## readback buffer's own read, the driver's words, the scalars and one
	## per row that holds a word on the slow road's state
	## (LiquidReadbackStates.escaped_past_the_room()). Expected: both
	## equal. Break: add an array to LiquidState without recounting the
	## two constants.
	var pool := TestLiquidLostRead.pool()
	LiqCellLists.run(pool)
	var download := 1 + 1 + _rows_holding_a_word(pool)
	var slow := 1 + 1 + 1 + _rows_holding_a_word(LiquidReadbackStates.escaped_past_the_room())
	var got: Array[int] = [TestLiquidLostRead.DOWNLOAD_READS, TestLiquidLostRead.SLOW_READS]
	var expected: Array[int] = [download, slow]
	var ok := got == expected
	var msg := "expected [DOWNLOAD_READS, SLOW_READS] of tests/integration/liquids/test_liquid_lost_read.gd = %s, as LiquidGpuFrame.buffer_rows gives them on the clauses' states (%d rows); got %s: recount the two constants there" % [
		str(expected), LiquidGpuFrame.buffer_rows(4, 4, pool.sub_cap, LiquidGpuFrame.capacity_of(4, 4)).size(), str(got)]
	return H.result("lost_read_counts_follow_buffer_rows", ok, msg)


static func _test_non_state_rows_no_state() -> Dictionary:
	## The frame's buffers that are no state (plan Tasks 19 to 21b; exact
	## S5: sized once; one list since Task 21a's cut):
	## LiquidGpuFrame.non_state_rows names the buffers that no LiquidState
	## array stands for: u_src and v_src, the copies of the two lattices
	## stage 11 takes before it writes a face (the twin's local duplicates
	## in LiqViscosity.run), driver, the substep driver's words, readback,
	## the buffer the boundary's readback is packed into (plan Task 21a),
	## settle_orders, the flat settle law's order words
	## (amendment 3's Task F8: six words a particle slot, the words of the
	## stage work array LiquidState.settle_orders; the first law's scratch,
	## settle_work, left with its stage at Task F9), and the five of the
	## boundary's apply (plan Task 21b;
	## LiquidApplyLayout.rows, whose sizes apply_layout_places derives),
	## and the liquid layer's two (plan Task 23b): layer_merge, the
	## readback-shaped buffer the layer's own merge packs its slots into
	## (the readback's size), and layer, a word a cell.
	## For a 3x2 grid: u_src (3 + 1) * 2 = 8 words, a word per u face, and
	## v_src 3 * (2 + 1) = 9, a word per v face, the sizes of the state's u
	## and v; driver the driver's 8 words (LiquidSubstepDriver.WORDS)
	## whatever the grid; readback 508, the layout's words for six cells
	## with two more for the rows (LiquidReadbackLayout.buffer_words:
	## readback_layout_places derives it); with 6 cells and 96 slots
	## (capacity_of), settle_orders 6 * 96 = 576; and edits 4 + 3 * 6 + 5 *
	## 24 = 142, spawns 4 + 6 * 96 = 580, compaction 4 + 2 blocks = 6,
	## moved 96 * 16 = 1536 and splits 4 + 6 = 10; layer_merge 508 and
	## layer 6. They are no state: no
	## member of LiquidState has any of the names but a stage work array
	## (LiquidState.STAGE_WORK: settle_orders, which is no state either),
	## none is a row of
	## buffer_rows (so no state going up or coming back carries
	## them and nothing compares them) and none is the scalars' buffer's
	## name; no name is listed twice. Break: size a copy by the cells (the
	## last column of u faces has no word), name one after an array of the
	## state (the upload would take it for that array's buffer), keep the
	## first law's scratch (no stage declares it since Task F9), or leave
	## the driver's buffer out of the list (the frame would make no buffer
	## for the words every stage reads first).
	var s := LiquidState.new(3, 2, 2)
	var rows := LiquidGpuFrame.non_state_rows(3, 2)
	var by_name := _rows_by_name(rows)
	var state_rows := _rows_by_name(LiquidGpuFrame.buffer_rows(3, 2, 2, LiquidGpuFrame.capacity_of(3, 2)))
	var clash := PackedStringArray()
	for other_name: String in by_name:
		var work := LiquidState.STAGE_WORK.has(other_name)
		if state_rows.has(other_name) or (s.get(other_name) != null and not work) or other_name == LiquidGpuFrame.SCALARS_BUFFER:
			clash.append(other_name)
	var ok := (by_name == {"u_src": 8, "v_src": 9, "driver": 8, "readback": 508, "edits": 142, "spawns": 580, "compaction": 6, "moved": 1536,
		"splits": 10, "settle_orders": 576, "layer_merge": 508, "layer": 6} and rows.size() == 12 and clash.is_empty()
		and LiquidGpuFrame.LAYER_MERGE == "layer_merge" and LiquidGpuFrame.LAYER == "layer"
		and LiquidGpuFrame.capacity_of(3, 2) == 96
		and s.u.size() == 8 and s.v.size() == 9 and LiquidGpuFrame.DRIVER == "driver" and LiquidSubstepDriver.WORDS == 8
		and LiquidGpuFrame.READBACK == "readback" and LiquidReadbackLayout.buffer_words(3, 2) == 508)
	# Twelve rows: the nine the boundary's plan Tasks left (u_src, v_src, driver, readback and the apply's five), settle_orders and the layer's two.
	var msg := "expected the rows {u_src: 8, v_src: 9, driver: 8, readback: 508, edits: 142, spawns: 580, compaction: 6, moved: 1536, splits: 10, settle_orders: 576, layer_merge: 508, layer: 6} of a 3x2 grid (twelve rows: the nine of the boundary's tasks, settle_orders and the layer's two), the sizes of its u (8) and v (9), the driver's 8 words and the readback buffer's 508, no name twice and none a member of the state but a stage work array, a row of buffer_rows or the scalars' buffer; got %s in %d rows, u %d and v %d, clashing %s" % [
		str(by_name), rows.size(), s.u.size(), s.v.size(), str(clash)]
	return H.result("gpu_non_state_rows_no_state", ok, msg)


static func _test_push_words_layout() -> Dictionary:
	## The push constant block (design 13: the builder's; plan Tasks 17 and
	## 20): the constants every stage reads as 32 int32 words in a fixed
	## order, the order of the GLSL block in LiquidGpuSolver's header: the
	## shape (width, height, sub_cap, capacity), the run seed as its low and
	## high words (FixedMath.hash32 folds 64-bit words, a GLSL word holds 32),
	## the substep's laws (SUBSTEPS_PER_TICK, VEL_CAP_Q, GRAVITY_SUBSTEP_Q,
	## WEIGHT_SHIFT, INV_RHO_SHIFT, FLUID_FILL_Q, a reserved word,
	## P_SETTLE_Q, VISC_RATE_DEN, FLIP_NUM, FLIP_DEN, REST_SPEED_Q and the
	## cell world's LIQ_MIN_Q), the spigot's (SPAWN_AMOUNT_Q, SPIGOT_SPREAD_Q
	## and the cell world's T_AMBIENT_Q), the boundary's (MERGE_SLOTS,
	## MERGE_ABOVE, SPLIT_BELOW, SPLIT_OFFSET_Q) and the six words a dispatch
	## sets in its own copy (plan Task 20: the part of a stage file, whether
	## the substep may be slept through, the particle slots its dispatches
	## cover, the substep's index, and the tick's low and high words), 0 in
	## the solver's block: 32 words, 128 bytes, a multiple of 16 and the 128
	## bytes every Vulkan device grants a push constant block, so the block is
	## full. Word 12, `reserved_12`, is 0: it held the density correction's
	## stiffness until the settling plan's Task 16 took the correction out of
	## the device's stage 7, its last reader, and keeps its place so that no
	## other word moves. The values are LiquidConstants' own (test_liquid_constants.gd
	## pins each), so a re-pinned constant reaches the block with no edit
	## here; this test pins the order, and the words a dispatch sets by the
	## solver's constants: PUSH_PART_WORD 26, PUSH_SKIP_WORD 27,
	## PUSH_LIVE_WORD 28, PUSH_SUBSTEP_WORD 29, PUSH_TICK_LO_WORD 30 and
	## PUSH_TICK_HI_WORD 31, the places of the fields part, skip_enabled,
	## live, substep, tick_lo and tick_hi in PUSH_FIELDS. For a 3x2 grid of 9
	## ids, capacity 96, and the seed 2^32 + 2 the first six words are 3, 2,
	## 9, 96, 2, 1; the seed -2 (all ones but the lowest bit) gives the words
	## -2 and -1, and 2^31 the pattern of 2^31 in a signed word, -2147483648,
	## over 0. Break: swap two constants, drop a word (31 words, 124 bytes,
	## not a multiple of 16), pass the seed's low word twice, set the
	## substep's index where the stages read the slots covered, or put a
	## constant back in word 12.
	var words := LiquidGpuFrame.push_words(3, 2, 9, 96, (1 << 32) + 2)
	var expected := PackedInt32Array([3, 2, 9, 96, 2, 1,
		LiquidConstants.SUBSTEPS_PER_TICK, LiquidConstants.VEL_CAP_Q, LiquidConstants.GRAVITY_SUBSTEP_Q,
		LiquidConstants.WEIGHT_SHIFT, LiquidConstants.INV_RHO_SHIFT, LiquidConstants.FLUID_FILL_Q,
		0, LiquidConstants.P_SETTLE_Q, LiquidConstants.VISC_RATE_DEN,
		LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.REST_SPEED_Q, CellWorld.LIQ_MIN_Q,
		LiquidConstants.SPAWN_AMOUNT_Q, LiquidConstants.SPIGOT_SPREAD_Q, CellWorld.T_AMBIENT_Q,
		LiquidConstants.MERGE_SLOTS, LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, LiquidConstants.SPLIT_OFFSET_Q,
		0, 0, 0, 0, 0, 0])
	var negative := LiquidGpuFrame.push_words(3, 2, 9, 96, -2)
	var high_bit := LiquidGpuFrame.push_words(3, 2, 9, 96, 1 << 31)
	var seeds: Array[int] = []
	if negative.size() == 32 and high_bit.size() == 32:
		seeds = [negative[4], negative[5], high_bit[4], high_bit[5]]
	var bytes := words.to_byte_array().size()
	var fields := LiquidGpuFrame.PUSH_FIELDS
	var set_by_a_dispatch: Array[int] = [fields.find("part"), fields.find("skip_enabled"), fields.find("live"), fields.find("substep"),
		fields.find("tick_lo"), fields.find("tick_hi")]
	var set_words: Array[int] = [LiquidGpuFrame.PUSH_PART_WORD, LiquidGpuFrame.PUSH_SKIP_WORD, LiquidGpuFrame.PUSH_LIVE_WORD,
		LiquidGpuFrame.PUSH_SUBSTEP_WORD, LiquidGpuFrame.PUSH_TICK_LO_WORD, LiquidGpuFrame.PUSH_TICK_HI_WORD]
	var ok := (words == expected and words.size() == 32 and bytes == 128 and bytes % 16 == 0 and bytes <= 128 and seeds == [-2, -1, -2147483648, 0]
		and set_by_a_dispatch == [26, 27, 28, 29, 30, 31] and set_words == set_by_a_dispatch and fields.size() == 32
		and fields[12] == "reserved_12")
	var msg := "expected the 32 words %s (128 bytes, a multiple of 16, at most 128), the seed words of -2 and 2^31 = [-2, -1, -2147483648, 0], the fields part, skip_enabled, live, substep, tick_lo and tick_hi at the words 26 to 31, the solver's six constants, and word 12 named reserved_12; got %d words %s (%d bytes), seed words %s, the fields at %s, the constants %s and word 12 named %s" % [
		str(expected), words.size(), str(words), bytes, str(seeds), str(set_by_a_dispatch), str(set_words), fields[12] if fields.size() > 12 else "(none)"]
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


static func _words_as_bytes(words: Array[int]) -> PackedByteArray:
	## The words as the bytes a read hands them.
	return PackedInt32Array(words).to_byte_array()


static func _test_seal_tells_a_failed_read() -> Dictionary:
	## The frame's check of a read, before a byte of it is believed (ruling
	## R140 of 2026-11-12; LiquidGpuFrame's header, the seal):
	## seal_fault(bytes, words, at, wanted) is "" exactly when the bytes
	## are `words` words and their word `at` is the word chosen for this
	## read. What the stall probe put on record of a device that fails a
	## wait (tests/perf/liquids/REPORT.md), and what the check says of
	## each, for a read of five words whose fifth is the seal's, chosen 41:
	##   1. the device's answer, [7, 8, 9, 10, 41]: "";
	##   2. zeros at the full size, a read the device did not complete (on
	##      Metal, behind a wait given up after a second): "brought 0 in
	##      its word 4 where 41 was chosen for this read (zeros: the
	##      device did not complete the read)";
	##   3. the words of the read before, [7, 8, 9, 10, 40], at the full
	##      size (on Vulkan, a read whose commands the driver refused; and
	##      a readback buffer its build did not reach): "brought 40 in its
	##      word 4 where 41 was chosen for this read (the word of an
	##      earlier read or build: the device did not do this one)";
	##   4. a wrong size, four words, six words (the sixth beside a right
	##      seal) and none: "returned 4 words", "returned 6 words",
	##      "returned 0 words";
	##   5. the chosen word in another place than the seal's, [41, 8, 9,
	##      10, 0]: a fault (zeros, by the seal's word);
	##   6. a negative word found, [7, 8, 9, 10, -1]: named as it is.
	## And the readback's, whose seal is a word of its header: twelve
	## words with 77 in the word 9 (LiquidReadbackLayout.RB_NONCE) answer a
	## build told 77, and not one told 78. Three rows more (the safety
	## item's part 2, fix round 1; the tests review's Minor 7 and its item
	## 2):
	##   7. a read of one word, the seal's alone (a proof's read: _fetch
	##      with seal_alone), chosen 399_268_537: [399_268_537] is the
	##      device's answer, [0] is zeros "in its word 0", and no word at
	##      all "returned 0 words";
	##   8. the seal as the first word of what is read, [41, 8, 9]: "" for
	##      41 at the word 0, and a fault for 41 at the word 2, where 9
	##      stands;
	##   9. the word found a small count, the word chosen a spread word
	##      (ruling R154 (4): the word is no small count, so a data word
	##      that stood at the seal's place answers no read by being one):
	##      [7, 8, 9, 10, 3] against 1_573_301_349: "brought 3 in its word
	##      4 where 1573301349 was chosen for this read (the word of an
	##      earlier read or build: the device did not do this one)".
	## Break: check the size alone (2 and 3 pass: the liquid is gone, as
	## before the ruling), take any word but 0 for an answer (3 passes),
	## or read the seal from the first word.
	var right: Array[int] = [7, 8, 9, 10, 41]
	var zeros: Array[int] = [0, 0, 0, 0, 0]
	var stale: Array[int] = [7, 8, 9, 10, 40]
	var short: Array[int] = [7, 8, 9, 41]
	var long: Array[int] = [7, 8, 9, 10, 41, 0]
	var elsewhere: Array[int] = [41, 8, 9, 10, 0]
	var negative: Array[int] = [7, 8, 9, 10, -1]
	var header: Array[int] = [5, 1, 4, 0, 0, 0, 0, 0, 1, 77, 0, 0]
	var alone: Array[int] = [399_268_537]
	var alone_zero: Array[int] = [0]
	var front: Array[int] = [41, 8, 9]
	var count: Array[int] = [7, 8, 9, 10, 3]
	var got := PackedStringArray([
		LiquidGpuFrame.seal_fault(_words_as_bytes(right), 5, 4, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(zeros), 5, 4, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(stale), 5, 4, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(short), 5, 4, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(long), 5, 4, 41),
		LiquidGpuFrame.seal_fault(PackedByteArray(), 5, 4, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(elsewhere), 5, 4, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(negative), 5, 4, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(header), 12, LiquidReadbackLayout.RB_NONCE, 77),
		LiquidGpuFrame.seal_fault(_words_as_bytes(header), 12, LiquidReadbackLayout.RB_NONCE, 78),
		LiquidGpuFrame.seal_fault(_words_as_bytes(alone), 1, 0, 399_268_537),
		LiquidGpuFrame.seal_fault(_words_as_bytes(alone_zero), 1, 0, 399_268_537),
		LiquidGpuFrame.seal_fault(PackedByteArray(), 1, 0, 399_268_537),
		LiquidGpuFrame.seal_fault(_words_as_bytes(front), 3, 0, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(front), 3, 2, 41),
		LiquidGpuFrame.seal_fault(_words_as_bytes(count), 5, 4, 1_573_301_349),
	])
	var did_not_complete := "brought 0 in its word 4 where 41 was chosen for this read (zeros: the device did not complete the read)"
	var expected := PackedStringArray([
		"",
		did_not_complete,
		"brought 40 in its word 4 where 41 was chosen for this read (the word of an earlier read or build: the device did not do this one)",
		"returned 4 words",
		"returned 6 words",
		"returned 0 words",
		did_not_complete,
		"brought -1 in its word 4 where 41 was chosen for this read (the word of an earlier read or build: the device did not do this one)",
		"",
		"brought 77 in its word 9 where 78 was chosen for this read (the word of an earlier read or build: the device did not do this one)",
		"",
		"brought 0 in its word 0 where 399268537 was chosen for this read (zeros: the device did not complete the read)",
		"returned 0 words",
		"",
		"brought 9 in its word 2 where 41 was chosen for this read (the word of an earlier read or build: the device did not do this one)",
		"brought 3 in its word 4 where 1573301349 was chosen for this read (the word of an earlier read or build: the device did not do this one)",
	])
	var wrong := PackedStringArray()
	for k in range(expected.size()):
		if got[k] != expected[k]:
			wrong.append("row %d: `%s`, not `%s`" % [k, got[k], expected[k]])
	var ok := wrong.is_empty() and LiquidReadbackLayout.RB_NONCE == 9
	var msg := "expected seal_fault of the sixteen reads as derived (the device's answer and the readback's \"\", zeros, the read before's words, three wrong sizes, the word in another place, a negative word, a build told another word; a read of the seal's word alone answered, as zeros and with no word; the seal as the first word and not; a small count found where a spread word was chosen) with the readback's seal in its header's word 9; got %d wrong: %s" % [
		wrong.size(), "; ".join(wrong)]
	return H.result("gpu_seal_tells_a_failed_read", ok, msg)


static func _test_nonce_never_repeats() -> Dictionary:
	## The word chosen for a read (LiquidGpuFrame.nonce_after; rulings
	## R140 and R154 (4) of 2026-11-15): the step of the minimal standard
	## generator, w * 48_271 modulo the prime 2^31 - 1 = 2_147_483_647, for
	## a word of 1 to 2^31 - 2. The modulus is prime and 48_271 a primitive
	## root of it, so the answer is never 0, what a read the device did not
	## complete brings, never the word before it, what the words of the
	## read before bring, and no word comes twice before every word of the
	## range has come; and the words are spread over the range, where a
	## count is small (until the ruling the word was a counter: 1, 2, 3,
	## the size of a live count or a flag). By hand:
	##   1 gives 48_271; 2 gives 96_542; 3 gives 144_813;
	##   41 gives 41 * 48_271 = 1_979_111; 1000 gives 48_271_000;
	##   2^31 - 2 is -1 modulo the prime, so it gives the prime less
	##   48_271, 2_147_483_647 - 48_271 = 2_147_435_376;
	##   the ten-thousandth word from 1 is 399_268_537, the generator's
	##   published check value, walked here step by step, and the next,
	##   399_268_537 * 48_271 = 19_273_091_549_527 less 8974 times the
	##   prime (19_271_518_248_178), is 1_573_301_349;
	##   the largest product, (2^31 - 2) * 48_271 =
	##   103_661_183_076_066, is under 2^47 = 140_737_488_355_328, so no
	##   step leaves a signed 64-bit word.
	## A word outside the range, 0 (before the first read), -5, the prime
	## itself and 2^31, gives the row's first word, NONCE_FIRST =
	## 399_268_537: no small count either. Over the walk of ten thousand
	## no word is 0, 2^31 - 1 or the one before it, and every one fits a
	## signed word: a push block's word carries it to the stage that
	## stamps it (PUSH_NONCE_WORD, the substep's word, 29, the block being
	## full; in the stamp of a plain read the slots' word, 28, carries the
	## place, PUSH_SEAL_AT_WORD). Break: let the word wrap to 0 (a read of
	## zeros answers it), hand out a constant (the words of the read
	## before answer every read), or count up from 1 (a live count of 3
	## answers the third read).
	var asked: Array[int] = [1, 2, 3, 41, 1000, (1 << 31) - 2, 399_268_537, 0, -5, (1 << 31) - 1, 1 << 31]
	var got: Array[int] = []
	for word in asked:
		got.append(LiquidGpuFrame.nonce_after(word))
	var expected: Array[int] = [48_271, 96_542, 144_813, 1_979_111, 48_271_000, 2_147_435_376, 1_573_301_349,
		399_268_537, 399_268_537, 399_268_537, 399_268_537]
	var sound := true
	var walked := 1
	for _n in range(10_000):
		var next := LiquidGpuFrame.nonce_after(walked)
		if next == 0 or next == walked or next < 1 or next > (1 << 31) - 2 or not LiquidState.fits_word(next):
			sound = false
		walked = next
	var largest := ((1 << 31) - 2) * LiquidGpuFrame.NONCE_STEP
	var ok := (got == expected and sound and walked == 399_268_537 and largest == 103_661_183_076_066 and largest < (1 << 47)
		and [LiquidGpuFrame.NONCE_STEP, LiquidGpuFrame.NONCE_MODULUS, LiquidGpuFrame.NONCE_FIRST] == [48_271, 2_147_483_647, 399_268_537]
		and LiquidGpuFrame.PUSH_NONCE_WORD == 29 and LiquidGpuFrame.PUSH_NONCE_WORD == LiquidGpuFrame.PUSH_SUBSTEP_WORD
		and LiquidGpuFrame.PUSH_FIELDS[LiquidGpuFrame.PUSH_NONCE_WORD] == "substep"
		and LiquidGpuFrame.PUSH_SEAL_AT_WORD == 28 and LiquidGpuFrame.PUSH_FIELDS[LiquidGpuFrame.PUSH_SEAL_AT_WORD] == "live")
	var msg := "expected nonce_after of %s = %s, the ten-thousandth word from 1 = 399268537 with no word of the walk 0, its own argument or outside 1 to 2^31 - 2, the largest product 103661183076066 under 2^47, the step, the modulus and the first word [48271, 2147483647, 399268537], the word carried in the push block's word 29, the substep's, and the seal's place in its word 28, the slots'; got %s, the walk's last %d, sound %s, the product %d, [%d, %d, %d], words %d and %d" % [
		str(asked), str(expected), str(got), walked, str(sound), largest, LiquidGpuFrame.NONCE_STEP, LiquidGpuFrame.NONCE_MODULUS,
		LiquidGpuFrame.NONCE_FIRST, LiquidGpuFrame.PUSH_NONCE_WORD, LiquidGpuFrame.PUSH_SEAL_AT_WORD]
	return H.result("gpu_nonce_never_repeats", ok, msg)


static func _test_seal_in_no_hash_or_save() -> Dictionary:
	## Liquids design 8 as amended: "No seal's word is in a state, a hash
	## or a save". The state: read_state reads each row's used_words, at
	## most the row's words (gpu_buffer_rows_cover_state pins used_words),
	## and the seal stands one word past them, so no array of a state
	## downloaded holds it. The hash and the save of the GPU solver are the
	## twin's own code over that state: read here on the text of
	## src/liquids/liquid_gpu_solver.gd with the static guards' scanner,
	## which matches a pattern on one line at a time (so `$` is the line's
	## end). The two bodies as they stand, counted by hand:
	##   - names of the seal (RB_NONCE, nonce, seal, _stamp) in the code of
	##     state_hash: 0; of save: 0;
	##   - state_hash's last line, whole: `return _twin_over(s).state_hash()`
	##     with nothing after it: 1;
	##   - save's `_twin_over(s).save()`: 1;
	##   - save's lines that write `data[...] =` (strings kept): 2, and of
	##     them each whole: `data["tick"] = _tick`: 1, and
	##     `data["spawns_taken"] = LiquidReadbackLayout.taken_of(head[
	##     LiquidReadbackLayout.RB_SPAWNS_TAKEN])`: 1;
	##   - save's lines that name `data` at all: its `var`, the two writes
	##     and the `return`: 4;
	##   - save's lines that name `head`: its `var`, the `is_empty` test
	##     and the `taken_of` line: 3.
	## So [0, 0, 1, 1, 2, 1, 1, 4, 3]. Breaks: the seal's word added to the
	## save as a key (keys 3), mixed into the hash's return (`^ <word>`:
	## the return's line 0), into a key's value (`_tick ^ head[0]`: the
	## tick's line 0, head 4), or merged in by another call (`data.merge`:
	## data 5).
	var text := FileAccess.get_file_as_string("res://src/liquids/liquid_gpu_solver.gd")
	var hash_body := L.body_of(text, "func state_hash(")
	var save_body := L.body_of(text, "func save(")
	var seal: PackedStringArray = ["\\bRB_NONCE\\b", "\\b_?nonce\\w*", "\\b_?seal\\w*", "\\b_stamp\\b"]
	var counts: Array[int] = [
		TestStaticGuards.findings(hash_body, seal, "state_hash").size(),
		TestStaticGuards.findings(save_body, seal, "save").size(),
		TestStaticGuards.findings(hash_body, ["^\\s*return _twin_over\\(s\\)\\.state_hash\\(\\)\\s*$"], "state_hash").size(),
		TestStaticGuards.findings(save_body, ["\\b_twin_over\\(s\\)\\.save\\(\\)"], "save").size(),
		TestStaticGuards.text_findings(save_body, ["\\bdata\\[[^\\]]*\\]\\s*="], "save").size(),
		TestStaticGuards.text_findings(save_body, ["^\\s*data\\[\"tick\"\\] = _tick\\s*$"], "save").size(),
		TestStaticGuards.text_findings(save_body,
			["^\\s*data\\[\"spawns_taken\"\\] = LiquidReadbackLayout\\.taken_of\\(head\\[LiquidReadbackLayout\\.RB_SPAWNS_TAKEN\\]\\)\\s*$"],
			"save").size(),
		TestStaticGuards.findings(save_body, ["\\bdata\\b"], "save").size(),
		TestStaticGuards.findings(save_body, ["\\bhead\\b"], "save").size(),
	]
	var want: Array[int] = [0, 0, 1, 1, 2, 1, 1, 4, 3]
	var ok := counts == want and not hash_body.is_empty() and not save_body.is_empty()
	var msg := ("expected [seal names in state_hash, in save, the twin's hash returned whole, the twin's save taken, keys written, "
		+ "\"tick\" whole, \"spawns_taken\" whole, lines naming data, lines naming head] = %s; got %s") % [str(want), str(counts)]
	return H.result("gpu_seal_in_no_hash_or_save", ok, msg)


static func _test_frame_one_read_one_write() -> Dictionary:
	## A read stages nothing, and every write passes one door (ruling R154
	## (1) and (2) of 2026-11-15; LiquidGpuFrame's header). Until the
	## ruling the frame wrote the word of a plain read by the device's
	## buffer_update, and a write is staged: behind a wait that gave up it
	## lay on the bytes of a write the device had yet to take (the record:
	## tests/perf/liquids/REPORT.md, the stall probe's part 4). What the
	## device shows of it is the probe's and the windowed test's
	## (test_liquid_lost_read.gd); no run can hold that no line writes, so
	## the lines are read, on the frame's own text:
	##   - the device's read, buffer_get_data, stands in one line of code,
	##     in _fetch, and its write, buffer_update, in one, in _stage;
	##   - _stage is called from two lines, write's and write_over's, one
	##     each; write asks the proof first (its body holds `if not
	##     proved(writer):` above the call), and write_over does not;
	##   - no function on a read's road holds a write of any spelling:
	##     read, read_bytes, read_state, _fetch, _word_for, _stamp, _prove,
	##     proved, waits_on and settle name neither _stage nor write,
	##     write_over, write_state, write_state_over, _put_state nor
	##     buffer_update;
	##   - _word_for records the stamp (one call of _stamp);
	##   - and no other file of src/liquids, its directories or src/cells
	##     names buffer_update or buffer_get_data at all.
	## And the bound from which a wait is in doubt, DOUBT_USEC, is
	## 500_000 microseconds: half the second the driver on record takes to
	## give a wait up (REPORT.md, "A device that fails a wait": 1000 to
	## 1002 ms in every line), so that such a wait is seen with half its
	## length to spare and a frame's own waits, milliseconds, are not.
	## Break: write the read's word by the device again, in _word_for or
	## by a second door.
	var text := FileAccess.get_file_as_string("res://src/liquids/liquid_gpu_frame.gd")
	var read_call: PackedStringArray = ["\\bbuffer_get_data\\("]
	var write_call: PackedStringArray = ["\\bbuffer_update\\("]
	var stage_call: PackedStringArray = ["^\\t+_stage\\("]
	var any_write: PackedStringArray = ["\\b_stage\\(", "\\bwrite\\(", "\\bwrite_over\\(", "\\bwrite_state\\(", "\\bwrite_state_over\\(",
		"\\b_put_state\\(", "\\bbuffer_update\\("]
	var lines: Array[int] = [
		TestStaticGuards.findings(text, read_call, "frame").size(),
		TestStaticGuards.findings(L.body_of(text, "func _fetch("), read_call, "_fetch").size(),
		TestStaticGuards.findings(text, write_call, "frame").size(),
		TestStaticGuards.findings(L.body_of(text, "func _stage("), write_call, "_stage").size(),
		TestStaticGuards.findings(text, stage_call, "frame").size(),
		TestStaticGuards.findings(L.body_of(text, "func write("), stage_call, "write").size(),
		TestStaticGuards.findings(L.body_of(text, "func write_over("), stage_call, "write_over").size(),
		TestStaticGuards.findings(L.body_of(text, "func write("), PackedStringArray(["^\\tif not proved\\(writer\\):$"]), "write").size(),
		TestStaticGuards.findings(L.body_of(text, "func write_over("), PackedStringArray(["\\bproved\\(", "\\b_prove\\("]), "write_over").size(),
		TestStaticGuards.findings(L.body_of(text, "func _word_for("), PackedStringArray(["^\\t_stamp\\(buffer_name, at, _nonce\\)$"]), "_word_for").size(),
	]
	var on_a_read := PackedStringArray()
	for head: String in ["func read(", "func read_bytes(", "func read_state(", "func _fetch(", "func _word_for(", "func _stamp(", "func _prove(",
			"func proved(", "func waits_on(", "func settle("]:
		var body := L.body_of(text, head)
		if body.is_empty():
			on_a_read.append("%s: no such function" % head)
		on_a_read.append_array(TestStaticGuards.findings(body, any_write, head))
	var elsewhere := PackedStringArray()
	var both := PackedStringArray(["\\bbuffer_update\\b", "\\bbuffer_get_data\\b"])
	var dirs := TestStaticGuards.dirs_under(TestStaticGuards.SEAM_DIR)
	dirs.append("res://src/cells/")
	for dir_path in dirs:
		var skip := PackedStringArray([TestStaticGuards.SEAM_FRAME_FILE]) if dir_path == TestStaticGuards.SEAM_DIR else PackedStringArray()
		var found: PackedStringArray = TestStaticGuards.scan_dir(dir_path, "", skip, both, dir_path.trim_prefix("res://src/"))["found"]
		elsewhere.append_array(found)
	var ok := (lines == [1, 1, 1, 1, 2, 1, 1, 1, 0, 1] and on_a_read.is_empty() and elsewhere.is_empty() and dirs.size() >= 3
		and LiquidGpuFrame.DOUBT_USEC == 500_000)
	var msg := "expected [lines of the frame that read the device, of them in _fetch, lines that write to it, of them in _stage, calls of _stage, of them in write, in write_over, write's proof above it, a proof in write_over, the stamp recorded by _word_for] = [1, 1, 1, 1, 2, 1, 1, 1, 0, 1], no write on a read's road, neither call in another file of src/liquids or src/cells, and a wait in doubt from 500000 microseconds on; got %s, on a read's road %s, elsewhere %s, the bound %d" % [
		str(lines), str(on_a_read), str(elsewhere), LiquidGpuFrame.DOUBT_USEC]
	return H.result("gpu_frame_one_read_one_write", ok, msg)


static func _neutral(g: LiquidGpuSolver) -> Array[int]:
	## What a solver without a device answers, as [available, the download
	## is null, the hash, the save's size, live, the readback is null, the
	## three counters, the layer's bytes, the verdict, the length of the
	## range's fault, the dispatches recorded, the driver's words read, the
	## reads of the device, whether a layer was prepared (plan Task 23b),
	## the proofs asked, the submits made (Task 23b's fix round)].
	return [1 if g.available() else 0, 1 if g.download_state() == null else 0, g.state_hash(), g.save().size(), g.live_count(),
		1 if g.readback() == null else 0, g.substeps_run(), g.substeps_skipped(), g.readbacks_run(), g.layer_bytes().size(),
		1 if g.read_verdict() else 0, g.range_fault().length(), g.dispatches_recorded(), g.driver_words().size(), g.device_reads(),
		1 if g.prepare_layer() else 0, g.proofs(), g.device_submits()]


static func _test_no_device_noop() -> Dictionary:
	## Without a local RenderingDevice (a headless run, a machine with no
	## GPU) the solver is not available and every method is a no-op (plan
	## Task 17): nothing is created, nothing errors, and what returns a
	## value returns the neutral one, null for a state or a readback, 0 for
	## the hash and the counters, an empty save and an empty layer, false
	## for the verdict, "" for the range's fault, no dispatch recorded, no
	## word of the driver's and no read counted.
	## Read on a solver never set up, which has no device whatever the run,
	## before and after the calls that return nothing (upload_state,
	## set_obstacles, load, apply, run_boundary_stage, run_substeps,
	## run_stage, run_jacobi, settle, cleanup), and on a solver set up in
	## this run: available() then equals whether the run can make a device (false in
	## the headless suite), and without one the answers are the same
	## neutral ones, the push constant block alone being there (32 words,
	## 128 bytes: it is the shape's, not the device's). And nothing is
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
	bare.run_boundary_stage(LiquidDispatchPlan.COMPACT, LiquidEdits.new(), no_spawns)
	bare.run_substeps(0, 2)
	bare.run_stage("liq_jacobi")
	bare.run_stage("liq_spigot", 3)
	bare.run_jacobi(3)
	bare.settle()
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
		g.run_boundary_stage(LiquidDispatchPlan.COMPACT, LiquidEdits.new(), no_spawns)
		g.run_substeps(0, 2)
		g.run_stage("liq_jacobi")
		g.run_jacobi(3)
		g.settle()
		set_up = _neutral(g)
	g.cleanup()
	OS.remove_logger(counter)
	var neutral: Array[int] = [0, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var ok := (before == neutral and after == neutral and bare_push == 0 and available == exists and push == 128
		and (available or set_up == neutral) and not g.available() and counter.count() == 0)
	var msg := "expected [available, null download, hash, save size, live, null readback, substeps run, skipped, readbacks, layer bytes, verdict, the range fault's length, dispatches recorded, driver words read, reads of the device, a layer prepared, proofs, submits] = %s for a solver never set up, before and after the calls, with no push block; available() equal to whether the run has a device (%s), a push block of 128 bytes and the same answers without one; and nothing logged; got %s and %s, push %d, available %s, push %d, %s, logged %s" % [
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


static func _test_parity_pattern_state_distinct() -> Dictionary:
	## The harness's fixture (plan Task 17): LiquidParity.pattern_state fills
	## every array of the one list with FixedMath.hash32(seed, the array's
	## place in the list, the index, 0) stored as its 32-bit pattern, so a
	## word says which buffer and which index it belongs to, a round trip that
	## swaps two buffers, shifts one or drops its tail is seen, and both signs
	## occur. A 3x2 state of 2 ids with 5 particles and 7 listed (a list
	## length that is not the live count, as after a compaction): the particle
	## buffer holds 5 * 16 = 80 words and cell_particles 7; every listed array
	## is non-empty and no two are equal; the particle words hold negative and
	## positive values; live is 5, flag 1, the spigot on, and its seven
	## integers and the two spigot sums are not 0; the same call again builds
	## an equal state and another seed a different one. One array is no
	## hash draw (the settling plan's Task 16b): slab_order, the order in
	## which stage 3c walks the table's ids and indexes cell_slab_amount
	## and substance_density by, is a permutation of the ids, 0 to sub_cap
	## - 1 each once, so that the fixture is in range there and the range
	## check (LiquidStateRange.fault, which looks at the order before the
	## particles) still names a particle's fault on it: the ids falling,
	## sub_cap - 1 - r at place r, [1, 0] for the table of 2 ids and [8, 7,
	## 6, 5, 4, 3, 2, 1, 0] for one of 9 (the same call at 3x2 with 9 ids).
	## Break: fill every array from index alone (two arrays of one size are
	## equal), leave the scalars at their defaults, draw from an engine
	## random source (the second call differs), or draw the order too (a
	## word of it lies outside the table).
	var a := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var b := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var c := LiquidParity.pattern_state(3, 2, 2, 5, 7, 12)
	var nine := LiquidParity.pattern_state(3, 2, 9, 5, 7, 11)
	var permutations := PackedStringArray()
	for state: LiquidState in [a, nine]:
		var ids := state.slab_order.duplicate()
		ids.sort()
		var every := PackedInt32Array()
		for id in range(state.sub_cap):
			every.append(id)
		if ids != every:
			permutations.append("%s is no permutation of the %d ids" % [str(state.slab_order), state.sub_cap])
	var rows := LiquidGpuFrame.buffer_rows(3, 2, 2, LiquidGpuFrame.capacity_of(3, 2))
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
	for key in LiquidGpuFrame.SPIGOT_KEYS:
		if LiquidGpuFrame.spigot_word(a, key) == 0:
			unset.append("spigot." + key)
	if a.spigot_amount == 0 or a.spigot_energy == 0:
		unset.append("the spigot sums")
	var sizes: Array[int] = [a.particles.size(), a.cell_particles.size(), a.live, a.flag, 1 if a.spigot["on"] is bool else 0]
	var ok := (rows.size() > 0 and empty.is_empty() and twins.is_empty() and negative > 0 and positive > 0 and unset.is_empty()
		and sizes == [80, 7, 5, 1, 1] and LiquidParity.compare(a, b) == "equal" and LiquidParity.compare(a, c) != "equal"
		and a.particles != c.particles and permutations.is_empty() and a.slab_order == PackedInt32Array([1, 0])
		and nine.slab_order == PackedInt32Array([8, 7, 6, 5, 4, 3, 2, 1, 0]))
	var msg := "expected no empty array, no two equal arrays, negative and positive particle words, no scalar at 0, [particle words, listed, live, flag, on is a bool] = [80, 7, 5, 1, 1], the same call equal and another seed not, and slab_order a permutation of the ids, [1, 0] of 2 ids and [8, 7, 6, 5, 4, 3, 2, 1, 0] of 9; got empty %s, equal pairs %s, %d negative and %d positive, unset %s, %s, the same call %s, another seed %s, slab_order %s and %s (%s)" % [
		str(empty), str(twins), negative, positive, str(unset), str(sizes), LiquidParity.compare(a, b), LiquidParity.compare(a, c),
		str(a.slab_order), str(nine.slab_order), "; ".join(permutations)]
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
	var rows := LiquidGpuFrame.buffer_rows(3, 2, 2, LiquidGpuFrame.capacity_of(3, 2))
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
	for key in LiquidGpuFrame.SCALARS:
		var kept: int = y.get(key)
		y.set(key, kept + 1)
		cases.append(["%s: twin %d, gpu %d" % [key, kept, kept + 1], LiquidParity.compare(x, y)])
		y.set(key, kept)
	for key in LiquidGpuFrame.SPIGOT_KEYS:
		var kept: Variant = y.spigot[key]
		var word := LiquidGpuFrame.spigot_word(y, key)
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
	var ok := wrong.is_empty() and cases.size() == 12 + rows.size() + LiquidGpuFrame.SCALARS.size() + LiquidGpuFrame.SPIGOT_KEYS.size() + 1 and rows.size() > 0
	var msg := "expected the %d cases (twelve by hand, one per array of the list, one per scalar, one per spigot key, and equal again at the end) each reported as written; got %d cases, %d wrong: %s" % [
		12 + rows.size() + LiquidGpuFrame.SCALARS.size() + LiquidGpuFrame.SPIGOT_KEYS.size() + 1, cases.size(), wrong.size(), "; ".join(wrong)]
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
	var rows := LiquidGpuFrame.buffer_rows(3, 2, 2, LiquidGpuFrame.capacity_of(3, 2))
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


static func _test_parity_differing_names() -> Dictionary:
	## The harness's list of where two states differ (plan Task 20: the
	## two-substep clause reads by which words a second substep tells):
	## LiquidParity.differing names every scalar and every array of the one
	## list in which two states of one shape differ, in compare's order,
	## the spigot's fields as spigot.<key>, and nothing where compare reads
	## "equal". On two pattern states of one seed (3x2, 2 ids, 5 particles,
	## 7 listed): nothing; then b's flag turned, its spigot's carry raised,
	## a word of its particles and of its p flipped: ["flag",
	## "spigot.carry", "particles", "p"], whatever order the changes were
	## made in. Break: stop at the first difference (one name), leave the
	## spigot's fields out, or name an array that is equal.
	var a := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var b := LiquidParity.pattern_state(3, 2, 2, 5, 7, 11)
	var none := LiquidParity.differing(a, b)
	b.p[2] ^= 1
	b.particles[0] ^= 1
	b.spigot["carry"] = int(b.spigot["carry"]) + 1
	b.flag = 1 - b.flag
	var got := LiquidParity.differing(a, b)
	var expected := PackedStringArray(["flag", "spigot.carry", "particles", "p"])
	var ok := none.is_empty() and got == expected and LiquidParity.compare(a, b) != "equal"
	var msg := "expected no name for two equal states and %s after the four changes; got %s and %s" % [str(expected), str(none), str(got)]
	return H.result("parity_differing_names", ok, msg)


static func _driver_of(twin: LiquidTwinSolver) -> Array[int]:
	## A twin's counts and its flag: [substeps run, skipped, flag].
	return [twin.substeps_run(), twin.substeps_skipped(), twin.state.flag]


static func _test_parity_twin_copy_drives_alike() -> Dictionary:
	## The copy of a twin solver the tick parity drives beside the device
	## (plan Task 20): LiquidParity.twin_copy gives a twin whose state is a
	## copy (copy_of) and whose substep driver stands where the original's
	## does, its run seed, its tick, its verdict, its wake, its counts and
	## its skip switch (LiquidParity.TWIN_DRIVER), so that the copy runs
	## the substeps the original would and shares nothing with it. A 4x4
	## twin with the wall ring and one water particle of SPAWN_AMOUNT_Q at
	## the centre of cell (1, 1), falling (changed_flag_fixed_point's
	## fixture), run one substep: 1 run, 0 skipped, flag 1, awake. Its copy
	## and it then run the substep 1 each, apart: both read 2 run and 0
	## skipped with equal states, and the copy's run left the original's
	## state as it was until its own. Then the driver's fields one by one:
	## an empty twin run one substep is asleep (1 run), and its copy skips
	## the next call (1 run, 1 skipped) as it does; a copy taken after
	## set_obstacles changed the mask runs it (2 run); a copy of a twin
	## whose skip is off runs it too (2 run); and a twin loaded at tick 9
	## hands the tick to its copy (the save of the copy reads 9). Break:
	## share the state (the original moves with the copy), leave the
	## verdict, the wake, the skip switch, the tick or a count out of the
	## copy.
	var falling := LiquidTwinSolver.new()
	falling.setup(4, 4, L.props(), 1)
	falling.state.obstacle = L.state(4, 4).obstacle
	L.add(falling.state, FixedMath.POS_ONE * 3 / 2, FixedMath.POS_ONE * 3 / 2, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID,
		LiquidConstants.SPAWN_AMOUNT_Q, 0)
	falling.run_substeps(0, 1)
	var copy := LiquidParity.twin_copy(falling)
	var at_copy := LiquidParity.compare(falling.state, copy.state)
	var kept := LiquidParity.copy_of(falling.state)
	copy.run_substeps(1, 1)
	var original_kept := LiquidParity.compare(kept, falling.state)
	var copy_moved := LiquidParity.compare(kept, copy.state) != "equal"
	falling.run_substeps(1, 1)
	var alike := LiquidParity.compare(falling.state, copy.state)
	var got: Array[int] = []
	got.append_array(_driver_of(falling))
	got.append_array(_driver_of(copy))
	var asleep := LiquidTwinSolver.new()
	asleep.setup(4, 4, L.props(), 1)
	asleep.state.obstacle = L.state(4, 4).obstacle
	asleep.run_substeps(0, 1)
	var sleeper := LiquidParity.twin_copy(asleep)
	sleeper.run_substeps(1, 1)
	got.append_array(_driver_of(sleeper))
	var mask := asleep.state.obstacle.duplicate()
	mask[5] = 1
	asleep.set_obstacles(mask)
	var woken := LiquidParity.twin_copy(asleep)
	woken.run_substeps(1, 1)
	got.append_array(_driver_of(woken))
	var unskipped := LiquidTwinSolver.new()
	unskipped.setup(4, 4, L.props(), 1)
	unskipped.state.obstacle = L.state(4, 4).obstacle
	unskipped.skip_enabled = false
	unskipped.run_substeps(0, 1)
	var runner := LiquidParity.twin_copy(unskipped)
	runner.run_substeps(1, 1)
	got.append_array(_driver_of(runner))
	var saved := asleep.save()
	saved["tick"] = 9
	asleep.load(saved)
	var tick: int = LiquidParity.twin_copy(asleep).save()["tick"]
	got.append(tick)
	var expected: Array[int] = [2, 0, 0, 2, 0, 0, 1, 1, 1, 2, 0, 0, 2, 0, 0, 9]
	var ok := at_copy == "equal" and original_kept == "equal" and copy_moved and alike == "equal" and got == expected
	var msg := "expected the copy equal to the falling twin, the original as it was while the copy ran and equal to it after its own substep, and [run, skipped, flag] of the falling twin, its copy, the sleeper's copy, the woken copy and the copy with the skip off, then the copy's tick = %s; got `%s`, `%s`, the copy moved %s, `%s`, %s" % [
		str(expected), at_copy, original_kept, str(copy_moved), alike, str(got)]
	return H.result("parity_twin_copy_drives_alike", ok, msg)


static func _test_parity_counts_and_stale_fill() -> Dictionary:
	## The harness's small helpers, each written once since Task 20's fix
	## round 1 (two tests held copies of the first three). counts_of reads a
	## solver's [substeps run, substeps skipped] and grown their growth
	## from a base: a fresh twin over the 4x4 fixture with no particle
	## reads [0, 0]; its first substep runs and stores nothing, so a call
	## of twelve runs 1 and skips 11: [1, 11], grown from [0, 0] by [1, 11]
	## and from [1, 5] by [0, 6]. count adds one to a tally's entry: two
	## of "a" and one of "b" are {a: 2, b: 1}. stale_fill(s, seed) is the
	## copy of a state with words in every particle slot up to the
	## capacity (the tests review's I1: an upload leaves the slots past
	## `live` as they were, and a stage must not run on them): of a 3x2
	## state with two particles, capacity 6 * 16 = 96, it holds 96
	## particles in 96 * 16 = 1536 words, the first two the state's own
	## word for word, no word of the other 94 slots 0 (each is a draw with
	## its lowest bit set), another seed other words; the state itself is
	## left at two particles; and the solver takes it (upload_refusal
	## reads ""). Break: read the counts the other way round, fill the
	## slots with zeros (a stage that ran on them would find dead
	## particles and nothing would tell), or fill past the capacity.
	var twin := LiquidParity.twin_over(L.state(4, 4), L.props(), 1, 0)
	var before := LiquidParity.counts_of(twin)
	twin.run_substeps(0, 12)
	var after := LiquidParity.counts_of(twin)
	var growth: Array[int] = LiquidParity.grown(twin, [0, 0])
	growth.append_array(LiquidParity.grown(twin, [1, 5]))
	var seen := {}
	LiquidParity.count(seen, "a")
	LiquidParity.count(seen, "b")
	LiquidParity.count(seen, "a")
	var s := _fresh(3, 2)
	L.add(s, 100, 200, 3, 4, H.WATER, LiquidConstants.KIND_LIQUID, 5000, 6)
	L.add(s, 70_000, 80_000, -3, -4, H.MERCURY, LiquidConstants.KIND_LIQUID, 7000, 8)
	var filled := LiquidParity.stale_fill(s, 31)
	var other := LiquidParity.stale_fill(s, 32)
	var zeros := 0
	for i in range(2 * 16, filled.particles.size()):
		if filled.particles[i] == 0:
			zeros += 1
	var g := LiquidGpuSolver.new()
	g.setup(3, 2, L.props(), 7)
	var refusal := g.upload_refusal(filled)
	g.cleanup()
	var sizes: Array[int] = [filled.live, filled.particles.size(), s.live, s.particles.size(), zeros]
	var ok := (before == [0, 0] and after == [1, 11] and growth == [1, 11, 0, 6] and seen == {"a": 2, "b": 1}
		and sizes == [96, 1536, 2, 32, 0] and filled.particles.slice(0, 32) == s.particles and filled.particles != other.particles
		and filled.particles.slice(32, 48) != filled.particles.slice(48, 64) and refusal == "")
	var msg := "expected the counts [0, 0] then [1, 11] of a fresh twin's call of twelve, grown by [1, 11] from [0, 0] and [0, 6] from [1, 5], the tally {a: 2, b: 1}, and of the filled copy of a 3x2 state with two particles [live, words, the state's live and words, the words that are 0 past its two particles] = [96, 1536, 2, 32, 0] with the two particles as they were, other words for another seed and for another slot, and no refusal; got %s then %s, %s, %s, %s, the two kept %s, another seed %s, refusal `%s`" % [
		str(before), str(after), str(growth), str(seen), str(sizes), str(filled.particles.slice(0, 32) == s.particles),
		str(filled.particles != other.particles), refusal]
	return H.result("parity_counts_and_stale_fill", ok, msg)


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
	## The integration runner runs every integration test there is (ruling R88
	## of the liquids plan's ledger, Task 17's fix round 1): "a runner that
	## leaves out a failing test reports a pass that is not one". Its list,
	## TEST_SCRIPTS, holds each test_*.gd file under tests/integration, its
	## subdirectories included, once, and names no file that is not there; the
	## legacy float scene's test_rb_obstacle_mask.gd is among them, and so is
	## the liquids smoke test. A test added without its line, or a line taken
	## out to make a run pass, fails here, headless. Break: take the legacy
	## test out of the list, list a test twice, or add a test file and leave
	## it unlisted.
	var on_disk := _integration_tests(INTEGRATION_DIR)
	var listed := PackedStringArray(RUNNER.TEST_SCRIPTS)
	listed.sort()
	var ok := listed == on_disk and listed.has(LEGACY_TEST) and listed.has(SMOKE_TEST) and on_disk.size() >= 2
	var msg := "expected the runner's list to be the test_*.gd files under %s, each once, %s and %s among them; got the list %s and the files %s" % [
		INTEGRATION_DIR, LEGACY_TEST, SMOKE_TEST, str(listed), str(on_disk)]
	return H.result("integration_runner_lists_every_test", ok, msg)


static func _test_integration_runner_checks_what_a_test_returns() -> Dictionary:
	## The integration runner's result check (the unit runner's checked is
	## its model): what a test's run_test hands back goes through checked,
	## which hands back a Dictionary holding name, pass and msg as it is and
	## turns anything else into a failure named after the test's file, whose
	## msg begins "run_test() returned", so it never reads as a skip. A
	## run_test that meets a script error returns an empty Dictionary (the
	## typed return's default); before the check the print loop met a
	## script error of its own on it and the run never reached its summary
	## or its quit. Nine things handed back for
	## res://tests/integration/t.gd: a pass and the gate's skip, each the
	## same Dictionary back; null, an empty Dictionary, a Dictionary with no
	## name, one with no pass, one with no msg, an Array holding the pass
	## and the String "SKIP: no device", each a failure named after the
	## path whose msg begins "run_test() returned": the statuses PASS,
	## SKIP and seven FAIL, the tally [9, 1, 7, 1], the line "Total: 9
	## Passed: 1  Failed: 7  Skipped: 1" and the exit code 1. The statuses
	## and the tally are read only when every result holds the three keys,
	## so a check that lets a malformed result through fails here and meets
	## no script error. Break: hand back r whenever it is a Dictionary, or
	## begin the failure's msg with what came back (the String "SKIP: no
	## device" then counts as a skip).
	var path := "res://tests/integration/t.gd"
	var passed := {"name": "a", "pass": true, "msg": "equal"}
	var gate := {"name": "c", "pass": false, "msg": "SKIP: no local RenderingDevice"}
	var given: Array = [passed, gate, null, {}, {"pass": true, "msg": "equal"}, {"name": "a", "msg": "equal"},
		{"name": "a", "pass": true}, [passed], "SKIP: no device"]
	var back: Array[Dictionary] = []
	for x: Variant in given:
		back.append(RUNNER.checked(x, path))
	var same := [is_same(back[0], passed), is_same(back[1], gate)]
	var refused := PackedStringArray()
	for r in back.slice(2):
		refused.append("%s %s %s" % [str(r.get("name") == path), str(r.get("pass") == false),
			str(str(r.get("msg")).begins_with("run_test() returned"))])
	var well_formed := true
	for r in back:
		well_formed = well_formed and r.has_all(["name", "pass", "msg"])
	var statuses := PackedStringArray()
	var tally: Array[int] = []
	var line := ""
	var code := -1
	if well_formed:
		for r in back:
			statuses.append(RUNNER.status_of(r))
		tally = RUNNER.tally_of(back)
		line = RUNNER.summary_of(tally)
		code = RUNNER.exit_code_of(tally)
	var each_refused := PackedStringArray()
	for _i in range(7):
		each_refused.append("true true true")
	var ok := (same == [true, true] and refused == each_refused and well_formed
		and statuses == PackedStringArray(["PASS", "SKIP", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"])
		and tally == [9, 1, 7, 1] and line == "Total: 9  Passed: 1  Failed: 7  Skipped: 1" and code == 1)
	var msg := "expected the pass and the skip back as the same Dictionaries, each of the other seven a failure named %s whose msg begins `run_test() returned` ([name, pass false, msg] = true true true), every result holding name, pass and msg, the statuses [PASS, SKIP, FAIL x7], the tally [9, 1, 7, 1], the line `Total: 9  Passed: 1  Failed: 7  Skipped: 1` and the exit code 1; got %s, %s, well formed %s, %s, %s, `%s` and %d (the results %s)" % [
		path, str(same), str(refused), str(well_formed), str(statuses), str(tally), line, code, str(back)]
	return H.result("integration_runner_checks_what_a_test_returns", ok, msg)


static func _test_integration_runner_checks_every_return() -> Dictionary:
	## The integration runner uses its check: the one call of a test's
	## run_test in the runner's text stands inside a call of checked on the
	## same line, so every result the loop appends has been through it (a
	## check written and not used holds nothing). The runner's text, with
	## what stands behind each line's first # taken off (its comments name
	## run_test too), holds exactly one call `.run_test(`, and the
	## parenthesis a `checked(` opens before it on its line is still open
	## where the call begins. Break: let the loop append the raw return
	## (results.append(await script.run_test(self))).
	var source: String = (RUNNER as Script).source_code
	var calls := 0
	var inside := 0
	for text in source.split("\n"):
		var code := text.get_slice("#", 0)
		var at := code.find(".run_test(")
		while at != -1:
			calls += 1
			var open := code.substr(0, at).rfind("checked(")
			if open != -1:
				var depth := 0
				for c in code.substr(open + "checked".length(), at - open - "checked".length()):
					if c == "(":
						depth += 1
					elif c == ")":
						depth -= 1
				if depth > 0:
					inside += 1
			at = code.find(".run_test(", at + 1)
	var ok := calls == 1 and inside == 1
	var msg := "expected one call `.run_test(` in the integration runner's code (comments taken off), inside a call of `checked(` on its line; got %d call(s), %d of them inside checked" % [calls, inside]
	return H.result("integration_runner_checks_every_return", ok, msg)
