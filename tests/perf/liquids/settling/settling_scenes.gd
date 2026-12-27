class_name SettlingScenes
extends RefCounted
## The settling probe's scene sets (settling design 2026-11-23, 10.1,
## 10.2, 10.3 and 12; the settling plan's Task 12; rulings R185 and R193
## to R195). Not a test; a library of the probe (tests/perf/liquids/
## settling/), with no entry point. A scene is named by a string; names
## lists a set, form says how a scene is built, stop_tick and ticks give
## its run, and every encoding is data here or the one function it is
## shared with. Built from the spikes' probes (spike-4/spike.diff of
## tests/perf/liquids/settling_spikes/: scenes.gd, spike_pour.gd,
## spike_pour2.gd, spike_heap.gd, spike_deep.gd, spike_sink.gd,
## spike_scn.gd, and the tools that named the runs, run_family.sh and
## run_sink.sh), re-read against the design's words; the sets `width` and
## `odd` are the controller's scenes, rulings R194 and R195, laid from
## risks 2 and 8's words with no spike behind them. Amendment 1 of the
## design (2026-12-14; the plan amendment's Task A2) adds the set `rows`
## (its 8.7, C20, laid as the diagnosis's controller/mix_trace.gd and
## film_trace.gd lay them), re-lays the width boxes (8.5, C16) and runs
## laid_scaled and poured to scenario 2's window (8.2, C13: GAME_TICKS).
##
## The forms, set by set (ruling R193: a set whose evidence is a bare
## twin stays one, so its figures can be held to the spikes'):
##   FORM_TICK   build(scene) -> CellTick, a twin attached, its events
##               queued and its hand-laid particles in the twin's state;
##               run as the sandbox runs a tick (run_tick, then the
##               tick's substeps): pours, pours2, family, outside, heap,
##               slack, game, motion, order, deep, flips, width:vessel,
##               odd:three.
##   FORM_TWIN   build_twin(scene) -> LiquidTwinSolver, a bare twin (no
##               world, no bridge) run a substep at a time, a tick being
##               SUBSTEPS_PER_TICK of them: sink (the tracer is made by
##               tracer: at once for sink:1, once the pool sleeps for the
##               well's eight), trap, the width boxes, odd:pocket,
##               odd:sealed, odd:pile, rows, pockets (a pocket made at rest
##               is made by make_pockets once the probe has run its pool
##               POCKET_REST_SUBSTEPS substeps). The width boxes (the twenty
##               of width:<w>:<liquid> and width:half:<w>) take the
##               tick's boundary after every twelfth substep
##               (takes_boundary; amendment 2 of the design, 2026-12-21,
##               C25, which amends ruling R193 for these boxes alone: a
##               bare twin keeps what the boundary's walk would divide,
##               and in a box a film's front kept so pumps, a form the
##               game never runs); every other FORM_TWIN scene stays
##               bare.
##   FORM_STATE  build_sliver(scene) -> LiquidState, run by the settle
##               stage alone (SettlingMeasure.settle_alone): sliver.
##   FORM_ROW    the eruption's rows, EruptionScene.row alone
##               (eruption_row names its arguments): eruption.
##
## What a run learns as it goes (ruling R193) is held by the caller in a
## Dictionary it passes to step on every tick and reads: for the
## two-liquid pours, "second_start" and "second_stop" once the second
## pour is queued. stop_tick reads -1 where the stop is known only at run
## time (pours2, and the well's sink scenes, whose tracer is placed once
## the pool sleeps). Nothing of a run is kept on the CellTick or in a
## static.
##
## The sets:
##   pours      the playtest pours: the sandbox's 96x72 world and the
##              registry's substances, the spigot at the nozzle (48, 12)
##              straight down, on for 60 ticks, mercury and water;
##              260 ticks (spike_pour.gd, run_pours.sh).
##   pours2     water on mercury (mercury 60 ticks, then water 60) and
##              mercury into water (water 100, then mercury 40), the
##              second pour started once the first has slept 3 ticks or
##              at the first stop + POURS2_REST_CAP (spike_pour2.gd).
##   family     16b's 58 on the 16x12 cauldron (scenes.gd; run_family.sh
##              names them and their ticks).
##   outside    the eight outside the family (run_family.sh's extra).
##   heap       64 eighths stepped 8 down to 4 over eleven cells on a
##              full pool, in mercury, water, acid and oil
##              (spike_heap.gd), 400 ticks.
##   slack      32 rows of water laid at rest in a 16x40 cauldron from
##              row 8, the pressure from 0 (spike_deep.gd 40 8 60).
##   sink       scene 1, twin_mercury_sinks' pool and tracer from p = 0
##              (TestLiquidProbes), and the eight of the 96x72 well
##              (spike_sink.gd), 200 ticks.
##   game       the GPU suite's fill, fill_10, laid_scaled, poured, calm
##              and level at 96x72 on the twin (TestLiquidScenariosGpu.
##              scene, LiquidScenarios96), at that suite's ticks but
##              laid_scaled and poured, run to 130 and 160 (GAME_TICKS:
##              amendment 1, C13, so that scenario 2's window of 100 ticks
##              after the last input is read held for 20; the shared table
##              takes them with the device's pins in the plan's Task 20).
##   motion     scenario 4's bubble and scenario 5's wash as
##              TestLiquidScenarios lays them, 64 and 80 ticks (the
##              spike's runs, ruling R193); motion_reading reads the
##              bubble's credits and the first landing speed (K7).
##   eruption   the eruption probe's two rows with a quarter of a cell of
##              air, water and mercury (H7).
##   trap       C11 (rulings R193 and R196): a corridor under a plate, a
##              9x3 ring whose open row 1 (x 1 to 7) lies under its top
##              wall; 1.5 cells of air entered in its middle cell as an R79
##              request leaves it (LiqSpawn.run: two particles of 786_432)
##              and one gas particle of air of FLUID_FILL_Q (524_288) in
##              each other corridor cell, no liquid: 4.5 cells of gas in 7,
##              every cell of it fluid under the plate, so stage 15
##              converts nothing there and only C11 can relieve the
##              over-full cell; 60 ticks. The probe checks at its end:
##              escaped 0, the gas conserved, over 0; Task 14 runs it once
##              with the gas-alone clause off.
##   order      H6's four for the reversed walk: a1 and gen:2:6:13:2 for
##              60 ticks, a3:5 for 120, fill:11/16 for 40 (named with
##              `order:` before the family's name, since their ticks are
##              not the family's).
##   width      R194, re-laid by amendment 1 (C16): boxes w by 4 inside a
##              wall ring, w = 16, 33, 64, 90, in water, oil, acid and
##              mercury: the floor row full, and on the row above three
##              eighths of a cell a column, 3 * w eighths as whole cells
##              from the left and the remainder in the next cell, at rest;
##              the boxes at half a cell a column as R194 laid them (4 * w
##              eighths so), in water alone, as S22's threshold probe
##              (width:half:<w>); 400 ticks at 16 and 33, 800 at 64 and
##              1 600 at 90 (amendment 2, C26: with the boundary the 90
##              box of oil is first asleep at tick 1 291);
##              and the sandbox's vessel laid full below its widest row
##              (row 39, 92 cells: rows 40 to 70 laid) and poured over the
##              well at the scenes' rate until that row's 92 cells are in
##              (184 ticks), then 300 ticks.
##   deep       the slack probe at 72 rows (a 16x80 cauldron from row 8),
##              water and mercury, 60 ticks (ruling R193).
##   odd        R195: a pocket under a plate, a sealed box over its room,
##              water, oil and mercury poured in turn, a sand pile over a
##              resting pool (each at its builder).
##   flips      risk 4: the three late pours of 6 cells on two mercury
##              rows of spike 4's AX (gen:2:6:8:2, gen:2:6:11:2,
##              gen:2:6:11:4) and fill:7/16, at the family's ticks.
##   sliver     R185: the Task 8 review's row, 8 exactly full cells of
##              mercury under water on a floor, the mercury a staircase,
##              one sand sliver in the first cell, at 8, 16 and 33
##              columns (steps 2000, 2000 and 2040 q) with slivers of 1,
##              7, 50 and 313 q; run by the stage alone to SLIVER_TICKS.
##   rows       amendment 1, C20 (8.7): the states no gate scene held,
##              laid by hand on a bare twin in a 16-wide interior in a
##              wall ring (ROWS: mixed rows, films with a dry edge, lone
##              drops, and two records), each run ROWS_TICKS whole; K10
##              reads them (rows_interface_row, rows_lower).
##   pockets    risk 9 (B4) and amendment 1's risk 25: ruling R152's
##              fixtures, homed by the settling plan's Task 15 from the
##              liquids plan's workspace (the source review of its Task
##              22s, probes f10_fixture_pocket.gd and
##              g7_pocket_pressure.gd): steam pockets in a pool of the
##              cell fixture's mercury, 8 wide, 6 or 10 rows deep, one or
##              two pockets, laid cold (24) or made in the pool at rest
##              (16); 20 ticks, the fixtures' 240 substeps (_gas_pool).
##              A record, not a gate: the probe counts the runs an
##              error stops.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")

