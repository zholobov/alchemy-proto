class_name LiquidDispatchPlan
extends RefCounted
## The GPU solver's dispatch plan (liquids design 2026-11-02, sections 3,
## 6.1, 6.3, 6.4, 6.7, 7.2, 7.3 and 13; exact S1 and S2; plan Tasks 18 to
## 21b, and Task 18's fix round 1 of 2026-11-11, when the plan left
## liquid_gpu_solver.gd for a file of its own): which stage files there
## are, which stages a substep runs and in what order, the dispatches each
## stage is made of, the dispatches of a whole substep, of a call's
## opening, of the boundary's readback and of the boundary's apply, and
## the workgroups each dispatch covers. Static and without a device:
## LiquidGpuSolver and LiquidGpuApply record what this class lists, and the
## unit suite reads it headless (tests/unit/test_liquid_dispatch_plan.gd).
##
## A stage file is res://src/shaders/liquids/<name>.glsl (STAGE_FILES),
## compiled once at the solver's setup. A stage of the substep in the
## twin's sense is one or more dispatches (dispatches_of): [stage file,
## part, what the dispatch covers, which uniform set] each, the part a
## word of the push block (LiquidGpuFrame.PUSH_PART_WORD) by which a file
## that holds more than one pass selects it, and the uniform set the one
## the file's declarations name (SET_DECLARED) or, for a file that has
## one, the set with two of its arrays exchanged (SET_EXCHANGED,
## EXCHANGED). Nine files hold the twin's ten classes of stages 1 to 7:
##   liq_clear       LiqClear, stage 1;
##   liq_cell_lists  LiqCellLists' counts, starts and scatter, four parts
##                   (zero, an atomic count, a serial prefix sum, an
##                   atomic scatter);
##   liq_cell_sort   LiqCellLists' order: every run ascending;
##   liq_p2g         part 0 LiqP2g, stage 2; part 1 LiqMass, stage 3b;
##   liq_normalise   part 0 LiqNormalise, stage 3; part 1 LiqDensity,
##                   stage 3c;
##   liq_wall_zero   LiqWallZero, stage 4;
##   liq_save_vel    LiqSaveVel, stage 5;
##   liq_gravity     LiqGravity, stage 6;
##   liq_divergence  LiqDivergence, stage 7.
## and four more the twin's classes of stages 8 to 11, with liq_wall_zero
## again as stage 12:
##   liq_jacobi      LiqJacobi, stage 8: part 0 the first sweep, which
##                   compares nothing; part 2 a later sweep, which sets
##                   the changed flag where its store differs from the
##                   word it overwrites; part 1 the copy after an odd
##                   count, which sets it where p_next differs from p
##                   (the flag judged over the whole solve, as the
##                   twin's). The sweeps are JACOBI_ITERATIONS dispatches
##                   (jacobi_rows), sweep k on the declared set for an
##                   even k (p read, p_next written) and on the exchanged
##                   set for an odd k (p_next read, p written), so each
##                   sweep reads what the one before wrote; after an odd
##                   count the copy, on the declared set, moves the
##                   result into p as the twin's does. After any count the
##                   buffer p holds the result and p_next what the twin's
##                   p_next holds, so the next substep starts from p;
##   liq_gradient    LiqGradient, stage 9;
##   liq_extrapolate LiqExtrapolate, stage 10: part k is pass k over both
##                   lattices, two dispatches for the twin's PASSES = 2;
##   liq_viscosity   LiqViscosity, stage 11: part 0 copies the two
##                   lattices into the solver's scratch (the twin's copies
##                   taken before any write), part 1 updates the faces
##                   from the copies.
## and five more the rest of a substep (plan Task 20):
##   liq_g2p         part 0 LiqG2p, stage 13; part 1 LiqBuoyancy, stage
##                   13b, which ruling R20 added behind stage 13: both are
##                   a dispatch over the particles that writes a particle's
##                   own velocity from the grid, with the support
##                   predicate both read, as liq_p2g holds LiqP2g and
##                   LiqMass;
##   liq_advect      LiqAdvect, stage 14;
##   liq_surface     LiqSurface, stage 15;
##   liq_spigot      LiqSpigot, the stage that runs first in a substep
##                   while the spigot is on (SPIGOT): one invocation, a
##                   serial walk that appends in the twin's order;
##   liq_turn        the substep driver's two steps, which are no stage of
##                   the twin's but its driver's code: part 0 the opening
##                   check of a call (OPEN: the device holds no more
##                   particles than the call's dispatches cover), part 1
##                   the substep's turn (TURN: the verdict, the wake
##                   cleared, the flag turned, the substep counted). One
##                   invocation each.
## A serial walk is one invocation by construction (ruling R113 of
## 2026-11-11): a file all of whose dispatches cover one group (OVER_ONE:
## liq_spigot, liq_turn) has the local size 1, so that its one group is
## one invocation; a serial part in a file whose other parts are parallel
## (part 2 of liq_cell_lists) is dispatched over one group of the file's
## 64 and opens with the test that lets the first of them alone walk. The
## unit suite holds both (shaders_stage_texts_agree).
## Four more are the boundary's readback (plan Task 21a; READBACK_FILES),
## the twin's LiqMerge with LiquidState.clear_escaped:
##   liq_merge_scatter   LiqMerge._scatter, four parts: the scratch
##                       cleared (a cell an invocation), the first and
##                       the second solute claim (an atomic min each over
##                       the particles), the scatter (atomic adds; a
##                       particle the twin logs writes itself into the
##                       overflow list);
##   liq_merge_compact   LiqMerge._compact, a cell an invocation: the
##                       slots, and the fifth keys into the overflow list;
##   liq_velocity_field  LiqMerge._velocity, a cell an invocation;
##   liq_merge_escaped   LiqMerge._escaped, the header and the clearing of
##                       the sums, two parts over the grid's rows: a row's
##                       entries counted, then written from the place the
##                       rows above leave.
## And two more are the settle stage, stage 14b, the flat law (settling
## amendment 3's Task F8; a stage of SUBSTEP_STAGES since Task F9, between
## liq_advect and liq_surface, as the twin's _run_substep runs LiqSettle;
## the first law's file, liq_settle, which stood there from the settling
## plan's Task 20, left with Task F9), a phase a part in each, part k
## phase k (S2):
##   liq_settle_plan   LiqSettlePlan over the phase's pairs
##                     (LiqSettle.run_phase's first half), a cell an
##                     invocation over the nodes, the invocation whose
##                     cell is a pair's a planning the pair: it writes the
##                     order words of its own two cells' particles
##                     (settle_orders, LiquidState.STAGE_WORK's buffer);
##   liq_settle_apply  LiqSettleApply (the phase's second half), a
##                     particle slot an invocation over the slots in use:
##                     the slot's orders carried out and its six words
##                     cleared.
##                   The names: liq_settle_plan_<phase> and
##                   liq_settle_apply_<phase>, one dispatch each on the
##                   cell lists and orders as they stand;
##                   liq_settle_flat_<phase>, a phase whole as the twin's
##                   LiqSettle.run walks it, the five dispatches of
##                   liq_cell_lists, the plan and the apply (seven); and
##                   liq_settle_flat (SETTLE_FLAT) the stage whole, the
##                   twin's LiqSettle.run, the four phases in order (28),
##                   the substep's settle stage.
## readback_rows is their eight dispatches. And five more are the
## boundary's apply (plan Task 21b; APPLY_FILES), the twin's LiqApply,
## LiqCompact, LiqSpawn and LiqMergeSplit:
##   liq_apply            LiqApply, the edits of one batch: an edited cell
##                        an invocation, which walks the cell's rows in the
##                        order they run (LiquidApplyLayout.pack_edits);
##   liq_compact_scan     LiqCompact's prefix sum, three parts: the blocks'
##                        counts zeroed, the survivors counted by block (an
##                        atomic add), and a serial walk that turns the
##                        counts into the blocks' starts and moves `live`;
##   liq_compact_scatter  LiqCompact's move, two parts: each survivor
##                        gathered at its new index in a buffer of its own
##                        (`moved`), then copied back;
##   liq_spawn            LiqSpawn.run on the entries the CPU expanded, two
##                        parts: a serial step that takes as many entries
##                        as the pool has free slots, moves `live` and
##                        stores the count taken, then an entry an
##                        invocation, each writing its particle;
##   liq_merge_split      LiqMergeSplit, three parts: a cell an invocation
##                        merges or counts the splits it is due, a serial
##                        walk sums the splits before each cell and moves
##                        `live`, and a cell an invocation splits into the
##                        slots the sums give it.
## An apply is, in the twin's order: the opening check (OPEN); when it
## carries edits the cell lists and liq_apply, once a batch (APPLY_EDITS);
## then APPLY_STAGES, the compaction, the spawns, the cell lists, the
## merge and split, the compaction again (LiquidGpuApply records them, each
## over the cover LiquidApplyLayout.covers gives it). A boundary stage runs
## whatever the driver's verdict: it asks neither idle() nor sleeps(), and
## the unit suite holds that to BOUNDARY_FILES, the readback's and the
## apply's. The apply's stages begin with the test of the fault alone,
## halted() (liquid_apply.glslinc): an apply runs whole or not at all. The
## cell lists an apply runs are the substep's own two files, recorded with
## the push block's skip_enabled at 0, as the parity harness's single
## stages are: a dispatch that may not be slept through.
## The liquid layer (liquids design 7.6; plan Task 23b; layer_rows) is
## no stage of the twin's either, and of no substep and no boundary: the
## merge's scatter and compaction run again on a third uniform set of
## their files (SET_LAYER, LAYER_SETS), which packs the slots into a
## buffer of the layer's own, and then liq_layer (LAYER_FILE) encodes the
## cells' bytes from them, LiquidLayer.bytes_of's bytes. It asks the
## driver nothing, as a readback's stage does not.
## And one more is no stage of the twin's and of no substep and no
## boundary (ruling R154 of 2026-11-15): liq_seal, the stamp of a plain
## read (SEAL_FILE, seal_row), one invocation that stores the word chosen
## for the read at the seal of the buffer about to be read. The frame
## records it itself, in front of the read, on a uniform set of its own
## for that buffer (LiquidGpuFrame, the seal); the set the file declares
## is the driver's. No name of dispatches_of reaches it: a stage run
## alone by a name (LiquidGpuSolver.run_stage) is never the stamp, whose
## place and word are the frame's to choose.
## A substep is substep_rows: the spigot's dispatch when the spigot is on,
## the stages of SUBSTEP_STAGES, the turn. A dispatch covers the nodes of
## the grid (OVER_NODES: 16 by 16 per group over (width + 1) by (height +
## 1), a node owning the u face, the v face and the cell of its
## coordinates where they exist), the particle slots in use
## (OVER_PARTICLES: 64 per group over the slots the CPU counts for the
## substep, or the cover it holds for a part of an apply), the entries of
## cell_start (OVER_ENTRIES: 64 per group over cell_count + 1; a stage that
## works a cell an invocation is dispatched over them too, and so are the
## compaction's block words, which are fewer), the rows of the grid
## (OVER_ROWS: 64 per group over the height), the items of a list the CPU
## handed (OVER_ITEMS: 64 per group over their count, the edited cells of
## a batch or the spawn entries) or is one group (OVER_ONE: a serial walk,
## by the one invocation of a file whose local size is 1 or by the first
## of a group of 64).

