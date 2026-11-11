class_name LiquidGpuSolver
extends LiquidSolver
## The GPU solver (liquids design 2026-11-02, sections 3, 4, 6.1, 6.4,
## 6.7, 8 and 13; exact S1 to S6, P5, T8; plan Tasks 17 to 20):
## LiquidSolver over a local RenderingDevice, holding one storage buffer
## per LiquidState array under the array's name and in the array's int32
## layout, so that a GLSL stage reads the words the twin's stage reads, at
## the same offsets. The frame (plan Task 17) is the buffers, the
## substance table, the constants, a state going up and coming back, and
## the hash, the save and the load read through them. The stages (plan
## Task 18: stages 1 to 7 of a substep, with 3b and 3c; Task 19: stages 8
## to 12; Task 20: stages 13 to 15 with 13b, the spigot's stage and the
## substep's driver; Task 21 adds the boundary) are integer GLSL compute
## shaders, each bit-equal to its twin class, and run_substeps is the
## twin's, word for word.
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
## readbacks: the spigot's stage appends and moves live, keeps its carry
## and its sums, and the flag turns with every substep run. The shape
## (SHAPE) is setup's and cell_count follows from it. In
## GLSL:
##   buffer Scalars { int live; int flag; int spigot_amount;
##       int spigot_energy; int spigot_on; int spigot_x_q; int spigot_y_q;
##       int spigot_vel_x_q; int spigot_vel_y_q; int spigot_substance;
##       int spigot_rate_q; int spigot_carry; int listed; };
##
## The constants (push_words): 32 int32 words, 128 bytes, a multiple of 16
## as the device asks and the 128 bytes every Vulkan device grants a push
## constant block; push_constants() is the block as setup forms it.
## LiquidConstants stays the one place a law quantum is written: a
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
##       int split_offset_q; int part; int skip_enabled;
##       int live; int substep; int tick_lo; int tick_hi; };
## as liquid_grid.glslinc declares it for every stage. The first 26 words
## are the solver's for its life; the last six are a dispatch's own
## (PUSH_PART_WORD to PUSH_TICK_HI_WORD, set by _blocks_of): the part of a
## stage file it runs, whether
## its substep may be slept through, the particle slots its substep's
## dispatches cover, the substep's index and the tick's two words (the
## spigot's draws are keyed by both; design 6.7). JACOBI_ITERATIONS is
## not in it: it is the number of dispatches, the CPU's. The block is
## full.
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
## The driver's words (LiquidSubstepDriver; plan Task 20). One more buffer
## that is no state, `driver`, eight words: the twin driver's _asleep and
## _woken, held on the device as such, the fault that halts the substeps
## with the spigot's mark, and the counts of substeps run and skipped.
## They are not the state's: an upload sets the first four (the verdict
## and the wake as the caller gives them, a fresh twin's by default, the
## fault cleared) and leaves the counters, which count since setup;
## download_state does not hand them out, and the parity harness reads
## them through read_verdict, substeps_run and substeps_skipped.
##
## The stages (plan Tasks 18 to 20). A stage file is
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
## plan's SUBSTEP_STAGES, the driver's three (the spigot's stage, the
## turn, the opening check) and two parts of the cell lists the harness
## tells apart, liq_cell_scatter and liq_cell_sort. A stage run alone
## never sleeps (its block's skip_enabled is 0): the harness judges a
## stage on the state it uploaded; a fault the device holds halts it all
## the same, as it halts every stage. run_jacobi(iterations), for
## the harness too, runs the pressure solve at a count of sweeps of the
## caller's, as the twin's LiqJacobi.run(s, iterations) takes its own.
## run_substeps(first, count) is the twin's (LiquidTwinSolver.
## run_substeps; design 6.4, exact P5; plan Task 20). It records the
## call's opening check and then, for each of the `count` substeps, the
## dispatches of a substep (LiquidDispatchPlan.substep_rows: the spigot's
## stage when the spigot is on, stages 1 to 15, the turn), and submits
## them once: one submit a call, whatever the count, and no wait. The
## twin decides at each substep whether it is skipped; here the call is
## recorded before any substep runs, so the rule is read in two places,
## which LiquidSubstepDriver's header sets out: on the device every stage
## of a substep returns at once when the driver's words say the substep
## is slept through, and the turn counts it as skipped, so the rest of a
## call is skipped as the twin skips it; and on the CPU a call is not
## dispatched at all when the solver is known to be asleep, not woken and
## the spigot off. What the CPU knows of the verdict it has from the last
## time it read the driver's words (read_verdict; the boundary's readback
## will feed it, plan Task 21); a call it recorded leaves the verdict
## unknown, and the next call is recorded again, the device deciding.
## The words therefore equal the twin's for any call pattern, one call of
## twelve, six of two or twelve of one, whether or not the verdict is
## read between them. skip_enabled is the twin's test switch of that
## name. substeps_run and substeps_skipped read the device's two
## counters (and wait for it), the second adding the substeps of the
## calls the CPU did not dispatch; nothing on the per-frame path reads
## the device. dispatches_recorded counts the dispatches recorded since
## setup, on the CPU: what a call costs the device in dispatches, and the
## proof that a call the CPU skipped cost none.
##
## The live count (LiquidSubstepDriver's header; the review of Task 18's
## M2). The particle dispatches cover the slots the CPU counts. The
## spigot appends on the device, and the CPU follows it by the twin's own
## law, so its count is the device's after every call with no readback.
## A call whose spawns would pass the capacity is refused before
## anything is recorded, with an error, and runs nothing (the twin's
## buffer grows without bound; what a full pool does is the boundary's
## ruling, plan Task 21). And should the device ever hold more particles
## than a call's dispatches cover, no stage of that call runs: the
## opening check sets a fault that every stage reads first, and the next
## read of the driver's words reports it as an error, takes the device's
## count and clears it. The same read reports the two faults of the
## spigot: a spawn its stage refused because the dispatches did not cover
## it, and a substep that ran with the device's spigot on and no spigot
## stage among its dispatches (ruling R112: the solver's copy of the
## spigot's `on` was off), each made a fault by that substep's turn.
##
## The wait for the device (settle) is taken when the device is next
## needed, and not by each method that needs it: the device takes nothing
## between a submit and the wait for it, so the three places where this
## class touches the device, a write (_write), a read (_read) and a
## dispatch recorded (_record), each take the wait first when a submit is
## out (the gate; plan Task 20, the review of Task 18's M9). A method
## added later reaches the device through one of the three and cannot
## forget it.
##
## set_obstacles uploads the mask when it differs from the one the device
## holds and wakes the solver then (design 6.4, 6.8: the twin's rule; the
## same mask again writes nothing and wakes nothing). The solver keeps a
## copy of the mask it uploaded, so the comparison reads nothing back.
## apply, readback, readbacks_run and layer_bytes are not built: with a
## device each is the base class's error, never a silent default.
##
## cleanup frees the stages' uniform sets, pipelines and shaders, every
## buffer and the device; a solver deleted without it frees them too.