const ONE := FixedMath.FRAC_ONE
const POS := FixedMath.POS_ONE
const EIGHTH := FixedMath.FRAC_ONE / 8
const LIQUID := LiquidConstants.KIND_LIQUID
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const GAS := LiquidConstants.KIND_GAS

const FORM_TICK := 0
const FORM_TWIN := 1
const FORM_STATE := 2
const FORM_ROW := 3

const SETS: PackedStringArray = ["pours", "pours2", "family", "outside", "heap", "slack", "sink", "game", "motion", "eruption",
	"trap", "order", "width", "deep", "odd", "flips", "sliver", "rows", "pockets"]

## The family's eleven of 16b's step 1, in run_family.sh's order, and
## the generated pours' axes (gen:depth:cells:nozzle_x:rate_den).
const STEP1: PackedStringArray = ["a1", "a3:0", "a3:1", "a3:2", "a3:3", "a3:4", "a3:5", "a5", "a7", "a8", "a6"]
const GEN_DEPTHS: Array[int] = [1, 2]
const GEN_CELLS: Array[int] = [3, 6, 11]
const GEN_NOZZLES: Array[int] = [8, 11, 13]
const GEN_RATES: Array[int] = [2, 4]
const OUTSIDE: PackedStringArray = ["lay:2:m", "lay:4:m", "lay:6:m", "t3:1", "a1w", "thin:2:m", "thin:4:m", "thin:6:m"]
const FLIPS: PackedStringArray = ["gen:2:6:8:2", "gen:2:6:11:2", "gen:2:6:11:4", "fill:7/16"]
## H6's four and their ticks.
const ORDER := {"order:a1": 60, "order:gen:2:6:13:2": 60, "order:a3:5": 120, "order:fill:11/16": 40}
## A3's six variants (scenes.gd): [rate, on tick, off tick, nozzle y,
## aim y], and the ticks of the step-1 scenes' stops.
const A3: Array = [[FixedMath.FRAC_ONE / 2, 3, 13, 6, 65536], [FixedMath.FRAC_ONE / 8, 3, 43, 2, 65536], [FixedMath.FRAC_ONE / 8, 3, 43, 7, 0],
	[FixedMath.FRAC_ONE / 2, 3, 19, 2, 65536], [FixedMath.FRAC_ONE / 2, 3, 25, 2, 65536], [FixedMath.FRAC_ONE / 2, 3, 13, 2, 65536]]
const STEP1_STOPS := {"a1": 13, "a5": 19, "a6": 130, "a7": 10, "a8": 41, "a1w": 13}

## The playtest pours: on ticks, the run's ticks.
const POUR_ON := 60
const POUR_TICKS := 260
## The two-liquid pours: [first, its ticks, second, its ticks], the cap
## of the first pour's rest, the ticks it must sleep, the run after the
## second stop.
const POURS2 := {"pour2:wm": ["Mercury", 60, "Water", 60], "pour2:mw": ["Water", 100, "Mercury", 40]}
const POURS2_REST_CAP := 150
const POURS2_ASLEEP := 3
const POURS2_AFTER := 200

## The heap (spike_heap.gd): particles a cell on row 7 from x = 3.
const HEAP: Array[int] = [8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 4]
const HEAP_LIQUIDS: PackedStringArray = ["Mercury", "Water", "Acid", "Oil"]
const HEAP_TICKS := 400

## The slack probe and its deep form (spike_deep.gd): height, top row.
const SLACK_HEIGHT := 40
const DEEP_HEIGHT := 80
const SLACK_TOP := 8
const SLACK_TICKS := 60

## The sink scenes (spike_sink.gd): the well, the run, and each scene's
## [medium, tracer, kind, at the top (else at the floor), what, grain q].
const WELL_X0 := 46
const WELL_X1 := 50
const WELL_TOP := 29
const WELL_BOTTOM := 70
const SINK_TICKS := 200
## The spike's cap on the substeps to the pool's first sleep, and its
## first substeps after the tracer run with the skip off (the twin's
## verdict is not reset by the tracer's words: the caller runs these
## with skip_enabled false, so the first one runs).
const SINK_REST_CAP := 1200
const SINK_DETAIL := 36
const SINK := {
	"sink:mercury_in_water": ["Water", "Mercury", LiquidConstants.KIND_LIQUID, true, "one", 0],
	"sink:mercury_in_oil": ["Oil", "Mercury", LiquidConstants.KIND_LIQUID, true, "one", 0],
	"sink:mercury_in_acid": ["Acid", "Mercury", LiquidConstants.KIND_LIQUID, true, "one", 0],
	"sink:sand_in_water": ["Water", "Sand", LiquidConstants.KIND_SEDIMENT, true, "one", 0],
	"sink:grain_in_water": ["Water", "Sand", LiquidConstants.KIND_SEDIMENT, true, "grain", 16_573],
	"sink:water_in_mercury": ["Mercury", "Water", LiquidConstants.KIND_LIQUID, false, "one", 0],
	"sink:oil_in_water": ["Water", "Oil", LiquidConstants.KIND_LIQUID, false, "one", 0],
	"sink:cell_of_mercury_in_water": ["Water", "Mercury", LiquidConstants.KIND_LIQUID, true, "cell", 0],
}
const SINK_SUB_X: Array[int] = [FixedMath.POS_ONE / 4, 3 * FixedMath.POS_ONE / 4]
const SINK_SUB_Y: Array[int] = [FixedMath.POS_ONE / 8, 3 * FixedMath.POS_ONE / 8, 5 * FixedMath.POS_ONE / 8, 7 * FixedMath.POS_ONE / 8]

## The game's scenes and the motion pair, and the two scenes whose runs
## the probe's own table sets (amendment 1, C13: scenario 2's window of
## 100 ticks after the last input, the lay at tick 10 and the spigot's
## stop at tick 40, read held for 20 more), read by ticks before the GPU
## suite's shared table.
const GAME: PackedStringArray = ["fill", "fill_10", "laid_scaled", "poured", "calm", "level"]
const GAME_TICKS := {"laid_scaled": 130, "poured": 160}
const BUBBLE_TICKS := 64
const WASH_TICKS := 80

## The trap: a 9x3 ring, one open row under the ring's top (the plate),
## the request in its middle cell (4, 1), half a cell of gas in each of
## the others.
const TRAP_WIDTH := 9
const TRAP_HEIGHT := 3
const TRAP_CELL := TRAP_WIDTH + 4
const TRAP_AMOUNT := 3 * FixedMath.FRAC_ONE / 2
## The gas laid in each other corridor cell (R196): half a cell, the
## fill at which stage 15 keeps gas under an obstacle.
const TRAP_SIDE_Q := LiquidConstants.FLUID_FILL_Q
const TRAP_TICKS := 60

## The width boxes (R194; amendment 1, C16) and the vessel's run after its
## stop: the eighths a column laid over the floor row, three in the boxes
## and four (half a cell) in the threshold's boxes, which are of water.
const WIDTHS: Array[int] = [16, 33, 64, 90]
const WIDTH_LIQUIDS: PackedStringArray = ["Water", "Oil", "Acid", "Mercury"]
const WIDTH_ROWS := 4
const WIDTH_EIGHTHS := 3
const HALF_EIGHTHS := 4
const HALF_LIQUID := "Water"
const VESSEL_AFTER := 300

## The odd scenes (R195): their ticks, and the three liquids' stream; the
## sealed box's interior, SEALED_COLUMNS by SEALED_ROWS (H4 reads its
## rows by its width: amendment 1, C14).
const ODD := {"odd:pocket": 200, "odd:sealed": 200, "odd:three": POUR_TICKS + 150, "odd:pile": 300}
const SEALED_COLUMNS := 6
const SEALED_ROWS := 4
const THREE: PackedStringArray = ["Water", "Oil", "Mercury"]

## The sliver's row (R185): base mercury, columns and their steps, the
## slivers, the run.
const SLIVER_BASE := 500_000
const SLIVER_STEPS := {8: 2000, 16: 2000, 33: 2040}
const SLIVER_Q: Array[int] = [1, 7, 50, 313]
const SLIVER_TICKS := 50

