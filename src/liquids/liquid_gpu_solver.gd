class_name LiquidGpuSolver
extends LiquidSolver
## The GPU solver (liquids design 2026-11-02, sections 3, 4, 6.1, 8 and
## 13; exact S1 to S6, T8; plan Tasks 17 to 19): LiquidSolver over a local
## RenderingDevice, holding one storage buffer per LiquidState array under
## the array's name and in the array's int32 layout, so that a GLSL stage
## reads the words the twin's stage reads, at the same offsets. The frame
## (plan Task 17) is the buffers, the substance table, the constants, a
## state going up and coming back, and the hash, the save and the load
## read through them. The stages (plan Task 18: stages 1 to 7 of a
## substep, with 3b and 3c; Task 19: stages 8 to 12; Tasks 20 and 21 add
## the rest) are integer GLSL compute shaders, each bit-equal to its twin
## class.
##
## The device. setup makes the device (RenderingServer.
## create_local_rendering_device). A run without one, headless or on a
## machine with no GPU, leaves the solver unavailable: available() is
## false and every method is a no-op that returns the neutral value (no
## state, no readback, 0, an empty save), for the sandbox to report (plan
## Task 23). The shape and the push constant block are the solver's
## either way.
##
## The buffers (design 13: the builder's layouts). buffer_rows is the one
## list: a row per LiquidState array with the words its buffer holds, read
## by setup, upload_state, download_state and the parity harness
## (LiquidParity.compare) alike, so an array the state gains is one line
## there (tests/unit/test_liquid_gpu_frame.gd fails until it has it). Two
## buffers are sized by the particle capacity and not by the state:
## particles, capacity * PARTICLE_WORDS words of which a state fills live
## * PARTICLE_WORDS, and cell_particles, capacity words of which it fills
## the length of its lists. The capacity is every cell at MERGE_ABOVE
## particles (capacity_of), sized once at setup (exact S5): the merge
## holds a cell at or under that count unless it is over-full, and walls,
## sky and air hold none; a state above it is refused, loudly. The
## state's scalars have a buffer of their own, "scalars", SCALAR_WORDS
## int32 words: SCALARS in order (live, flag, spigot_amount,
## spigot_energy), then the spigot's SPIGOT_KEYS in order (on as 0 or 1),
## then the length of cell_particles (the twin's lists keep the length
## their last build gave them, which a later compaction leaves behind the
## live count; the stage that builds the lists sets it), the rest 0. They
## are on the device because the stages change them between two
## readbacks: the spigot appends through an atomic counter on live and
## keeps its carry and its sums, and the flag turns with every substep
## run. The shape (SHAPE) is setup's and cell_count follows from it. In
## GLSL:
##   buffer Scalars { int live; int flag; int spigot_amount;
##       int spigot_energy; int spigot_on; int spigot_x_q; int spigot_y_q;
##       int spigot_vel_x_q; int spigot_vel_y_q; int spigot_substance;
##       int spigot_rate_q; int spigot_carry; int listed; };
##
## The constants (push_words): 28 int32 words, 112 bytes, a multiple of 16
## as the device asks and under the 128 bytes every Vulkan device grants a
## push constant block; push_constants() is the block a stage's dispatch
## sets. LiquidConstants stays the one place a law quantum is written: a
## re-pinned constant reaches the shaders with no edit to them. In GLSL:
##   layout(push_constant, std430) uniform Constants {
##       int width; int height; int sub_cap; int capacity;
##       int run_seed_lo; int run_seed_hi;
##       int substeps_per_tick; int vel_cap_q; int gravity_substep_q;
##       int weight_shift; int inv_rho_shift; int fluid_fill_q;
##       int density_stiffness_q; int p_settle_q; int visc_rate_den;
##       int flip_num; int flip_den; int rest_speed_q; int liq_min_q;
##       int spawn_amount_q; int spigot_spread_q; int t_ambient_q;
##       int merge_slots; int merge_above; int split_below;
##       int split_offset_q; int part; int reserved_1; };
## as liquid_grid.glslinc declares it for every stage (word 26 is `part`,
## see the stages below; word 27 is zero). JACOBI_ITERATIONS is not in
## it: it is the number of dispatches, the CPU's. Four words are left of
## the 128 bytes for what a dispatch adds (the tick, the substep).
##
## The state up and back. upload_state writes every array and the scalars
## of a LiquidState; upload_refusal says beforehand, in words, why a state
## cannot be taken (another shape, more particles than the capacity, an
## array of another size than its buffer, a scalar that fits no signed
## word: design B1), and a refused upload writes nothing. download_state
## reads every buffer into a new LiquidState: the scalars first, then the
## particle buffer by the live count and cell_particles by its length,
## every other array whole; a read the device fails is an error and no
## state at all, never a state with an array missing. Both are the parity
## harness's and the hash's; neither runs per tick (design 8, P7).
##
## The range of the words (plan Task 20; the review of Task 18's M1). A
## stage indexes its buffers by words of the state: the flag, a particle's
## cell, its substance, its kind, the spigot's words. The twin stops on a
## word out of range; a shader would write where the word says. So an
## upload also asks LiquidStateRange for the state's fault and the solver
## keeps it (range_fault): the frame takes the state up and hands it back
## as it is, which is what the harness's round-trip fixture needs, and
## every method that would run a stage on it (run_substeps, run_stage,
## run_jacobi) refuses with an error that names the fault, and runs
## nothing. load refuses a save whose state is out of range and changes
## nothing. It is not upload_refusal's question, which is about sizes and
## stays what it was.
##
## state_hash, save and load go through them and through the twin's own
## code: a LiquidTwinSolver set over the state read back folds the hash
## (P7), forms the save (P6: the particle buffer's live words, live, p,
## the spigot state with its carry, and the tick, which is this solver's)
## and restores one, so the two solvers' hashes and saves agree by
## construction and a field the twin's save gains is carried here once
## its array has a line in the list.
##
## The scratch (scratch_rows; exact S5: sized once). Two buffers beside
## the state's, u_src and v_src, a word per u face and per v face: the
## copies of the two lattices that the twin's viscosity takes before it
## writes a face (LiqViscosity.run's duplicates), which a stage can only
## keep in a buffer. They are no state: no LiquidState array has their
## names, nothing uploads them or reads them back, the parity harness does
## not compare them, and the stage that reads them writes every word of
## them first, in the dispatch before.
##
## The stages (plan Tasks 18 and 19). A stage file is
## res://src/shaders/liquids/<name>.glsl (LiquidDispatchPlan.STAGE_FILES),
## compiled at setup by LiquidShaders with one pipeline each and one
## uniform set, or two for a file whose dispatches exchange two of its
## buffers (the pressure's, below). What a stage binds is read from its
## own text
## (LiquidShaders.bindings_of): the buffer declared at binding b of set 0
## is named by the array it declares, the name of a LiquidState array and
## so of a buffer here (the Scalars block is the scalars' buffer), so the
## declarations of a stage are the one list of what it binds and a name
## that is no buffer fails setup. Which stages a substep runs, the
## dispatches each is made of ([stage file, part, what the dispatch
## covers, which uniform set], the part a word of the push block,
## PUSH_PART_WORD, by which a file that holds more than one pass selects
## it) and the workgroups a dispatch covers are the dispatch plan's
## (LiquidDispatchPlan, a class file of its own since Task 18's fix round
## 1: static, with no device); this class records what the plan lists.
## Every dispatch is a compute list of its own, so that the device orders
## them by what each reads and writes and a stage sees what the stage
## before it wrote.
##
## The pressure's two buffers (design 6.1 stage 8; plan Task 19). The
## pressure solve is JACOBI_ITERATIONS sweeps, each reading one pressure
## buffer and writing the other, so liq_jacobi has a second uniform set
## (LiquidDispatchPlan.EXCHANGED): the declared one binds the buffers p
## and p_next under their own names, and the exchanged one binds each
## under the other's, so that the one shader text reads p and writes
## p_next in a sweep of even index and reads p_next and writes p in one of
## odd index (the twin's src and dst changing places). After an odd count
## the plan adds the twin's copy of p_next into p. So the buffer p holds
## the result after any count, p_next holds what the twin's p_next holds,
## and every substep's solve starts from p: no stage and no reader ever
## has to know which buffer was written last.
##
## run_stage(name) runs one stage, submitted and waited for, for the
## parity harness alone (tests/integration/liquids): the names of the
## plan's SUBSTEP_STAGES and two parts of the cell lists the harness tells
## apart, liq_cell_scatter and liq_cell_sort; run_jacobi(iterations), for
## the harness too, runs the pressure solve at a count of sweeps of the
## caller's, as the twin's LiqJacobi.run(s, iterations) takes its own.
## run_substeps(first, count) records the dispatches of `count` substeps,
## the stages of the plan's SUBSTEP_STAGES in order for each, and submits
## them once: one submit a call, whatever the count, and no wait. The wait
## for the device (settle) is taken when the device is next needed, and
## not by each method that needs it: the device takes nothing between a
## submit and the wait for it, so the three places where this class
## touches the device, a write (_write), a read (_read) and a dispatch
## recorded (_record), each take the wait first when a submit is out (the
## gate; plan Task 20, the review of Task 18's M9). A method added later
## reaches the device through one of the three and cannot forget it. The
## substeps run the
## stages built so far and nothing else: the spigot's stage, stages 13 to
## 15, the flag's verdict and flip, the skip and the counters are plan
## Task 20's. Stage 8 sets changed[flag] where it changes a pressure; the
## flag's word is the one the state was uploaded with until Task 20 turns
## it with every substep.
##
## set_obstacles uploads the mask. The wake of design 6.4 (a changed mask
## wakes a sleeping solver) is the substep driver's, plan Task 20. apply,
## readback, the three counters and layer_bytes are not built: with a
## device each is the base class's error, never a silent default.
##
## cleanup frees the stages' uniform sets, pipelines and shaders, every
## buffer and the device; a solver deleted without it frees them too.