const WORDS := LiquidConstants.PARTICLE_WORDS
const WORD_BYTES := 4
## Particle slots per cell of the grid: the count the boundary's merge
## holds a cell at or under (design 5), the pool's figure in the state
## (LiquidState.POOL_SLOTS_PER_CELL; ruling R108).
const SLOTS_PER_CELL := LiquidState.POOL_SLOTS_PER_CELL
## The two arrays whose buffers are sized by the capacity.
const PARTICLES := "particles"
const CELL_PARTICLES := "cell_particles"
const OBSTACLE := "obstacle"
## The buffer of the substep driver's words (LiquidSubstepDriver), under
## the name a stage declares it by.
const DRIVER := "driver"
## The word of the push block that selects the part of a stage file a
## dispatch runs (LiquidDispatchPlan.dispatches_of names the part), and
## the five words after it that a dispatch sets with it (the header's
## list): whether its substep may be slept through, the particle slots
## its substep's dispatches cover, the substep's index, and the low and
## the high word of the tick index.
const PUSH_PART_WORD := 26
const PUSH_SKIP_WORD := 27
const PUSH_LIVE_WORD := 28
const PUSH_SUBSTEP_WORD := 29
const PUSH_TICK_LO_WORD := 30
const PUSH_TICK_HI_WORD := 31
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
	"part", "skip_enabled", "live", "substep", "tick_lo", "tick_hi"]