## The stage files, each compiled once at setup.
const STAGE_FILES: PackedStringArray = ["liq_clear", "liq_cell_lists", "liq_cell_sort", "liq_p2g", "liq_normalise", "liq_wall_zero",
	"liq_save_vel", "liq_gravity", "liq_divergence", "liq_jacobi", "liq_gradient", "liq_extrapolate", "liq_viscosity",
	"liq_g2p", "liq_advect", "liq_surface", "liq_spigot", "liq_turn",
	"liq_merge_scatter", "liq_merge_compact", "liq_velocity_field", "liq_merge_escaped",
	"liq_apply", "liq_compact_scan", "liq_compact_scatter", "liq_spawn", "liq_merge_split",
	"liq_seal", "liq_settle_plan", "liq_settle_apply", "liq_layer"]
## The stage files of the boundary's readback (plan Task 21a) and of its
## apply (plan Task 21b), and the two together, the stage files of the
## tick boundary. A boundary stage runs whatever the driver's verdict: it
## holds no test of idle() and no read of sleeps(), where every stage of a
## substep begins with the first. A readback stage reads the readback
## buffer's include and is not halted by a fault, which it reports; an
## apply stage reads the apply's include and begins with the fault's test.
const READBACK_FILES: PackedStringArray = ["liq_merge_scatter", "liq_merge_compact", "liq_velocity_field", "liq_merge_escaped"]
const APPLY_FILES: PackedStringArray = ["liq_apply", "liq_compact_scan", "liq_compact_scatter", "liq_spawn", "liq_merge_split"]
const BOUNDARY_FILES: PackedStringArray = ["liq_merge_scatter", "liq_merge_compact", "liq_velocity_field", "liq_merge_escaped",
	"liq_apply", "liq_compact_scan", "liq_compact_scatter", "liq_spawn", "liq_merge_split"]