const WORDS := LiquidConstants.PARTICLE_WORDS
const WORD_BYTES := 4
## Particle slots per cell of the grid: the count the boundary's merge
## holds a cell at or under (design 5).
const SLOTS_PER_CELL := LiquidConstants.MERGE_ABOVE
## The two arrays whose buffers are sized by the capacity.
const PARTICLES := "particles"
const CELL_PARTICLES := "cell_particles"
const OBSTACLE := "obstacle"
## The word of the push block that selects the part of a stage file a
## dispatch runs (LiquidDispatchPlan.dispatches_of names the part).
const PUSH_PART_WORD := 26
## The scalars' buffer, under the name the loader reads a stage's Scalars
## block as (one definition, LiquidShaders'), and its words.
const SCALARS_BUFFER := LiquidShaders.SCALARS_NAME
const SCALAR_WORDS := 16
## The members of LiquidState that are not arrays: the shape, which setup
## fixes, and the scalars and the spigot's keys, which the scalars buffer
## holds in this order.
const SHAPE: PackedStringArray = ["width", "height", "sub_cap"]
const SCALARS: PackedStringArray = ["live", "flag", "spigot_amount", "spigot_energy"]
const SPIGOT_KEYS: PackedStringArray = ["on", "x_q", "y_q", "vel_x_q", "vel_y_q", "substance", "rate_q", "carry"]
const SPIGOT_ON := "on"
## The words of the push constant block by name, in the block's order
## (push_words): the members of the GLSL block the stages read
## (liquid_grid.glslinc).
const PUSH_FIELDS: PackedStringArray = ["width", "height", "sub_cap", "capacity", "run_seed_lo", "run_seed_hi",
	"substeps_per_tick", "vel_cap_q", "gravity_substep_q", "weight_shift", "inv_rho_shift", "fluid_fill_q",
	"density_stiffness_q", "p_settle_q", "visc_rate_den", "flip_num", "flip_den", "rest_speed_q", "liq_min_q",
	"spawn_amount_q", "spigot_spread_q", "t_ambient_q", "merge_slots", "merge_above", "split_below", "split_offset_q",
	"part", "reserved_1"]

