class_name LiquidGpuFrame
extends RefCounted
## The GPU solver's frame: the device and what lies on it (liquids design
## 2026-11-02, sections 3, 4, 8 and 13; exact S1 to S6; plan Tasks 17 to
## 20; cut out of LiquidGpuSolver in plan Task 21a along the seam the
## review of Task 20 named, the device against what is run on it, ruling
## R106). A local RenderingDevice holding one storage buffer per
## LiquidState array under the array's name and in the array's int32
## layout, so that a GLSL stage reads the words the twin's stage reads, at
## the same offsets; the state's scalars; the buffers that are no state;
## the constants; the stages compiled, each with its pipeline and its
## uniform set; a state's arrays and scalars going up and coming back;
## and the three doors through which anything reaches the device (the
## gate). The frame is the only code that holds the device: the solver,
## which decides what is run and what the CPU knows of it (the substep
## driver, the range of an uploaded state, the hash, the save and the
## load), holds a frame and no device, so a method added there reaches
## the device through a door or not at all. The frame knows nothing of
## the driver's rule: it writes, reads and records what it is told. Its
## errors are worded under the solver's name, LiquidGpuSolver, the class a
## user names and reads an error of.
##
## The device. setup makes the device (RenderingServer.
## create_local_rendering_device). A run without one, headless or on a
## machine with no GPU, leaves the frame without it: available() is false
## and the solver makes every method a no-op that returns the neutral
## value. The shape and the push constant block are the frame's either
## way. The doors (write, read, record) and submit are for a frame that
## is available: the solver asks first.
##
## The buffers (design 13: the builder's layouts). buffer_rows is the one
## list: a row per LiquidState array with the words its buffer holds, read
## by setup, write_state, read_state and the parity harness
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
## int32 words (scalar_words): SCALARS in order (live, flag,
## spigot_amount, spigot_energy), then the spigot's SPIGOT_KEYS in order
## (on as 0 or 1), then the length of cell_particles (the twin's lists
## keep the length their last build gave them, which a later compaction
## leaves behind the live count; the stage that builds the lists sets
## it), the rest 0. They are on the device because the stages change them
## between two readbacks: the spigot's stage appends and moves live,
## keeps its carry and its sums, and the flag turns with every substep
## run. The shape (SHAPE) is setup's and cell_count follows from it. In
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
##       int reserved_12; int p_settle_q; int visc_rate_den;
##       int flip_num; int flip_den; int rest_speed_q; int liq_min_q;
##       int spawn_amount_q; int spigot_spread_q; int t_ambient_q;
##       int merge_slots; int merge_above; int split_below;
##       int split_offset_q; int part; int skip_enabled;
##       int live; int substep; int tick_lo; int tick_hi; };
## as liquid_grid.glslinc declares it for every stage. The first 26 words
## are the frame's for its life (word 12, reserved_12, is 0: it carried
## the density correction's stiffness until the settling plan's Task 16
## took the correction out of stage 7, and keeps its place so that no
## other word moves); the last six are a dispatch's own
## (PUSH_PART_WORD to PUSH_TICK_HI_WORD, set in a copy of the block for
## the dispatches of one substep, blocks_of): the part of a stage file it
## runs, whether its substep may be slept through, the particle slots its
## substep's dispatches cover, the substep's index and the tick's two
## words (the spigot's draws are keyed by both; design 6.7).
## JACOBI_ITERATIONS is not in it: it is the number of dispatches, the
## CPU's. The block is full.
##
## The state up and back. write_state writes every array and the scalars
## of a LiquidState; upload_refusal says beforehand, in words, why a state
## cannot be taken (another shape, more particles than the capacity, an
## array of another size than its buffer, a scalar that fits no signed
## word: design B1), and the solver writes nothing of a state it names a
## fault in. read_state reads every buffer into a new LiquidState: the
## scalars first, then the particle buffer's words under the live count
## and cell_particles' under its length, every other array whole; a read
## the device fails is an error and no state at all, never a state with
## an array missing or one of words the device did not hand (the seal,
## below: every one of its reads is checked by itself). read_state is
## the download's (the parity harness's), the hash's, the save's, the
## load's and the slow readback's (LiquidGpuSolver._download); write_state
## is the slow readback's alone, which alone of them runs within a tick
## (a readback whose dispatches did not cover the state: the merge run on
## the CPU and the state written back), and an upload goes up by
## write_state_over (design 8, P7: the hash and the save never per tick).
## A readback or a save walks the state's rows (buffer_rows), never every
## buffer the frame holds.
##
## The buffers that are no state (non_state_rows; exact S5: sized once).
## Twelve buffers beside the state's: the ten below and the liquid
## layer's two, LAYER_MERGE and LAYER (the paragraph on the liquid layer's
## two buffers, below). u_src and v_src, a word per u face
## and per v face: the copies of the two lattices that the twin's
## viscosity takes before it writes a face (LiqViscosity.run's
## duplicates), which a stage can only keep in a buffer; the stage that
## reads them writes every word of them first, in the dispatch before.
## `driver`, the eight words of the substep driver
## (LiquidSubstepDriver: the twin driver's _asleep and _woken, held on the
## device as such, the fault that halts the substeps, the spigot's mark
## and the counts of substeps run and skipped), which the solver writes
## and reads through the doors. And `readback`, the one buffer the
## boundary's stages pack the readback into (LiquidReadbackLayout: the
## header with the driver's words, the merge's slots, the velocity field
## and the two lists), which the solver reads with one call a tick
## (read_bytes; ruling R88: a read call costs about as much whatever its
## size). And `settle_orders`, the flat settle law's order words (settling
## amendment 3, S26; its Task F8): SETTLE_ORDER_WORDS a particle slot,
## which the plan stage writes and the apply stage carries out and clears.
## The plan clears the six words of every particle of the cell lists
## before it reads any (liq_settle_plan.glsl, the order words a plan
## finds; Task F9), as the twin's phase clears its array, so no word left
## from elsewhere reaches a plan or an apply; behind a phase's apply every
## word of the slots in use is 0. A fresh buffer is all 0, and the CPU
## writes and reads it only in the parity harness. (The first law's
## scratch, `settle_work`, left with its stage at Task F9.) It is the one
## of these whose name a LiquidState array has: LiquidState.STAGE_WORK
## names the twin's array of the same words, a stage's working memory and
## no state (ruling R406), which buffer_rows leaves out. And the five of the boundary's apply
## (LiquidApplyLayout, plan Task 21b): `edits` and `spawns`, which the
## apply writes before it records, and `compaction`, `moved` and
## `splits`, the scratch of its stages. No LiquidState array but a stage
## work array has their names: write_state and read_state do not touch
## them and the parity harness does not compare them.
##
## The stages (plan Tasks 18 to 21a). A stage file is
## res://src/shaders/liquids/<name>.glsl (LiquidDispatchPlan.STAGE_FILES),
## compiled at setup by LiquidShaders with one pipeline each and one
## uniform set, the declared one (SET_DECLARED), and a second of one of
## three kinds where the plan asks it: the exchanged set of a file whose
## dispatches exchange two of its buffers (SET_EXCHANGED, the pressure's,
## below), the layer's set of each of the two merge files (SET_LAYER, the
## liquid layer's paragraph) and, for the stamp's stage, a set a buffer it
## stamps (LiquidDispatchPlan.SEAL_FILE, the seal's paragraph). What a stage binds is read from its
## own text (LiquidShaders.bindings_of): the buffer declared at binding b
## of set 0 is named by the array it declares, the name of a LiquidState
## array and so of a buffer here (the Scalars block is the scalars'
## buffer), so the declarations of a stage are the one list of what it
## binds and a name that is no buffer fails setup. Which stages a substep
## runs, the dispatches each is made of ([stage file, part, what the
## dispatch covers, which uniform set], the part a word of the push
## block, PUSH_PART_WORD, by which a file that holds more than one pass
## selects it) and the workgroups a dispatch covers are the dispatch
## plan's (LiquidDispatchPlan: static, with no device); record takes a row
## of the plan as the solver hands it. Every dispatch is a compute list
## of its own, so that the device orders them by what each reads and
## writes and a stage sees what the stage before it wrote.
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
## The liquid layer's two buffers (liquids design 7.6; plan Task 23b).
## The layer is made by the merge's scatter and compaction and then
## liq_layer (LiquidDispatchPlan.layer_rows). The two merge files declare
## the readback buffer, where a readback's build packs its slots; the
## layer's runs of them go on a second uniform set of each, the plan's
## third kind of set (LiquidDispatchPlan.LAYER_SETS, SET_LAYER), in which LAYER_MERGE, a
## buffer of the readback's size that no readback reads, is bound where
## they declare `readback`: so a layer writes no word of the readback
## buffer, whose words a held readback and the build's seal are read from.
## The merge's scratch (the eight merge_* rows of the state) they write as
## a readback's merge does, and liq_layer reads LAYER_MERGE's slot
## columns and writes LAYER, a word a cell, the four bytes of the cell in
## the order the renderer takes them. Both are no state (non_state_rows).
##
## The gate. The wait for the device (settle) is taken when the device is
## next needed, and not by each method that needs it: the device takes
## nothing between a submit and the wait for it, so the three doors
## through which this class touches the device, a write (write, and an
## upload's write_over), a read (read_bytes, and read, which is its bytes
## as words) and a dispatch recorded (record), each take the wait first
## when a submit is out (plan Task 20, the review of Task 18's M9). The
## flag of a submit that is out, the submit, the wait and the three doors
## are one piece, here: a method of the solver reaches the device through
## a door and cannot forget the wait. recorded() counts the dispatches of
## the plan recorded since setup, reads() the reads of the device a
## method asked for, stamped() the dispatches that stamped a plain read,
## proofs() the proofs asked before a write and proof_reads() the reads
## they made, all on the CPU. The last three are counted apart from the
## first two: what a method costs in dispatches and reads does not move
## with the length of a wait.
##
## The seal (rulings R140 of 2026-11-12 and R154 of 2026-11-15; the safety
## item's part 2). The wait can fail and the device says nothing: its sync
## returns no result, and a read behind a failed wait comes back at its
## full size all the same. What it then holds was put on record by a probe
## that stalls the device (tests/perf/liquids/device_stall/stall_probe.gd;
## its record tests/perf/liquids/REPORT.md, the stall probe's sections): on Metal, whose driver gives a wait up after a
## second, every byte 0 in most reads and the buffer's true words in some
## (a read of a buffer the stalled work leaves alone may be answered all
## the same); and on Vulkan, where no wait gave up, a read the driver
## refused came back as the words of an earlier read. The engine's own
## word of a failed wait is a line of its editor binary: an exported game
## logs nothing. None of it can be told from a buffer's own words by a
## read's size, all a read was checked by until then. So no read is
## believed by its size: every read must bring one word that was chosen
## for it and that the device could only hand back by doing the read, and
## it is checked here, in the one read of the device (_fetch), before a
## byte is handed on (seal_fault). The word is a spread word (nonce_after:
## the minimal standard generator's row over 1 to 2^31 - 2, never 0 and no
## word twice in its whole period; the frames of a process share the row),
## so that zeros and the words of an earlier read are both told from the
## read asked for, and a stale data word equals it by chance and not by
## being a small count. Where it stands (the seal's word of a buffer,
## _seal_at) and who stamps it:
##   - every buffer but the readback's is made one word longer than its
##     row says, and that last word is the seal's: no stage of the solver
##     addresses it (a stage indexes a buffer by the cells, the faces, the
##     slots or the words its row counts) and no state holds it. Before
##     such a buffer is read the frame records one dispatch of one
##     invocation that stores a fresh word there (_stamp: the stage
##     liq_seal on a uniform set of its own for the buffer, the word and
##     its place in the push block), behind whatever is out, and reads the
##     buffer through that word, whatever part of it was asked for: the
##     two capacity buffers are read whole for the words under a live
##     count;
##   - the readback buffer is read once a tick and nothing may be added to
##     that read, so its word is a word of its header that its last stage
##     stores (LiquidReadbackLayout.RB_NONCE): readback_blocks chooses the
##     word for a build and hands it to the build's dispatches in their
##     push blocks, the stage that writes the header stamps it, and the
##     read behind the build must bring it (_awaited). A buffer the build
##     did not reach holds the stamp of the build before, or the word of a
##     plain read. The word stays awaited until a read brings it or a
##     state goes up, so a build that a failed read lost is still told,
##     late, from one that never ran. A read of the readback buffer with
##     no build awaited (the save's, of the header's first words) is
##     stamped by the frame's own dispatch, at the header's word, as any
##     other buffer's.
## A read stages nothing (ruling R154 (1)): until it the frame wrote the
## word of a plain read itself, and a write is staged (the next
## paragraph); the read that finds a loss is made before the loss is
## known, and its word then lay on the bytes of a write the device had
## yet to take.
## A read that fails the check is an error that names the buffer, the
## word chosen and the word found, and comes back empty, as one of a
## wrong size does (failed_read hands its text to the solver, which
## takes nothing from it and is lost: LiquidGpuSolver's header). The word
## enters no LiquidState, no hash, no save and no BridgeReadback: read
## hands out the words asked for and the unpacking reads the header's
## named words alone.
## What a read that brings its word proves, and what it does not. It
## proves that the device ran the stamp's dispatch and, behind it, the
## read's copy; and since the device orders its work by the buffers each
## step uses, that every step submitted before them and using that
## buffer has run. It does not prove more. The readback's stamp is
## among the first stores of the build's last dispatch (the header's, in
## the invocation of row 0) and not its last act: it
## tells a build the device never reached from one it did, and not a
## last dispatch that ended midway (a submit that ended in an error
## would carry the stamp; no record shows such an end). And the engine
## hands a read's bytes on when its own wait returns, given up or not, so
## a copy still in flight at that instant could be read in part with the
## word already there (the readback's word stands near the front of what
## is read, every other buffer's at its end): the window is the copy's
## length, and no run on record met it.
##
## No write behind a wait that gave up (ruling R154 (2)). The engine keeps
## the bytes of a write on a staging block until the device copies them,
## and takes a wait that gave up for a frame that ended: the next write
## staged then lies on the block's first bytes again, where the bytes of a
## write the device has not taken yet may still lie (the record:
## tests/perf/liquids/REPORT.md, the stall probe's "Part 4: a write that
## waits"). The device does not say that a wait gave up. The
## sign taken is the wait's length: on the driver on record a wait that
## gave up took the engine's whole second, 1000 to 1002 ms each time, and
## on the other none gives up. A wait of DOUBT_USEC, half a second, or
## more, a submit's (settle) or a read's own (_fetch), puts every write
## staged before it in doubt, and the doubt stands until a proof; a
## shorter wait, with no doubt standing, says the device took them all.
## In doubt nothing is staged before a proof (_prove): stamped reads,
## which stage nothing, of the driver's seal and the scalars' first (every
## submit of the solver's holds a stage that binds one of the two, so a
## device that is still out with one fails at one of them) and then of
## the seal of every buffer a write was staged to; each proves that the
## device ran everything submitted that uses its buffer, the staged write
## among it, and no more: a read of a buffer the work that is out leaves
## alone may be answered (the record's 4 c: the driver's seal was read
## rightly behind a stall that bound the scalars, whose seal was not), so
## one seal is no proof. A proof that fails stages nothing, says why
## (failed_read) and is the solver's loss. write and write_state are the
## doors that prove; write_over and write_state_over are an upload's, the
## one write that may go up behind what is out, since it rewrites every
## buffer a waiting write could have spoiled (LiquidGpuSolver.upload_state
## lists them). What the sign cannot see: a driver whose wait gives up in
## under half a second, and a wait that returns before its work is done
## for another reason than giving up. Neither is on record.
##
## A test's alone. Four members (_spared, _failing, _stale, _giving_up):
## the reads to come that are handed on as they are, then those handed on
## as a device that failed its wait hands them, and as one that did not
## run them does; and the waits to come that are taken for waits that
## gave up; so that a test puts a failed read at any read of the solver,
## and a doubt before any write, without stalling the device. No file of
## src sets them but this one's own resets: the seam guard
## (tests/unit/test_static_guards.gd) lets none reach a private member of
## another object, by a dot or by name, and holds the four names to this
## file.
##
## cleanup frees the stages' uniform sets, pipelines and shaders, every
## buffer and the device; a frame deleted without it, its solver dropped,
## frees them too.