## The stages of a substep, stages 1 to 15 with 3b, 3c, 13b and 14b (the
## settle stage, the settling plan's Task 20; the flat law's stage whole,
## liq_settle_flat, since amendment 3's Task F9), by the name of the
## twin's class each must equal, in the twin's order (LiquidTwinSolver.
## _run_substep, after the spigot's stage).
const SUBSTEP_STAGES: PackedStringArray = ["liq_clear", "liq_cell_lists", "liq_p2g", "liq_normalise", "liq_mass", "liq_density",
	"liq_wall_zero", "liq_save_vel", "liq_gravity", "liq_divergence", "liq_jacobi", "liq_gradient", "liq_extrapolate", "liq_viscosity",
	"liq_wall_zero", "liq_g2p", "liq_buoyancy", "liq_advect", "liq_settle_flat", "liq_surface"]
## The three steps of a substep's driver that are no stage of
## SUBSTEP_STAGES, by the names dispatches_of takes: the spigot's stage
## (LiqSpigot, first in a substep while the spigot is on), the substep's
## turn (LiquidTwinSolver._run_substep's last lines), and the opening
## check of a call.
const SPIGOT := "liq_spigot"
const TURN := "liq_turn"
const OPEN := "liq_open"
## The stage file of the stamp of a plain read, the frame's own step (the
## header's last paragraph; seal_row).
const SEAL_FILE := "liq_seal"
## The settle stage whole (the flat law's, the substep's since settling
## amendment 3's Task F9) by the name dispatches_of takes, and its two
## files (Task F8): a phase's plan, apply and whole are
## liq_settle_plan_<phase>, liq_settle_apply_<phase> and
## liq_settle_flat_<phase>.
const SETTLE_FLAT := "liq_settle_flat"
const SETTLE_PLAN_FILE := "liq_settle_plan"
const SETTLE_APPLY_FILE := "liq_settle_apply"
## The stages of the boundary's apply by the names dispatches_of takes,
## each the twin's class it must equal: the edits of one batch (LiqApply),
## the compaction (LiqCompact), the spawns (LiqSpawn) and the merge and
## split (LiqMergeSplit).
const APPLY := "liq_apply"
const COMPACT := "liq_compact"
const SPAWN := "liq_spawn"
const MERGE_SPLIT := "liq_merge_split"
## An apply after its opening check, in the twin's order
## (LiquidTwinSolver.apply): APPLY_EDITS when it carries an edit, the cell
## lists the edits walk and then the edits, once a batch; then
## APPLY_STAGES, whatever it carries.
const APPLY_EDITS: PackedStringArray = ["liq_cell_lists", "liq_apply"]
const APPLY_STAGES: PackedStringArray = ["liq_compact", "liq_spawn", "liq_cell_lists", "liq_merge_split", "liq_compact"]
## The local sizes of the stages' workgroups: a grid stage's group is
## GRID_GROUP by GRID_GROUP, a stage over particles or entries has
## LINE_GROUP in a row.
const GRID_GROUP := 16
const LINE_GROUP := 64
## What a dispatch covers (dispatches_of, readback_rows): the nodes of
## the grid, the particle slots in use, the entries of cell_start, one
## group, the rows of the grid, or the items of a list the CPU handed.
const OVER_NODES := 0
const OVER_PARTICLES := 1
const OVER_ENTRIES := 2
const OVER_ONE := 3
const OVER_ROWS := 4
const OVER_ITEMS := 5
## The most parts a stage file holds.
const PARTS := 4
## Which of a stage file's uniform sets a dispatch runs on: the one the
## file's declarations name, each buffer under the array it declares, or
## the one in which the file's two exchanged arrays stand for each other.
const SET_DECLARED := 0
const SET_EXCHANGED := 1
## The stage files that have an exchanged set, each with the two arrays it
## exchanges: the pressure solve's two buffers (design 6.1 stage 8:
## "ping-pong between two buffers").
const EXCHANGED: Dictionary = {"liq_jacobi": ["p", "p_next"]}
## The set of a dispatch of the liquid layer's merge (layer_rows): the
## file's declarations with the layer's buffer of the readback's shape,
## `layer_merge`, bound where they name `readback` (LAYER_SETS), so that a
## layer writes no word of the readback buffer.
const SET_LAYER := 2
## The stage file of the liquid layer (layer_rows) and the stage files
## that have a layer set, each with the array it declares and the buffer
## bound in its place there.
const LAYER_FILE := "liq_layer"
const LAYER_SETS: Dictionary = {"liq_merge_scatter": ["readback", "layer_merge"], "liq_merge_compact": ["readback", "layer_merge"]}