var _rd: RenderingDevice = null
## The storage buffers by name: one per row of buffer_rows, the scalars'
## and one per row of scratch_rows.
var _buf: Dictionary[String, RID] = {}
var _rows: Array[Array] = []
var _push := PackedByteArray()
## The push block of each part: the block with its part word set.
var _push_part: Array[PackedByteArray] = []
## The stages by file name: the shader, its pipeline, its uniform set as
## its declarations name it and, for a file of LiquidDispatchPlan.EXCHANGED,
## the set with its two arrays exchanged.
var _shader: Dictionary[String, RID] = {}
var _pipeline: Dictionary[String, RID] = {}
var _uniform_set: Dictionary[String, RID] = {}
var _exchanged_set: Dictionary[String, RID] = {}
## The dispatches of one substep, the stages of SUBSTEP_STAGES in order.
var _substep_rows: Array[Array] = []
## Whether a submit is waiting for its sync (settle).
var _submitted := false
var _width := 0
var _height := 0
var _sub_cap := 0
var _capacity := 0
var _run_seed := 0
## The tick index the last load set (the apply will set it, plan Task 21):
## the spigot's spread draws are keyed by it (design 6.7; ruling R30), so
## the save carries it.
var _tick := 0
## The live count as the CPU last knew it: set by an upload and refreshed
## by a download (design 5: "the CPU knows the live count from the
## readback").
var _live := 0
## The fault LiquidStateRange found in the state last uploaded, "" when it
## is in range: while there is one no stage runs.
var _range_fault := ""


static func capacity_of(width: int, height: int) -> int:
	## The particle slots of a width by height grid: every cell at
	## SLOTS_PER_CELL.
	return width * height * SLOTS_PER_CELL


static func buffer_rows(width: int, height: int, sub_cap: int, capacity: int) -> Array[Array]:
	## The one list: a row [name, words] per LiquidState array, the name
	## the array's and the buffer's, the words what the buffer holds. A
	## face array holds LiquidState's u or v faces, a cell array one word
	## per cell, a keyed array one per cell per substance id, the merge
	## scratch one per cell per id per kind; the two capacity rows are
	## sized by the particle slots. An array added to LiquidState is one
	## line here.
	var cells := width * height
	var u_faces := (width + 1) * height
	var v_faces := width * (height + 1)
	var keyed := cells * sub_cap
	var merged := keyed * LiquidState.MERGE_KINDS
	return [
		[PARTICLES, capacity * WORDS],
		["u", u_faces],
		["v", v_faces],
		["u_old", u_faces],
		["v_old", v_faces],
		["acc_u_lo", u_faces],
		["acc_u_hi", u_faces],
		["acc_u_w", u_faces],
		["acc_v_lo", v_faces],
		["acc_v_hi", v_faces],
		["acc_v_w", v_faces],
		["cell_amount_liquid", cells],
		["cell_amount_all", cells],
		["cell_mass_lo", cells],
		["cell_mass_hi", cells],
		["cell_energy_lo", cells],
		["cell_energy_hi", cells],
		["cell_visc_lo", cells],
		["cell_visc_hi", cells],
		["cell_visc_w", cells],
		["cell_sub_amount", keyed],
		["fill_liquid", cells],
		["fill_all", cells],
		["mass", cells],
		["rho", cells],
		["inv_rho", cells],
		["type", cells],
		["dominant", cells],
		[OBSTACLE, cells],
		["div", cells],
		["p", cells],
		["p_next", cells],
		["cell_start", cells + 1],
		[CELL_PARTICLES, capacity],
		["changed", 2],
		["substance_density", sub_cap],
		["substance_viscosity", sub_cap],
		["substance_capacity", sub_cap],
		["escaped_amount", keyed],
		["escaped_energy_lo", keyed],
		["escaped_energy_hi", keyed],
		["merge_amount", merged],
		["merge_energy_lo", merged],
		["merge_energy_hi", merged],
		["merge_count", merged],
		["merge_solute_a", merged],
		["merge_solute_amt_a", merged],
		["merge_solute_b", merged],
		["merge_solute_amt_b", merged],
	]