## The set `rows` (amendment 1, C20; the plan amendment's Task A2 table),
## as the diagnosis's controller/mix_trace.gd and film_trace.gd lay them:
## a ROWS_WIDTH interior in a wall ring, MIX_ROWS interior rows for a mix
## or a drop and FILM_ROWS for a film, the rows over what is laid left
## empty; ROWS_TICKS run whole. Each scene: [lower substance, upper
## liquid, the lower's kind, pattern, a, b, base, caps, bead q]:
##   pattern "half"  the interface row (MIX_ROWS - base) holds a eighths of
##                   the lower substance in columns 1 to 8 and b in 9 to
##                   16, on each cell's lowest slots, the rest of the cell
##                   (8 eighths in all) the upper liquid; base full rows of
##                   the lower substance under it and caps full rows of the
##                   upper liquid over it;
##   pattern "alt"   a in the odd columns, b in the even;
##   pattern "one"   a in column 8 alone, b in every other; with bead q
##                   above 0, column 8 holds one particle of bead q of the
##                   lower substance low in the cell and the upper liquid
##                   in eighths as far as it fits, (FRAC_ONE - q) / EIGHTH;
##   pattern "film"  base (two) full rows of the lower liquid and the film,
##                   a eighths of the upper liquid in columns 1 to 8 and b
##                   in 9 to 16, in the row over them; nothing over it.
## The last two are records (rows_record): K10 gives them no verdict.
## The columns named are the probe's, at ROWS_WIDTH; rows_box lays a
## scene at another width with width / 2 for 8 and width for 16 (the
## unit suite's reduced scenes).
const ROWS_WIDTH := 16
const MIX_ROWS := 7
const FILM_ROWS := 6
const ROWS_TICKS := 150
const ROWS_BEAD_Q := FixedMath.FRAC_ONE / 4
const ROWS_RECORD := "rows:rec:"
const ROWS := {
	"rows:mix:3:5:half": ["Mercury", "Water", LIQUID, "half", 3, 5, 2, 2, 0],
	"rows:mix:3:5:alt": ["Mercury", "Water", LIQUID, "alt", 3, 5, 2, 2, 0],
	"rows:mix:1:7:half": ["Mercury", "Water", LIQUID, "half", 1, 7, 2, 2, 0],
	"rows:mix:0:8:half": ["Mercury", "Water", LIQUID, "half", 0, 8, 2, 2, 0],
	"rows:mix:3:5:floor": ["Mercury", "Water", LIQUID, "half", 3, 5, 0, 2, 0],
	"rows:mix:3:5:surface": ["Mercury", "Water", LIQUID, "half", 3, 5, 2, 0, 0],
	"rows:mix:3:5:oil": ["Mercury", "Oil", LIQUID, "half", 3, 5, 2, 2, 0],
	"rows:mix:3:5:iron": ["Iron Filings", "Water", SEDIMENT, "half", 3, 5, 2, 2, 0],
	"rows:film:1:3": ["Mercury", "Water", LIQUID, "film", 1, 3, 2, 0, 0],
	"rows:film:0:3": ["Mercury", "Water", LIQUID, "film", 0, 3, 2, 0, 0],
	"rows:film:0:1": ["Mercury", "Water", LIQUID, "film", 0, 1, 2, 0, 0],
	"rows:film:0:4": ["Mercury", "Water", LIQUID, "film", 0, 4, 2, 0, 0],
	"rows:film:0:4:oil": ["Mercury", "Oil", LIQUID, "film", 0, 4, 2, 0, 0],
	"rows:drop:floor": ["Mercury", "Water", LIQUID, "one", 0, 0, 0, 2, ROWS_BEAD_Q],
	"rows:drop:layer": ["Mercury", "Water", LIQUID, "one", 0, 0, 2, 2, ROWS_BEAD_Q],
	"rows:drop:oil": ["Mercury", "Oil", LIQUID, "one", 0, 0, 2, 2, ROWS_BEAD_Q],
	"rows:drop:eighth": ["Mercury", "Water", LIQUID, "one", 1, 0, 0, 2, 0],
	"rows:rec:acid_water": ["Acid", "Water", LIQUID, "half", 0, 8, 2, 2, 0],
	"rows:rec:water_oil": ["Water", "Oil", LIQUID, "half", 0, 8, 2, 2, 0],
}

## The seed of the bare twins.
const TWIN_SEED := 1

## The set `pockets` (ruling R152's fixtures; _gas_pool): the depths
## laid, the pockets a pool holds, the layings of each kind ("cold": the
## pockets laid as steam, f10's six; "rest": made once the pool has run
## POCKET_REST_SUBSTEPS, g7's four), the box's width and its first laid
## row, the ticks run (240 substeps), and the fixtures' seed.
const POCKET_DEPTHS: Array[int] = [6, 10]
const POCKET_COUNTS: Array[int] = [1, 2]
const POCKET_LAYINGS := {"cold": 6, "rest": 4}
const POCKET_WIDTH := 8
const POCKET_TOP := 3
const POCKET_TICKS := 20
const POCKET_REST_SUBSTEPS := 240
const POCKET_SEED := 7


static func names(set_name: String) -> PackedStringArray:
	## The scenes of the set, in a fixed order.
	var out := PackedStringArray()
	match set_name:
		"pours":
			out = ["pour:Mercury", "pour:Water"]
		"pours2":
			for key: String in POURS2:
				out.append(key)
		"family":
			for k in range(6, 17):
				out.append("fill:%d/16" % k)
			out.append_array(STEP1)
			for d in GEN_DEPTHS:
				for c in GEN_CELLS:
					for n in GEN_NOZZLES:
						for r in GEN_RATES:
							out.append("gen:%d:%d:%d:%d" % [d, c, n, r])
		"outside":
			out = OUTSIDE
		"heap":
			for liquid in HEAP_LIQUIDS:
				out.append("heap:" + liquid)
		"slack":
			out = ["slack"]
		"sink":
			out.append("sink:1")
			for key: String in SINK:
				out.append(key)
		"game":
			for name in GAME:
				out.append("game:" + name)
		"motion":
			out = ["motion:bubble", "motion:wash"]
		"eruption":
			out = ["eruption:water", "eruption:mercury"]
		"trap":
			out = ["trap"]
		"order":
			for key: String in ORDER:
				out.append(key)
		"width":
			for w in WIDTHS:
				for liquid in WIDTH_LIQUIDS:
					out.append("width:%d:%s" % [w, liquid])
			for w in WIDTHS:
				out.append("width:half:%d" % w)
			out.append("width:vessel")
		"deep":
			out = ["deep:Water", "deep:Mercury"]
		"odd":
			for key: String in ODD:
				out.append(key)
		"flips":
			out = FLIPS
		"sliver":
			for n: int in SLIVER_STEPS:
				for q in SLIVER_Q:
					out.append("sliver:%d:%d" % [n, q])
		"rows":
			for key: String in ROWS:
				out.append(key)
		"pockets":
			for kind: String in POCKET_LAYINGS:
				for d in POCKET_DEPTHS:
					for n in POCKET_COUNTS:
						for laying in range(int(POCKET_LAYINGS[kind])):
							out.append("pockets:%s:%d:%d:%d" % [kind, d, n, laying])
	return out


static func form(scene: String) -> int:
	## How the scene is built (the header's forms).
	if scene.begins_with("sliver:"):
		return FORM_STATE
	if scene.begins_with("eruption:"):
		return FORM_ROW
	if (scene.begins_with("sink:") or scene.begins_with("rows:") or scene.begins_with("pockets:") or scene == "trap"
			or scene in ["odd:pocket", "odd:sealed", "odd:pile"]):
		return FORM_TWIN
	if scene.begins_with("width:") and scene != "width:vessel":
		return FORM_TWIN
	return FORM_TICK


static func takes_boundary(scene: String) -> bool:
	## Whether the probe runs this scene's bare twin with the tick's
	## boundary after every twelfth substep (the header's forms;
	## amendment 2 of the design, C25).
	return scene.begins_with("width:") and scene != "width:vessel"


static func stop_tick(scene: String) -> int:
	## The tick of the scene's last input (design 10.2's stop); 0 for a
	## scene laid at its start; -1 where the stop is known only at run
	## time (pours2: the caller's run Dictionary holds it once step has
	## queued the second pour; the well's sink scenes: the tracer placed
	## once the pool sleeps).
	if scene == "odd:three":
		return POUR_ON
	var p := scene.split(":")
	match p[0]:
		"pour":
			return POUR_ON
		"pour2":
			return -1
		"sink":
			return 0 if scene == "sink:1" else -1
		"order":
			return stop_tick(scene.substr(6))
		"game":
			return _game_stop(p[1])
		"motion":
			return TestLiquidScenarios.BUBBLE_TICK if p[1] == "bubble" else TestLiquidScenarios.WASH_OFF_TICK
		"width":
			return _vessel_pour_ticks() if scene == "width:vessel" else 0
		"fill", "thin", "lay", "t3":
			return 10
		"a3":
			return [13, 43, 43, 19, 25, 13][int(p[1])]
		"gen":
			return 3 + int(p[2]) * int(p[4])
		"rows", "pockets":
			return 0
	return int(STEP1_STOPS.get(scene, 0))