static func dispatches_of(stage_name: String) -> Array[Array]:
	## The dispatches of a stage, [stage file, part, what the dispatch
	## covers, which uniform set] each, in the order they run; nothing for
	## a name that is no stage. The names are SUBSTEP_STAGES', each the
	## stage that must equal the twin's class of that name (liq_wall_zero
	## is stage 4 and, again, stage 12; liq_buoyancy is part 1 of the file
	## liq_g2p), the driver's three (SPIGOT, TURN, OPEN), and the two
	## halves of liq_cell_lists that the parity harness runs apart:
	## liq_cell_scatter, the four parts of the file liq_cell_lists (the
	## entries of cell_start zeroed, the particles counted, the prefix sum
	## by one invocation, the particles scattered), and liq_cell_sort,
	## every run put in order. The pressure solve is jacobi_rows at
	## JACOBI_ITERATIONS; the extrapolation is its two passes and the
	## viscosity its copy and its update. And the apply's four (APPLY,
	## COMPACT, SPAWN, MERGE_SPLIT): the edits of a batch over its items;
	## the compaction, the three parts of liq_compact_scan (the block
	## words zeroed, the survivors counted over the particles, the serial
	## walk) and the two of liq_compact_scatter over the particles; the
	## spawns, the serial step and then the entries; the merge and split
	## over the cells with the serial sum between its two passes. And the
	## settle stage's, the flat law's (amendment 3's Tasks F8 and F9; the
	## first law's names, liq_settle_<phase> and liq_settle, left with its
	## file at F9 and are no stage): liq_settle_plan_<phase>, part `phase`
	## of the file liq_settle_plan over the nodes; liq_settle_apply_<phase>,
	## part `phase` of liq_settle_apply over the particles;
	## liq_settle_flat_<phase>, the cell lists, the plan and the apply; and
	## liq_settle_flat, the four phases whole in order.
	var rows: Array[Array] = []
	match stage_name:
		"liq_clear":
			rows = [["liq_clear", 0, OVER_NODES, SET_DECLARED]]
		"liq_cell_scatter":
			rows = [["liq_cell_lists", 0, OVER_ENTRIES, SET_DECLARED], ["liq_cell_lists", 1, OVER_PARTICLES, SET_DECLARED],
				["liq_cell_lists", 2, OVER_ONE, SET_DECLARED], ["liq_cell_lists", 3, OVER_PARTICLES, SET_DECLARED]]
		"liq_cell_sort":
			rows = [["liq_cell_sort", 0, OVER_NODES, SET_DECLARED]]
		"liq_cell_lists":
			rows = dispatches_of("liq_cell_scatter")
			rows.append_array(dispatches_of("liq_cell_sort"))
		"liq_p2g":
			rows = [["liq_p2g", 0, OVER_PARTICLES, SET_DECLARED]]
		"liq_normalise":
			rows = [["liq_normalise", 0, OVER_NODES, SET_DECLARED]]
		"liq_mass":
			rows = [["liq_p2g", 1, OVER_PARTICLES, SET_DECLARED]]
		"liq_density":
			rows = [["liq_normalise", 1, OVER_NODES, SET_DECLARED]]
		"liq_wall_zero":
			rows = [["liq_wall_zero", 0, OVER_NODES, SET_DECLARED]]
		"liq_save_vel":
			rows = [["liq_save_vel", 0, OVER_NODES, SET_DECLARED]]
		"liq_gravity":
			rows = [["liq_gravity", 0, OVER_NODES, SET_DECLARED]]
		"liq_divergence":
			rows = [["liq_divergence", 0, OVER_NODES, SET_DECLARED]]
		"liq_jacobi":
			rows = jacobi_rows(LiquidConstants.JACOBI_ITERATIONS)
		"liq_gradient":
			rows = [["liq_gradient", 0, OVER_NODES, SET_DECLARED]]
		"liq_extrapolate":
			rows = [["liq_extrapolate", 0, OVER_NODES, SET_DECLARED], ["liq_extrapolate", 1, OVER_NODES, SET_DECLARED]]
		"liq_viscosity":
			rows = [["liq_viscosity", 0, OVER_NODES, SET_DECLARED], ["liq_viscosity", 1, OVER_NODES, SET_DECLARED]]
		"liq_g2p":
			rows = [["liq_g2p", 0, OVER_PARTICLES, SET_DECLARED]]
		"liq_buoyancy":
			rows = [["liq_g2p", 1, OVER_PARTICLES, SET_DECLARED]]
		"liq_advect":
			rows = [["liq_advect", 0, OVER_PARTICLES, SET_DECLARED]]
		"liq_surface":
			rows = [["liq_surface", 0, OVER_PARTICLES, SET_DECLARED]]
		SPIGOT:
			rows = [["liq_spigot", 0, OVER_ONE, SET_DECLARED]]
		OPEN:
			rows = [["liq_turn", 0, OVER_ONE, SET_DECLARED]]
		TURN:
			rows = [["liq_turn", 1, OVER_ONE, SET_DECLARED]]
		APPLY:
			rows = [["liq_apply", 0, OVER_ITEMS, SET_DECLARED]]
		COMPACT:
			rows = [["liq_compact_scan", 0, OVER_ENTRIES, SET_DECLARED], ["liq_compact_scan", 1, OVER_PARTICLES, SET_DECLARED],
				["liq_compact_scan", 2, OVER_ONE, SET_DECLARED], ["liq_compact_scatter", 0, OVER_PARTICLES, SET_DECLARED],
				["liq_compact_scatter", 1, OVER_PARTICLES, SET_DECLARED]]
		SPAWN:
			rows = [["liq_spawn", 0, OVER_ONE, SET_DECLARED], ["liq_spawn", 1, OVER_ITEMS, SET_DECLARED]]
		MERGE_SPLIT:
			rows = [["liq_merge_split", 0, OVER_ENTRIES, SET_DECLARED], ["liq_merge_split", 1, OVER_ONE, SET_DECLARED],
				["liq_merge_split", 2, OVER_ENTRIES, SET_DECLARED]]
		"liq_settle_plan_0", "liq_settle_plan_1", "liq_settle_plan_2", "liq_settle_plan_3":
			rows = [[SETTLE_PLAN_FILE, int(stage_name.substr(stage_name.length() - 1)), OVER_NODES, SET_DECLARED]]
		"liq_settle_apply_0", "liq_settle_apply_1", "liq_settle_apply_2", "liq_settle_apply_3":
			rows = [[SETTLE_APPLY_FILE, int(stage_name.substr(stage_name.length() - 1)), OVER_PARTICLES, SET_DECLARED]]
		"liq_settle_flat_0", "liq_settle_flat_1", "liq_settle_flat_2", "liq_settle_flat_3":
			var phase := int(stage_name.substr(stage_name.length() - 1))
			rows = dispatches_of("liq_cell_lists")
			rows.append_array(dispatches_of("liq_settle_plan_%d" % phase))
			rows.append_array(dispatches_of("liq_settle_apply_%d" % phase))
		SETTLE_FLAT:
			for phase in range(LiqSettle.PHASES):
				rows.append_array(dispatches_of("liq_settle_flat_%d" % phase))
	return rows