const WORDS := LiquidConstants.PARTICLE_WORDS
const WORD_BYTES := 4
## The two arrays whose buffers are sized by the capacity.
const PARTICLES := "particles"
const CELL_PARTICLES := "cell_particles"
const OBSTACLE := "obstacle"
## The buffer of the substep driver's words (LiquidSubstepDriver), under
## the name a stage declares it by.
const DRIVER := "driver"
## The buffer the boundary's readback is packed into and read from in one
## call (LiquidReadbackLayout; ruling R88), under the name a stage declares
## it by.
const READBACK := "readback"
## The flat law's order words (non_state_rows; LiquidState.STAGE_WORK's
## array of the same name and words, SETTLE_ORDER_WORDS a slot).
const SETTLE_ORDERS := "settle_orders"
## The liquid layer's two buffers (the header's paragraph; non_state_rows):
## the slots the layer's merge packs, in the readback's layout, and the
## layer, a word a cell, under the names the stages declare them by.
const LAYER_MERGE := "layer_merge"
const LAYER := "layer"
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
## The word of the push block that carries the word chosen for a read
## (the seal): in the dispatches of a readback the word chosen for the
## build (readback_blocks), in the dispatch that stamps a plain read the
## word chosen for that read (_stamp). It is the substep's word, which
## those dispatches, belonging to no substep, leave free; the block is
## full. And the word that carries the place of the buffer's seal in the
## stamp's dispatch: the slots' word, free there for the same reason.
const PUSH_NONCE_WORD := PUSH_SUBSTEP_WORD
const PUSH_SEAL_AT_WORD := PUSH_LIVE_WORD
## The row of words chosen for the reads (nonce_after): the minimal
## standard generator's step and modulus (a word times 48_271 modulo the
## prime 2^31 - 1: every word of 1 to 2^31 - 2 once in a period), and the
## word the row starts from, the generator's ten-thousandth from 1 (its
## published check value), so that the first words of a process are no
## small counts either.
const NONCE_STEP := 48_271
const NONCE_MODULUS := 2_147_483_647
const NONCE_FIRST := 399_268_537
## The length of a wait, in microseconds, from which it is in doubt (the
## header: no write behind a wait that gave up): half the second the
## driver on record takes to give a wait up.
const DOUBT_USEC := 500_000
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
	"reserved_12", "p_settle_q", "visc_rate_den", "flip_num", "flip_den", "rest_speed_q", "liq_min_q",
	"spawn_amount_q", "spigot_spread_q", "t_ambient_q", "merge_slots", "merge_above", "split_below", "split_offset_q",
	"part", "skip_enabled", "live", "substep", "tick_lo", "tick_hi"]