static func ticks(scene: String) -> int:
	## The ticks the scene is run (at most: a runner may stop at a held
	## rest); for a bare twin a tick is SUBSTEPS_PER_TICK substeps, for a
	## sliver the substeps the stage alone runs are ticks * 12.
	var p := scene.split(":")
	match p[0]:
		"pour":
			return POUR_TICKS
		"pour2":
			var cfg: Array = POURS2[scene]
			return int(cfg[1]) + POURS2_REST_CAP + int(cfg[3]) + POURS2_AFTER
		"fill":
			return 250
		"heap":
			return HEAP_TICKS
		"slack", "deep":
			return SLACK_TICKS
		"sink":
			return SINK_TICKS
		"game":
			if GAME_TICKS.has(p[1]):
				return GAME_TICKS[p[1]]
			for row: Array in TestLiquidScenariosGpu.SCENES:
				if row[0] == p[1]:
					return row[1]
		"motion":
			return BUBBLE_TICKS if p[1] == "bubble" else WASH_TICKS
		"eruption":
			return EruptionScene.REST_TICKS
		"trap":
			return TRAP_TICKS
		"order":
			return ORDER[scene]
		"width":
			if scene == "width:vessel":
				return _vessel_pour_ticks() + VESSEL_AFTER
			var w := _box_width(p)
			return 400 if w <= 33 else (800 if w <= 64 else 1600)
		"odd":
			return ODD[scene]
		"sliver":
			return SLIVER_TICKS
		"rows":
			return ROWS_TICKS
		"pockets":
			return POCKET_TICKS
	return 400 if scene == "a6" else 300


static func build(scene: String) -> CellTick:
	## A FORM_TICK scene before its first tick: a twin attached, its events
	## queued and its hand-laid particles in the twin's state. A name of
	## another form is an error that names it (ruling R198e (3); the probe
	## checks a name against names() before it builds).
	assert(form(scene) == FORM_TICK, "SettlingScenes.build: %s is not a FORM_TICK scene (its form is %d)" % [scene, form(scene)])
	var p := scene.split(":")
	match p[0]:
		"pour":
			return _pour(p[1])
		"pour2":
			var cfg: Array = POURS2[scene]
			return _pour(cfg[0], cfg[1])
		"heap":
			return _heap(p[1])
		"slack":
			return _slack(SLACK_HEIGHT, H.WATER)
		"deep":
			return _slack(DEEP_HEIGHT, H.WATER if p[1] == "Water" else H.MERCURY)
		"game":
			return TestLiquidScenariosGpu.scene(p[1])
		"motion":
			return _bubble() if p[1] == "bubble" else _wash()
		"order":
			return build(scene.substr(6))
		"width":
			return _vessel()
		"odd":
			return _three()
	return _family(scene)


static func step(t: CellTick, scene: String, tick: int, run: Dictionary) -> void:
	## What the scene does between ticks, called before tick `tick`'s
	## run_tick and after the substeps the tick before owed (the first
	## call at tick 0). The two-liquid pours: once the first pour has
	## stopped and then slept POURS2_ASLEEP ticks in a row (every substep
	## of a tick skipped), or at its stop + POURS2_REST_CAP, the second
	## pour is queued, on from this tick for its ticks; run["second_start"]
	## and run["second_stop"] are set then. run["asleep"] counts the ticks
	## asleep and run["skipped"] the twin's skipped substeps last seen.
	## Every other scene does nothing here.
	if not scene.begins_with("pour2:") or run.has("second_start"):
		return
	var cfg: Array = POURS2[scene]
	var first_ticks: int = cfg[1]
	var twin := t.solver as LiquidTwinSolver
	var skipped := twin.substeps_skipped()
	if tick > 0:
		var slept: bool = tick - 1 > first_ticks and skipped - int(run.get("skipped", 0)) == LiquidConstants.SUBSTEPS_PER_TICK
		run["asleep"] = int(run.get("asleep", 0)) + 1 if slept else 0
	run["skipped"] = skipped
	if int(run.get("asleep", 0)) < POURS2_ASLEEP and tick < first_ticks + POURS2_REST_CAP:
		return
	var second := t.props.id_of(cfg[2])
	var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
	var aim := _aim(nozzle)
	var stop: int = tick + int(cfg[3])
	t.apply_inputs([SandboxSpigot.event(tick, nozzle, aim, second, true), SandboxSpigot.event(stop, nozzle, aim, second, false)])
	run["second_start"] = tick
	run["second_stop"] = stop


static func motion_reading(t: CellTick, scene: String) -> int:
	## K7's reading of the motion scenes at a tick's hash point: for the
	## bubble, the escape credits the tick's readback holds (the tick it is
	## credited is the first with one); for the wash, the readback's speed
	## at the landing cell (TestLiquidScenarios.WASH_LANDING) when the tick
	## made a sediment request there, else 0 (the first landing speed is
	## the first above 0).
	var readback := t.bridge.readback
	if readback == null:
		return 0
	if scene == "motion:bubble":
		return readback.escaped_cell.size()
	for r: Array in TestLiquidScenarios._requests_of_kind(t.world, SEDIMENT):
		if r[0] == TestLiquidScenarios.WASH_LANDING:
			return TestLiquidScenarios._speed(readback, TestLiquidScenarios.WASH_LANDING)
	return 0


static func eruption_row(scene: String) -> Dictionary:
	## The eruption's row (EruptionScene.row): the liquid of the name with
	## a quarter of a cell of air.
	return EruptionScene.row(H.WATER if scene == "eruption:water" else H.MERCURY, 2)


static func build_twin(scene: String) -> LiquidTwinSolver:
	## A FORM_TWIN scene before its first substep. A name of another form
	## is an error that names it (ruling R198e (3)).
	assert(form(scene) == FORM_TWIN, "SettlingScenes.build_twin: %s is not a FORM_TWIN scene (its form is %d)" % [scene, form(scene)])
	if scene == "sink:1":
		var pin := TestLiquidProbes._fresh()
		TestLiquidProbes._fill(pin, H.MERCURY, LIQUID, TestLiquidProbes.TOP_ROW)
		return pin
	if scene.begins_with("sink:"):
		return _well(SINK[scene][0])
	if scene.begins_with("rows:"):
		return rows_box(scene, ROWS_WIDTH)
	if scene.begins_with("pockets:"):
		return _gas_pool(scene)
	match scene:
		"trap":
			return _trap()
		"odd:pocket":
			return _pocket()
		"odd:sealed":
			return _sealed()
		"odd:pile":
			return _pile()
	var p := scene.split(":")
	if p[1] == "half":
		return _width_box(_box_width(p), HALF_LIQUID, HALF_EIGHTHS)
	return _width_box(_box_width(p), p[2], WIDTH_EIGHTHS)


static func rows_interface_row(scene: String) -> int:
	## The `rows` scene's interface row, the one K10 reads above (amendment
	## 1, 8.7): the highest row laid with any of the lower substance; a
	## mix's or a drop's own row, MIX_ROWS less its base rows (the mixed
	## row; the drop's), and a film's pool top, FILM_ROWS - 1.
	var cfg: Array = ROWS[scene]
	if cfg[3] == "film":
		return FILM_ROWS - 1
	return MIX_ROWS - int(cfg[6])


static func rows_lower(scene: String) -> int:
	## The `rows` scene's lower substance, the denser one K10 reads above
	## its interface row (the registry's id).
	return _registry().id_of(ROWS[scene][0])


static func rows_record(scene: String) -> bool:
	## Whether the `rows` scene is one of the two records (amendment 1,
	## 8.7: no verdict of K10's; their end rows printed).
	return scene.begins_with(ROWS_RECORD)


static func tracer(solver: LiquidTwinSolver, scene: String) -> Dictionary:
	## The sink scene's tracer: for sink:1 the mercury particle the pool was
	## laid with (as the test, from p = 0); for the well's eight, made of
	## the resting pool's particles in the centre column's top or floor
	## cell (spike_sink.gd): one particle of the slot nearest the laid
	## place (slot 0 at the top, 6 at the floor) made the tracer, every
	## slot ("cell"), or a grain of q quanta carved out of one into a new
	## particle at its place ("grain"), so every fill stays a cell. The
	## twin's verdict is not reset by these words (SINK_DETAIL). Returns
	## "particles" (their indices), "substance", "kind" and "target_row"
	## (the floor row from the top, the top row from the floor).
	var s := solver.state
	if scene == "sink:1":
		var found: Array[int] = []
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_SUBSTANCE) == H.MERCURY:
				found.append(i)
		return {"particles": found, "substance": H.MERCURY, "kind": LIQUID, "target_row": TestLiquidProbes.BOTTOM_ROW}
	var cfg: Array = SINK[scene]
	var props := _registry()
	var sub := props.id_of(cfg[1])
	var kind: int = cfg[2]
	var at_top: bool = cfg[3]
	var world := CellWorld.new(s.width, s.height)
	var cx := (WELL_X0 + WELL_X1) / 2
	var cy := WELL_TOP if at_top else WELL_BOTTOM
	var made: Array[int] = []
	match cfg[4]:
		"cell":
			for slot in range(8):
				var i := _slot_particle(s, cx, cy, slot)
				if not made.has(i):
					_make(s, i, sub, kind, world.ambient_energy_of(LiquidConstants.SPAWN_AMOUNT_Q, sub, props))
					made.append(i)
		"grain":
			var q: int = cfg[5]
			var i := _slot_particle(s, cx, cy, 0 if at_top else 6)
			s.set_particle(i, LiquidConstants.W_AMOUNT, LiquidConstants.SPAWN_AMOUNT_Q - q)
			made.append(L.add(s, s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y), 0, 0, sub, kind, q,
				world.ambient_energy_of(q, sub, props)))
		_:
			var i := _slot_particle(s, cx, cy, 0 if at_top else 6)
			_make(s, i, sub, kind, world.ambient_energy_of(LiquidConstants.SPAWN_AMOUNT_Q, sub, props))
			made.append(i)
	return {"particles": made, "substance": sub, "kind": kind, "target_row": WELL_BOTTOM if at_top else WELL_TOP}