static func substep_rows(spigot_on: bool) -> Array[Array]:
	## The dispatches of one substep in the order they run, the twin's
	## _run_substep: the spigot's stage when the spigot is on, the stages
	## of SUBSTEP_STAGES, then the turn.
	var rows: Array[Array] = []
	if spigot_on:
		rows.append_array(dispatches_of(SPIGOT))
	for stage_name in SUBSTEP_STAGES:
		rows.append_array(dispatches_of(stage_name))
	rows.append_array(dispatches_of(TURN))
	return rows


static func seal_row() -> Array:
	## The one dispatch that stamps a plain read (the header's last
	## paragraph; LiquidGpuFrame._stamp): the stamp's file, its one part,
	## one group. The frame binds its own uniform set for the buffer read,
	## so the row's set is the declared one only by name.
	return [SEAL_FILE, 0, OVER_ONE, SET_DECLARED]


static func readback_rows() -> Array[Array]:
	## The dispatches of the boundary's readback in the order they run, the
	## twin's LiqMerge.run and LiquidState.clear_escaped: the scatter's four
	## parts (the scratch cleared over the cells, then the two claims and
	## the scatter over the particles), the compaction and the velocity
	## field over the cells, and the escaped list's two parts over the
	## rows, the second of which writes the header and clears the sums.
	## The solver submits them once and reads the readback buffer after
	## one wait.
	return [
		["liq_merge_scatter", 0, OVER_ENTRIES, SET_DECLARED], ["liq_merge_scatter", 1, OVER_PARTICLES, SET_DECLARED],
		["liq_merge_scatter", 2, OVER_PARTICLES, SET_DECLARED], ["liq_merge_scatter", 3, OVER_PARTICLES, SET_DECLARED],
		["liq_merge_compact", 0, OVER_ENTRIES, SET_DECLARED], ["liq_velocity_field", 0, OVER_ENTRIES, SET_DECLARED],
		["liq_merge_escaped", 0, OVER_ROWS, SET_DECLARED], ["liq_merge_escaped", 1, OVER_ROWS, SET_DECLARED],
	]