## The twin's test switch of P5 (LiquidTwinSolver.skip_enabled): false runs
## every substep whatever the verdict, so that a test can compare the
## states with and without the skip.
var skip_enabled := true

var _rd: RenderingDevice = null
## The storage buffers by name: one per row of buffer_rows, the scalars'
## and one per row of scratch_rows.
var _buf: Dictionary[String, RID] = {}
var _rows: Array[Array] = []
var _push := PackedByteArray()
## The stages by file name: the shader, its pipeline, its uniform set as
## its declarations name it and, for a file of LiquidDispatchPlan.EXCHANGED,
## the set with its two arrays exchanged.
var _shader: Dictionary[String, RID] = {}
var _pipeline: Dictionary[String, RID] = {}
var _uniform_set: Dictionary[String, RID] = {}
var _exchanged_set: Dictionary[String, RID] = {}
## The dispatches of one substep (LiquidDispatchPlan.substep_rows), with
## the spigot off and with it on, and of a call's opening check.
var _substep_rows: Array[Array] = []
var _substep_rows_on: Array[Array] = []
var _open_rows: Array[Array] = []
## The CPU's side of the substep driver: the live count, the spigot's
## three words, the wake and the verdict as last read.
var _drv := LiquidSubstepDriver.new()
## The obstacle mask the device holds, as last uploaded.
var _mask := PackedInt32Array()
## Whether a submit is waiting for its sync (settle).
var _submitted := false
## The dispatches recorded since setup (dispatches_recorded).
var _recorded := 0
var _width := 0
var _height := 0
var _sub_cap := 0
var _capacity := 0
var _run_seed := 0
## The tick index the last load set (the apply will set it, plan Task 21):
## the spigot's spread draws are keyed by it (design 6.7; ruling R30), so
## the save carries it.
var _tick := 0
## The fault LiquidStateRange found in the state last uploaded, "" when it
## is in range: while there is one no stage runs.
var _range_fault := ""


static func capacity_of(width: int, height: int) -> int:
	## The particle slots of a width by height grid, every cell at
	## SLOTS_PER_CELL: the state's own figure (LiquidState.capacity_of, the
	## one definition; ruling R108), so the buffer's size is the bound the
	## twin obeys.
	return LiquidState.capacity_of(width, height)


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
	## the spigot's, the boundary's, then the six words a dispatch sets in
	## its own copy of the block (_blocks_of), 0 here: the part of a stage
	## file, the skip's switch, the slots covered, the substep's index and
	## the tick's two words. 32 words, 128 bytes.
	return PackedInt32Array([
		width, height, sub_cap, capacity,
		run_seed & LiquidMath.MASK32, (run_seed >> 32) & LiquidMath.MASK32,
		LiquidConstants.SUBSTEPS_PER_TICK, LiquidConstants.VEL_CAP_Q, LiquidConstants.GRAVITY_SUBSTEP_Q,
		LiquidConstants.WEIGHT_SHIFT, LiquidConstants.INV_RHO_SHIFT, LiquidConstants.FLUID_FILL_Q,
		LiquidConstants.DENSITY_STIFFNESS_Q, LiquidConstants.P_SETTLE_Q, LiquidConstants.VISC_RATE_DEN,
		LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.REST_SPEED_Q, CellWorld.LIQ_MIN_Q,
		LiquidConstants.SPAWN_AMOUNT_Q, LiquidConstants.SPIGOT_SPREAD_Q, CellWorld.T_AMBIENT_Q,
		LiquidConstants.MERGE_SLOTS, LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, LiquidConstants.SPLIT_OFFSET_Q,
		0, 0, 0, 0, 0, 0,
	])


