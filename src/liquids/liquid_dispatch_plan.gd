class_name LiquidDispatchPlan
extends RefCounted
## The GPU solver's dispatch plan (liquids design 2026-11-02, sections 6.1
## and 13; exact S1; plan Task 18 and its fix round 1 of 2026-11-11, when
## the plan left liquid_gpu_solver.gd for a file of its own): which stage
## files there are, which stages of a substep are built and in what order,
## the dispatches each stage is made of and the workgroups each dispatch
## covers. Static and without a device: LiquidGpuSolver records what this
## class lists, and the unit suite reads it headless
## (tests/unit/test_liquid_dispatch_plan.gd).
##
## A stage file is res://src/shaders/liquids/<name>.glsl (STAGE_FILES),
## compiled once at the solver's setup. A stage of the substep in the
## twin's sense is one or more dispatches (dispatches_of): [stage file,
## part, what the dispatch covers] each, the part a word of the push block
## (LiquidGpuSolver.PUSH_PART_WORD) by which a file that holds more than
## one pass selects it. Nine files hold the twin's ten classes of stages 1
## to 7:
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
## A dispatch covers the nodes of the grid (OVER_NODES: 16 by 16 per
## group over (width + 1) by (height + 1), a node owning the u face, the v
## face and the cell of its coordinates where they exist), the particle
## slots in use (OVER_PARTICLES: 64 per group over the live count the CPU
## last knew), the entries of cell_start (OVER_ENTRIES: 64 per group over
## cell_count + 1) or is one group (OVER_ONE: a serial walk by its first
## invocation).

## The stage files, each compiled once at setup.
const STAGE_FILES: PackedStringArray = ["liq_clear", "liq_cell_lists", "liq_cell_sort", "liq_p2g", "liq_normalise", "liq_wall_zero",
	"liq_save_vel", "liq_gravity", "liq_divergence"]
## The stages of a substep that are built, by the name of the twin's class
## each must equal, in the twin's order (LiquidTwinSolver._run_substep).
const SUBSTEP_STAGES: PackedStringArray = ["liq_clear", "liq_cell_lists", "liq_p2g", "liq_normalise", "liq_mass", "liq_density",
	"liq_wall_zero", "liq_save_vel", "liq_gravity", "liq_divergence"]
## The local sizes of the stages' workgroups: a grid stage's group is
## GRID_GROUP by GRID_GROUP, a stage over particles or entries has
## LINE_GROUP in a row.
const GRID_GROUP := 16
const LINE_GROUP := 64
## What a dispatch covers (dispatches_of): the nodes of the grid, the
## particle slots in use, the entries of cell_start, or one group.
const OVER_NODES := 0
const OVER_PARTICLES := 1
const OVER_ENTRIES := 2
const OVER_ONE := 3
## The most parts a stage file holds.
const PARTS := 4


static func dispatches_of(stage_name: String) -> Array[Array]:
	## The dispatches of a stage, [stage file, part, what the dispatch
	## covers] each, in the order they run; nothing for a name that is no
	## stage. The names are SUBSTEP_STAGES', each the stage that must equal
	## the twin's class of that name, and the two halves of liq_cell_lists
	## that the parity harness runs apart: liq_cell_scatter, the four parts
	## of the file liq_cell_lists (the entries of cell_start zeroed, the
	## particles counted, the prefix sum by one invocation, the particles
	## scattered), and liq_cell_sort, every run put in order.
	var rows: Array[Array] = []
	match stage_name:
		"liq_clear":
			rows = [["liq_clear", 0, OVER_NODES]]
		"liq_cell_scatter":
			rows = [["liq_cell_lists", 0, OVER_ENTRIES], ["liq_cell_lists", 1, OVER_PARTICLES], ["liq_cell_lists", 2, OVER_ONE],
				["liq_cell_lists", 3, OVER_PARTICLES]]
		"liq_cell_sort":
			rows = [["liq_cell_sort", 0, OVER_NODES]]
		"liq_cell_lists":
			rows = dispatches_of("liq_cell_scatter")
			rows.append_array(dispatches_of("liq_cell_sort"))
		"liq_p2g":
			rows = [["liq_p2g", 0, OVER_PARTICLES]]
		"liq_normalise":
			rows = [["liq_normalise", 0, OVER_NODES]]
		"liq_mass":
			rows = [["liq_p2g", 1, OVER_PARTICLES]]
		"liq_density":
			rows = [["liq_normalise", 1, OVER_NODES]]
		"liq_wall_zero":
			rows = [["liq_wall_zero", 0, OVER_NODES]]
		"liq_save_vel":
			rows = [["liq_save_vel", 0, OVER_NODES]]
		"liq_gravity":
			rows = [["liq_gravity", 0, OVER_NODES]]
		"liq_divergence":
			rows = [["liq_divergence", 0, OVER_NODES]]
	return rows


static func groups_of(over: int, width: int, height: int, live: int) -> PackedInt32Array:
	## The workgroups [x, y] of a dispatch that covers `over` on a width by
	## height grid with `live` particle slots in use: the nodes in groups
	## of GRID_GROUP by GRID_GROUP over (width + 1) by (height + 1), the
	## particles and the cells + 1 entries of cell_start in rows of
	## LINE_GROUP, each count rounded up to whole groups, and one group
	## for a serial walk. Never fewer than one group (the device refuses a
	## dispatch of none): a stage's invocations past the last node,
	## particle or entry return at once.
	match over:
		OVER_NODES:
			return PackedInt32Array([(width + GRID_GROUP) / GRID_GROUP, (height + GRID_GROUP) / GRID_GROUP])
		OVER_PARTICLES:
			return PackedInt32Array([maxi(1, (live + LINE_GROUP - 1) / LINE_GROUP), 1])
		OVER_ENTRIES:
			return PackedInt32Array([(width * height + LINE_GROUP) / LINE_GROUP, 1])
	return PackedInt32Array([1, 1])