static func layer_rows() -> Array[Array]:
	## The dispatches of the liquid layer (liquids design 7.6; plan Task
	## 23b) in the order they run, the twin's LiquidLayer.bytes_of over
	## LiqMerge.run: the readback's first five rows, the scatter's four
	## parts and the compaction, each on its file's layer set (SET_LAYER),
	## which packs the slots into `layer_merge` and leaves the merge's
	## scratch as a readback's merge leaves it; then liq_layer over the
	## cells, which reads the slots packed and writes the layer, a word a
	## cell. The velocity field and the escaped list, the rest of a
	## readback, are not run: the layer reads neither, and the escaped
	## list's second part clears the sums it copies (a layer takes no
	## flow). The solver records them behind what it recorded last, in the
	## same submit (LiquidGpuSolver.prepare_layer).
	return [
		["liq_merge_scatter", 0, OVER_ENTRIES, SET_LAYER], ["liq_merge_scatter", 1, OVER_PARTICLES, SET_LAYER],
		["liq_merge_scatter", 2, OVER_PARTICLES, SET_LAYER], ["liq_merge_scatter", 3, OVER_PARTICLES, SET_LAYER],
		["liq_merge_compact", 0, OVER_ENTRIES, SET_LAYER], [LAYER_FILE, 0, OVER_ENTRIES, SET_DECLARED],
	]