static func scratch_rows(width: int, height: int) -> Array[Array]:
	## The solver's scratch, a row [name, words] per buffer that no
	## LiquidState array stands for (exact S5: sized once, at setup): u_src
	## and v_src, a word per u face and per v face, the copies of the two
	## lattices stage 11 takes before it writes a face (the twin's local
	## duplicates in LiqViscosity.run). Never uploaded, read back or
	## compared: the stage that reads them writes every word first.
	return [
		["u_src", (width + 1) * height],
		["v_src", width * (height + 1)],
	]


static func used_words(array_name: String, words: int, live: int, listed: int) -> int:
	## The words of an array that a state with `live` particles and lists
	## of `listed` entries fills: live * PARTICLE_WORDS of the particle
	## buffer, `listed` of cell_particles, and of every other array all of
	## its `words`.
	if array_name == PARTICLES:
		return live * WORDS
	if array_name == CELL_PARTICLES:
		return listed
	return words


static func spigot_word(s: LiquidState, key: String) -> int:
	## The spigot's field `key` as the word the scalars buffer holds: 1 or
	## 0 for a bool (on), else the integer itself.
	var value: Variant = s.spigot[key]
	if value is bool:
		return 1 if value else 0
	return int(value)


static func push_words(width: int, height: int, sub_cap: int, capacity: int, run_seed: int) -> PackedInt32Array:
	## The push constant block's words in the order of the GLSL block
	## above: the shape, the run seed's low and high words as 32-bit
	## patterns (FixedMath.hash32 folds 64-bit words), the substep's laws,
	## the spigot's, the boundary's, then the part of a stage file a
	## dispatch runs (PUSH_PART_WORD: 0 here, the first part; a dispatch of
	## another part sets the word in its own copy of the block) and a zero
	## word to a multiple of 16 bytes.
	return PackedInt32Array([
		width, height, sub_cap, capacity,
		run_seed & LiquidMath.MASK32, (run_seed >> 32) & LiquidMath.MASK32,
		LiquidConstants.SUBSTEPS_PER_TICK, LiquidConstants.VEL_CAP_Q, LiquidConstants.GRAVITY_SUBSTEP_Q,
		LiquidConstants.WEIGHT_SHIFT, LiquidConstants.INV_RHO_SHIFT, LiquidConstants.FLUID_FILL_Q,
		LiquidConstants.DENSITY_STIFFNESS_Q, LiquidConstants.P_SETTLE_Q, LiquidConstants.VISC_RATE_DEN,
		LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.REST_SPEED_Q, CellWorld.LIQ_MIN_Q,
		LiquidConstants.SPAWN_AMOUNT_Q, LiquidConstants.SPIGOT_SPREAD_Q, CellWorld.T_AMBIENT_Q,
		LiquidConstants.MERGE_SLOTS, LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, LiquidConstants.SPLIT_OFFSET_Q,
		0, 0,
	])


func setup(width: int, height: int, props: CellProps, run_seed: int) -> void:
	## The shape, the list and the constants of a width by height grid
	## with props' substance table and the run seed; then the device and,
	## when there is one, every buffer at zero, the scratch too, the state
	## a twin holds after its setup uploaded (the substance table,
	## LiquidState.set_substance_table, the construction the twin shares,
	## no particle, no obstacle, the spigot off) and the stages compiled,
	## each with its pipeline and its uniform set, or its two. A stage
	## that cannot be made is an error and leaves the solver unavailable.
	## A second setup starts over.
	cleanup()
	_width = width
	_height = height
	_sub_cap = props.size()
	_capacity = capacity_of(width, height)
	_run_seed = run_seed
	_tick = 0
	_live = 0
	_range_fault = ""
	_rows = buffer_rows(_width, _height, _sub_cap, _capacity)
	_push = push_words(_width, _height, _sub_cap, _capacity, _run_seed).to_byte_array()
	_push_part.clear()
	for part in range(LiquidDispatchPlan.PARTS):
		var block := _push.duplicate()
		block.encode_s32(PUSH_PART_WORD * WORD_BYTES, part)
		_push_part.append(block)
	_substep_rows.clear()
	for stage_name in LiquidDispatchPlan.SUBSTEP_STAGES:
		_substep_rows.append_array(LiquidDispatchPlan.dispatches_of(stage_name))
	_rd = RenderingServer.create_local_rendering_device()
	if _rd == null:
		return
	var made := true
	for row in _rows:
		var array_name: String = row[0]
		var words: int = row[1]
		_buf[array_name] = _zero_buffer(words)
		made = made and _buf[array_name].is_valid()
	_buf[SCALARS_BUFFER] = _zero_buffer(SCALAR_WORDS)
	made = made and _buf[SCALARS_BUFFER].is_valid()
	for row in scratch_rows(_width, _height):
		var scratch_name: String = row[0]
		var words: int = row[1]
		_buf[scratch_name] = _zero_buffer(words)
		made = made and _buf[scratch_name].is_valid()
	if not made:
		push_error("LiquidGpuSolver.setup: the device made no buffer for an array of a %dx%d grid; the solver is not available" % [_width, _height])
		cleanup()
		return
	var fresh := LiquidState.new(_width, _height, _sub_cap)
	fresh.set_substance_table(props)
	upload_state(fresh)
	if not _make_stages():
		push_error("LiquidGpuSolver.setup: a stage of the %dx%d grid could not be made; the solver is not available" % [_width, _height])
		cleanup()