var _rd: RenderingDevice = null
## The storage buffers by name: one per row of buffer_rows, the scalars'
## and one per row of non_state_rows.
var _buf: Dictionary[String, RID] = {}
var _rows: Array[Array] = []
var _push := PackedByteArray()
## The stages by file name: the shader, its pipeline, its uniform set as
## its declarations name it and, for a file of LiquidDispatchPlan.EXCHANGED,
## the set with its two arrays exchanged, and for a file of
## LiquidDispatchPlan.LAYER_SETS, the layer's set (the header's paragraph).
var _shader: Dictionary[String, RID] = {}
var _pipeline: Dictionary[String, RID] = {}
var _uniform_set: Dictionary[String, RID] = {}
var _exchanged_set: Dictionary[String, RID] = {}
var _layer_set: Dictionary[String, RID] = {}
## The dispatches recorded since the last submit, or since the last read,
## which runs what was recorded before it (submit_recorded).
var _unsubmitted := 0
## Whether a submit is waiting for its sync (settle).
var _submitted := false
## The dispatches recorded since setup (recorded).
var _recorded := 0
## The reads of the device made since setup (reads).
var _reads := 0
## The submits made since setup (submits).
var _submits := 0
## The word chosen last for a read or a build, by any frame of the
## process (nonce_after): one row for all of them, so that the words of a
## read another frame made are no answer either.
static var _nonce := 0
## The seal's word of each buffer, by name: the word a read of the buffer
## must bring.
var _seal_at: Dictionary[String, int] = {}
## The word the readback's last stage was told to stamp for the build
## recorded last, while no read has brought it; 0 when no build awaits
## its read.
var _awaited := 0
## What the last read of the device said when it failed its check
## (failed_read); "" when the last read was believed, and before any.
var _failed := ""
## The stamps recorded since setup (stamped): the dispatches that store
## the word of a plain read.
var _stamps := 0
## The proofs asked since setup (proofs): the times a write found a wait
## in doubt before it; and the reads they made (proof_reads).
var _proofs := 0
var _proof_reads := 0
## Whether a wait since the last proof took DOUBT_USEC or more (the
## header: no write behind a wait that gave up), and the longest such
## wait, in microseconds, for the line of a proof that fails.
var _doubt := false
var _doubt_usec := 0
## The buffers a write was staged to and is not yet known taken, by name.
var _staged: Dictionary[String, bool] = {}
## The uniform set of the stamp's stage for each buffer, by the buffer's
## name: that buffer bound where the stage declares its one array.
var _seal_set: Dictionary[String, RID] = {}
## What the last read_state said when the scalars it read named more
## particles or longer lists than the buffers hold (out_of_range); ""
## otherwise.
var _unranged := ""
## A test's alone (the header's paragraph). The first three are read in
## this order at every read: the reads to come that are handed on as the
## device hands them; then those that are handed on with every byte 0, as
## a device that failed its wait hands them; then those that are handed
## on under a word one later than the one they bring, as a device that
## did not run them hands the words of an earlier read. And the waits to
## come (of a submit that is out) that are taken for waits that gave up.
var _spared := 0
var _failing := 0
var _stale := 0
var _giving_up := 0
## The shape and the particle capacity, setup's (grid_cells,
## particle_slots).
var _width := 0
var _height := 0
var _sub_cap := 0
var _capacity := 0