static func build_sliver(scene: String) -> LiquidState:
	## The sliver's row (R185; the Task 8 review's row.py): a (n + 2) x 3
	## walled state whose one open row holds n cells, cell x (0 to n - 1)
	## holding mercury SLIVER_BASE + step * x and water FRAC_ONE less that,
	## laid in that order, and in cell 0 the water q less and a sand sliver
	## of q as sediment laid after them: every cell exactly full. No
	## vertical pair runs (the ring's rows), as in the model's horizontal
	## phases; the pressure is 0. A name of another form is an error that
	## names it (ruling R198e (3)).
	assert(form(scene) == FORM_STATE, "SettlingScenes.build_sliver: %s is not a FORM_STATE scene (its form is %d)" % [scene, form(scene)])
	var p := scene.split(":")
	var n := int(p[1])
	var q := int(p[2])
	var step_q: int = SLIVER_STEPS[n]
	var s := L.state(n + 2, 3)
	for x in range(n):
		var cell := s.width + 1 + x
		var mercury := SLIVER_BASE + step_q * x
		L.lay(s, cell, H.MERCURY, LIQUID, [mercury])
		L.lay(s, cell, H.WATER, LIQUID, [ONE - mercury - (q if x == 0 else 0)])
		if x == 0:
			L.lay(s, cell, H.SAND, SEDIMENT, [q])
	return s


static func _registry() -> CellProps:
	## The registry's substances, as the sandbox loads them.
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func _sandbox(world: CellWorld) -> CellTick:
	## The sandbox's start on the world: the registry's substances, the
	## iron vessel, air at ambient in every cell that is not wall, a twin
	## attached at the tick's run seed (spike_pour.gd, spike_heap.gd).
	var props := _registry()
	var vessel := Vessel.build(world, props.id_of("Iron Ingot"))
	for cell in range(world.cell_count):
		if world.mask[cell] != CellWorld.MASK_WALL:
			world.add_portion(cell, props.air_id, ONE, CellWorld.OWNER_GAS)
	world.reset_energy_ambient(props)
	var t := CellTick.new(world, props, vessel)
	var solver := LiquidTwinSolver.new()
	solver.setup(world.width, world.height, props, t.run_seed)
	t.solver = solver
	return t


static func _aim(nozzle: Vector2i) -> Vector2i:
	## The pours' aim, straight down (spike_pour.gd with aim_dx 0).
	return SandboxSpigot.aim_of(nozzle, nozzle + Vector2i(0, 30 * POS))


static func _pour(liquid_name: String, on_ticks: int = POUR_ON) -> CellTick:
	## The sandbox's world with the spigot on from tick 0 and off from
	## on_ticks (the spigot is a level: one event on is the spike's event
	## of every tick).
	var t := _sandbox(CellWorld.new())
	var liquid := t.props.id_of(liquid_name)
	var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
	var aim := _aim(nozzle)
	t.apply_inputs([SandboxSpigot.event(0, nozzle, aim, liquid, true), SandboxSpigot.event(on_ticks, nozzle, aim, liquid, false)])
	return t


static func _three() -> CellTick:
	## odd:three (R195): the pours' world, nozzle and rate, the stream's
	## liquid water, oil and mercury in turn a tick each for POUR_ON ticks.
	var t := _sandbox(CellWorld.new())
	var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
	var aim := _aim(nozzle)
	var events := []
	for k in range(POUR_ON):
		events.append(SandboxSpigot.event(k, nozzle, aim, t.props.id_of(THREE[k % THREE.size()]), true))
	events.append(SandboxSpigot.event(POUR_ON, nozzle, aim, t.props.id_of(THREE[0]), false))
	t.apply_inputs(events)
	return t


static func _heap(liquid_name: String) -> CellTick:
	## The viscosity heap (spike_heap.gd): a 16x12 sandbox world; the well,
	## the floor row and row 8 laid full of the liquid at rest and row 7
	## from x = 3 to 13 laid with HEAP's particles, eighths on a cell's
	## grid of four columns and two rows (the lower row first), each
	## cell's air removed.
	var t := _sandbox(CellWorld.new(16, 12))
	var world := t.world
	var liquid := t.props.id_of(liquid_name)
	var s := (t.solver as LiquidTwinSolver).state
	for y in range(7, 11):
		for x in range(16):
			var cell := world.idx(x, y)
			if world.mask[cell] != CellWorld.MASK_OPEN:
				continue
			var n := 8
			if y == 7:
				n = HEAP[x - 3] if x >= 3 and x <= 13 else 0
			if n == 0:
				continue
			world.amount[cell * CellWorld.SLOTS] = 0
			world.compact(cell)
			world.set_ambient(cell, t.props)
			for k in range(n):
				L.add(s, x * POS + POS * (2 * (k % 4) + 1) / 8, y * POS + POS * (3 - 2 * (k / 4)) / 4, 0, 0, liquid, LIQUID,
					EIGHTH, world.ambient_energy_of(EIGHTH, liquid, t.props))
	return t


static func _slack(height: int, liquid: int) -> CellTick:
	## The slack probe (spike_deep.gd): a 16 by height cauldron, every open
	## cell from row SLACK_TOP down laid full of the liquid at rest
	## (LiquidScenarios96.lay, TestLiquidScenarios._lay_full's form), the
	## pressure from 0.
	var t := L.cauldron(16, height)
	for y in range(SLACK_TOP, height):
		for x in range(16):
			if t.world.mask[t.world.idx(x, y)] == CellWorld.MASK_OPEN:
				C.lay(t, x, y, liquid, 8)
	return t


static func _game_stop(name: String) -> int:
	match name:
		"fill":
			return TestLiquidScenariosGpu.FILL_OFF_TICK
		"fill_10":
			return TestLiquidScenariosGpu.FILL_10_OFF_TICK
		"poured":
			return TestLiquidScenariosGpu.POURED_OFF_TICK
		"calm":
			return 0
	return LiquidScenarios96.LAID_TICK


static func _bubble() -> CellTick:
	## Scenario 4 as the suite lays it: the calm pool, steam as gas into the
	## well at BUBBLE_TICK.
	var t := TestLiquidScenarios.calm_pool(16)
	t.apply_inputs([TestLiquidScenarios._paint(TestLiquidScenarios.BUBBLE_TICK, TestLiquidScenarios.WELL, H.STEAM,
		TestLiquidScenarios.BUBBLE_AMOUNT, CellWorld.OWNER_GAS)])
	return t


static func _wash() -> CellTick:
	## Scenario 5 as the suite lays it: the pile's two cells of sand as
	## powder and the scenes' spigot beside it, off from WASH_OFF_TICK.
	var t := L.cauldron(16, 12)
	var x := TestLiquidScenarios.WASH_NOZZLE_X
	t.apply_inputs([TestLiquidScenarios._paint(0, TestLiquidScenarios.PILE_EDGE, H.SAND, ONE, CellWorld.OWNER_POWDER),
		TestLiquidScenarios._paint(0, TestLiquidScenarios.PILE_BACK, H.SAND, ONE, CellWorld.OWNER_POWDER),
		L.pour(0, x, true), L.pour(TestLiquidScenarios.WASH_OFF_TICK, x, false)])
	return t


static func _vessel_widest() -> Array[int]:
	## The sandbox vessel's widest row, the lowest of its rows (from the rim
	## row down: the rows above the rim are the open air over the vessel,
	## 94 cells wide) with the most open cells, and that count: row 39, 92
	## cells (x 2 to 93; rows 12 to 39 hold 92, row 40 91).
	var world := CellWorld.new(LiquidScenarios96.WIDTH, LiquidScenarios96.HEIGHT)
	var vessel := Vessel.build(world, H.IRON)
	var best: Array[int] = [-1, 0]
	for y in range(vessel.rim_y, world.height):
		var n := 0
		for x in range(world.width):
			if world.mask[world.idx(x, y)] == CellWorld.MASK_OPEN:
				n += 1
		if n >= best[1]:
			best = [y, n]
	return best