func available() -> bool:
	## Whether setup made a device; false before setup, without a GPU and
	## after cleanup.
	return _rd != null


func push_constants() -> PackedByteArray:
	## A copy of the push constant block (push_words as bytes), empty
	## before setup.
	return _push.duplicate()


func upload_refusal(s: LiquidState) -> String:
	## "" when upload_state can take s, else why not: no state, a shape
	## that is not the solver's, a live count outside 0 to the capacity, a
	## particle buffer that is not live * PARTICLE_WORDS words, lists
	## longer than the capacity, an array of another size than its buffer,
	## or a scalar or a spigot field that fits no signed word (B1) or is
	## missing. A question about the shape: it needs no device.
	if s == null:
		return "no state"
	if s.width != _width or s.height != _height or s.sub_cap != _sub_cap:
		return "the state is %dx%d with %d substances, the solver %dx%d with %d" % [s.width, s.height, s.sub_cap, _width, _height, _sub_cap]
	if s.live < 0 or s.live > _capacity:
		return "live %d is outside 0 to the capacity %d" % [s.live, _capacity]
	for row in _rows:
		var array_name: String = row[0]
		var words: int = row[1]
		var held: Variant = s.get(array_name)
		if not held is PackedInt32Array:
			return "the state has no array %s" % array_name
		var values: PackedInt32Array = held
		if array_name == PARTICLES:
			if values.size() != s.live * WORDS:
				return "%s holds %d words, not live * %d = %d" % [array_name, values.size(), WORDS, s.live * WORDS]
		elif array_name == CELL_PARTICLES:
			if values.size() > words:
				return "%s holds %d words, over the capacity %d" % [array_name, values.size(), words]
		elif values.size() != words:
			return "%s holds %d words, the buffer %d" % [array_name, values.size(), words]
	for key in SCALARS:
		var value: int = s.get(key)
		if not LiquidState.fits_word(value):
			return "%s %d does not fit int32" % [key, value]
	for key in SPIGOT_KEYS:
		if not s.spigot.has(key):
			return "the spigot lacks %s" % key
		var value := spigot_word(s, key)
		if not LiquidState.fits_word(value):
			return "spigot.%s %d does not fit int32" % [key, value]
	return ""


func upload_state(s: LiquidState) -> void:
	## Writes s to the buffers: every array of the list from its first
	## word (the particle buffer and cell_particles as far as the state
	## fills them; what lies beyond is not state) and the scalars buffer.
	## A state upload_refusal names a fault in is not taken: the fault is
	## an error and nothing is written. A state that is taken is asked for
	## the range of the words a stage indexes by (LiquidStateRange.fault),
	## and the answer is kept: such a state goes up and comes back like any
	## other, and no stage runs on it (range_fault).
	if _rd == null:
		return
	var refusal := upload_refusal(s)
	if refusal != "":
		push_error("LiquidGpuSolver.upload_state: " + refusal)
		return
	_range_fault = LiquidStateRange.fault(s)
	for row in _rows:
		var array_name: String = row[0]
		var values: PackedInt32Array = s.get(array_name)
		_write(array_name, values)
	var scalars := PackedInt32Array()
	scalars.resize(SCALAR_WORDS)
	scalars.fill(0)
	var at := 0
	for key in SCALARS:
		var value: int = s.get(key)
		scalars[at] = value
		at += 1
	for key in SPIGOT_KEYS:
		scalars[at] = spigot_word(s, key)
		at += 1
	scalars[at] = s.cell_particles.size()
	_write(SCALARS_BUFFER, scalars)
	_live = s.live


func download_state() -> LiquidState:
	## Reads the buffers into a new LiquidState of the solver's shape: the
	## scalars first (live, flag, the spigot sums, the spigot's fields, on
	## as a bool, and the lists' length), then every array of the list,
	## the particle buffer's live * PARTICLE_WORDS words, cell_particles'
	## listed words and every other array whole. null without a device;
	## null with an error when the scalars read back name more particles
	## than the buffers hold or when the device fails a read: a state is
	## whole or it is not handed out.
	if _rd == null:
		return null
	var scalars := _read(SCALARS_BUFFER, SCALAR_WORDS)
	if scalars.size() != SCALAR_WORDS:
		return null
	var s := LiquidState.new(_width, _height, _sub_cap)
	var at := 0
	for key in SCALARS:
		s.set(key, scalars[at])
		at += 1
	for key in SPIGOT_KEYS:
		if key == SPIGOT_ON:
			s.spigot[key] = scalars[at] != 0
		else:
			s.spigot[key] = scalars[at]
		at += 1
	var listed := scalars[at]
	if s.live < 0 or s.live > _capacity or listed < 0 or listed > _capacity:
		push_error("LiquidGpuSolver.download_state: the scalars buffer names %d particles and lists of %d, outside 0 to the capacity %d" % [
			s.live, listed, _capacity])
		return null
	for row in _rows:
		var array_name: String = row[0]
		var words: int = row[1]
		var used := used_words(array_name, words, s.live, listed)
		var values := _read(array_name, used)
		if values.size() != used:
			return null
		s.set(array_name, values)
	_live = s.live
	return s