func setup(width: int, height: int, props: CellProps, run_seed: int) -> void:
	## The shape, the list and the constants of a width by height grid
	## with props' substance table and the run seed; then the device and,
	## when there is one, every buffer at zero, the scratch and the driver's
	## words too, the state a twin holds after its setup uploaded (the
	## substance table, LiquidState.set_substance_table, the construction
	## the twin shares, no particle, no obstacle, the spigot off; the
	## driver awake and not woken, as a fresh twin's) and the stages
	## compiled,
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
	_range_fault = ""
	_recorded = 0
	_drv = LiquidSubstepDriver.new()
	_mask = PackedInt32Array()
	_mask.resize(_width * _height)
	_rows = buffer_rows(_width, _height, _sub_cap, _capacity)
	_push = push_words(_width, _height, _sub_cap, _capacity, _run_seed).to_byte_array()
	_substep_rows = LiquidDispatchPlan.substep_rows(false)
	_substep_rows_on = LiquidDispatchPlan.substep_rows(true)
	_open_rows = LiquidDispatchPlan.dispatches_of(LiquidDispatchPlan.OPEN)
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
	_buf[DRIVER] = _zero_buffer(LiquidSubstepDriver.WORDS)
	made = made and _buf[DRIVER].is_valid()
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


func upload_state(s: LiquidState, asleep: bool = false, woken: bool = false) -> void:
	## Writes s to the buffers: every array of the list from its first
	## word (the particle buffer and cell_particles as far as the state
	## fills them; what lies beyond is not state) and the scalars buffer.
	## A state upload_refusal names a fault in is not taken: the fault is
	## an error and nothing is written. A state that is taken is asked for
	## the range of the words a stage indexes by (LiquidStateRange.fault),
	## and the answer is kept: such a state goes up and comes back like any
	## other, and no stage runs on it (range_fault). The driver's verdict
	## and wake are not words of the state, so the upload sets them as the
	## caller says the twin's driver has them: `asleep` its _asleep and
	## `woken` its _woken, by default a fresh twin's, awake and not woken,
	## which is also what a load leaves (a loaded solver runs its next
	## substep, P5). A fault the device held is cleared, the counters
	## stay, and the solver's copies of the live count, the spigot's words
	## and the obstacle mask become the state's.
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
	_drv.take_state(s, asleep, woken)
	_write(DRIVER, _drv.upload_words())
	_mask = s.obstacle.duplicate()


func download_state() -> LiquidState:
	## Reads the buffers into a new LiquidState of the solver's shape: the
	## scalars first (live, flag, the spigot sums, the spigot's fields, on
	## as a bool, and the lists' length), then every array of the list,
	## the particle buffer's live * PARTICLE_WORDS words, cell_particles'
	## listed words and every other array whole. null without a device;
	## null with an error when the scalars read back name more particles
	## than the buffers hold or when the device fails a read: a state is
	## whole or it is not handed out. The driver's words are read with it
	## (_sync), so a fault the device holds is reported here too, and the
	## solver's copies of the live count and the spigot's words become the
	## device's.
	if _rd == null:
		return null
	if _sync().is_empty():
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
	_take_scalars(scalars)
	return s