static func capacity_of(width: int, height: int) -> int:
	## The particle slots of a width by height grid, every cell at
	## LiquidState.POOL_SLOTS_PER_CELL: the state's own figure
	## (LiquidState.capacity_of, the one definition; ruling R108), so the
	## buffer's size is the bound the twin obeys.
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
		["cell_sub_condensed", keyed],
		["rest_liquid", cells],
		["cell_slab_amount", keyed],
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
		["p_air", cells],
		["cell_start", cells + 1],
		[CELL_PARTICLES, capacity],
		["changed", 2],
		["substance_density", sub_cap],
		["substance_viscosity", sub_cap],
		["substance_capacity", sub_cap],
		["slab_order", sub_cap],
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


static func non_state_rows(width: int, height: int) -> Array[Array]:
	## The buffers that are no state, a row [name, words] per buffer that
	## no LiquidState array stands for (exact S5: sized once, at setup):
	## u_src and v_src, a word per u face and per v face, the copies of the
	## two lattices stage 11 takes before it writes a face (the twin's
	## local duplicates in LiqViscosity.run), which the stage that reads
	## them writes every word of first; the substep driver's words
	## (LiquidSubstepDriver.WORDS), which the solver writes and reads; and
	## the readback buffer (LiquidReadbackLayout.buffer_words), which the
	## boundary's stages pack and the solver reads once a tick; the flat
	## settle law's order words, SETTLE_ORDER_WORDS a particle slot (times
	## capacity_of), the words of LiquidState.settle_orders (a stage work
	## array, no state), cleared by the plan before it reads them; and the
	## five buffers of the boundary's apply (LiquidApplyLayout.rows: the
	## edits and the spawn entries the CPU hands, and the scratch of the
	## compaction and of the splits); and the liquid layer's two (the
	## header's paragraph): LAYER_MERGE, the readback's size, and LAYER, a
	## word a cell. Never part of a state going up or coming back, and
	## never compared.
	var rows: Array[Array] = [
		["u_src", (width + 1) * height],
		["v_src", width * (height + 1)],
		[DRIVER, LiquidSubstepDriver.WORDS],
		[READBACK, LiquidReadbackLayout.buffer_words(width, height)],
		[SETTLE_ORDERS, LiquidConstants.SETTLE_ORDER_WORDS * capacity_of(width, height)],
		[LAYER_MERGE, LiquidReadbackLayout.buffer_words(width, height)],
		[LAYER, width * height],
	]
	rows.append_array(LiquidApplyLayout.rows(width, height))
	return rows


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


static func scalar_words(s: LiquidState) -> PackedInt32Array:
	## The words of the scalars' buffer for the state s: SCALARS in order,
	## the spigot's SPIGOT_KEYS in order (spigot_word), then the length of
	## cell_particles, the rest 0.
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
	return scalars


static func push_words(width: int, height: int, sub_cap: int, capacity: int, run_seed: int) -> PackedInt32Array:
	## The push constant block's words in the order of the GLSL block
	## above: the shape, the run seed's low and high words as 32-bit
	## patterns (FixedMath.hash32 folds 64-bit words), the substep's laws
	## (word 12 among them reserved, 0), the spigot's, the boundary's, then
	## the six words a dispatch sets in its own copy of the block
	## (blocks_of), 0 here: the part of a stage file, the skip's switch, the
	## slots covered, the substep's index and the tick's two words. 32
	## words, 128 bytes.
	return PackedInt32Array([
		width, height, sub_cap, capacity,
		run_seed & LiquidMath.MASK32, (run_seed >> 32) & LiquidMath.MASK32,
		LiquidConstants.SUBSTEPS_PER_TICK, LiquidConstants.VEL_CAP_Q, LiquidConstants.GRAVITY_SUBSTEP_Q,
		LiquidConstants.WEIGHT_SHIFT, LiquidConstants.INV_RHO_SHIFT, LiquidConstants.FLUID_FILL_Q,
		0, LiquidConstants.P_SETTLE_Q, LiquidConstants.VISC_RATE_DEN,
		LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.REST_SPEED_Q, CellWorld.LIQ_MIN_Q,
		LiquidConstants.SPAWN_AMOUNT_Q, LiquidConstants.SPIGOT_SPREAD_Q, CellWorld.T_AMBIENT_Q,
		LiquidConstants.MERGE_SLOTS, LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, LiquidConstants.SPLIT_OFFSET_Q,
		0, 0, 0, 0, 0, 0,
	])


static func layer_names(names: PackedStringArray, declared: String, bound: String) -> PackedStringArray:
	## The buffers a stage's layer set binds, by binding (the header's
	## paragraph): the names its declarations give with `bound` where they
	## give `declared`; empty when they do not give `declared`, or give
	## `bound` already.
	if not names.has(declared) or names.has(bound):
		return PackedStringArray()
	var substituted := PackedStringArray()
	for name_bound in names:
		substituted.append(bound if name_bound == declared else name_bound)
	return substituted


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


static func nonce_after(word: int) -> int:
	## The word chosen for a read after the word `word` was chosen for the
	## one before (the seal): word * NONCE_STEP modulo NONCE_MODULUS, the
	## minimal standard generator's step, for a word of 1 to 2^31 - 2. The
	## modulus is prime and the step a primitive root of it, so the row
	## never holds 0, which a read the device did not complete brings,
	## never holds `word` again before every other word of the range was
	## chosen, so that the words of no earlier read answer a read, and
	## never 2^31 - 1; and its words are spread over the range, where a
	## count is small. The product stays under 2^47. After any word outside
	## the range (0 before the first read) the row starts at NONCE_FIRST.
	if word < 1 or word >= NONCE_MODULUS:
		return NONCE_FIRST
	return word * NONCE_STEP % NONCE_MODULUS