func set_obstacles(mask: PackedInt32Array) -> void:
	## Uploads the obstacle mask, 1 per wall cell (design 6.8), into the
	## obstacle buffer; a mask that is not cell_count long is an error and
	## nothing is written. The wake on a changed mask (6.4) comes with the
	## substep driver (plan Task 20).
	if _rd == null:
		return
	if mask.size() != _width * _height:
		push_error("LiquidGpuSolver.set_obstacles: the mask holds %d cells, the grid %d" % [mask.size(), _width * _height])
		return
	_write(OBSTACLE, mask)


func state_hash() -> int:
	## The fold of P7 over the state read back, by the twin's own code; 0
	## without a device or when the state cannot be read back.
	var s := download_state()
	if s == null:
		return 0
	return _twin_over(s).state_hash()


func save() -> Dictionary:
	## The save of P6 over the state read back, by the twin's own code,
	## with this solver's tick; empty without a device or when the state
	## cannot be read back.
	var s := download_state()
	if s == null:
		return {}
	var data := _twin_over(s).save()
	data["tick"] = _tick
	return data


func load(data: Dictionary) -> void:
	## Restores a save (P6): the twin's load over the state read back (its
	## asserts on the save's shape included), the result uploaded, and the
	## tick taken. A save that holds more particles than the capacity, or
	## a word a stage indexes by out of its range (LiquidStateRange: a save
	## is restored to be run), is an error and changes nothing. A no-op
	## without a device or when the state cannot be read back.
	var s := download_state()
	if s == null:
		return
	_twin_over(s).load(data)
	var refusal := upload_refusal(s)
	if refusal == "":
		refusal = LiquidStateRange.fault(s)
	if refusal != "":
		push_error("LiquidGpuSolver.load: " + refusal)
		return
	upload_state(s)
	var tick: int = data["tick"]
	_tick = tick


func live_count() -> int:
	## The live count as the last upload or download left it; 0 without a
	## device.
	return _live


func range_fault() -> String:
	## The fault LiquidStateRange found in the state last uploaded, "" when
	## its words are in range (and before any upload, and without a
	## device): while it is not "", run_substeps, run_stage and run_jacobi
	## refuse.
	return _range_fault


func apply(edits: LiquidEdits, spawns: Array[Dictionary], spigot: Dictionary, tick_index: int) -> void:
	## Not built (plan Task 21): the base's error with a device, a no-op
	## without one.
	if _rd != null:
		super.apply(edits, spawns, spigot, tick_index)


func run_substeps(first: int, count: int) -> void:
	## Runs the stages built so far (LiquidDispatchPlan.SUBSTEP_STAGES,
	## stages 1 to 12 with 3b and 3c) of the substeps first to first +
	## count - 1: the dispatches of every substep recorded in order and
	## submitted once, with no wait (settle takes it when the device is
	## next needed). A negative index or count is an error and runs
	## nothing; a count of 0 submits nothing. A no-op without a device.
	## The stages run on the particles as they are: the spigot's stage,
	## stages 13 to 15, the flag's flip and the skip come with plan Task
	## 20, which is when `first` reaches a stage (the spigot's draws are
	## keyed by the substep).
	if _rd == null:
		return
	if first < 0 or count < 0:
		push_error("LiquidGpuSolver.run_substeps: a negative index or count (%d, %d)" % [first, count])
		return
	if _refuses_stages("run_substeps"):
		return
	if count == 0:
		return
	for _k in range(count):
		for row in _substep_rows:
			_record(row)
	_submit()


func run_stage(stage_name: String) -> void:
	## Runs one stage (LiquidDispatchPlan.dispatches_of), its dispatches
	## recorded in order, submitted and waited for: the parity harness's
	## step, a stage of the twin against a stage here on the same state.
	## A name that is no stage is an error and runs nothing. A no-op
	## without a device.
	if _rd == null:
		return
	var rows := LiquidDispatchPlan.dispatches_of(stage_name)
	if rows.is_empty():
		push_error("LiquidGpuSolver.run_stage: `%s` is no stage of the solver" % stage_name)
		return
	if _refuses_stages("run_stage"):
		return
	for row in rows:
		_record(row)
	_submit()
	settle()