func set_obstacles(mask: PackedInt32Array) -> void:
	## Uploads the obstacle mask, 1 per wall cell (design 6.8), into the
	## obstacle buffer and wakes the solver, when any cell differs from the
	## mask the device holds (design 6.4; the twin's set_obstacles: a
	## changed mask wakes, the same mask again wakes nothing, and here
	## writes nothing). The comparison is with the solver's own copy of
	## the mask it last uploaded: nothing is read back. A mask that is not
	## cell_count long is an error and nothing is written.
	if _rd == null:
		return
	if mask.size() != _width * _height:
		push_error("LiquidGpuSolver.set_obstacles: the mask holds %d cells, the grid %d" % [mask.size(), _width * _height])
		return
	if mask == _mask:
		return
	_write(OBSTACLE, mask)
	_mask = mask.duplicate()
	_wake()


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
	## The live count as the solver holds it: the state's at an upload or a
	## download, moved on through every call recorded since by the
	## spigot's law (LiquidSubstepDriver), with no readback; 0 without a
	## device.
	return _drv.live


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
	## Runs the substeps first to first + count - 1 of the current tick,
	## or skips them, as the twin does (the header's paragraph). Nothing is
	## dispatched when the solver is known to be asleep, not woken and the
	## spigot off: the substeps are counted as skipped. Else the call's
	## opening check and the dispatches of every substep are recorded in
	## order and submitted once, with no wait (the gate takes it when the
	## device is next needed), and the device skips what the twin skips.
	## A negative index or count, an index past a signed word (the
	## spigot's draws are keyed by it, as one word) and a call whose
	## spawns would pass the particle capacity are errors and run nothing;
	## a count of 0 runs nothing. A no-op without a device.
	if _rd == null:
		return
	if first < 0 or count < 0:
		push_error("LiquidGpuSolver.run_substeps: a negative index or count (%d, %d)" % [first, count])
		return
	if _refuses_stages("run_substeps"):
		return
	if count == 0:
		return
	if first + count - 1 > LiquidMath.I32_MAX:
		push_error("LiquidGpuSolver.run_substeps: the substeps %d to %d pass a signed word" % [first, first + count - 1])
		return
	if _drv.skips_call(skip_enabled):
		_drv.skip_call(count)
		return
	var lives := _drv.lives_of_call(count)
	if lives[count - 1] > _capacity:
		push_error("LiquidGpuSolver.run_substeps: the spigot would append %d particles in the substeps %d to %d, past the capacity of %d (%d are held); no substep is run" % [
			lives[count - 1] - _drv.live, first, first + count - 1, _capacity, _drv.live])
		return
	var opening := _blocks_of(skip_enabled, _drv.live, first)
	for row in _open_rows:
		_record(row, opening, _drv.live)
	var rows := _substep_rows_on if _drv.spigot_on else _substep_rows
	for k in range(count):
		var blocks := _blocks_of(skip_enabled, lives[k], first + k)
		for row in rows:
			_record(row, blocks, lives[k])
	_drv.call_recorded(count)
	_submit()


func run_stage(stage_name: String, substep: int = 0) -> void:
	## Runs one stage (LiquidDispatchPlan.dispatches_of), its dispatches
	## recorded in order, submitted and waited for: the parity harness's
	## step, a stage of the twin against a stage here on the same state.
	## The stage runs whatever verdict and wake the driver's words hold
	## (its block's skip_enabled is 0); a fault the device holds still
	## halts it, as it halts every stage (idle), until a read reports and
	## clears it. `substep` is the substep's index within the tick, which
	## the spigot's stage alone reads. The solver's own copies
	## follow what the stage does on the device: the spigot's stage moves
	## the live count and the carry on by the law, and the turn consumes
	## the wake and leaves the verdict unknown. A name that is no stage, a
	## negative index or one past a signed word, and a spawn past the
	## capacity are errors and run nothing. A no-op without a device.
	if _rd == null:
		return
	var rows := LiquidDispatchPlan.dispatches_of(stage_name)
	if rows.is_empty():
		push_error("LiquidGpuSolver.run_stage: `%s` is no stage of the solver" % stage_name)
		return
	if substep < 0 or substep > LiquidMath.I32_MAX:
		push_error("LiquidGpuSolver.run_stage: the substep %d is negative or past a signed word" % substep)
		return
	if _refuses_stages("run_stage"):
		return
	var covered := _drv.live
	if stage_name == LiquidDispatchPlan.SPIGOT:
		covered = _drv.lives_of_call(1)[0]
		if covered > _capacity:
			push_error("LiquidGpuSolver.run_stage: the spigot would append %d particles, past the capacity of %d (%d are held); the stage is not run" % [
				covered - _drv.live, _capacity, _drv.live])
			return
	var blocks := _blocks_of(false, covered, substep)
	for row in rows:
		_record(row, blocks, covered)
	_submit()
	settle()
	if stage_name == LiquidDispatchPlan.SPIGOT:
		_drv.spawn_recorded(1)
	elif stage_name == LiquidDispatchPlan.TURN:
		_drv.turn_recorded()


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
	var blocks := _blocks_of(false, _drv.live, 0)
	for row in LiquidDispatchPlan.jacobi_rows(iterations):
		_record(row, blocks, _drv.live)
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