static func jacobi_rows(iterations: int) -> Array[Array]:
	## The dispatches of a pressure solve of `iterations` sweeps, the
	## twin's LiqJacobi.run(s, iterations): sweep k is a dispatch of
	## liq_jacobi on the declared set for an even k (it reads p and writes
	## p_next) and on the exchanged set for an odd k (it reads p_next and
	## writes p), the twin's src and dst changing places after every
	## sweep; after an odd count one more dispatch, part 1 on the declared
	## set, the twin's copy of p_next into p. So after any count the
	## buffer p holds the result, and p_next the sweep before the last
	## after an even count and the result as well after an odd one, word
	## for word what the twin's two arrays hold. The part is the twin's
	## changed flag over the whole solve (remedy A; the settling plan's
	## Task 16c): sweep 0 is part 0, which compares nothing (the buffer it
	## writes holds what an earlier substep left); a sweep k >= 1 is part
	## 2, which compares its store with the word it overwrites (the
	## twin's against_over); and the copy compares p_next with p, which
	## after an odd count are the last sweep's store and the word it read
	## (the twin's against_cur, the last sweep of an odd count having an
	## even index and the declared set). Nothing for a count of 0 or less.
	var rows: Array[Array] = []
	for sweep in range(iterations):
		rows.append(["liq_jacobi", 0 if sweep == 0 else 2, OVER_NODES, SET_DECLARED if sweep % 2 == 0 else SET_EXCHANGED])
	if iterations > 0 and iterations % 2 == 1:
		rows.append(["liq_jacobi", 1, OVER_NODES, SET_DECLARED])
	return rows