static func seal_fault(bytes: PackedByteArray, words: int, at: int, wanted: int) -> String:
	## "" when the bytes of a read are the device's answer to it: they are
	## `words` words and their word `at`, the seal's, is `wanted`, the word
	## chosen for this read (the seal; `at` is under `words`: a buffer is
	## read through its seal). Else what is wrong, worded to follow the
	## buffer's name in an error: another size; or the seal's word with the
	## word chosen and the word found, 0 the mark of a read the device did
	## not complete and any other word that of an earlier read or build.
	if bytes.size() != words * WORD_BYTES:
		return "returned %d words" % (bytes.size() / WORD_BYTES)
	var found := bytes.decode_s32(at * WORD_BYTES)
	if found == wanted:
		return ""
	return "brought %d in its word %d where %d was chosen for this read (%s)" % [found, at, wanted,
		"zeros: the device did not complete the read" if found == 0 else "the word of an earlier read or build: the device did not do this one"]


func setup(width: int, height: int, sub_cap: int, run_seed: int) -> void:
	## The shape, the list and the constants of a width by height grid of
	## sub_cap substance ids with the run seed; then the device and, when
	## there is one, every buffer at zero, those that are no state too,
	## each with its seal's word (_make_buffer), and the stages compiled,
	## each with its pipeline and its uniform set, or its two. A buffer or
	## a stage that cannot be made is an error and leaves the frame without
	## a device. A second setup starts over.
	cleanup()
	_width = width
	_height = height
	_sub_cap = sub_cap
	_capacity = capacity_of(width, height)
	_recorded = 0
	_reads = 0
	_submits = 0
	_stamps = 0
	_proofs = 0
	_proof_reads = 0
	_awaited = 0
	_failed = ""
	_unranged = ""
	_doubt = false
	_doubt_usec = 0
	_staged.clear()
	_spared = 0
	_failing = 0
	_stale = 0
	_giving_up = 0
	_rows = buffer_rows(_width, _height, _sub_cap, _capacity)
	_push = push_words(_width, _height, _sub_cap, _capacity, run_seed).to_byte_array()
	_rd = RenderingServer.create_local_rendering_device()
	if _rd == null:
		return
	var made := true
	for row in _rows:
		var array_name: String = row[0]
		var words: int = row[1]
		made = _make_buffer(array_name, words) and made
	made = _make_buffer(SCALARS_BUFFER, SCALAR_WORDS) and made
	for row in non_state_rows(_width, _height):
		var other_name: String = row[0]
		var words: int = row[1]
		made = _make_buffer(other_name, words) and made
	if not made:
		push_error("LiquidGpuSolver.setup: the device made no buffer for an array of a %dx%d grid; the solver is not available" % [_width, _height])
		cleanup()
		return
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
	## "" when write_state can take s, else why not: no state, a shape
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


func write_state(s: LiquidState, writer: String = "") -> bool:
	## Writes s to the buffers: every array of the list from its first
	## word (the particle buffer and cell_particles as far as the state
	## fills them; what lies beyond is not state) and the scalars buffer
	## (scalar_words). The solver has asked upload_refusal first: a state
	## it names a fault in is not written. A build of the readback that no
	## read has brought is awaited no longer (the seal): it was built of
	## the state this one replaces. The door of a state written back (the
	## slow road's): behind a wait in doubt it asks the proof first
	## (proved, for `writer`), and writes nothing and returns false when
	## the proof fails.
	if not proved(writer):
		return false
	_put_state(s)
	return true


func write_state_over(s: LiquidState) -> void:
	## write_state for an upload, the one write that goes up behind what
	## is out (the header: no write behind a wait that gave up): no proof
	## is asked. It rewrites every word of the state's buffers that a
	## state fills and the scalars' sixteen, so whatever a write still
	## waiting for the device left in those words, spoiled or not, is
	## replaced once the device takes this one behind it.
	_put_state(s)


func _put_state(s: LiquidState) -> void:
	## The writes of a state going up, for both doors: every array of the
	## list, then the scalars; the wait for a build ends.
	for row in _rows:
		var array_name: String = row[0]
		var values: PackedInt32Array = s.get(array_name)
		write_over(array_name, values)
	write_over(SCALARS_BUFFER, scalar_words(s))
	_awaited = 0


func read_state(reader: String = "") -> LiquidState:
	## Reads the buffers into a new LiquidState of the frame's shape: the
	## scalars first (live, flag, the spigot sums, the spigot's fields, on
	## as a bool, and the lists' length), then every array of the list,
	## the particle buffer's live * PARTICLE_WORDS words, cell_particles'
	## listed words and every other array whole. null with an error when
	## the scalars read back name more particles or longer lists than the
	## buffers hold (out_of_range keeps what was said: that read was the
	## device's answer, and no failed read) or when the device fails a
	## read: a state is whole or it is not handed out. Every read of it is
	## believed by its own seal (read_bytes), so no array of the state
	## handed out is a read the device failed, whichever of them it failed
	## and whether or not it was back for the next. `reader` is the
	## solver's method that asked, for an error.
	_unranged = ""
	var scalars := read(SCALARS_BUFFER, SCALAR_WORDS, reader)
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
		_unranged = "the scalars buffer names %d particles and lists of %d, outside 0 to the capacity %d" % [s.live, listed, _capacity]
		push_error("LiquidGpuSolver%s: %s" % ["" if reader == "" else "." + reader, _unranged])
		return null
	for row in _rows:
		var array_name: String = row[0]
		var words: int = row[1]
		var used := used_words(array_name, words, s.live, listed)
		var values := read(array_name, used, reader)
		if values.size() != used:
			return null
		s.set(array_name, values)
	return s


func out_of_range() -> String:
	## What the last read_state found when the scalars it read named more
	## particles or longer lists than the buffers hold: the figures and the
	## capacity; "" when it found none, and before any.
	return _unranged


func settle() -> void:
	## Waits for the dispatches submitted and not yet waited for, if any
	## (the device's sync). The gate takes it (write, read, record); a
	## caller needs it only to time the device. A no-op without a device.
	## The wait is timed (_waited): the device does not say when a wait
	## gave up, and one of DOUBT_USEC or more puts what was staged before
	## it in doubt (the header: no write behind a wait that gave up).
	if _rd == null or not _submitted:
		return
	var began := Time.get_ticks_usec()
	_rd.sync()
	_submitted = false
	var took := Time.get_ticks_usec() - began
	if _giving_up > 0:
		_giving_up -= 1
		took = maxi(took, DOUBT_USEC)
	_waited(took)


func submit() -> void:
	## Submits what was recorded since the last submit; the wait for it is
	## the gate's, or settle's.
	_rd.submit()
	_submitted = true
	_unsubmitted = 0
	_submits += 1


func submit_recorded() -> void:
	## Submits what was recorded since the last submit, when a dispatch
	## was and no read has run it since (a read runs what was recorded
	## before it, behind its own wait); nothing otherwise. The submit a
	## solver leaves open for dispatches recorded behind it (LiquidGpuSolver:
	## the layer behind a frame's substeps) is closed by it. A no-op
	## without a device.
	if _rd != null and _unsubmitted > 0:
		submit()