func run_jacobi(iterations: int) -> void:
	## Runs the pressure solve at `iterations` sweeps
	## (LiquidDispatchPlan.jacobi_rows), submitted and waited for: the
	## parity harness's step for a count other than JACOBI_ITERATIONS, an
	## odd one above all, as the twin's LiqJacobi.run(s, iterations) takes
	## its count. A negative count is an error and runs nothing; a count
	## of 0 runs nothing. A no-op without a device.
	if _rd == null:
		return
	if iterations < 0:
		push_error("LiquidGpuSolver.run_jacobi: a negative count of sweeps (%d)" % iterations)
		return
	if _refuses_stages("run_jacobi"):
		return
	if iterations == 0:
		return
	for row in LiquidDispatchPlan.jacobi_rows(iterations):
		_record(row)
	_submit()
	settle()


func _refuses_stages(method: String) -> bool:
	## Whether no stage may run: the state last uploaded has a word a stage
	## indexes by out of range (range_fault). The refusal is an error that
	## names the method and the fault.
	if _range_fault == "":
		return false
	push_error("LiquidGpuSolver.%s: the state uploaded is out of the stages' range (%s); no stage runs on it" % [method, _range_fault])
	return true


func settle() -> void:
	## Waits for the dispatches submitted and not yet waited for, if any
	## (the device's sync). The gate takes it (_write, _read, _record); a
	## caller needs it only to time the device. A no-op without a device.
	if _rd != null and _submitted:
		_rd.sync()
		_submitted = false


func _submit() -> void:
	## Submits what was recorded since the last submit; the wait for it is
	## the gate's, or settle's.
	_rd.submit()
	_submitted = true


func readback() -> BridgeReadback:
	## Not built (plan Task 21): the base's error with a device, null
	## without one.
	if _rd == null:
		return null
	return super.readback()


func substeps_run() -> int:
	## Not built (plan Task 20): the base's error with a device, 0 without
	## one.
	if _rd == null:
		return 0
	return super.substeps_run()


func substeps_skipped() -> int:
	## Not built (plan Task 20): the base's error with a device, 0 without
	## one.
	if _rd == null:
		return 0
	return super.substeps_skipped()


func readbacks_run() -> int:
	## Not built (plan Task 21): the base's error with a device, 0 without
	## one.
	if _rd == null:
		return 0
	return super.readbacks_run()


func layer_bytes() -> PackedByteArray:
	## Not built (plan Task 23): the base's error with a device, empty
	## without one.
	if _rd == null:
		return PackedByteArray()
	return super.layer_bytes()


func cleanup() -> void:
	## Frees the stages, every buffer and the device, after the wait for
	## what was submitted; the solver is not available after it. A no-op
	## without a device.
	if _rd == null:
		return
	_release(_rd, _uniform_set, _exchanged_set, _pipeline, _shader, _buf, _submitted)
	_uniform_set.clear()
	_exchanged_set.clear()
	_pipeline.clear()
	_shader.clear()
	_buf.clear()
	_rd = null
	_submitted = false
	_live = 0
	_range_fault = ""


func _notification(what: int) -> void:
	## A solver deleted without cleanup() still gives its buffers and its
	## device back. An object being deleted cannot call its own methods
	## (it is no longer a reference anything can hold), so the release is
	## a static function both paths share.
	if what == NOTIFICATION_PREDELETE and _rd != null:
		_release(_rd, _uniform_set, _exchanged_set, _pipeline, _shader, _buf, _submitted)


static func _release(rd: RenderingDevice, uniform_sets: Dictionary[String, RID], exchanged_sets: Dictionary[String, RID],
		pipelines: Dictionary[String, RID], shaders: Dictionary[String, RID], buffers: Dictionary[String, RID], submitted: bool) -> void:
	## Waits for a submit that is still out, then frees what was made on
	## the device in the order of what depends on what, the uniform sets
	## of both kinds, the pipelines, the shaders, the buffers, and then
	## the device.
	if submitted:
		rd.sync()
	_free_all(rd, uniform_sets)
	_free_all(rd, exchanged_sets)
	_free_all(rd, pipelines)
	_free_all(rd, shaders)
	_free_all(rd, buffers)
	rd.free()


static func _free_all(rd: RenderingDevice, made: Dictionary[String, RID]) -> void:
	## Frees every RID of the dictionary on rd.
	for key in made:
		rd.free_rid(made[key])