func read_verdict() -> bool:
	## Reads the driver's words from the device (it waits for what was
	## submitted) and returns the verdict, the twin's _asleep: whether the
	## last substep that ran left its flag clear. What it reads becomes
	## what the solver knows, so that the next call is not dispatched at
	## all when the solver is asleep, not woken and the spigot off. The
	## boundary's readback will read the same words (plan Task 21); until
	## then this is the parity harness's step and the caller's choice. A
	## fault the device holds is reported as an error. False without a
	## device or when the device fails the read.
	if _rd == null:
		return false
	var words := _sync()
	return not words.is_empty() and words[LiquidSubstepDriver.D_ASLEEP] != 0


func substeps_run() -> int:
	## The substeps run since setup, the device's counter (it waits for
	## what was submitted); 0 without a device or when the device fails
	## the read. The read is of the driver's words (_sync), so it is not
	## without effect: it makes the verdict known to the solver, and a
	## fault the device holds is reported as an error, the solver takes
	## the device's live count and spigot's words for its own, and the
	## fault is cleared.
	if _rd == null:
		return 0
	var words := _sync()
	return 0 if words.is_empty() else LiquidSubstepDriver.substeps_run(words)


func substeps_skipped() -> int:
	## The substeps skipped since setup: the device's counter of those it
	## slept through (it waits for what was submitted) and those of the
	## calls the solver did not dispatch; 0 without a device or when the
	## device fails the read. Like substeps_run it reads the driver's
	## words (_sync): the verdict becomes known, and a fault is reported,
	## mended in the solver's copies and cleared.
	if _rd == null:
		return 0
	var words := _sync()
	return 0 if words.is_empty() else _drv.substeps_skipped(words)


func dispatches_recorded() -> int:
	## The dispatches recorded since setup, by every method that records
	## one (_record): 1 for a call's opening check and, for each of its
	## substeps, the dispatches of LiquidDispatchPlan.substep_rows, whether
	## the device then runs the substep or sleeps through it; none for a
	## call the solver did not dispatch. Counted on the CPU: it reads
	## nothing. 0 without a device.
	return _recorded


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
	_recorded = 0
	_drv = LiquidSubstepDriver.new()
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


func _blocks_of(may_skip: bool, covered: int, substep: int) -> Array[PackedByteArray]:
	## The push blocks of the dispatches of one substep, one per part of a
	## stage file (LiquidDispatchPlan.PARTS): the solver's block with the
	## six words a dispatch sets, the part, whether the substep may be
	## slept through, the particle slots its dispatches cover, its index
	## within the tick and the tick's two words.
	var blocks: Array[PackedByteArray] = []
	for part in range(LiquidDispatchPlan.PARTS):
		var block := _push.duplicate()
		block.encode_s32(PUSH_PART_WORD * WORD_BYTES, part)
		block.encode_s32(PUSH_SKIP_WORD * WORD_BYTES, 1 if may_skip else 0)
		block.encode_s32(PUSH_LIVE_WORD * WORD_BYTES, covered)
		block.encode_s32(PUSH_SUBSTEP_WORD * WORD_BYTES, substep)
		block.encode_u32(PUSH_TICK_LO_WORD * WORD_BYTES, _tick & LiquidMath.MASK32)
		block.encode_u32(PUSH_TICK_HI_WORD * WORD_BYTES, (_tick >> 32) & LiquidMath.MASK32)
		blocks.append(block)
	return blocks