func write(buffer_name: String, values: PackedInt32Array, at_word: int = 0, writer: String = "") -> bool:
	## Writes the words to the buffer from its word `at_word` on, the first
	## by default; nothing for no words. The gate: a submit that is still
	## out is waited for first. And no write behind a wait that gave up
	## (the header's paragraph): when a wait since the last proof is in
	## doubt, the proof is asked first (proved, for `writer`, the solver's
	## method that writes), and when it fails nothing is staged and false
	## comes back: the solver is then lost. True otherwise.
	if values.is_empty():
		return true
	if not proved(writer):
		return false
	_stage(buffer_name, values, at_word)
	return true


func write_over(buffer_name: String, values: PackedInt32Array, at_word: int = 0) -> void:
	## write for an upload, the one write that goes up behind what is out:
	## the gate's wait and no proof. What makes that sound is the
	## caller's to show: it rewrites every word a write still waiting for
	## the device could have left spoiled (write_state_over;
	## LiquidGpuSolver.upload_state lists the buffers).
	if values.is_empty():
		return
	settle()
	_stage(buffer_name, values, at_word)


func proved(writer: String = "") -> bool:
	## Whether a write may be staged now (the header: no write behind a
	## wait that gave up), asked behind the gate's wait: true when no wait
	## since the last proof is in doubt; else the proof (_prove), whose
	## failure is one error line that names `writer`, the wait and the
	## read that was not answered, is kept (failed_read) and returns
	## false: nothing may be staged.
	settle()
	if not _doubt:
		return true
	if _prove():
		return true
	push_error("LiquidGpuSolver%s: %s; nothing is written" % ["" if writer == "" else "." + writer, _failed])
	return false


func waits_on(buffer_name: String) -> bool:
	## Whether a write to the buffer was staged and is not known taken by
	## the device, asked behind the gate's wait: one made since the last
	## wait, or before a wait that is in doubt. What an upload asks of the
	## one word it does not rewrite by itself (LiquidGpuSolver.
	## upload_state: the count's word of the readback buffer).
	settle()
	return _staged.has(buffer_name)


func read(buffer_name: String, words: int, reader: String = "") -> PackedInt32Array:
	## The buffer's first `words` words; an empty array for 0 (nothing is
	## read) and, with an error, when the device fails the read: the caller
	## reads a size that is not the one it asked for as a failed read. The
	## gate: a submit that is still out is waited for first, so that the
	## words read are the ones the dispatches left (read_bytes; the read
	## is checked in the one read of the device, _fetch: the seal).
	return read_bytes(buffer_name, words, reader).to_int32_array()


func read_bytes(buffer_name: String, words: int, reader: String = "") -> PackedByteArray:
	## The bytes of the buffer's first `words` words, as the device hands
	## them, for a caller that slices them itself (the readback, which
	## unpacks a buffer of many columns with no pass over its words but the
	## sort of its overflow list's entries: plan Task 21a); read is this
	## with the bytes turned into words. Empty for 0 words, with nothing
	## read. The gate: a submit that is still out is waited for first.
	##
	## The seal (the header's paragraph): the buffer is read through its
	## seal's word, however few words were asked for, and the bytes are
	## handed on only when they are the size read and bring the word chosen
	## for this read (_fetch): the word a build of the readback was told
	## to stamp, while one is awaited, else a fresh word that one dispatch
	## recorded in front of the read stores at the seal (_word_for). The
	## read stages nothing. A read that fails is an error that names the
	## solver's method that asked (`reader`, when given), the buffer, the
	## word chosen and the word found, keeps its text (failed_read) and
	## comes back empty: nothing of it is believed. A read that brings the
	## awaited word ends the wait for it.
	if words == 0:
		return PackedByteArray()
	_reads += 1
	var bytes := _fetch(buffer_name, words, false)
	if _failed != "":
		push_error("LiquidGpuSolver%s: %s; nothing of it is believed" % ["" if reader == "" else "." + reader, _failed])
	return bytes


func failed_read() -> String:
	## What the last read of the device said when it failed its check: the
	## words asked for, the buffer, and the size returned or the seal's
	## word with the word found and the word chosen (read_bytes' error
	## without the caller's name); for a proof that failed, the wait that
	## was in doubt and the read of a seal that was not answered (proved's
	## error without the caller's name). "" when the last read was
	## believed, and before any read.
	return _failed


func readback_blocks(covered: int, tick: int) -> Array[PackedByteArray]:
	## The push blocks of the dispatches of one build of the readback
	## (blocks_of: no substep of theirs may be slept through, `covered`
	## the particle slots they cover, the tick `tick`), with the word
	## chosen for the build in the word a read's word rides in
	## (PUSH_NONCE_WORD: the substep's, 0 as blocks_of forms it here), which
	## the stage that writes the readback's header stamps into it
	## (LiquidReadbackLayout.RB_NONCE). From here on the read of the
	## readback buffer must bring that word (the seal): the caller records
	## the build with these blocks and reads behind it.
	_nonce = nonce_after(_nonce)
	_awaited = _nonce
	var blocks := blocks_of(false, covered, 0, tick)
	for part in range(blocks.size()):
		var block := blocks[part]
		block.encode_s32(PUSH_NONCE_WORD * WORD_BYTES, _awaited)
		blocks[part] = block
	return blocks


func record(row: Array, blocks: Array[PackedByteArray], covered: int) -> void:
	## Records one dispatch, a row of LiquidDispatchPlan.dispatches_of, as
	## a compute list of its own: the stage file's pipeline, its uniform
	## set, the declared one, the exchanged one or the layer's as the row
	## says, the push
	## block of the row's part among its substep's blocks (blocks_of), and
	## the groups of what the row covers, `covered` being the particle
	## slots a row over the particles covers (the count the blocks were
	## made with) and the items of a row over a handed list. The gate: a
	## submit that is still out is waited for first (the device takes no
	## dispatch between a submit and its wait).
	settle()
	var file_name: String = row[0]
	var part: int = row[1]
	var over: int = row[2]
	var which: int = row[3]
	var block := blocks[part]
	var groups := LiquidDispatchPlan.groups_of(over, _width, _height, covered)
	var uniform_set := _uniform_set[file_name]
	if which == LiquidDispatchPlan.SET_EXCHANGED:
		uniform_set = _exchanged_set[file_name]
	elif which == LiquidDispatchPlan.SET_LAYER:
		uniform_set = _layer_set[file_name]
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline[file_name])
	_rd.compute_list_bind_uniform_set(list, uniform_set, 0)
	_rd.compute_list_set_push_constant(list, block, block.size())
	_rd.compute_list_dispatch(list, groups[0], groups[1], 1)
	_rd.compute_list_end()
	_recorded += 1
	_unsubmitted += 1