static func groups_of(over: int, width: int, height: int, live: int) -> PackedInt32Array:
	## The workgroups [x, y] of a dispatch that covers `over` on a width by
	## height grid with `live` particle slots in use, or `live` items for a
	## dispatch over a handed list: the nodes in groups of GRID_GROUP by
	## GRID_GROUP over (width + 1) by (height + 1), the particles, the
	## items, the cells + 1 entries of cell_start and the rows of the grid
	## in rows of LINE_GROUP, each count rounded up to whole groups, and
	## one group for a serial walk. Never fewer than one group (the device
	## refuses a dispatch of none): a stage's invocations past the last
	## node, particle, item, entry or row return at once.
	match over:
		OVER_NODES:
			return PackedInt32Array([(width + GRID_GROUP) / GRID_GROUP, (height + GRID_GROUP) / GRID_GROUP])
		OVER_PARTICLES, OVER_ITEMS:
			return PackedInt32Array([maxi(1, (live + LINE_GROUP - 1) / LINE_GROUP), 1])
		OVER_ENTRIES:
			return PackedInt32Array([(width * height + LINE_GROUP) / LINE_GROUP, 1])
		OVER_ROWS:
			return PackedInt32Array([maxi(1, (height + LINE_GROUP - 1) / LINE_GROUP), 1])
	return PackedInt32Array([1, 1])