func _record(row: Array, blocks: Array[PackedByteArray], covered: int) -> void:
	## Records one dispatch, a row of LiquidDispatchPlan.dispatches_of, as
	## a compute list of its own: the stage file's pipeline, its uniform
	## set, the declared one or the exchanged one as the row says, the
	## push block of the row's part among its substep's blocks
	## (_blocks_of), and the groups of what the row covers, the particle
	## slots being `covered`, the count the blocks were made with. The
	## gate: a submit that is still out is waited for first (the device
	## takes no dispatch between a submit and its wait).
	settle()
	var file_name: String = row[0]
	var part: int = row[1]
	var over: int = row[2]
	var which: int = row[3]
	var block := blocks[part]
	var groups := LiquidDispatchPlan.groups_of(over, _width, _height, covered)
	var uniform_set := _exchanged_set[file_name] if which == LiquidDispatchPlan.SET_EXCHANGED else _uniform_set[file_name]
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline[file_name])
	_rd.compute_list_bind_uniform_set(list, uniform_set, 0)
	_rd.compute_list_set_push_constant(list, block, block.size())
	_rd.compute_list_dispatch(list, groups[0], groups[1], 1)
	_rd.compute_list_end()
	_recorded += 1


func _wake() -> void:
	## The twin's _woken = true, on the CPU's side and on the device's: the
	## next substep runs whatever the verdict.
	_drv.wake()
	_write(DRIVER, PackedInt32Array([1]), LiquidSubstepDriver.D_WOKEN)


func _sync() -> PackedInt32Array:
	## Reads the driver's words from the device and makes them what the
	## solver knows (LiquidSubstepDriver.take_words): the verdict and the
	## wake. A fault among them is an error that says what halted the
	## substeps; the solver then takes the device's live count and
	## spigot's words for its own, which is what the fault says they were
	## not, and clears the fault on the device, so that the next call
	## runs. Returns the words, empty when the device fails the read.
	var words := _read(DRIVER, LiquidSubstepDriver.WORDS)
	if words.size() != LiquidSubstepDriver.WORDS:
		return PackedInt32Array()
	var held := _drv.live
	var fault := _drv.take_words(words)
	if fault != "":
		var scalars := _read(SCALARS_BUFFER, SCALAR_WORDS)
		if scalars.size() == SCALAR_WORDS:
			_take_scalars(scalars)
		push_error("LiquidGpuSolver: the substeps were halted: %s (the solver counted %d particles, the device holds %d); no stage ran from the fault on" % [
			fault, held, _drv.live])
		_write(DRIVER, PackedInt32Array([0, 0]), LiquidSubstepDriver.D_FAULT)
	return words


func _take_scalars(scalars: PackedInt32Array) -> void:
	## Makes the live count and the spigot's on, rate and carry as read
	## from the scalars' buffer the solver's own.
	var spigot_at := SCALARS.size()
	_drv.take_scalars(scalars[SCALARS.find("live")], scalars[spigot_at + SPIGOT_KEYS.find(SPIGOT_ON)] != 0,
		scalars[spigot_at + SPIGOT_KEYS.find("rate_q")], scalars[spigot_at + SPIGOT_KEYS.find("carry")])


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


func _write(buffer_name: String, values: PackedInt32Array, at_word: int = 0) -> void:
	## Writes the words to the buffer from its word `at_word` on, the first
	## by default; nothing for no words. The gate: a submit that is still
	## out is waited for first.
	if values.is_empty():
		return
	settle()
	var err := _rd.buffer_update(_buf[buffer_name], at_word * WORD_BYTES, values.size() * WORD_BYTES, values.to_byte_array())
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