static func _vessel_pour_ticks() -> int:
	## The ticks the scenes' spigot (L.POUR_RATE_Q a tick) takes to bring
	## the widest row's cells in.
	return _vessel_widest()[1] * ONE / L.POUR_RATE_Q


static func _vessel() -> CellTick:
	## width:vessel (R194): the sandbox's vessel as the game set builds it
	## (LiquidScenarios96.cauldron), water laid full in every open cell
	## below its widest row (lay_rows), the pressure from 0, and the scenes'
	## spigot over the well on from tick 0 until the widest row's cells are
	## in.
	var t := C.cauldron()
	C.lay_rows(t, _vessel_widest()[0] + 1, H.WATER)
	t.apply_inputs([C.pour(0, C.WELL_X, true), C.pour(_vessel_pour_ticks(), C.WELL_X, false)])
	return t


static func _spigot(tick: int, x: int, y: int, vy: int, sub: int, rate: int, on: bool) -> Dictionary:
	## scenes.gd's spigot event of the 16x12 cauldron: from the centre of
	## the cell (x, y), aimed (0, vy).
	return {"tick": tick, "type": "spigot", "x_q": x * POS + POS / 2, "y_q": y * POS + POS / 2, "vel_x_q": 0, "vel_y_q": vy,
		"substance": sub, "rate_q": rate, "on": on}


static func _paint(tick: int, cell: int, sub: int, amount: int) -> Dictionary:
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": CellWorld.OWNER_LIQUID}


static func _floor(t: CellTick, sub: int, amount: int, rows: int = 2) -> Array:
	## scenes.gd's mercury_floor, of any substance and amount: the well
	## (8, 10) at ONE, the floor row's cells x 5 to 11 at `amount`, and with
	## rows 3 row 8's x 3 to 13 at `amount`, painted at tick 0.
	var w := t.world
	var events := [_paint(0, w.idx(8, 10), sub, ONE)]
	for x in range(5, 12):
		events.append(_paint(0, w.idx(x, 9), sub, amount))
	if rows >= 3:
		for x in range(3, 14):
			events.append(_paint(0, w.idx(x, 8), sub, amount))
	return events


static func _family(scene: String) -> CellTick:
	## The 16x12 scenes of scenes.gd by name (the family, the eight outside
	## and the flips): fill:num/den, a1, a3:k, a5, a6, a7, a8, gen:d:c:n:r,
	## thin:e:m, lay:e:m, t3:k and a1w, each as scenes.gd lays it.
	var t := L.cauldron(16, 12)
	var w := t.world
	var p := scene.split(":")
	var half := ONE / 2
	var events := []
	match p[0]:
		"fill":
			var r := p[1].split("/")
			var rate := ONE * int(r[0]) / int(r[1])
			events = [_spigot(0, 8, 2, 65536, H.WATER, rate, true), _spigot(10, 8, 2, 65536, H.WATER, rate, false)]
		"a1":
			events = _floor(t, H.MERCURY, ONE)
			events.append_array([_spigot(3, 8, 2, 65536, H.WATER, half, true), _spigot(13, 8, 2, 65536, H.WATER, half, false)])
		"a3":
			var k := int(p[1])
			var cfg: Array = A3[k]
			events = _floor(t, H.MERCURY, ONE)
			if k == 5:
				events = _floor(t, H.MERCURY, ONE / 2)
			events.append_array([_spigot(cfg[1], 8, cfg[3], cfg[4], H.WATER, cfg[0], true), _spigot(cfg[2], 8, cfg[3], cfg[4], H.WATER, cfg[0], false)])
		"a5":
			events = _floor(t, H.MERCURY, ONE, 3)
			events.append_array([_spigot(3, 8, 2, 65536, H.WATER, half, true), _spigot(19, 8, 2, 65536, H.WATER, half, false)])
		"a6":
			events = [_spigot(0, 8, 2, 65536, H.MERCURY, half, true), _spigot(16, 8, 2, 65536, H.MERCURY, half, false),
				_spigot(120, 8, 2, 65536, H.WATER, half, true), _spigot(130, 8, 2, 65536, H.WATER, half, false)]
		"a7", "a8":
			events = _floor(t, H.MERCURY, ONE)
			for x in range(3, 14):
				events.append(_paint(10, w.idx(x, 8), H.WATER, ONE))
			if p[0] == "a8":
				events.append_array([_spigot(40, 8, 2, 65536, H.WATER, half, true), _spigot(41, 8, 2, 65536, H.WATER, half, false)])
		"gen":
			var rate_den := int(p[4])
			events = _floor(t, H.MERCURY, ONE, 3 if int(p[1]) == 2 else 2)
			events.append_array([_spigot(3, int(p[3]), 2, 65536, H.WATER, ONE / rate_den, true),
				_spigot(3 + int(p[2]) * rate_den, int(p[3]), 2, 65536, H.WATER, ONE / rate_den, false)])
		"thin":
			events = _floor(t, _below(p), ONE)
			for x in range(3, 14):
				events.append(_paint(10, w.idx(x, 8), H.WATER, ONE * int(p[1]) / 8))
		"lay":
			events = _floor(t, _below(p), ONE)
			var left := 11 * int(p[1])
			for x in range(3, 14):
				var part := mini(8, left)
				left -= part
				if part > 0:
					events.append(_paint(10, w.idx(x, 8), H.WATER, ONE * part / 8))
		"t3":
			events = _built_down(t, int(p[1]))
		"a1w":
			events = _floor(t, H.WATER, ONE)
			events.append_array([_spigot(3, 8, 2, 65536, H.WATER, half, true), _spigot(13, 8, 2, 65536, H.WATER, half, false)])
	t.apply_inputs(events)
	return t


static func _below(p: PackedStringArray) -> int:
	## thin's and lay's liquid below: mercury with `m`, else water.
	return H.MERCURY if p.size() > 2 and p[2] == "m" else H.WATER


static func _built_down(t: CellTick, k: int) -> Array:
	## scenes.gd's built_down(k) (t3:k): the well and the floor row full of
	## mercury at tick 0 and, at tick 10, water over it (k 1: six eighths
	## in x 3 to 8 of row 8; k 2 and 3: four eighths in every cell of row
	## 8, with (6, 9) painted 7 eighths of mercury and the eighth it lacks
	## placed in (9, 8) (k 2) or, with an eighth of water in (6, 9), in
	## (6, 8) (k 3)).
	var w := t.world
	var events := [_paint(0, w.idx(8, 10), H.MERCURY, ONE)]
	for x in range(5, 12):
		events.append(_paint(0, w.idx(x, 9), H.MERCURY, ONE if (k == 1 or x != 6) else ONE * 7 / 8))
	if k == 3:
		events.append(_paint(0, w.idx(6, 9), H.WATER, ONE / 8))
	for x in range(3, 14):
		if k == 1:
			if x <= 8:
				events.append(_paint(10, w.idx(x, 8), H.WATER, ONE * 6 / 8))
		else:
			events.append(_paint(10, w.idx(x, 8), H.WATER, ONE * 4 / 8))
	if k == 2:
		events.append(_paint(10, w.idx(9, 8), H.MERCURY, ONE / 8))
	if k == 3:
		events.append(_paint(10, w.idx(6, 8), H.MERCURY, ONE / 8))
	return events


static func _twin(width: int, height: int, props: CellProps, mask: PackedInt32Array) -> LiquidTwinSolver:
	## A bare twin over the grid, its obstacle mask set.
	var solver := LiquidTwinSolver.new()
	solver.setup(width, height, props, TWIN_SEED)
	solver.set_obstacles(mask)
	return solver


static func _ring(width: int, height: int) -> PackedInt32Array:
	## The mask of a wall ring around a width x height grid.
	return L.state(width, height).obstacle.duplicate()


static func _lay_eighths(solver: LiquidTwinSolver, props: CellProps, x: int, y: int, sub: int, kind: int, count: int) -> void:
	## `count` eighths of the substance at rest in the cell (x, y) of a bare
	## twin, each at its ambient energy, on the cell's sub-cell slots (the
	## sink's lattice, SINK_SUB_X by SINK_SUB_Y, sub-row by sub-row): eight
	## a full round from slot 0, and a remainder under eight on the last
	## slots (the lower sub-rows first filled, as liquid lies).
	var s := solver.state
	var energy := CellWorld.new(1, 1).ambient_energy_of(EIGHTH, sub, props)
	var slots: Array[int] = []
	for _round in range(count / 8):
		for k in range(8):
			slots.append(k)
	for k in range(count % 8):
		slots.append(8 - count % 8 + k)
	for slot in slots:
		L.add(s, x * POS + SINK_SUB_X[slot % 2], y * POS + SINK_SUB_Y[slot / 2], 0, 0, sub, kind, EIGHTH, energy)