func _make_stages() -> bool:
	## Compiles every stage file and makes its pipeline and its uniform
	## set, the buffers a stage declares bound by the names it declares
	## them under (LiquidShaders.bindings_of), and for a file of
	## LiquidDispatchPlan.EXCHANGED a second set in which its two arrays
	## are bound to each other's buffers (exchanged_names). False, with
	## an error, when a file cannot be read, its declarations cannot be
	## read, it names an array the solver has no buffer for, it does not
	## declare an array its exchanged set names, it does not compile to an
	## integer module, or the device makes no pipeline or uniform set of
	## it; what was made until then is kept for cleanup to free.
	for file_name in LiquidDispatchPlan.STAGE_FILES:
		var text := LiquidShaders.read_stage(file_name)
		if text.is_empty():
			return false
		var fault := LiquidShaders.binding_fault(text)
		if fault != "":
			push_error("LiquidGpuSolver: the stage %s %s" % [file_name, fault])
			return false
		var names := LiquidShaders.bindings_of(text)
		for bound in names:
			if not _buf.has(bound):
				push_error("LiquidGpuSolver: the stage %s binds `%s`, which is no buffer of the solver" % [file_name, bound])
				return false
		var uniforms := _uniforms_of(names)
		var shader := LiquidShaders.compile_stage(_rd, file_name, text)
		if not shader.is_valid():
			return false
		_shader[file_name] = shader
		var pipeline := _rd.compute_pipeline_create(shader)
		if not pipeline.is_valid():
			push_error("LiquidGpuSolver: the device made no pipeline of the stage %s" % file_name)
			return false
		_pipeline[file_name] = pipeline
		var uniform_set := _rd.uniform_set_create(uniforms, shader, 0)
		if not uniform_set.is_valid():
			push_error("LiquidGpuSolver: the device made no uniform set of the stage %s" % file_name)
			return false
		_uniform_set[file_name] = uniform_set
		if LiquidDispatchPlan.EXCHANGED.has(file_name):
			var pair: Array = LiquidDispatchPlan.EXCHANGED[file_name]
			var exchanged := exchanged_names(names, pair[0], pair[1])
			if exchanged.is_empty():
				push_error("LiquidGpuSolver: the stage %s does not declare both `%s` and `%s`, the arrays its second uniform set exchanges" % [
					file_name, pair[0], pair[1]])
				return false
			var exchanged_set := _rd.uniform_set_create(_uniforms_of(exchanged), shader, 0)
			if not exchanged_set.is_valid():
				push_error("LiquidGpuSolver: the device made no exchanged uniform set of the stage %s" % file_name)
				return false
			_exchanged_set[file_name] = exchanged_set
	return true


static func exchanged_names(names: PackedStringArray, first: String, second: String) -> PackedStringArray:
	## The buffers a stage's exchanged uniform set binds, by binding: the
	## names its declarations give (LiquidShaders.bindings_of) with `first`
	## and `second` standing for each other, so that the buffer `first` is
	## bound where the stage declares `second` and the other way round;
	## empty when the names do not hold both, or hold them as one.
	if first == second or not names.has(first) or not names.has(second):
		return PackedStringArray()
	var exchanged := PackedStringArray()
	for bound in names:
		exchanged.append(second if bound == first else (first if bound == second else bound))
	return exchanged


func _uniforms_of(names: PackedStringArray) -> Array[RDUniform]:
	## The storage buffer uniforms of a set that binds, at binding b, the
	## solver's buffer of the name names[b].
	var uniforms: Array[RDUniform] = []
	for binding in range(names.size()):
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = binding
		uniform.add_id(_buf[names[binding]])
		uniforms.append(uniform)
	return uniforms


func _record(row: Array) -> void:
	## Records one dispatch, a row of LiquidDispatchPlan.dispatches_of, as
	## a compute list of its own: the stage file's pipeline, its uniform
	## set, the declared one or the exchanged one as the row says, the
	## push block of the row's part, and the groups of what the row covers.
	## The gate: a submit that is still out is waited for first (the
	## device takes no dispatch between a submit and its wait).
	settle()
	var file_name: String = row[0]
	var part: int = row[1]
	var over: int = row[2]
	var which: int = row[3]
	var groups := LiquidDispatchPlan.groups_of(over, _width, _height, _live)
	var uniform_set := _exchanged_set[file_name] if which == LiquidDispatchPlan.SET_EXCHANGED else _uniform_set[file_name]
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline[file_name])
	_rd.compute_list_bind_uniform_set(list, uniform_set, 0)
	_rd.compute_list_set_push_constant(list, _push_part[part], _push_part[part].size())
	_rd.compute_list_dispatch(list, groups[0], groups[1], 1)
	_rd.compute_list_end()


func _twin_over(s: LiquidState) -> LiquidTwinSolver:
	## A twin solver over the state s, for the hash, the save and the load
	## the reference defines (exact S6).
	var twin := LiquidTwinSolver.new()
	twin.state = s
	return twin


func _zero_buffer(words: int) -> RID:
	## A storage buffer of `words` int32 words, all zero.
	var bytes := PackedByteArray()
	bytes.resize(words * WORD_BYTES)
	bytes.fill(0)
	return _rd.storage_buffer_create(bytes.size(), bytes)


func _write(buffer_name: String, values: PackedInt32Array) -> void:
	## Writes the words to the buffer from its first word; nothing for no
	## words. The gate: a submit that is still out is waited for first.
	if values.is_empty():
		return
	settle()
	var err := _rd.buffer_update(_buf[buffer_name], 0, values.size() * WORD_BYTES, values.to_byte_array())
	if err != OK:
		push_error("LiquidGpuSolver: writing %d words to %s failed: %s" % [values.size(), buffer_name, error_string(err)])


func _read(buffer_name: String, words: int) -> PackedInt32Array:
	## The buffer's first `words` words; an empty array for 0 (the device
	## reads a size of 0 as the whole buffer) and, with an error, when the
	## device returns another size: the caller reads a size that is not
	## the one it asked for as a failed read. The gate: a submit that is
	## still out is waited for first, so that the words read are the ones
	## the dispatches left.
	if words == 0:
		return PackedInt32Array()
	settle()
	var values := _rd.buffer_get_data(_buf[buffer_name], 0, words * WORD_BYTES).to_int32_array()
	if values.size() != words:
		push_error("LiquidGpuSolver: reading %d words of %s returned %d" % [words, buffer_name, values.size()])
		return PackedInt32Array()
	return values