func blocks_of(may_skip: bool, covered: int, substep: int, tick: int) -> Array[PackedByteArray]:
	## The push blocks of the dispatches of one substep, one per part of a
	## stage file (LiquidDispatchPlan.PARTS): the frame's block with the
	## six words a dispatch sets, the part, whether the substep may be
	## slept through, the particle slots its dispatches cover, its index
	## within the tick and the two words of the tick `tick`.
	var made: Array[PackedByteArray] = []
	for part in range(LiquidDispatchPlan.PARTS):
		var block := push_constants()
		block.encode_s32(PUSH_PART_WORD * WORD_BYTES, part)
		block.encode_s32(PUSH_SKIP_WORD * WORD_BYTES, 1 if may_skip else 0)
		block.encode_s32(PUSH_LIVE_WORD * WORD_BYTES, covered)
		block.encode_s32(PUSH_SUBSTEP_WORD * WORD_BYTES, substep)
		block.encode_u32(PUSH_TICK_LO_WORD * WORD_BYTES, tick & LiquidMath.MASK32)
		block.encode_u32(PUSH_TICK_HI_WORD * WORD_BYTES, (tick >> 32) & LiquidMath.MASK32)
		made.append(block)
	return made


func grid_cells() -> int:
	## The cells of the grid, width * height; 0 before setup.
	return _width * _height


func grid_width() -> int:
	## The grid's width in cells; 0 before setup.
	return _width


func grid_height() -> int:
	## The grid's height in cells; 0 before setup.
	return _height


func substance_ids() -> int:
	## The substance ids of the table, the state's sub_cap; 0 before setup.
	return _sub_cap


func particle_slots() -> int:
	## The particle slots the buffers hold, the capacity (capacity_of the
	## shape); 0 before setup.
	return _capacity


func recorded() -> int:
	## The dispatches recorded since setup, by record: counted on the CPU,
	## it reads nothing. 0 without a device. The dispatch that stamps a
	## plain read is not among them (stamped): a read costs the plan no
	## dispatch.
	return _recorded


func submits() -> int:
	## The submits made since setup (submit, and submit_recorded through
	## it), one a list of recorded work sent to the device: counted on the
	## CPU, it reads nothing. A read that runs what was recorded before it
	## is a read, not a submit (reads). 0 without a device.
	return _submits


func stamped() -> int:
	## The dispatches recorded since setup that stamped a plain read
	## (_stamp), one a read that was not a build's: counted on the CPU. 0
	## without a device.
	return _stamps


func proofs() -> int:
	## The proofs asked since setup (_prove): the times a write found a
	## wait in doubt before it. Counted on the CPU. 0 without a device.
	return _proofs


func proof_reads() -> int:
	## The reads of the device the proofs made since setup (_prove: a
	## seal's one word each), counted apart from the reads a method asked
	## for (reads). Counted on the CPU. 0 without a device.
	return _proof_reads


func reads() -> int:
	## The reads of the device made since setup by read_bytes: what a
	## method costs in read calls (a readback built on the device costs
	## one, a held one none: ruling R88). The reads of a proof asked
	## behind a wait in doubt are counted apart (proof_reads): they are
	## the wait's cost, not the method's. Counted on the CPU. 0 without a
	## device.
	return _reads


func cleanup() -> void:
	## Frees the stages, every buffer and the device, after the wait for
	## what was submitted; the frame has no device after it. A no-op
	## without a device.
	if _rd == null:
		return
	_release(_rd, [_seal_set, _uniform_set, _exchanged_set, _layer_set, _pipeline, _shader, _buf], _submitted)
	_seal_set.clear()
	_uniform_set.clear()
	_exchanged_set.clear()
	_layer_set.clear()
	_pipeline.clear()
	_shader.clear()
	_buf.clear()
	_seal_at.clear()
	_staged.clear()
	_rd = null
	_submitted = false
	_recorded = 0
	_unsubmitted = 0
	_reads = 0
	_submits = 0
	_stamps = 0
	_proofs = 0
	_proof_reads = 0
	_awaited = 0
	_doubt = false
	_doubt_usec = 0


func _notification(what: int) -> void:
	## A frame deleted without cleanup(), its solver dropped, still gives
	## its buffers and its device back. An object being deleted cannot
	## call its own methods
	## (it is no longer a reference anything can hold), so the release is
	## a static function both paths share.
	if what == NOTIFICATION_PREDELETE and _rd != null:
		_release(_rd, [_seal_set, _uniform_set, _exchanged_set, _layer_set, _pipeline, _shader, _buf], _submitted)


static func _release(rd: RenderingDevice, made: Array[Dictionary], submitted: bool) -> void:
	## Waits for a submit that is still out, then frees what was made on
	## the device, the dictionaries of `made` in their order, which is the
	## order of what depends on what: the uniform sets of the four kinds
	## (the stamp's, the declared, the exchanged, the layer's), the
	## pipelines, the
	## shaders, the buffers; and then the device.
	if submitted:
		rd.sync()
	for group in made:
		_free_all(rd, group)
	rd.free()


static func _free_all(rd: RenderingDevice, made: Dictionary) -> void:
	## Frees every RID of the dictionary on rd.
	for key in made:
		var rid: RID = made[key]
		rd.free_rid(rid)


func _make_stages() -> bool:
	## Compiles every stage file and makes its pipeline and its uniform
	## set, the buffers a stage declares bound by the names it declares
	## them under (LiquidShaders.bindings_of), and for a file of
	## LiquidDispatchPlan.EXCHANGED a second set in which its two arrays
	## are bound to each other's buffers (exchanged_names), and for a file
	## of LiquidDispatchPlan.LAYER_SETS a third, the layer's (layer_names).
	## False, with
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
		if LiquidDispatchPlan.LAYER_SETS.has(file_name):
			var swap: Array = LiquidDispatchPlan.LAYER_SETS[file_name]
			var substituted := layer_names(names, swap[0], swap[1])
			if substituted.is_empty():
				push_error("LiquidGpuSolver: the stage %s does not declare `%s` without `%s`, which its layer set binds in its place" % [
					file_name, swap[0], swap[1]])
				return false
			var layer_set := _rd.uniform_set_create(_uniforms_of(substituted), shader, 0)
			if not layer_set.is_valid():
				push_error("LiquidGpuSolver: the device made no layer uniform set of the stage %s" % file_name)
				return false
			_layer_set[file_name] = layer_set
	return _make_seal_sets()


func _make_seal_sets() -> bool:
	## The uniform sets of the stamp's stage (LiquidDispatchPlan.SEAL_FILE),
	## one a buffer of the frame: the buffer bound where the stage
	## declares its one array, so that the one text stores a read's word
	## at the seal of whichever buffer is read (_stamp). False, with an
	## error, when the device makes none for a buffer.
	var shader := _shader[LiquidDispatchPlan.SEAL_FILE]
	for buffer_name in _buf:
		var seal_set := _rd.uniform_set_create(_uniforms_of(PackedStringArray([buffer_name])), shader, 0)
		if not seal_set.is_valid():
			push_error("LiquidGpuSolver: the device made no uniform set of the stamp's stage for the buffer `%s`" % buffer_name)
			return false
		_seal_set[buffer_name] = seal_set
	return true


func _uniforms_of(names: PackedStringArray) -> Array[RDUniform]:
	## The storage buffer uniforms of a set that binds, at binding b, the
	## frame's buffer of the name names[b].
	var uniforms: Array[RDUniform] = []
	for binding in range(names.size()):
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = binding
		uniform.add_id(_buf[names[binding]])
		uniforms.append(uniform)
	return uniforms