static func _well(medium_name: String) -> LiquidTwinSolver:
	## The sink's well (spike_sink.gd): a 96x72 grid walled but for x 46 to
	## 50 from row 0 to 70, rows 29 to 70 laid full of the medium (eight
	## SPAWN_AMOUNT_Q particles a cell on the sink's lattice, sub-row by
	## sub-row, at the medium's ambient energy), the pressure set to the
	## hydrostatic field, (GRAVITY_SUBSTEP_Q * (rows of medium at or above)
	## * density_q) >> FRAC_SHIFT, before the run.
	var props := _registry()
	var medium := props.id_of(medium_name)
	var w := 96
	var h := 72
	var mask := PackedInt32Array()
	mask.resize(w * h)
	mask.fill(1)
	for y in range(0, WELL_BOTTOM + 1):
		for x in range(WELL_X0, WELL_X1 + 1):
			mask[y * w + x] = 0
	var solver := _twin(w, h, props, mask)
	var s := solver.state
	var energy := CellWorld.new(w, h).ambient_energy_of(LiquidConstants.SPAWN_AMOUNT_Q, medium, props)
	for y in range(WELL_TOP, WELL_BOTTOM + 1):
		for x in range(WELL_X0, WELL_X1 + 1):
			for sy in SINK_SUB_Y:
				for sx in SINK_SUB_X:
					L.add(s, x * POS + sx, y * POS + sy, 0, 0, medium, LIQUID, LiquidConstants.SPAWN_AMOUNT_Q, energy)
	for y in range(WELL_TOP, WELL_BOTTOM + 1):
		for x in range(WELL_X0, WELL_X1 + 1):
			s.p[y * w + x] = (LiquidConstants.GRAVITY_SUBSTEP_Q * (y - WELL_TOP + 1) * props.density_q[medium]) >> FixedMath.FRAC_SHIFT
	return solver


static func _slot_particle(s: LiquidState, x: int, y: int, slot: int) -> int:
	## The live particle of cell (x, y) nearest the laid place of the slot
	## (spike_sink.gd: the pool is at rest), the first on a tie.
	var px := x * POS + SINK_SUB_X[slot % 2]
	var py := y * POS + SINK_SUB_Y[slot / 2]
	var best := -1
	var best_d := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0 or s.cell_of_particle(i) != y * s.width + x:
			continue
		var d := absi(s.particle(i, LiquidConstants.W_POS_X) - px) + absi(s.particle(i, LiquidConstants.W_POS_Y) - py)
		if best < 0 or d < best_d:
			best_d = d
			best = i
	assert(best >= 0, "SettlingScenes: no particle in the tracer's cell")
	return best


static func _make(s: LiquidState, i: int, sub: int, kind: int, energy: int) -> void:
	## The particle made the tracer: its substance, kind and energy.
	s.set_particle(i, LiquidConstants.W_SUBSTANCE, sub)
	s.set_particle(i, LiquidConstants.W_KIND, kind)
	s.set_particle(i, LiquidConstants.W_ENERGY, energy)


static func _trap() -> LiquidTwinSolver:
	## The trap (C11, R193, R196): a TRAP_WIDTH x TRAP_HEIGHT ring, one open
	## row under its top wall (the plate); one request of TRAP_AMOUNT of air
	## as gas into its middle cell entered as LiqSpawn enters it (R79: n =
	## ceil(1.5) = 2 particles of 786_432, at ranked hashed places in the
	## cell), at the air's ambient energy for the amount; then, in each
	## other corridor cell, one gas particle of TRAP_SIDE_Q of air at the
	## cell's centre, at rest, at its ambient energy.
	var props := L.props()
	var solver := _twin(TRAP_WIDTH, TRAP_HEIGHT, props, _ring(TRAP_WIDTH, TRAP_HEIGHT))
	var world := CellWorld.new(1, 1)
	var spawns: Array[Dictionary] = [{"cell": TRAP_CELL, "substance": H.AIR, "kind": GAS, "amount": TRAP_AMOUNT,
		"energy": world.ambient_energy_of(TRAP_AMOUNT, H.AIR, props)}]
	LiqSpawn.run(solver.state, spawns, 0, TWIN_SEED)
	var side_energy := world.ambient_energy_of(TRAP_SIDE_Q, H.AIR, props)
	for x in range(1, TRAP_WIDTH - 1):
		if TRAP_WIDTH + x != TRAP_CELL:
			L.add(solver.state, x * POS + POS / 2, POS + POS / 2, 0, 0, H.AIR, GAS, TRAP_SIDE_Q, side_energy)
	return solver


static func _box_width(p: PackedStringArray) -> int:
	## A width box's w from its name's parts: width:<w>:<liquid> or
	## width:half:<w>.
	return int(p[2]) if p[1] == "half" else int(p[1])


static func _width_box(w: int, liquid_name: String, eighths: int) -> LiquidTwinSolver:
	## A width box (R194; amendment 1, C16): interior w by WIDTH_ROWS in a
	## wall ring; the floor row full, and the row above it laid with
	## `eighths` eighths a column, eighths * w in all, as whole cells from
	## the left and the remainder in the next cell. At WIDTH_EIGHTHS (3):
	## 16 columns 6 cells, 33 12 cells and 3 eighths, 64 24 cells, 90 33
	## cells and 6 eighths. At HALF_EIGHTHS (4) the box as R194 laid it: w
	## / 2 full cells, and four eighths in the next when w is odd.
	var props := _registry()
	var liquid := props.id_of(liquid_name)
	var solver := _twin(w + 2, WIDTH_ROWS + 2, props, _ring(w + 2, WIDTH_ROWS + 2))
	for x in range(1, w + 1):
		_lay_eighths(solver, props, x, WIDTH_ROWS, liquid, LIQUID, 8)
	var total := eighths * w
	for x in range(1, total / 8 + 1):
		_lay_eighths(solver, props, x, WIDTH_ROWS - 1, liquid, LIQUID, 8)
	if total % 8 > 0:
		_lay_eighths(solver, props, total / 8 + 1, WIDTH_ROWS - 1, liquid, LIQUID, total % 8)
	return solver


static func _pocket() -> LiquidTwinSolver:
	## odd:pocket (R195): interior 12 by 6 in a wall ring (14 x 8), a plate
	## of wall over interior columns 1 to 6 (x 1 to 6) in row 3, leaving
	## rows 4 to 6 under it; water full in rows 4 to 6 across x 1 to 12,
	## and two eighths more in each of the six cells under the plate, (1
	## to 6, 4): 1.5 cells over in all.
	var props := _registry()
	var water := props.id_of("Water")
	var mask := _ring(14, 8)
	for x in range(1, 7):
		mask[3 * 14 + x] = 1
	var solver := _twin(14, 8, props, mask)
	for y in range(4, 7):
		for x in range(1, 13):
			_lay_eighths(solver, props, x, y, water, LIQUID, 8)
	for x in range(1, 7):
		_lay_eighths(solver, props, x, 4, water, LIQUID, 2)
	return solver


static func _sealed() -> LiquidTwinSolver:
	## odd:sealed (R195): interior SEALED_COLUMNS (6) by SEALED_ROWS (4)
	## closed on every side (an 8 x 6 ring, its top row the ceiling); every
	## cell full of water and twelve eighths more in the top-left cell (1,
	## 1): 1.5 cells over.
	var props := _registry()
	var water := props.id_of("Water")
	var solver := _twin(SEALED_COLUMNS + 2, SEALED_ROWS + 2, props, _ring(SEALED_COLUMNS + 2, SEALED_ROWS + 2))
	for y in range(1, SEALED_ROWS + 1):
		for x in range(1, SEALED_COLUMNS + 1):
			_lay_eighths(solver, props, x, y, water, LIQUID, 8)
	_lay_eighths(solver, props, 1, 1, water, LIQUID, 12)
	return solver


static func _pile() -> LiquidTwinSolver:
	## odd:pile (R195): interior 12 by 8 in a wall ring (14 x 10); water full
	## in the four bottom rows (5 to 8) across x 1 to 12, and sand as
	## sediment full in rows 3 and 4 over the four middle columns (x 5 to
	## 8): 8 cells.
	var props := _registry()
	var water := props.id_of("Water")
	var sand := props.id_of("Sand")
	var solver := _twin(14, 10, props, _ring(14, 10))
	for y in range(5, 9):
		for x in range(1, 13):
			_lay_eighths(solver, props, x, y, water, LIQUID, 8)
	for y in range(3, 5):
		for x in range(5, 9):
			_lay_eighths(solver, props, x, y, sand, SEDIMENT, 8)
	return solver