func _make_buffer(buffer_name: String, words: int) -> bool:
	## Makes the buffer of the name, all zero, with its seal's word (the
	## header's paragraph): `words` words and one more, the last, for
	## every buffer but the readback's, whose seal is the word of its
	## header that its last stage stamps. False when the device made none.
	var sealed_in_place := buffer_name == READBACK
	_seal_at[buffer_name] = LiquidReadbackLayout.RB_NONCE if sealed_in_place else words
	_buf[buffer_name] = _zero_buffer(words if sealed_in_place else words + 1)
	return _buf[buffer_name].is_valid()


func _word_for(buffer_name: String, at: int) -> int:
	## The word the read of the buffer that follows must bring in its word
	## `at` (the seal): the word a build of the readback was told to stamp,
	## while one is awaited and the buffer is the readback's; else the next
	## word of the row (nonce_after), which one dispatch recorded here
	## stores at the buffer's word `at` (_stamp), so that only a read the
	## device does behind that dispatch can bring it. Nothing is written
	## by the CPU: a read stages nothing (ruling R154 (1)).
	if buffer_name == READBACK and _awaited != 0:
		return _awaited
	_nonce = nonce_after(_nonce)
	_stamp(buffer_name, at, _nonce)
	return _nonce


func _stamp(buffer_name: String, at: int, word: int) -> void:
	## Records the one dispatch that stores `word` at the buffer's word
	## `at`: the plan's row for it (LiquidDispatchPlan.seal_row: the
	## stamp's stage, liq_seal, one invocation and one store) on the
	## frame's uniform set of that stage for the buffer, the place and the
	## word in its push block (PUSH_SEAL_AT_WORD, PUSH_NONCE_WORD). A
	## compute list of its own, behind whatever was recorded and whatever
	## is out; counted apart from the plan's dispatches (stamped).
	var row := LiquidDispatchPlan.seal_row()
	var file_name: String = row[0]
	var part: int = row[1]
	var over: int = row[2]
	var groups := LiquidDispatchPlan.groups_of(over, _width, _height, 0)
	var block := push_constants()
	block.encode_s32(PUSH_PART_WORD * WORD_BYTES, part)
	block.encode_s32(PUSH_SEAL_AT_WORD * WORD_BYTES, at)
	block.encode_s32(PUSH_NONCE_WORD * WORD_BYTES, word)
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline[file_name])
	_rd.compute_list_bind_uniform_set(list, _seal_set[buffer_name], 0)
	_rd.compute_list_set_push_constant(list, block, block.size())
	_rd.compute_list_dispatch(list, groups[0], groups[1], 1)
	_rd.compute_list_end()
	_stamps += 1


func _fetch(buffer_name: String, words: int, seal_alone: bool) -> PackedByteArray:
	## The one read of the device, for a method's read (read_bytes) and
	## for a proof's (_prove), checked by its seal before a byte is handed
	## on (the header's paragraph): the gate's wait, the word chosen and,
	## unless a build is awaited, its stamp
	## recorded (_word_for), then the buffer read through its seal's word,
	## the first `words` words and as far as the seal; or, with
	## `seal_alone`, the seal's word and nothing else (a proof's read).
	## The read's own wait is timed as a submit's is (_waited). The bytes
	## come back only when they are the size read and bring the word
	## chosen (seal_fault), cut to the words asked for; else empty, with
	## what was wrong kept (failed_read): the caller says the error. A
	## read of the readback buffer that brings the awaited word ends the
	## wait for it. Here stands the seam of a test for a read (the
	## header): the read is spared, or handed on as zeros, or under the
	## word after the one it brings.
	settle()
	var at: int = _seal_at[buffer_name]
	var from := at if seal_alone else 0
	var through := at + 1 if seal_alone else maxi(words, at + 1)
	var wanted := _word_for(buffer_name, at)
	var began := Time.get_ticks_usec()
	var bytes := _rd.buffer_get_data(_buf[buffer_name], from * WORD_BYTES, (through - from) * WORD_BYTES)
	_unsubmitted = 0
	_waited(Time.get_ticks_usec() - began)
	if _spared > 0:
		_spared -= 1
	elif _failing > 0:
		_failing -= 1
		bytes.fill(0)
	elif _stale > 0:
		_stale -= 1
		wanted = nonce_after(wanted)
	var fault := seal_fault(bytes, through - from, at - from, wanted)
	if fault != "":
		_failed = ("the read of the one word at `%s`'s seal %s" % [buffer_name, fault] if seal_alone
			else "the read of %d words of `%s` %s" % [words, buffer_name, fault])
		return PackedByteArray()
	_failed = ""
	if buffer_name == READBACK:
		_awaited = 0
	if through - from > words:
		bytes.resize(words * WORD_BYTES)
	return bytes


func _waited(usec: int) -> void:
	## Takes the length of a wait for the device, a submit's (settle) or a
	## read's own (_fetch): one of DOUBT_USEC or more is in doubt, and
	## every write staged before it with it, until a proof; a shorter one,
	## while no doubt stands, says the device took all that was staged.
	if usec >= DOUBT_USEC:
		_doubt = true
		_doubt_usec = maxi(_doubt_usec, usec)
	elif not _doubt:
		_staged.clear()


func _prove() -> bool:
	## The proof asked before a write behind a wait in doubt (the header's
	## paragraph): the seal of the driver's buffer and of the scalars'
	## read first, then that of every buffer a write was staged to and is
	## not known taken, each by a stamped read of the one word, which
	## stages nothing. All believed: the device has run everything
	## submitted that uses those buffers, the staged writes among it; the
	## doubt ends and nothing staged waits. One not believed: false at
	## that read, with the wait and the read kept for the caller's line
	## (failed_read); the doubt stands and nothing may be staged.
	_proofs += 1
	var names := PackedStringArray([DRIVER, SCALARS_BUFFER])
	for staged_name in _staged:
		if not names.has(staged_name):
			names.append(staged_name)
	for buffer_name in names:
		_proof_reads += 1
		_fetch(buffer_name, 1, true)
		if _failed != "":
			_failed = "a wait for the device took %d ms, and %s: it has not shown that it took what was submitted" % [_doubt_usec / 1000, _failed]
			return false
	_doubt = false
	_doubt_usec = 0
	_staged.clear()
	return true


func _stage(buffer_name: String, values: PackedInt32Array, at_word: int) -> void:
	## The one write to the device, behind the gate's wait and, but for an
	## upload, behind the proof (write, write_over): the words staged for
	## the buffer from its word `at_word` on, and the buffer kept as one
	## whose write is not known taken (_staged) until a wait says so.
	var err := _rd.buffer_update(_buf[buffer_name], at_word * WORD_BYTES, values.size() * WORD_BYTES, values.to_byte_array())
	if err != OK:
		push_error("LiquidGpuSolver: writing %d words to %s failed: %s" % [values.size(), buffer_name, error_string(err)])
	_staged[buffer_name] = true


func _zero_buffer(words: int) -> RID:
	## A storage buffer of `words` int32 words, all zero.
	var bytes := PackedByteArray()
	bytes.resize(words * WORD_BYTES)
	bytes.fill(0)
	return _rd.storage_buffer_create(bytes.size(), bytes)