static func _gas_pool(scene: String) -> LiquidTwinSolver:
	## A `pockets` scene, pockets:<kind>:<depth>:<pockets>:<laying> (ruling
	## R152's fixtures, laid as the source review's f10_fixture_pocket.gd
	## and g7_pocket_pressure.gd lay them, particle for particle and in
	## their order): a box POCKET_WIDTH (8) wide and depth + 4 rows tall in
	## a wall ring, a bare twin of the cell fixture's substances
	## (LiquidTestHelpers.props: "nothing authored") set up with the
	## fixtures' seed; every cell of rows POCKET_TOP (3) to the floor, x 1
	## to 6, laid with eight particles of an eighth of a cell at energy 0
	## (the fixtures' own), the n-th of the box (n from 0, row by row, x
	## by x, eight a cell) at x * POS_ONE + 4000 + ((n + 31 * laying) *
	## 7919) mod 57_000 and y * POS_ONE + 4000 + ((n + 17 * laying) *
	## 104_729) mod 57_000. A "cold" pool lays its pocket cells
	## (pocket_cells) as steam, gas, and every other cell as mercury,
	## liquid (f10, run from that state); a "rest" pool lays mercury
	## everywhere, its skip off as g7 set it, and the probe runs it
	## POCKET_REST_SUBSTEPS before make_pockets (g7). Both are bare: the
	## fixtures' figures, the old count among them, are a bare twin's, and
	## a full pool has no film's front to pump (amendment 2, risk 43).
	var p := scene.split(":")
	var depth := int(p[2])
	var laying := int(p[4])
	var height := depth + POCKET_TOP + 1
	var solver := LiquidTwinSolver.new()
	solver.setup(POCKET_WIDTH, height, L.props(), POCKET_SEED)
	solver.set_obstacles(_ring(POCKET_WIDTH, height))
	var at_rest := pockets_made_at_rest(scene)
	solver.skip_enabled = not at_rest
	var steam := PackedInt32Array() if at_rest else pocket_cells(scene)
	var s := solver.state
	var n := 0
	for y in range(POCKET_TOP, height - 1):
		for x in range(1, POCKET_WIDTH - 1):
			var gas := steam.has(y * POCKET_WIDTH + x)
			for _k in range(8):
				L.add(s, x * POS + 4000 + ((n + laying * 31) * 7919) % 57_000, y * POS + 4000 + ((n + laying * 17) * 104_729) % 57_000, 0, 0,
					H.STEAM if gas else H.MERCURY, GAS if gas else LIQUID, EIGHTH, 0)
				n += 1
	return solver


static func pockets_made_at_rest(scene: String) -> bool:
	## Whether the `pockets` scene's pockets are made in the pool at rest
	## (g7's sixteen; the probe runs the pool first) and not laid cold.
	return scene.begins_with("pockets:rest:")


static func pocket_cells(scene: String) -> PackedInt32Array:
	## The `pockets` scene's pocket cells (the fixtures' own): the deep cell
	## (height - 3) * POCKET_WIDTH + 3, x 3 of the row over the floor, and
	## with two pockets that cell less a row plus 2, x 5 of the row above.
	var p := scene.split(":")
	var height := int(p[2]) + POCKET_TOP + 1
	var deep := (height - 3) * POCKET_WIDTH + 3
	var out := PackedInt32Array([deep])
	if int(p[3]) == 2:
		out.append(deep - POCKET_WIDTH + 2)
	return out


static func make_pockets(solver: LiquidTwinSolver, scene: String) -> int:
	## g7's making of the pockets: every live particle whose cell is a
	## pocket cell of the scene made the fixture's steam, as gas, where it
	## is (its amount, place, velocity and energy kept); the count made.
	var s := solver.state
	var cells := pocket_cells(scene)
	var made := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and cells.has(s.cell_of_particle(i)):
			s.set_particle(i, LiquidConstants.W_SUBSTANCE, H.STEAM)
			s.set_particle(i, LiquidConstants.W_KIND, GAS)
			made += 1
	return made


static func _rows_first(pattern: String, x: int, width: int) -> bool:
	## Whether column x of a box `width` columns wide takes the scene's `a`
	## (mix_trace.gd's first and film_trace.gd's left): "half" and "film"
	## columns 1 to width / 2 (1 to 8 at ROWS_WIDTH), "alt" the odd
	## columns, "one" column width / 2 alone (8 at ROWS_WIDTH).
	match pattern:
		"half", "film":
			return x <= width / 2
		"one":
			return x == width / 2
	return x % 2 == 1


static func rows_box(scene: String, width: int) -> LiquidTwinSolver:
	## A `rows` scene (ROWS' comment) in a box `width` columns wide: the
	## probe's at ROWS_WIDTH (build_twin), the reduced scenes of
	## tests/unit/test_liquid_settle_scenes.gd at theirs, the one layout
	## for both. Laid as the diagnosis's controller/mix_trace.gd (a mix, a
	## drop) and film_trace.gd (a film) lay it, particle for particle and
	## in their order, column by column from x = 1: the base rows from the
	## floor up (_lay_eighths); then a film's eighths (_lay_eighths), or the
	## interface row's slots 0 to 7 (SINK_SUB_X by SINK_SUB_Y, sub-row by
	## sub-row, the lower substance on slots 8 - m to 7, the lowest), or a
	## bead and the upper liquid's eighths on slots 0 on; then the caps
	## from the interface row up. Each particle an eighth at its ambient
	## energy, a bead its own amount at its own. Which columns take `a` is
	## _rows_first's, at the box's width. A box under two columns has no
	## left half and no drop's column and is refused.
	var cfg: Array = ROWS[scene]
	var props := _registry()
	var lower := props.id_of(cfg[0])
	var upper := props.id_of(cfg[1])
	var lower_kind: int = cfg[2]
	var pattern: String = cfg[3]
	var a: int = cfg[4]
	var b: int = cfg[5]
	var base: int = cfg[6]
	var caps: int = cfg[7]
	var bead_q: int = cfg[8]
	assert(width >= 2, "SettlingScenes.rows_box: a box under two columns (%d) has no left half and no drop's column" % width)
	var rows := FILM_ROWS if pattern == "film" else MIX_ROWS
	var solver := _twin(width + 2, rows + 2, props, _ring(width + 2, rows + 2))
	var s := solver.state
	var e_lower := CellWorld.new(1, 1).ambient_energy_of(EIGHTH, lower, props)
	var e_upper := CellWorld.new(1, 1).ambient_energy_of(EIGHTH, upper, props)
	var mid := rows - base
	for x in range(1, width + 1):
		for r in range(base):
			_lay_eighths(solver, props, x, rows - r, lower, lower_kind, 8)
		var m := a if _rows_first(pattern, x, width) else b
		if pattern == "film":
			if m > 0:
				_lay_eighths(solver, props, x, mid, upper, LIQUID, m)
			continue
		if bead_q > 0 and _rows_first(pattern, x, width):
			L.add(s, x * POS + POS / 2, mid * POS + SINK_SUB_Y[3], 0, 0, lower, lower_kind, bead_q,
				CellWorld.new(1, 1).ambient_energy_of(bead_q, lower, props))
			for slot in range((ONE - bead_q) / EIGHTH):
				L.add(s, x * POS + SINK_SUB_X[slot % 2], mid * POS + SINK_SUB_Y[slot / 2], 0, 0, upper, LIQUID, EIGHTH, e_upper)
		else:
			for slot in range(8):
				var is_lower := slot >= 8 - m
				L.add(s, x * POS + SINK_SUB_X[slot % 2], mid * POS + SINK_SUB_Y[slot / 2], 0, 0, lower if is_lower else upper,
					lower_kind if is_lower else LIQUID, EIGHTH, e_lower if is_lower else e_upper)
		for r in range(caps):
			_lay_eighths(solver, props, x, mid - 1 - r, upper, LIQUID, 8)
	return solver


## The public face the 96 by 72 runner (settling_run96.gd) builds its
## scenes through (amendment 3, Task F5's review, M12): each the private
## function of the same name, unchanged.
static func registry_props() -> CellProps:
	## The registry's substances, as the sandbox loads them (_registry).
	return _registry()


static func pour_scene(liquid_name: String, on_ticks: int = POUR_ON) -> CellTick:
	## The sandbox's world with the spigot on from tick 0 to on_ticks
	## (_pour).
	return _pour(liquid_name, on_ticks)


static func pour_aim(nozzle: Vector2i) -> Vector2i:
	## The pours' aim, straight down (_aim).
	return _aim(nozzle)


static func bare_twin(width: int, height: int, props: CellProps) -> LiquidTwinSolver:
	## A bare twin over the grid inside a ring of wall (_twin over _ring).
	return _twin(width, height, props, _ring(width, height))


static func lay_eighths(solver: LiquidTwinSolver, props: CellProps, x: int, y: int, sub: int, kind: int, count: int) -> void:
	## `count` eighths of the substance at rest in the cell (_lay_eighths).
	_lay_eighths(solver, props, x, y, sub, kind, count)
