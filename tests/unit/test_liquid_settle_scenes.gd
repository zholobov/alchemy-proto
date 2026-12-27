class_name TestLiquidSettleScenes
extends RefCounted
## Small full-pipeline scenes of the settle stage wired into the substep
## (settling design 2026-11-23, 10.1 and 10.4's last rows; the settling
## plan's Task 14): the twin's whole substep with stage 14b between
## advection and the free-surface conversion, the boundary's sized walk,
## the save. Each scene holds its integer facts: those the design states
## are derived in the test's comment and held as conditions; a figure a
## run decides (a tick asleep, a count of substeps, a hash) is pinned by
## replay, taken from the replay's own printed figure and re-taken when a
## law moves it (exact T4): the pins the flat settle law moved were taken
## again in settling amendment 3's Task F6 (2026-12-26), the replay run
## twice and with the skip on and off where a scene has both (FILL11_,
## A1_, PIT_, SAVE_HASH, CREEP_RUN, HALF_, DROP_, FRONT_). The scenes of the bridge (a CellTick with a
## twin attached) run as the sandbox runs a tick: at tick i the substeps
## tick i - 1 owed, then the boundary with the T2 identity read
## (LiquidTestHelpers.tick_booked); the others are a bare twin's. The
## pair of the film's front (amendment 2 of the design, 2026-12-21, C27:
## width_box_bare_reaches_wall and
## width_box_with_boundary_levels_to_wall, front_box) runs the settling
## probe's FORM_TWIN order, a tick's twelve substeps and then, in the
## second, the boundary.
##
## The measures are the settling probe's (SettlingMeasure, tests/perf/
## liquids/settling/): over, holes, the spread, the top rows' largest
## particle, a column's unsorted amount. SettlingScenes lays the scenes
## it names: fill:11/16 and a1 are 16b's (the acceptance family), trap
## the trap of ruling R196.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_KIND := LiquidConstants.W_KIND
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
## A 64th of a cell, the unsorted amount a column may hold and read
## sorted, and the amount of the other liquid a row of the interface may
## hold (design 10.1, scenario 2).
const SIXTY_FOURTH := FixedMath.FRAC_ONE / 64
## The step of the level law (design 10.1, scenario 1): 2 * SHARE_MIN_Q -
## 1 = 2047.
const LEVEL_STEP := 2 * LiquidConstants.SHARE_MIN_Q - 1

## Scenario 1 at eleven sixteenths of a cell a tick (fill:11/16): the
## stop, the ticks run (50 after the stop and the stop's own), and the
## replay's pins: the first tick whose twelve substeps were all skipped
## and that stays so, the substeps run in all, the state hash at the last
## hash point.
const FILL11_STOP := 10
const FILL11_TICKS := 61
const FILL11_RATE := FixedMath.FRAC_ONE * 11 / 16
const FILL11_ASLEEP_FROM := 26
const FILL11_RUN := 293
const FILL11_HASH := 8972136812172910939

## Scenario 2 as poured (a1): the stop, the ticks run (100 after the stop
## and the stop's own), and the replay's pins: the twin's water at the
## end (the pour less what left by the sky: nothing, under the flat
## law), the tick from which every column is sorted, the first tick
## asleep, the substeps run, the hash.
const A1_STOP := 13
const A1_TICKS := 114
const A1_WATER := 5_242_880
const A1_SORTED_FROM := 21
const A1_ASLEEP_FROM := 27
const A1_RUN := 268
const A1_HASH := -3743540231492907538

## The pit at the suite's size: the 16x12 cauldron's well (8, 10) under
## a stream of mercury from the scenes' nozzle, half a cell a tick for
## ten ticks; the ticks run, and the replay's pins: the first tick
## asleep, the well's fill and the fill of the cell above it at the end,
## the hash.
const PIT_STOP := 10
const PIT_TICKS := 80
const PIT_WELL := 10 * 16 + 8
const PIT_ASLEEP_FROM := 28
const PIT_FILL := 1_048_573
const PIT_ABOVE := 598_545
const PIT_HASH := -7094167655796465444

## The film: a 6x5 ring, its floor row (y = 3) four full cells of water,
## a sliver of FILM_Q in each cell of the row above; the ticks run and
## the replay's pins: the substeps run in all, the hash.
const FILM_Q := 150
const FILM_TICKS := 6
const FILM_RUN := 2
const FILM_HASH := 7251207481644513119

## The size walk's wake: the film's ring with its floor row full, one
## cell's first particle three eighths; the ticks run and the replay's
## pins: the substeps run before the first boundary, the substeps the
## walk's wake ran, the hash.
const WAKE_TICKS := 6
const WAKE_FIRST_RUN := 2
const WAKE_RUN := 1
const WAKE_HASH := 8022734127307133283

## The trap (SettlingScenes' trap, ruling R196): the gas laid, the ticks
## run, and the replay's pins: the first substep (from 1) whose verdict
## is asleep, the gas of the corridor's seven cells at the end, the
## hash.
const TRAP_GAS := 4_718_592
const TRAP_TICKS := 60
const TRAP_REST := 2
const TRAP_CELLS: Array[int] = [524_288, 524_288, 524_288, 1_048_576, 1_048_576, 524_288, 524_288]
const TRAP_HASH := -1324769623597788747

## The save in mid-passage: sink:1's pool (TestLiquidProbes' lattice,
## the mercury tracer in the surface row), saved after SAVE_AT substeps
## and continued SAVE_MORE; the replay's pin is the hash at the end.
const SAVE_AT := 12
const SAVE_MORE := 12
const SAVE_HASH := -6929158479674024480

## The reduced scenes of the settling design's amendment 1 (2026-12-14,
## 8.9's last row). Each asserts its stated condition and its replay pins,
## taken by the plan's Task A7 (2026-12-20) as every pin of this suite
## was: from the replay's printed figure, the replay run twice and with
## the skip on and off. The eruption's two rows: the largest speed after
## the substep, in water and in mercury.
const ERUPTION_FASTEST: Array[int] = [3272, 3275]
## The still column that holds a creeping particle as built: the cauldron's
## width and height (its open cells from SettlingScenes.SLACK_TOP down are
## full of water), the ticks it has to fall asleep in, and the replay's
## pins: the first tick asleep, the substeps run in all.
const CREEP_WIDTH := 8
const CREEP_HEIGHT := 44
const CREEP_TICKS := 60
const CREEP_ASLEEP_FROM := 14
const CREEP_RUN := 145
## The row at half a cell (amendment 1, 5.7 and 8.9; S21 and S22): the
## interior width of the box (SettlingScenes' width:half:<w>), the ticks it
## has to fall asleep in, and the replay's pins: the first tick asleep, the
## substeps run in all.
const HALF_WIDTH := 4
const HALF_TICKS := 60
const HALF_ASLEEP_FROM := 3
const HALF_RUN := 34
## The last three (amendment 1, 5.5, 5.7 and 8.9; S25), each a layout of
## the settling probe's set `rows` (SettlingScenes.ROWS) in a box of its
## own width (SettlingScenes.rows_box, the probe's own layout at that
## width): the scene, the interior width, the ticks it has to fall
## asleep in, and the replay's pins: the first tick asleep, the substeps
## run in all. The row of mixed leaders: mercury at 3 and at 5
## eighths under water in the two halves of a row.
const MIX_SCENE := "rows:mix:3:5:half"
const MIX_WIDTH := 4
const MIX_TICKS := 100
const MIX_ASLEEP_FROM := 2
const MIX_RUN := 22
## The lone drop: one particle of a quarter of a cell of mercury on the
## floor under water.
const DROP_SCENE := "rows:drop:floor"
const DROP_WIDTH := 4
const DROP_TICKS := 10
const DROP_ASLEEP_FROM := 4
const DROP_RUN := 12
## The film with a dry edge: half a cell of water over the right half of
## a mercury pool, nothing over the left.
const EDGE_SCENE := "rows:film:0:4"
const EDGE_WIDTH := 8
const EDGE_TICKS := 30
const EDGE_ASLEEP_FROM := 8
const EDGE_RUN := 88
## The film's front (amendment 2 of the design, 2026-12-21, C27): the
## settling probe's box width:16:Oil, the ticks it has to fall asleep in,
## the amount laid (22 cells), and the replay's pins bare and with the
## boundary: [the first tick whose twelve substeps were all skipped, the
## hash there, the columns of the film's row that hold liquid, the
## largest live particle, the live particles above SIZE_MAX_Q, the live
## count]. Under the settle stage's first law the pins were the probe's
## own rows for this box (bare, tests/perf/liquids/settling/logs/record/
## width__width_16_Oil.log; with the boundary, logs/record_width/, first
## measured in diagnosis/pump/): [63, 1915649483234027728, 15, 410_258,
## 2, 176] and [67, 1433972325552695852, 16, 131_072, 0, 199]. Under the
## flat law (amendment 3) they are this suite's own replay's.
const FRONT_SCENE := "width:16:Oil"
const FRONT_WIDTH := 16
const FRONT_TICKS := 100
const FRONT_TOTAL := 22 * FixedMath.FRAC_ONE
const FRONT_BARE: Array[int] = [79, 6305472154722067843, 16, 392_426, 4, 176]
const FRONT_BOUNDARY: Array[int] = [69, 5251031294200673716, 16, 155_238, 0, 190]


static func run_tests() -> Array:
	return [
		_test_scenario_1_fill_eleven_sixteenths_rests(),
		_test_scenario_2_water_poured_on_mercury(),
		_test_settle_pit_holds_a_cell(),
		_test_settle_sliver_film_rests(),
		_test_settle_size_walk_wakes_and_sleeps(),
		_test_settle_trapped_gas_spreads(),
		_test_settle_save_load_mid_passage(),
		_test_settle_eruption_rows_stay_under_the_cap(),
		_test_settle_deep_column_creep_sleeps(),
		_test_settle_half_cell_row_sleeps(),
		_test_settle_mixed_row_sleeps_level(),
		_test_settle_quarter_drop_levels_along_floor(),
		_test_settle_dry_edge_film_sleeps(),
		_test_width_box_bare_reaches_wall(),
		_test_width_box_with_boundary_levels_to_wall(),
	]


static func _twin(t: CellTick) -> LiquidTwinSolver:
	return t.solver as LiquidTwinSolver


static func _amount_of(s: LiquidState, sub: int) -> int:
	## The live amount of a substance in the state.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_SUBSTANCE) == sub:
			n += s.particle(i, W_AMOUNT)
	return n


static func _cell_amounts(s: LiquidState, sub: int) -> PackedInt64Array:
	## Each cell's live amount of a substance (sub 0: of every one).
	var by_cell := PackedInt64Array()
	by_cell.resize(s.cell_count)
	for i in range(s.live):
		if sub == 0 or s.particle(i, W_SUBSTANCE) == sub:
			by_cell[s.cell_of_particle(i)] += s.particle(i, W_AMOUNT)
	return by_cell


static func tick_run(t: CellTick, ticks: int, stop: int, skip: bool = true) -> Dictionary:
	## A bridge scene run for `ticks` ticks as the sandbox runs them, to
	## the last one's hash point, the skip on or off: at tick i (from 0)
	## the substeps tick i - 1 owed, then the boundary with the T2
	## identity read. Returns
	##   books        the identity's failures (empty when it held at every
	##                tick);
	##   asleep_from  the first tick after `stop` whose twelve substeps
	##                were all skipped and from which every tick's were,
	##                to the end; -1 for none (and with the skip off);
	##   still_from   the first tick after `stop` at whose end (after its
	##                substeps came due, before the boundary) every
	##                particle's velocity was (0, 0) and from which it
	##                stayed so; -1 for none;
	##   sorted_from  the first tick from which the worst column's
	##                unsorted amount, read at each tick's end, is at
	##                most a 64th to the end (SettlingMeasure.sorted_from);
	##   over_ticks   the ticks at whose end a cell stood over (the
	##                measure's over);
	##   sky          the water the bridge's ledger booked as gone by the
	##                sky (sky_out, ruling R76), summed over the ticks;
	##   run          the substeps the twin ran in all;
	##   m            the measures at the last hash point;
	##   hash         the tick's state hash there.
	var twin := _twin(t)
	twin.skip_enabled = skip
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var asleep_from := -1
	var still_from := -1
	var over_ticks := 0
	var unsorted := PackedInt64Array()
	var skipped_before := 0
	var sky := 0
	for tick in range(ticks):
		if tick > 0:
			t.run_substeps()
		var skipped := twin.substeps_skipped() - skipped_before
		skipped_before = twin.substeps_skipped()
		var m := SettlingMeasure.measure(t)
		unsorted.append(m["unsorted_q"])
		if m["over"] > 0:
			over_ticks += 1
		if tick > stop and skipped == SUBSTEPS:
			if asleep_from < 0:
				asleep_from = tick
		else:
			asleep_from = -1
		if tick > stop and m["nonzero"] == 0:
			if still_from < 0:
				still_from = tick
		else:
			still_from = -1
		point = L.tick_booked(t, point, books)
		sky += int(t.bridge.ledger.sky_out.get(H.WATER, 0))
	return {"books": books, "asleep_from": asleep_from, "still_from": still_from, "sorted_from": SettlingMeasure.sorted_from(unsorted),
		"over_ticks": over_ticks, "run": twin.substeps_run(), "m": SettlingMeasure.measure(t), "hash": t.state_hash(), "sky": sky}


static func fill_eleven(skip: bool = true) -> Dictionary:
	## The replay of scenario_1_fill_eleven_sixteenths_rests: tick_run's
	## row, with "water" the twin's water at the end and "world" the
	## world's.
	var t := SettlingScenes.build("fill:11/16")
	var row := tick_run(t, FILL11_TICKS, FILL11_STOP, skip)
	row["water"] = _amount_of(_twin(t).state, H.WATER)
	row["world"] = H.total_amount(t.world, H.WATER)
	return row


static func _test_scenario_1_fill_eleven_sixteenths_rests() -> Dictionary:
	## Scenario 1 (design 10.1) at the amount the laws before the settle
	## stage never rested: SettlingScenes' fill:11/16, the 16x12 cauldron
	## with the scenes' spigot (from the centre of cell (8, 2), aimed
	## down at a cell a tick) on from tick 0 and off from tick 10 at 11 /
	## 16 of a cell a tick, run 61 ticks, the 50 after the stop among
	## them. Derived: a tick hands 1_048_576 * 11 / 16 = 720_896, the
	## nozzle's cell is open air (no tick is cut, ruling R74), so ten
	## ticks pour 7_208_960, 6.875 cells, in the twin and in the world:
	## the well, and 5.875 cells over the floor row's seven. Under the
	## stage 7 correction a particle of 60_074 or 60_075 left the well
	## 27_307 under a cell or 32_768 over, outside the correction's band,
	## and the pool hunted for 300 ticks and more (scenario_1_spigot_
	## fill_rests' comment, as it stood). The design's conditions, each
	## read here: within 50 ticks of the stop every particle velocity is
	## 0 and the solver asleep, and stays so (still_from and asleep_from
	## after tick 10 and at most 60); no gas particle; no cell over (more
	## than a cell and its largest particle); no hole (a cell under a
	## sixteenth under liquid); and the surface flat: the spread at most
	## the largest particle of the top rows, and, where the top layer
	## reaches every column of the pool, at most (n - 1) * 2047 over its
	## n columns (the level law's step, 2 * SHARE_MIN_Q - 1). The books
	## hold at every tick. Pinned by replay: the first tick asleep
	## (FILL11_ASLEEP_FROM; the spike's arms rested this pour 17 ticks
	## after the stop), the substeps run and the hash. Break: leave the
	## stage out of the substep or keep the correction (the pool hunts:
	## no tick asleep), let a share pass under the dead band (the pool
	## never stills), or drop the compression term (a cell stands over).
	var row := fill_eleven()
	var m: Dictionary = row["m"]
	var books: PackedStringArray = row["books"]
	var flat := int(m["spread_q"]) <= int(m["top_largest_q"])
	if int(m["top_reached"]) == int(m["pool_columns"]):
		flat = flat and int(m["spread_q"]) <= (int(m["pool_columns"]) - 1) * LEVEL_STEP
	var asleep: int = row["asleep_from"]
	var still: int = row["still_from"]
	var facts: Array[int] = [row["water"], row["world"], m["gas"], m["over"], m["holes"], m["nonzero"], row["over_ticks"]]
	var want: Array[int] = [10 * FILL11_RATE, 10 * FILL11_RATE, 0, 0, 0, 0, 0]
	var pins: Array[int] = [asleep, row["run"], row["hash"]]
	var want_pins: Array[int] = [FILL11_ASLEEP_FROM, FILL11_RUN, FILL11_HASH]
	var ok := (books.is_empty() and facts == want and flat and asleep > FILL11_STOP and asleep <= FILL11_STOP + 50
		and still > FILL11_STOP and still <= asleep and pins == want_pins)
	var msg := ("expected the books ok, [the twin's water, the world's, gas particles, cells over, holes, particles moving at the end, "
		+ "ticks with a cell over] = %s, the surface flat, every velocity 0 and the solver asleep within 50 ticks of the stop at tick 10, "
		+ "[asleep from, substeps run, hash] = %s; got books %s, %s, flat %s (spread %d, the top rows' largest %d, %d of %d columns "
		+ "reached), still from %d, %s") % [str(want), str(want_pins), str(books), str(facts), str(flat), m["spread_q"],
			m["top_largest_q"], m["top_reached"], m["pool_columns"], still, str(pins)]
	return H.result("scenario_1_fill_eleven_sixteenths_rests", ok, msg)


static func poured_on_mercury(skip: bool = true) -> Dictionary:
	## The replay of scenario_2_water_poured_on_mercury: tick_run's row,
	## with "water" and "mercury" the twin's amounts at the end and
	## "readings" LiquidScenarios96.rest_readings of the twin's state there
	## (C12's grain).
	var t := SettlingScenes.build("a1")
	var row := tick_run(t, A1_TICKS, A1_STOP, skip)
	var s := _twin(t).state
	row["water"] = _amount_of(s, H.WATER)
	row["mercury"] = _amount_of(s, H.MERCURY)
	row["readings"] = LiquidScenarios96.rest_readings(s)
	return row


static func _test_scenario_2_water_poured_on_mercury() -> Dictionary:
	## Scenario 2 met as poured (design 10.1; 16b's acceptance pour A1,
	## SettlingScenes' a1), its layering read at the laws' grain (the
	## settling design's amendment 1, C12): the 16x12 cauldron with
	## mercury painted at tick 0 in the well (8, 10) and the floor row's
	## seven cells (x 5 to 11, row 9), a cell each, 8 * 1_048_576 =
	## 8_388_608, and water poured from the scenes' nozzle at half a cell
	## a tick from tick 3, off from tick 13: ten ticks, 5_242_880. Under
	## the laws before the settle stage the stream dug into the mercury and
	## the pool never sorted (the liquids plan's Task 16b). The run is 114
	## ticks, the 100 after the stop among them (tick_run). The design's conditions:
	## within 30 ticks of the stop every column's unsorted amount is at
	## most a 64th of a cell, 16_384, and stays so (sorted_from at most
	## 43); within 100 ticks the solver sleeps, and stays asleep
	## (asleep_from at most 113); and at rest C12's two clauses: (1) no
	## column holds an unsorted amount above a 64th (the measure's
	## unsorted_q, the worst column's), and (2) a row r such that no cell
	## above it holds more mercury than mercury's largest live particle
	## and no cell below it more water than water's largest live particle
	## (LiquidScenarios96.layering_rows: the greatest row with a cell of
	## water over water's grain is at or above the least row with a cell
	## of mercury over mercury's grain). The books hold at every tick and
	## the mercury is whole in the twin at the end; no gas particle, no
	## cell over and no hole. The water is whole less what the stream
	## throws out by the sky (the bridge's sky_out, ruling R76): under
	## the flat law of amendment 3 the replay finds nothing leaving, so
	## the twin ends with A1_WATER = 5_242_880 and the run's sky figure
	## is 0 (under the stage's first law one stream particle, 43_691 q,
	## was booked as gone by the sky at tick 17 and the twin ended with
	## 5_199_189). Pinned by replay: the twin's water, the tick sorted
	## from (21, eight ticks after the stop; the first law's 30), the
	## first tick asleep (27; the first law's 40), the substeps run and
	## the hash. Break: leave the stage out or keep stage
	## 13b's push on liquids (the pool never sorts), drop the pace's wake
	## (the pool sleeps with a passage pending: unsorted at rest), or drop
	## the exchange (mercury stands over water where no swap fits).
	var row := poured_on_mercury()
	var books: PackedStringArray = row["books"]
	var m: Dictionary = row["m"]
	var r: Dictionary = row["readings"]
	var layered := LiquidScenarios96.layering_rows(r)
	var sorted: int = row["sorted_from"]
	var asleep: int = row["asleep_from"]
	var facts: Array[int] = [row["water"] + row["sky"], row["mercury"], m["gas"], m["over"], m["holes"]]
	var want: Array[int] = [10 * ONE / 2, 8 * ONE, 0, 0, 0]
	var pins: Array[int] = [row["water"], sorted, asleep, row["run"], row["hash"]]
	var want_pins: Array[int] = [A1_WATER, A1_SORTED_FROM, A1_ASLEEP_FROM, A1_RUN, A1_HASH]
	var ok := (books.is_empty() and facts == want and sorted >= 0 and sorted <= A1_STOP + 30 and asleep > A1_STOP
		and asleep <= A1_STOP + 100 and int(r["unsorted_q"]) <= SIXTY_FOURTH and layered[1] <= layered[0] and pins == want_pins)
	var msg := ("expected the books ok, [the twin's water and the sky's, its mercury, gas particles, cells over, holes] = %s, sorted "
		+ "within 30 ticks of the stop at tick 13 and asleep within 100, no column unsorted above %d and a row with no mercury over its "
		+ "grain above it and no water over its grain below it, [the twin's water, sorted from, asleep from, substeps run, hash] = %s; "
		+ "got books %s, %s, the worst column's unsorted amount %d at the end, [the least row with mercury over its grain %d, the "
		+ "greatest with water over its grain %d] (the largest particles: mercury %d, water %d), %s") % [
			str(want), SIXTY_FOURTH, str(want_pins), str(books), str(facts), r["unsorted_q"], layered[0], layered[1],
			r["mercury_largest"], r["water_largest"], str(pins)]
	return H.result("scenario_2_water_poured_on_mercury", ok, msg)


static func pit(skip: bool = true) -> Dictionary:
	## The replay of settle_pit_holds_a_cell: tick_run's row, with
	## "mercury" the twin's amount at the end, "well" the well's fill and
	## "above" the fill of the cell above it.
	var t := L.cauldron(16, 12)
	var on := L.pour(0, L.GOLDEN_NOZZLE_X, true)
	var off := L.pour(PIT_STOP, L.GOLDEN_NOZZLE_X, false)
	on["substance"] = H.MERCURY
	off["substance"] = H.MERCURY
	t.apply_inputs([on, off])
	var row := tick_run(t, PIT_TICKS, PIT_STOP, skip)
	var s := _twin(t).state
	var fills := _cell_amounts(s, 0)
	row["mercury"] = _amount_of(s, H.MERCURY)
	row["well"] = fills[PIT_WELL]
	row["above"] = fills[PIT_WELL - s.width]
	return row


static func _test_settle_pit_holds_a_cell() -> Dictionary:
	## The playtest's pit at the suite's size (design 2's G2 and 10.3's
	## K5: "the pit cell holds at most a cell and the cell above it is
	## not a hole"): the 16x12 cauldron, whose well (8, 10) is one cell
	## under the floor row, under a stream of mercury from the scenes'
	## nozzle straight above it, half a cell a tick from tick 0, off from
	## tick 10: 10 * 524_288 = 5_242_880, the well's cell and four cells
	## over the floor row's seven. In the playtest (mercury poured in the
	## sandbox) the pit's one face took the correction's push every tick,
	## the pit stood over a cell and the cells near it emptied. The
	## conditions at rest: the well holds at most a cell, 1_048_576; the
	## cell above it is no hole (it holds a sixteenth of a cell, 65_536,
	## or more); no cell stands over and none is a hole; the solver is
	## asleep and every velocity 0; the mercury is whole and the books
	## hold. Pinned by replay: the first tick asleep, the well's fill and
	## the fill of the cell above it, the hash. Break: keep the
	## correction (the well hunts and the pool does not sleep), drop the
	## compression term or the ceiling of a share (the well ends over a
	## cell), or drop the move down's fit test (the cell above empties
	## into a well with no room).
	var row := pit()
	var books: PackedStringArray = row["books"]
	var m: Dictionary = row["m"]
	var asleep: int = row["asleep_from"]
	var well: int = row["well"]
	var above: int = row["above"]
	var facts: Array[int] = [row["mercury"], m["gas"], m["over"], m["holes"], m["nonzero"]]
	var want: Array[int] = [10 * ONE / 2, 0, 0, 0, 0]
	var pins: Array[int] = [asleep, well, above, row["hash"]]
	var want_pins: Array[int] = [PIT_ASLEEP_FROM, PIT_FILL, PIT_ABOVE, PIT_HASH]
	var ok := (books.is_empty() and facts == want and asleep > PIT_STOP and well <= ONE and well > 0
		and above >= ONE / 16 and pins == want_pins)
	var msg := ("expected the books ok, [the twin's mercury, gas particles, cells over, holes, particles moving] = %s, the well at most "
		+ "a cell and the cell above it a sixteenth or more, [asleep from, the well's fill, the fill above it, hash] = %s; got books "
		+ "%s, %s, %s") % [str(want), str(want_pins), str(books), str(facts), str(pins)]
	return H.result("settle_pit_holds_a_cell", ok, msg)


static func _ring_twin() -> LiquidTwinSolver:
	## A 6x5 bare twin (run seed 1) over the fixture's substances with
	## the ring as its mask: the open cells are x 1 to 4 of rows 1 to 3,
	## row 3 the floor row.
	var solver := LiquidTwinSolver.new()
	solver.setup(6, 5, L.props(), 1)
	solver.set_obstacles(L.state(6, 5).obstacle)
	return solver


static func _eighths(n: int) -> Array[int]:
	var a: Array[int] = []
	for _k in range(n):
		a.append(SPAWN)
	return a


static func _off() -> Dictionary:
	## A spigot event that is off.
	return {"on": false, "x_q": 0, "y_q": 0, "vel_x_q": 0, "vel_y_q": 0, "substance": H.WATER, "rate_q": 0}


static func twin_ticks(solver: LiquidTwinSolver, ticks: int, skip: bool = true) -> Array:
	## A bare twin run for `ticks` ticks from tick 1, each the boundary's
	## apply (no edit, no spawn, the spigot off) and then its twelve
	## substeps; before them, tick 0's substeps with no boundary. Returns
	## per tick, tick 0 first, [the live count after the tick's boundary
	## (as laid, at tick 0), the substeps the tick ran].
	solver.skip_enabled = skip
	var no_spawns: Array[Dictionary] = []
	var rows: Array = []
	for tick in range(ticks + 1):
		if tick > 0:
			solver.apply(LiquidEdits.new(), no_spawns, _off(), tick)
		var live := solver.live_count()
		var before := solver.substeps_run()
		solver.run_substeps(0, SUBSTEPS)
		rows.append([live, solver.substeps_run() - before])
	return rows


static func film(skip: bool = true) -> Dictionary:
	## The replay of settle_sliver_film_rests: the film's twin run
	## FILM_TICKS ticks (twin_ticks); "rows" its rows, "film" the film
	## row's four amounts at the end, "floor" the floor row's, "moving"
	## the particles whose velocity is not 0, "under" the live particles
	## under SIZE_MIN_Q, "run" the substeps run, "hash" the twin's hash.
	var solver := _ring_twin()
	var s := solver.state
	for x in range(1, 5):
		L.lay(s, 3 * 6 + x, H.WATER, LIQUID, _eighths(8))
	for x in range(1, 5):
		L.lay(s, 2 * 6 + x, H.WATER, LIQUID, [FILM_Q])
	var rows := twin_ticks(solver, FILM_TICKS, skip)
	var fills := _cell_amounts(s, 0)
	var m := SettlingMeasure.measure_state(s)
	return {"rows": rows, "film": Array(fills.slice(13, 17)), "floor": Array(fills.slice(19, 23)), "moving": m["nonzero"],
		"under": m["under_min"], "run": solver.substeps_run(), "hash": solver.state_hash()}


static func _test_settle_sliver_film_rests() -> Dictionary:
	## A sliver's film (design 6.11: "a sliver alone of its key in its
	## cell stays; a film over a full row is the pool's top layer and no
	## fault"): a 6x5 ring whose floor row is four full cells of water,
	## eight eighths each, with one water sliver of 150 q, far under
	## SIZE_MIN_Q = 16_384, in each of the four cells above. Derived:
	## each sliver stands in an AIR cell over a full cell; it does not
	## fit that cell (1_048_576 + 150 is over a cell), so the cell below
	## carries it (the fit test: no gravity in stage 14, not in flight in
	## the stage) and no move down is a candidate; beside it the film is
	## level, and a share of under SHARE_MIN_Q = 1024 is no candidate
	## (the dead band); at the boundary each sliver is alone of its key
	## in its cell, so the mend joins nothing, and no particle is above
	## the spawn amount, so nothing divides. So over six ticks the live
	## count stays 36 at every boundary, the film's cells hold [150, 150,
	## 150, 150] and the floor's a cell each, the four slivers are the
	## live particles under SIZE_MIN_Q, every velocity is 0 at the end,
	## and from tick 1 no tick runs a substep. Pinned by replay: the
	## substeps tick 0 runs before the pool sleeps (the pressure is laid
	## at 0), and the hash. Break: the full test in place of the fit test
	## would carry the film too, but a mend across cells (the film joined
	## into the floor row: the live count falls to 32), a share under the
	## dead band (the film never sleeps) or gravity on a carried film
	## (the slivers jitter on the pool: velocities at the end) each fail
	## it.
	var row := film()
	var rows: Array = row["rows"]
	var lives: Array[int] = []
	var later := 0
	for tick in range(rows.size()):
		var of_tick: Array = rows[tick]
		lives.append(of_tick[0])
		if tick > 0:
			later += int(of_tick[1])
	var want_lives: Array[int] = [36, 36, 36, 36, 36, 36, 36]
	var got: Array = [lives, row["film"], row["floor"], row["under"], row["moving"], later]
	var expected: Array = [want_lives, [FILM_Q, FILM_Q, FILM_Q, FILM_Q], [ONE, ONE, ONE, ONE], 4, 0, 0]
	var pins: Array[int] = [row["run"], row["hash"]]
	var want_pins: Array[int] = [FILM_RUN, FILM_HASH]
	var ok := got == expected and pins == want_pins
	var msg := "expected [the live count at every boundary, the film row's amounts, the floor row's, the particles under SIZE_MIN_Q, those moving at the end, the substeps run from tick 1] = %s and [substeps run, hash] = %s; got %s and %s" % [
		str(expected), str(want_pins), str(got), str(pins)]
	return H.result("settle_sliver_film_rests", ok, msg)


static func size_wake(skip: bool = true) -> Dictionary:
	## The replay of settle_size_walk_wakes_and_sleeps: the twin run
	## WAKE_TICKS ticks (twin_ticks); "rows" its rows, "floor" the floor
	## row's amounts at the end, "above" the live particles above
	## SIZE_MAX_Q, "moving" those whose velocity is not 0, "hash" the
	## twin's hash.
	var solver := _ring_twin()
	var s := solver.state
	L.lay(s, 3 * 6 + 1, H.WATER, LIQUID, [3 * SPAWN])
	L.lay(s, 3 * 6 + 1, H.WATER, LIQUID, _eighths(5))
	for x in range(2, 5):
		L.lay(s, 3 * 6 + x, H.WATER, LIQUID, _eighths(8))
	var rows := twin_ticks(solver, WAKE_TICKS, skip)
	var fills := _cell_amounts(s, 0)
	var m := SettlingMeasure.measure_state(s)
	return {"rows": rows, "floor": Array(fills.slice(19, 23)), "above": m["above_max"], "moving": m["nonzero"],
		"largest": m["largest_q"], "hash": solver.state_hash()}


static func _test_settle_size_walk_wakes_and_sleeps() -> Dictionary:
	## The size rule's walk wakes a sleeping pool, and the pool sleeps
	## again (design 6.11 and 12's risk 5; ruling R29: a division is new
	## motion state no substep has mapped to itself). The film's ring
	## with its floor row full of water: cell (1, 3) holds one particle
	## of three eighths, 393_216, above SIZE_MAX_Q = 262_144, and five
	## eighths; the other three cells eight eighths each: 30 particles.
	## Tick 0 runs its substeps with no boundary: a full level row offers
	## the stage no candidate and the pool sleeps (the substeps it runs
	## first are the replay's, WAKE_FIRST_RUN). Tick 1's boundary walks
	## the cells: the large particle divides whatever its cell's count
	## (the size clause), 393_216 / 2 = 196_608 to a new particle in its
	## cell, 31 live; that wakes the solver, so tick 1 runs substeps
	## (WAKE_RUN of them, by replay) and the pool sleeps again; a half is
	## under SIZE_MAX_Q and no sliver, so no later boundary changes
	## anything and ticks 2 to 6 run nothing. At the end the floor's
	## four cells hold a cell each (a division moves nothing between
	## cells), no particle is above SIZE_MAX_Q, the largest is 196_608
	## and every velocity is 0. Pinned by replay with the two counts: the
	## hash. Break: the walk before the size rule in the apply (no
	## division: 30 live throughout and tick 1 runs nothing), a division
	## that does not wake the solver (tick 1 runs nothing), or a mend and
	## a division that feed each other (a later tick runs).
	var row := size_wake()
	var rows: Array = row["rows"]
	var lives: Array[int] = []
	var ran: Array[int] = []
	for of_tick: Array in rows:
		lives.append(of_tick[0])
		ran.append(of_tick[1])
	var want_lives: Array[int] = [30, 31, 31, 31, 31, 31, 31]
	var want_ran: Array[int] = [WAKE_FIRST_RUN, WAKE_RUN, 0, 0, 0, 0, 0]
	var got: Array = [lives, row["floor"], row["above"], row["largest"], row["moving"]]
	var expected: Array = [want_lives, [ONE, ONE, ONE, ONE], 0, 196_608, 0]
	var end_hash: int = row["hash"]
	var ok := (got == expected and ran == want_ran and WAKE_FIRST_RUN < SUBSTEPS and WAKE_RUN > 0 and WAKE_RUN < SUBSTEPS
		and end_hash == WAKE_HASH)
	var msg := "expected [the live count at every boundary, the floor row's amounts, the particles above SIZE_MAX_Q, the largest, those moving] = %s, the substeps run tick by tick %s (tick 0 and tick 1 under 12, tick 1 above 0) and the hash %d; got %s, %s, %d" % [
		str(expected), str(want_ran), WAKE_HASH, str(got), str(ran), end_hash]
	return H.result("settle_size_walk_wakes_and_sleeps", ok, msg)


static func trap(skip: bool = true) -> Dictionary:
	## The replay of settle_trapped_gas_spreads: SettlingScenes' trap run
	## TRAP_TICKS ticks of twelve substeps, the escaped sums read and
	## cleared after every substep (a bare twin has no readback to clear
	## them). "escaped" is their total, "gas" the gas alive at the end,
	## "cells" the corridor's seven cells' gas, "rest" the first substep
	## (from 1) whose verdict was asleep and after which every one was,
	## -1 for none, "over" the measure's, "particles" the live count,
	## "hash" the twin's hash.
	var solver := SettlingScenes.build_twin("trap")
	solver.skip_enabled = skip
	var s := solver.state
	var escaped := 0
	var rest := -1
	for n in range(TRAP_TICKS * SUBSTEPS):
		var ran := solver.substeps_run()
		solver.run_substeps(n % SUBSTEPS, 1)
		for e in s.escaped_amount:
			escaped += e
		s.clear_escaped()
		var asleep := solver.substeps_run() == ran or s.changed[1 - s.flag] == 0
		if asleep:
			if rest < 0:
				rest = n + 1
		else:
			rest = -1
	var by_cell := _cell_amounts(s, H.AIR)
	var m := SettlingMeasure.measure_state(s)
	return {"escaped": escaped, "gas": _amount_of(s, H.AIR), "cells": Array(by_cell.slice(SettlingScenes.TRAP_WIDTH + 1, 2 * SettlingScenes.TRAP_WIDTH - 1)),
		"rest": rest, "over": m["over"], "particles": m["live"], "moving": m["nonzero"], "hash": solver.state_hash()}


static func _test_settle_trapped_gas_spreads() -> Dictionary:
	## Gas alone relieves an over-full cell (design 6.3's C11; ruling
	## R196's scene, SettlingScenes' trap): a corridor under a plate, a
	## 9x3 ring whose one open row (x 1 to 7) lies under its top wall;
	## its middle cell holds a cell and a half of air as two gas
	## particles of 786_432 (an R79 request as LiqSpawn enters it) and
	## each other cell one gas particle of half a cell, 524_288: 1.5 + 6
	## * 0.5 = 4.5 cells, 4_718_592, eight particles, no liquid. Every
	## cell is at least half full under an obstacle, a packed pocket
	## (R21), so stage 15 converts nothing while none falls under half;
	## no liquid means no projection moves the gas and stage 13b has no
	## medium to push it through. Under the laws before the settle stage
	## stage 7's correction crowded the particles and half the gas left
	## through stage 15 (the settling plan's Task 12, fix round 1). With
	## the stage, the pair of gas alone is loud and takes relief alone:
	## the middle cell gives a particle to a neighbour and the crowding
	## passes outward until no move lowers it. The conditions: nothing
	## escaped; the gas is whole, 4_718_592, in eight particles; no cell
	## is over (above a cell and its largest particle); the twin sleeps.
	## Pinned by replay: the first substep asleep, the seven cells' gas
	## at the end and the hash. Break: gas out of every pair (the trap
	## cell keeps a cell and a half), a pair of gas alone taking a
	## gravity candidate, or the correction kept (gas escapes).
	var row := trap()
	var cells: Array = row["cells"]
	var want_cells: Array = Array(TRAP_CELLS)
	var facts: Array[int] = [row["escaped"], row["gas"], row["particles"], row["over"], row["moving"]]
	var want: Array[int] = [0, TRAP_GAS, 8, 0, 0]
	var pins: Array[int] = [row["rest"], row["hash"]]
	var want_pins: Array[int] = [TRAP_REST, TRAP_HASH]
	var ok := facts == want and cells == want_cells and int(row["rest"]) > 0 and pins == want_pins
	var msg := "expected [escaped, the gas alive, its particles, cells over, particles moving] = %s, the corridor's gas by cell %s and [the first substep asleep, hash] = %s; got %s, %s, %s" % [
		str(want), str(want_cells), str(want_pins), str(facts), str(cells), str(pins)]
	return H.result("settle_trapped_gas_spreads", ok, msg)


static func save_load(skip: bool = true) -> Dictionary:
	## The replay of settle_save_load_mid_passage: "saved" [the tracer's
	## row, its credit] at the save, "whole" and "loaded" [row, credit,
	## hash] of the uninterrupted twin and of the one continued from the
	## save, at the end.
	var whole := TestLiquidProbes._fresh()
	whole.skip_enabled = skip
	var tracer := TestLiquidProbes._fill(whole, H.MERCURY, LIQUID, TestLiquidProbes.TOP_ROW)
	whole.run_substeps(0, SAVE_AT)
	var s := whole.state
	var saved: Array[int] = [s.cell_of_particle(tracer) / s.width, s.particle(tracer, W_SINK_CREDIT)]
	var data := whole.save()
	var loaded := TestLiquidProbes._fresh()
	loaded.skip_enabled = skip
	loaded.load(data)
	whole.run_substeps(0, SAVE_MORE)
	loaded.run_substeps(0, SAVE_MORE)
	var l := loaded.state
	return {"saved": saved, "whole": [s.cell_of_particle(tracer) / s.width, s.particle(tracer, W_SINK_CREDIT), whole.state_hash()],
		"loaded": [l.cell_of_particle(tracer) / l.width, l.particle(tracer, W_SINK_CREDIT), loaded.state_hash()]}


static func _test_settle_save_load_mid_passage() -> Dictionary:
	## The sink credit through a save (design 6.9 and 9.3: the credit is
	## a particle word, word 14, and the save holds the particle buffer
	## whole): sink:1's pool, TestLiquidProbes' 8x12 lattice of seven
	## rows of water with a mercury eighth in the first slot of the
	## surface row's cell (3, 4), from p = 0. The tracer's cell is the
	## upper cell of one vertical pair a substep (rows 4 and 5, of the
	## even phase), where the exchange for the first eighth below waits on
	## the pace: it gains 5056 a substep (mercury through water, S18's
	## table), so after the twelve substeps of tick 0 it holds 12 * 5056
	## = 60_672, short of a cell's 65_536, and still stands in row 4:
	## the save is taken there, at the tick's end, in mid-passage. The
	## twin continued from the save and the uninterrupted one each run
	## twelve more: substep 13 brings 65_728, the exchange is due, and an
	## even upper row pays the cell and the gain, 65_728 - 65_536 - 5056
	## = -4864; the odd phase of that substep finds the tracer in row 5,
	## an upper particle again, and gains: 192; eleven more substeps add
	## 11 * 5056 = 55_616: 55_808 at substep 24, in row 5
	## (pace_tracer_first_passage_at_substep_13 and
	## pace_who_pays_even_and_odd_row hold the same count on the stage
	## alone). Both twins
	## read [5, 55_808] and one hash, pinned by replay. Break: a save
	## that leaves word 14 out, or a load that zeroes it (the loaded
	## tracer starts again from 0, holds 12 * 5056 = 60_672 at the end
	## and is still in row 4), or a credit kept outside the particle
	## words.
	var row := save_load()
	var whole: Array = row["whole"]
	var loaded: Array = row["loaded"]
	var got: Array = [row["saved"], whole.slice(0, 2), loaded.slice(0, 2)]
	var expected: Array = [[4, 60_672], [5, 55_808], [5, 55_808]]
	var hash_whole: int = whole[2]
	var hash_loaded: int = loaded[2]
	var ok := got == expected and hash_whole == hash_loaded and hash_whole == SAVE_HASH
	var msg := "expected [the tracer's row and credit at the save, at the end of the uninterrupted run, at the end of the continued one] = %s and both hashes %d; got %s, hashes %d and %d" % [
		str(expected), SAVE_HASH, str(got), hash_whole, hash_loaded]
	return H.result("settle_save_load_mid_passage", ok, msg)


static func _test_settle_eruption_rows_stay_under_the_cap() -> Dictionary:
	## The eruption's cell (settling amendment 1, 5.1 and 5.7; H7): the two
	## rows of EruptionScene, a resting pool of water and one of mercury in
	## a 5x6 vessel whose floor cell (2, 4) is left a quarter of its liquid,
	## 262_144 q, and given a quarter of a cell of air as one gas particle;
	## one substep. The cell is FLUID (524_288) and the gas ties the liquid.
	## Under S19 the cell's leading substance is its liquid, so the liquid
	## in it weighs as itself (normalise_gas_tying_liquid_names_the_liquid
	## derives its rho) and no particle of the 43 stands at the speed cap,
	## VEL_CAP_Q = 655_360, after the substep. The 43 live particles are 6
	## * 8 - 6 + 1: the six cells of rows 3 and 4 of the open columns 1 to
	## 3 are laid full, eight particles of SPAWN_AMOUNT_Q each, 48, which
	## the rest leaves as they are (at each boundary the walk meets no
	## sliver, no cell above MERGE_ABOVE and no amount above the spawn
	## amount or the size, so it joins and splits nothing); of the floor
	## cell's eight all but KEPT = 2 are taken out at amount 0, 6, which
	## no live count counts; the air particle is one more; and nothing
	## dies in the substep (the air's cell holds 262_144 q of liquid, an
	## eighth or more, so stage 15 does not convert it). As built the tie
	## named air, the lower id, the cell read air's rho, 1258, and 17 of
	## the mercury row's particles stood at the cap (the water row's
	## fastest at 264_721). Pinned by replay: the largest speed of each
	## row. Break: rank the gas with the liquid (dominant 1 in both rows,
	## 17 at the cap in mercury).
	var got: Array[int] = []
	var fastest: Array[int] = []
	for scene: String in ["eruption:water", "eruption:mercury"]:
		var row := SettlingScenes.eruption_row(scene)
		got.append_array([row["capped"], row["dominant"], row["type"], row["fill"], row["alive"]])
		fastest.append(row["fastest"])
	var expected: Array[int] = [
		0, H.WATER, LiquidConstants.TYPE_FLUID, ONE / 2, 43,
		0, H.MERCURY, LiquidConstants.TYPE_FLUID, ONE / 2, 43,
	]
	var ok := got == expected and fastest == ERUPTION_FASTEST
	var msg := "expected [the particles at the cap, the cell's dominant substance, its type, its fill, the live particles] of the water row and the mercury row = %s and the largest speeds %s; got %s and %s" % [
		str(expected), str(ERUPTION_FASTEST), str(got), str(fastest)]
	return H.result("settle_eruption_rows_stay_under_the_cap", ok, msg)


static func still_column() -> Dictionary:
	## The replay of settle_deep_column_creep_sleeps, the skip on: the
	## slack probe's layout at CREEP_WIDTH by CREEP_HEIGHT, laid as
	## SettlingScenes._slack lays its cauldron (that function fixes the
	## width at 16, so its loop is restated here with the width as
	## CREEP_WIDTH): every open cell from row SLACK_TOP down laid full of
	## water at rest, the pressure from 0, run to the end of tick
	## CREEP_TICKS (tick_run with no stop of its own: from tick 1 on),
	## with "cells" the cells laid and "water" the twin's water at the
	## end.
	var t := L.cauldron(CREEP_WIDTH, CREEP_HEIGHT)
	var cells := 0
	for y in range(SettlingScenes.SLACK_TOP, CREEP_HEIGHT):
		for x in range(CREEP_WIDTH):
			if t.world.mask[t.world.idx(x, y)] == CellWorld.MASK_OPEN:
				SettlingScenes.C.lay(t, x, y, H.WATER, 8)
				cells += 1
	var row := tick_run(t, CREEP_TICKS + 1, 0)
	row["cells"] = cells
	row["water"] = _amount_of(_twin(t).state, H.WATER)
	return row


static func _test_settle_deep_column_creep_sleeps() -> Dictionary:
	## S20 through whole ticks (the settling design's amendment 1, 5.2 and
	## 8.9's reduced scenes): a still column deep enough to hold a creeping
	## particle as built falls asleep. The slack probe's layout
	## (SettlingScenes._slack) in a cauldron of CREEP_WIDTH by CREEP_HEIGHT
	## = 8 by 44: the vessel (Vessel.build) has rim_y = 44 / 6 = 7, the
	## oval's centre row cy = 44 * 55 / 100 = 24, cx = 4, rx = 4 - 2 = 2 and
	## ry = 44 * 45 / 100 - 1 = 18, and its interior is the columns x = 2
	## to 5. Laid from row SLACK_TOP = 8 down: the rows 8 to 23 above the
	## oval's centre are whole, 16 * 4 = 64 cells; from row 24 down a cell
	## is open where 324 dx^2 + 4 dy^2 <= 1296 (dx = x - 4, dy = y - 24),
	## which is dy <= 18 at x = 4 (rows 24 to 42, 19 cells), dy <= 15 at x
	## = 3 and at x = 5 (243 holds 15^2 = 225 and not 256; rows 24 to 39, 16
	## cells each) and dy = 0 at x = 2 (1 cell): 64 + 19 + 32 + 1 = 116
	## cells in the 35 rows 8 to 42, each laid full at rest, 116 * ONE of
	## water, the pressure from 0. Nothing in it has anywhere to go: the
	## first solve builds the column's pressure and what is left moving is
	## the solve's slack. As built the slack that stands in the new field
	## keeps a particle it has once moved creeping at about 20 times
	## itself (amendment 5.7: about 20 * 67 = 1 340 q, read 800 to 1 350),
	## above the rest speed, so the solver never sleeps: this column is
	## awake at every one of its 60 ticks and at the end of tick 60 two
	## particles move, the faster at 914 q (asleep from -1, still from -1).
	## Under S20 the field such a particle samples is at rest, the FLIP
	## term is 0, the particle closes a twentieth of its distance to the
	## field a substep and the rest rule zeroes it: every velocity 0 and
	## the solver asleep within CREEP_TICKS = 60 ticks and to the end,
	## with the books ok at every tick, all the water there, no cell over
	## and no hole. The first tick asleep and the substeps run are the
	## replay's pins, taken in Task A7.
	## The size is the search's (Task A3's report holds its record; the
	## amendment's "about fourteen rows" is not what the tree shows): of
	## the still columns tried as built, 5 to 24 wide and 20 to 66 high,
	## most are asleep within 14 ticks whatever their depth, a few hold a
	## creep for 25 to 50 ticks and then sleep, and those found awake at
	## tick 60 are 8 by 44, 8 by 48, 8 by 56, 9 by 50 and 9 by 52; this is
	## the one of the fewest cells.
	## Break: blend with the FLIP term in a field at rest, the law before
	## S20 (two particles moving at the end, the fastest 914, asleep from
	## -1).
	var row := still_column()
	var books: PackedStringArray = row["books"]
	var m: Dictionary = row["m"]
	var asleep: int = row["asleep_from"]
	var still: int = row["still_from"]
	var facts: Array[int] = [row["cells"], row["water"], m["nonzero"], m["over"], m["holes"]]
	var want: Array[int] = [116, 116 * ONE, 0, 0, 0]
	var figures: Array[int] = [asleep, row["run"]]
	var pins: Array[int] = [CREEP_ASLEEP_FROM, CREEP_RUN]
	var ok := (books.is_empty() and facts == want and asleep > 0 and asleep <= CREEP_TICKS and still > 0 and still <= asleep
		and figures == pins)
	var msg := ("expected the books ok, [cells laid, the twin's water, particles moving at the end, cells over, holes] = %s, every velocity "
		+ "0 and the solver asleep within %d ticks and to the end, [asleep from, substeps run] = %s; got books %s, %s, still "
		+ "from %d, %s, the fastest at the end %d") % [str(want), CREEP_TICKS, str(pins), str(books), str(facts), still, str(figures), m["top_speed"]]
	return H.result("settle_deep_column_creep_sleeps", ok, msg)


static func half_row(skip: bool = true) -> Dictionary:
	## The replay of settle_half_cell_row_sleeps: SettlingScenes' box at
	## half a cell a column (width:half:<HALF_WIDTH>, a bare twin over the
	## game's registry), run HALF_TICKS ticks (twin_ticks); "laid" each
	## cell's amount as laid, "asleep_from" the first tick from 1 that ran
	## no substep and from which none did to the end (-1 for none, and with
	## the skip off), "fills" each cell's amount at the end, "m" the
	## measures there, "run" the substeps run, "hash" the twin's hash.
	var solver := SettlingScenes.build_twin("width:half:%d" % HALF_WIDTH)
	var s := solver.state
	var laid := _cell_amounts(s, 0)
	var rows := twin_ticks(solver, HALF_TICKS, skip)
	var asleep := -1
	for tick in range(rows.size()):
		var of_tick: Array = rows[tick]
		var ran: int = of_tick[1]
		if tick > 0 and ran == 0:
			if asleep < 0:
				asleep = tick
		else:
			asleep = -1
	return {"laid": laid, "asleep_from": asleep, "fills": _cell_amounts(s, 0), "m": SettlingMeasure.measure_state(s),
		"run": solver.substeps_run(), "hash": solver.state_hash()}


static func _test_settle_half_cell_row_sleeps() -> Dictionary:
	## S21 and S22 through whole ticks (the settling design's amendment 1,
	## 5.3, 5.7's two columns and 8.9's reduced scenes): a row at exactly
	## half a cell a column on a full row falls asleep. SettlingScenes' box
	## width:half:4, the threshold probe's layout at the least width that
	## shows the fact: an interior of HALF_WIDTH = 4 columns by 4 rows in a
	## wall ring, a 6x6 grid; the floor row (y = 4, cells 25 to 28) full of
	## water, eight eighths a cell, and the row above it laid with four
	## eighths a column, 4 * 4 = 16 eighths, as whole cells from the left:
	## cells (1, 3) = 19 and (2, 3) = 20 full and (3, 3), (4, 3) empty; 48
	## particles at rest, 6 cells of water, 6 * 1_048_576 = 6_291_456 q,
	## the pressure from 0. The step falls and the row above the floor
	## levels toward half a cell a column, FLUID_FILL_Q itself. As built a
	## cell of that row a quantum under the threshold was empty space to
	## the pressure and one at it a whole cell of head (5.7: the cells
	## under them 3276 apart, five times the rest speed), so the face
	## between two such cells was driven toward the emptier one, whose
	## type then turned, and the row never slept: this box is awake at
	## every one of its 60 ticks, 39 of its particles moving at the end of
	## tick 60, the fastest at 4577 q (asleep from -1). Under S22 a top
	## cell under half full presses with its liquid at rest, the pressure
	## is continuous to a quantum across the threshold
	## (threshold_pair_drives_face_under_rest_speed), the face is under the
	## rest speed and shares level the rest: every velocity 0 and the
	## solver asleep within HALF_TICKS = 60 ticks and to the end, all the
	## water there, no cell over and no hole. The first tick asleep and the
	## substeps run are the replay's pins, taken in Task A7.
	## The width is the search's (Task A4's report holds its record): of
	## the boxes of 2 to 8 columns as built, 2 is asleep from tick 1, 3
	## from tick 19 and 5 from tick 50, and 4, 6, 7 and 8 are awake at tick
	## 60; 4 is the least. The amendment's own box is 16 wide (5.7: about
	## 800 type flips in 20 ticks as built, asleep at tick 27 in scratch).
	## Break: no pressure from a top cell under half full, the law before
	## S22 (asleep from -1, particles moving at the end).
	var row := half_row()
	var m: Dictionary = row["m"]
	var asleep: int = row["asleep_from"]
	var laid: PackedInt64Array = row["laid"]
	var fills: PackedInt64Array = row["fills"]
	var water := 0
	for amount in fills:
		water += amount
	var want_laid := PackedInt64Array()
	want_laid.resize(36)
	for c: int in [19, 20, 25, 26, 27, 28]:
		want_laid[c] = ONE
	var facts: Array[int] = [water, m["nonzero"], m["over"], m["holes"], m["gas"]]
	var want: Array[int] = [6 * ONE, 0, 0, 0, 0]
	var figures: Array[int] = [asleep, row["run"]]
	var pins: Array[int] = [HALF_ASLEEP_FROM, HALF_RUN]
	var ok := laid == want_laid and facts == want and asleep > 0 and asleep <= HALF_TICKS and figures == pins
	var msg := ("expected the box laid %s, [the water at the end, the particles moving, cells over, holes, gas particles] = %s, "
		+ "the solver asleep within %d ticks and to the end, [asleep from, substeps run] = %s; got laid %s, %s, %s, the fastest "
		+ "at the end %d, fills %s") % [str(want_laid), str(want), HALF_TICKS, str(pins), str(laid), str(facts), str(figures), m["top_speed"], str(fills)]
	return H.result("settle_half_cell_row_sleeps", ok, msg)


static func _places(s: LiquidState, sub: int) -> Array[Vector3i]:
	## Where the substance's live particles lie: (x, y, amount) of each,
	## sorted, so that two readings are equal exactly when the same
	## amounts lie at the same places, whatever the particles' order.
	var places: Array[Vector3i] = []
	for i in range(s.live):
		if s.particle(i, W_SUBSTANCE) == sub and s.particle(i, W_AMOUNT) > 0:
			places.append(Vector3i(s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y), s.particle(i, W_AMOUNT)))
	places.sort()
	return places


static func _total(amounts: PackedInt64Array) -> int:
	var n := 0
	for amount in amounts:
		n += amount
	return n


static func rows_replay(scene: String, width: int, ticks: int, skip: bool = true) -> Dictionary:
	## The replay of the last three reduced scenes:
	## SettlingScenes.rows_box(scene, width) run `ticks` ticks
	## (twin_ticks). "lower" and "upper" the ids of the scene's two
	## substances; "live" the particles laid; "laid_lower" and
	## "laid_upper" each cell's amount of them as laid, "end_lower" and
	## "end_upper" at the end; "places" and "end_places" where the lower
	## substance's particles lie (_places); "asleep_from" the first tick
	## from 1 that ran no substep and from which none did to the end (-1
	## for none, and with the skip off); "above_q" the lower substance's
	## amount above the scene's interface row at the end
	## (SettlingMeasure.amount_above, K10's reading); "m" the measures at
	## the end; "run" the substeps run; "hash" the twin's hash.
	var solver := SettlingScenes.rows_box(scene, width)
	var s := solver.state
	var cfg: Array = SettlingScenes.ROWS[scene]
	var lower := SettlingScenes.rows_lower(scene)
	var upper := SettlingScenes._registry().id_of(cfg[1])
	var row := {"lower": lower, "upper": upper, "live": s.live, "laid_lower": _cell_amounts(s, lower), "laid_upper": _cell_amounts(s, upper),
		"places": _places(s, lower)}
	var ran := twin_ticks(solver, ticks, skip)
	var asleep := -1
	for tick in range(ran.size()):
		var of_tick: Array = ran[tick]
		var substeps: int = of_tick[1]
		if tick > 0 and substeps == 0:
			if asleep < 0:
				asleep = tick
		else:
			asleep = -1
	row.merge({"asleep_from": asleep, "end_lower": _cell_amounts(s, lower), "end_upper": _cell_amounts(s, upper),
		"end_places": _places(s, lower), "above_q": SettlingMeasure.amount_above(s, lower, SettlingScenes.rows_interface_row(scene)),
		"m": SettlingMeasure.measure_state(s), "run": solver.substeps_run(), "hash": solver.state_hash()})
	return row


static func _test_settle_mixed_row_sleeps_level() -> Dictionary:
	## S25 through whole ticks (the settling design's amendment 1, 5.5,
	## 5.7 and 8.9's reduced scenes): a row whose cells lead differently
	## falls asleep with no mercury above it. The probe's rows:mix:3:5:half
	## (SettlingScenes.ROWS) in a box of MIX_WIDTH = 4 columns
	## (SettlingScenes.rows_box): an interior of 4 columns by 7 rows in a
	## wall ring, a 6x9 grid, cell (x, y) = 6 * y + x. The two base rows,
	## y = 7 and 6 (cells 43 to 46 and 37 to 40), are full of mercury,
	## eight eighths a cell; the
	## interface row, y = 5, holds mercury on each cell's lowest slots
	## under water, 3 eighths under 5 in the left half (cells 31 and 32)
	## and 5 under 3 in the right (33 and 34); the two rows over it, y = 4
	## and 3 (25 to 28, 19 to 22), are full of water and rows 1 and 2 are
	## empty. 40 particles a column, 160 at rest; 8 + (2 * 3 + 2 * 5) / 8 =
	## 10 cells of mercury, 10_485_760 q, and 10 of water, the pressure
	## from 0. As built (R24) a held minority weighed as its cell's
	## leader: cells 31 and 32 read as water, 1_048_576, and 33 and 34 as
	## mercury, 14_155_776, a step of twelve and a half waters between
	## neighbours whose contents differ by a quarter of a cell: the row
	## has no rest state.
	## This box is awake at every one of its 100 ticks; at the end of tick
	## 100 84 particles move, the fastest at 4890 q, and 206_821 q of
	## mercury is above the interface row (asleep from -1). Under S25 a
	## held particle weighs as itself where it lies: the cells read
	## 1_048_576 + 204_800 * 9 = 2_891_776 and 1_048_576 + 204_800 * 25 =
	## 6_168_576 (density_mercury_under_water_by_eighths), a density
	## continuous in the mix, so levelling the row closes the difference:
	## every velocity 0 and the solver asleep within MIX_TICKS = 100 ticks
	## and to the end, all the mercury and all the water there, no
	## quantum of mercury above row 5. The first tick asleep and the
	## substeps run are the replay's pins, taken in Task A7.
	## The width is the search's (Task A5's report holds its record): of
	## the boxes of 2, 3, 4, 6 and 8 columns as built, 2 is asleep from
	## tick 2 and 3 from tick 4, and 4, 6 and 8 are awake at tick 100; 4 is
	## the least. The probe's own box is 16 wide (never at rest in 150
	## ticks as built).
	## Break: a held minority in its leader's slab, R24's weight (awake at
	## tick 100, mercury above the row).
	var row := rows_replay(MIX_SCENE, MIX_WIDTH, MIX_TICKS)
	var w := MIX_WIDTH + 2
	var want_lower := PackedInt64Array()
	want_lower.resize(w * 9)
	var want_upper := want_lower.duplicate()
	for x in range(1, MIX_WIDTH + 1):
		var left := x <= MIX_WIDTH / 2
		want_lower[7 * w + x] = ONE
		want_lower[6 * w + x] = ONE
		want_lower[5 * w + x] = (3 if left else 5) * SPAWN
		want_upper[5 * w + x] = (5 if left else 3) * SPAWN
		want_upper[4 * w + x] = ONE
		want_upper[3 * w + x] = ONE
	var m: Dictionary = row["m"]
	var asleep: int = row["asleep_from"]
	var laid_lower: PackedInt64Array = row["laid_lower"]
	var laid_upper: PackedInt64Array = row["laid_upper"]
	var end_lower: PackedInt64Array = row["end_lower"]
	var end_upper: PackedInt64Array = row["end_upper"]
	var laid := laid_lower == want_lower and laid_upper == want_upper
	var facts: Array[int] = [row["live"], _total(end_lower), _total(end_upper), row["above_q"], m["nonzero"]]
	var want: Array[int] = [40 * MIX_WIDTH, 5 * MIX_WIDTH * ONE / 2, 5 * MIX_WIDTH * ONE / 2, 0, 0]
	var figures: Array[int] = [asleep, row["run"]]
	var pins: Array[int] = [MIX_ASLEEP_FROM, MIX_RUN]
	var ok := laid and facts == want and asleep > 0 and asleep <= MIX_TICKS and figures == pins
	var msg := ("expected the box laid by hand, [particles laid, the mercury at the end, the water, the "
		+ "mercury above the interface row, particles moving] = %s, the solver asleep within %d ticks and to the end, [asleep from, substeps "
		+ "run] = %s; got laid %s, %s, %s, the fastest at the end %d, the mercury by cell at the end %s") % [str(want), MIX_TICKS,
		str(pins), str(laid), str(facts), str(figures), m["top_speed"], str(end_lower)]
	return H.result("settle_mixed_row_sleeps_level", ok, msg)


static func _test_settle_quarter_drop_levels_along_floor() -> Dictionary:
	## A guard of S25 (the settling design's amendment 1, 5.5's "the
	## square", 5.7's lone drop, G10 and 8.9's reduced scenes): a lone
	## drop of mercury that the floor holds comes to rest and the box
	## sleeps. (It was named settle_quarter_drop_sleeps_where_it_lies
	## until 2026-12-27, after the stage's first law, under which the
	## drop slept where it lay; under the flat law of amendment 3 it is
	## divided and levels along the floor, below, and amendment 3's Task
	## F10 renamed it so: ruling R427.) It
	## passes as built and under S25; the law it is kept against is
	## candidate 3 of the round on the two-liquid pressure (amendment
	## 3.5), which failed it. The probe's rows:drop:floor in a box of
	## DROP_WIDTH = 4 columns (SettlingScenes.rows_box): a 6x9 grid, cell
	## (x, y) = 6 * y + x. The floor row, y = 7: the drop's column is x =
	## 4 / 2 = 2, cell 44, one particle of a quarter of a cell of mercury
	## (262_144 q, the
	## largest the size rule leaves at a tick's boundary) at the middle of
	## the cell's width, seven eighths of the way down, under six eighths
	## of water (786_432 q) on the slots above it; cells 43, 45 and 46
	## hold eight eighths of water, and so do the two rows over them, y =
	## 6 and 5 (37 to 40, 31 to 34); rows 1 to 4 are empty. 7 + 3 * 8 + 8 *
	## 8 = 95 particles at rest; 12 cells less a quarter of water,
	## 12_320_768 q. As built (R24) the held drop weighed as water and its
	## cell read 1_048_576, a level pool: asleep from tick 1. Candidate 3
	## weighed a held particle as itself and read each cell's mean
	## density: the drop's cell read 1_048_576 + 13_107_200 / 4 =
	## 4_325_376 beside water's 1_048_576, the bottom pressure of a thin
	## heavy layer pressing the whole side face, and the drop was pushed
	## sideways without end (amendment 5.5: never at rest in 150 ticks in
	## the 16-wide box; in this box, under the weight linear in the
	## fraction, awake at every one of 150 ticks with 16 particles moving
	## at the end, the fastest at 11_491 q: Task A5's report, the mutant
	## with no square). Under S25 the layer counts by the square of its
	## fraction, 1_048_576 + 13_107_200 / 16 = 1_867_776: the solver
	## asleep within DROP_TICKS = 10 ticks and to the end, no mercury
	## above the floor row, all the mercury and all the water there.
	## Where the drop ends is the settle law's. Under the stage's first
	## law it slept where it lay, one particle, its cell holding the
	## quarter of mercury and six eighths of water, asleep from tick 1
	## after 4 substeps. Under the flat law with the lone clause
	## (amendment 3 of 2026-12-26, S33) it does not stay one particle: it
	## is liquid, alone of its key in its cell, of two slivers or more,
	## and the floor carries it, so a boundary halves it, and halves a
	## half again while one stands alone of its key in its cell with two
	## slivers or more; the flat law passes the halves along the floor
	## row under the water, which rises in their place. It ends level: a
	## sixteenth of a cell of mercury, 262_144 / 4 = 65_536, in each of
	## the four floor cells, as two particles of 32_768 a cell (two of
	## one key, which no boundary divides again: eight in all), under
	## 1_048_576 - 65_536 = 983_040 of water in each, asleep from tick 4
	## after 12 substeps. The level is counted (a quarter over four
	## columns); that the run reaches it in these ticks, the eight
	## particles, the first tick asleep and the substeps run are the
	## replay's pins, taken in amendment 3's Task F6 (2026-12-26; the
	## first law's were Task A7's). A change of behaviour that would be
	## seen: a lone heavy drop on a floor spreads into a film a sixteenth
	## deep.
	## The width: 4 is the least at which the layout stands, the drop in
	## a column with water in the column on each side of it (at 2 and 3
	## its column is the one at the wall; there the law without the
	## square is awake at tick 10 as well, and at 2 columns after 150
	## ticks it is one particle creeping at 20 q).
	## Break: the weight of a slab linear in its fraction, candidate 3
	## (awake at tick 10).
	var row := rows_replay(DROP_SCENE, DROP_WIDTH, DROP_TICKS)
	var w := DROP_WIDTH + 2
	var cell := 7 * w + DROP_WIDTH / 2
	var want_lower := PackedInt64Array()
	want_lower.resize(w * 9)
	var want_upper := want_lower.duplicate()
	want_lower[cell] = ONE / 4
	for x in range(1, DROP_WIDTH + 1):
		want_upper[7 * w + x] = 6 * SPAWN if x == DROP_WIDTH / 2 else ONE
		want_upper[6 * w + x] = ONE
		want_upper[5 * w + x] = ONE
	var m: Dictionary = row["m"]
	var asleep: int = row["asleep_from"]
	var laid_lower: PackedInt64Array = row["laid_lower"]
	var laid_upper: PackedInt64Array = row["laid_upper"]
	var end_lower: PackedInt64Array = row["end_lower"]
	var end_upper: PackedInt64Array = row["end_upper"]
	var laid := laid_lower == want_lower and laid_upper == want_upper
	var facts: Array[int] = [row["live"], end_lower[cell], end_upper[cell], _total(end_lower), _total(end_upper), row["above_q"], m["nonzero"]]
	var want: Array[int] = [24 * DROP_WIDTH - 1, ONE / 16, ONE - ONE / 16, ONE / 4, 3 * DROP_WIDTH * ONE - ONE / 4, 0, 0]
	var end_places: Array[Vector3i] = row["end_places"]
	var parts: Array[int] = []
	for place in end_places:
		parts.append(place.z)
	var want_parts: Array[int] = [32_768, 32_768, 32_768, 32_768, 32_768, 32_768, 32_768, 32_768]
	var floor_row: Array[int] = []
	var want_floor: Array[int] = []
	for x in range(1, DROP_WIDTH + 1):
		floor_row.append_array([end_lower[7 * w + x], end_upper[7 * w + x]])
		want_floor.append_array([ONE / 16, ONE - ONE / 16])
	var figures: Array[int] = [asleep, row["run"]]
	var pins: Array[int] = [DROP_ASLEEP_FROM, DROP_RUN]
	var ok := (laid and facts == want and floor_row == want_floor and parts == want_parts and asleep > 0 and asleep <= DROP_TICKS
		and figures == pins)
	var msg := ("expected the box laid by hand, [particles laid, the drop's cell's mercury at the end, its "
		+ "water, the mercury in all, the water in all, the mercury above the floor row, particles moving] = %s, the floor row's "
		+ "[mercury, water] a cell %s, the mercury's particles' amounts %s, the solver asleep within %d "
		+ "ticks and to the end, [asleep from, substeps run] = %s; got laid %s, %s, %s, %s, the fastest at the end %d, the mercury's "
		+ "particles at the end [x, y, amount] %s") % [str(want), str(want_floor), str(want_parts), DROP_TICKS, str(pins), str(laid), str(facts),
			str(floor_row), str(figures), m["top_speed"], str(end_places)]
	return H.result("settle_quarter_drop_levels_along_floor", ok, msg)


static func _test_settle_dry_edge_film_sleeps() -> Dictionary:
	## A guard of S22, S24 and S25 (the settling design's amendment 1,
	## 3.1's table, 8.9's reduced scenes and section 14, item 1): a water
	## film with a dry edge on a mercury pool sleeps with the mercury
	## still. It passes as built and under the laws in force; the law it
	## is kept against is the first draft's S23 (the face between a FLUID
	## cell and a pressing AIR cell weighed between the FLUID cell's own
	## inv_rho and the mean of the two), which failed it and was
	## withdrawn: under S19 to S23 a flat mercury pool under such a film
	## never came to rest (after 120 ticks 74 to 237 particles moving and
	## up to 2_932_260 q of mercury out of its rows, in the 16-wide
	## boxes). The probe's rows:film:0:4 in a box of EDGE_WIDTH = 8
	## columns (SettlingScenes.rows_box): an interior of 8 columns by 6
	## rows in a wall ring, a 10x8 grid, cell (x, y) = 10 * y + x. The
	## pool is the rows y = 6 and 5 (cells 61 to 68 and 51 to 58), full of
	## mercury, 16 cells,
	## 128 particles; the film is four eighths of water, half a cell
	## (FLUID_FILL_Q itself), on the lower slots of each cell of the right
	## half of the row over the pool, y = 4 (cells 45 to 48), 16
	## particles, 2_097_152 q; the left half of that row is dry and rows 1
	## to 3 are empty. 144 particles at rest, the pressure from 0. The
	## film runs out over the dry half and levels; the pool under it is
	## level and full and nothing of what the film does may stir it: the
	## solver asleep within EDGE_TICKS = 30 ticks and to the end, every
	## mercury particle at the place it was laid with its amount, all the
	## water there, no mercury above the pool's top row. No cell of this
	## scene holds two substances while the mercury is still, so S25
	## weighs it as R24 did and the replay is as built's (asleep from
	## tick 8 in both). The first tick asleep and the substeps run are
	## the replay's pins, taken in Task A7.
	## The width is the plan's starting one, 8, and is not reduced: the
	## law that failed the scene is built nowhere this task may run, so
	## no narrower box can be shown to hold the fact (as built the boxes
	## of 2, 3, 4 and 6 columns are asleep from ticks 1, 2, 2 and 5, the
	## mercury still in each).
	## Break: a face between the pool and the film's edge that drives the
	## mercury (a mercury particle off its place, or the solver awake at
	## tick 30).
	var row := rows_replay(EDGE_SCENE, EDGE_WIDTH, EDGE_TICKS)
	var w := EDGE_WIDTH + 2
	var want_lower := PackedInt64Array()
	want_lower.resize(w * 8)
	var want_upper := want_lower.duplicate()
	for x in range(1, EDGE_WIDTH + 1):
		want_lower[6 * w + x] = ONE
		want_lower[5 * w + x] = ONE
		if x > EDGE_WIDTH / 2:
			want_upper[4 * w + x] = 4 * SPAWN
	var m: Dictionary = row["m"]
	var asleep: int = row["asleep_from"]
	var laid_lower: PackedInt64Array = row["laid_lower"]
	var laid_upper: PackedInt64Array = row["laid_upper"]
	var end_lower: PackedInt64Array = row["end_lower"]
	var end_upper: PackedInt64Array = row["end_upper"]
	var laid := laid_lower == want_lower and laid_upper == want_upper
	var places: Array[Vector3i] = row["places"]
	var end_places: Array[Vector3i] = row["end_places"]
	var still := places == end_places
	var facts: Array[int] = [row["live"], places.size(), _total(end_upper), row["above_q"], m["nonzero"]]
	var want: Array[int] = [18 * EDGE_WIDTH, 16 * EDGE_WIDTH, EDGE_WIDTH * ONE / 4, 0, 0]
	var figures: Array[int] = [asleep, row["run"]]
	var pins: Array[int] = [EDGE_ASLEEP_FROM, EDGE_RUN]
	var ok := (laid and still and end_lower == want_lower and facts == want and asleep > 0
		and asleep <= EDGE_TICKS and figures == pins)
	var msg := ("expected the box laid by hand, every mercury particle where it was laid and the pool's "
		+ "two rows as laid, [particles laid, mercury particles, the water at the end, the mercury above the pool's top row, particles "
		+ "moving] = %s, the solver asleep within %d ticks and to the end, [asleep from, substeps run] = %s; got laid %s, the "
		+ "mercury still %s, %s, %s, the fastest at the end %d, the water by cell at the end %s") % [str(want), EDGE_TICKS, str(pins),
		str(laid), str(still), str(facts), str(figures), m["top_speed"], str(end_upper)]
	return H.result("settle_dry_edge_film_sleeps", ok, msg)


static func front_box(with_boundary: bool) -> Dictionary:
	## The replay of the film's front (amendment 2, C27): the settling
	## probe's box FRONT_SCENE (SettlingScenes.build_twin, a bare twin over
	## the game's registry) run as the probe runs a FORM_TWIN scene, a tick
	## at a time: its twelve substeps, then, with_boundary, the tick's
	## boundary as the probe calls it (the twin's apply with no edit, no
	## spawn, the spigot as the state holds it, the tick's index), from
	## tick 1 to at most FRONT_TICKS, stopping after the first tick whose
	## twelve substeps were all skipped, its boundary applied. "laid" the
	## amount laid, "total" the amount at the end, "film" the amounts of
	## the film's row (y = WIDTH_ROWS - 1) in its FRONT_WIDTH columns, and
	## "figures" [that tick (-1 for none), the hash there, the film's
	## columns that hold liquid, the largest live particle, the live
	## particles above SIZE_MAX_Q, the live count] (SettlingMeasure.
	## measure_state's largest_q, above_max and live).
	var solver := SettlingScenes.build_twin(FRONT_SCENE)
	var s := solver.state
	var laid := _total(_cell_amounts(s, 0))
	var no_spawns: Array[Dictionary] = []
	var asleep := -1
	for tick in range(1, FRONT_TICKS + 1):
		var skipped := solver.substeps_skipped()
		solver.run_substeps(0, SUBSTEPS)
		if with_boundary:
			solver.apply(LiquidEdits.new(), no_spawns, s.spigot.duplicate(), tick)
		if solver.substeps_skipped() - skipped == SUBSTEPS:
			asleep = tick
			break
	var amounts := _cell_amounts(s, 0)
	var film_row := PackedInt64Array()
	var reached := 0
	for x in range(1, FRONT_WIDTH + 1):
		var amount := amounts[(SettlingScenes.WIDTH_ROWS - 1) * s.width + x]
		film_row.append(amount)
		if amount > 0:
			reached += 1
	var m := SettlingMeasure.measure_state(s)
	var figures: Array[int] = [asleep, solver.state_hash(), reached, m["largest_q"], m["above_max"], m["live"]]
	return {"laid": laid, "total": _total(amounts), "film": film_row, "figures": figures}


static func _test_width_box_bare_reaches_wall() -> Dictionary:
	## The film's front of a bare twin (amendment 2 of the design,
	## 2026-12-21, C27; the settling design's 6.11): the settling probe's
	## box width:16:Oil (SettlingScenes' width boxes, amendment 1, C16), an
	## 18 by 6 grid, a wall ring round 16 columns by 4 rows, cell (x, y) =
	## 18 * y + x. The floor row (y = 4) is full, 16 cells; the row above
	## it (y = 3) is laid with three eighths of a cell a column, 3 * 16 =
	## 48 eighths, as 6 whole cells at x = 1 to 6; 22 cells, 22 *
	## 1 048 576 = 23 068 672 q, in 176 particles of an eighth (131 072 q),
	## at rest. The film runs to the right, and what it passes makes the
	## particles' sizes drift (6.11). Run bare, as the probe ran the box
	## before amendment 2 (front_box(false): the twelve substeps of a tick
	## and no boundary): nothing merges or divides, so the live count
	## stays 176 as laid. This is the form the game never runs:
	## LiquidBridge.apply gives every tick its boundary.
	## Under the stage's first law (the test's name until 2026-12-27,
	## width_box_bare_keeps_lump_at_front, was that law's, and amendment
	## 2's records cite the test by it; amendment 3's Task F10 renamed it
	## for what the flat law does: ruling R427) the film stopped one
	## column short of the far wall (15 of 16 columns, (16, 3) dry) and
	## the box slept so at tick 63, a lone particle of 406 517 q at the
	## front and the largest, 410 258 q, two columns back, the two above
	## SIZE_MAX_Q (262 144 q; tests/perf/liquids/settling/diagnosis/pump/
	## pincheck/front_check.log); in wider boxes of this form the front
	## pumped a floor particle over a cell face and back (33 columns to
	## tick 1 260, 90 columns for ever: the report's finding 2).
	## Under the flat law of amendment 3 (2026-12-26) no lump stops the
	## front: a single transfer passes whole particles and the stopper's
	## share, so the film reaches the far wall bare as well, 16 of 16
	## columns, a slope of about 2000 q a column (408 301 q at the first
	## column down to 378 801 q at the wall, the level law's step a
	## column), asleep at tick 79, with four particles above SIZE_MAX_Q,
	## the largest 392 426 q (what no boundary divides). The wider boxes
	## of this form were not run here under the flat law. The amount (22
	## cells, 23 068 672 q) is counted from the layout; the reach, the
	## count above SIZE_MAX_Q, the tick, the hash, the largest particle
	## and the live count are replay pins (FRONT_BARE), and so is liquid
	## in the column at the far wall. Break: a boundary run in this
	## replay (the figures become the other test's).
	var row := front_box(false)
	var figures: Array[int] = row["figures"]
	var film_row: PackedInt64Array = row["film"]
	var ok: bool = row["laid"] == FRONT_TOTAL and row["total"] == FRONT_TOTAL and figures == FRONT_BARE and film_row[FRONT_WIDTH - 1] > 0
	var msg := ("expected %d q laid and kept, [first tick asleep, hash, film columns reached, largest particle, above SIZE_MAX_Q, live] = %s "
		+ "and liquid in the column at the far wall; got laid %d, kept %d, %s, the film's row %s") % [FRONT_TOTAL, str(FRONT_BARE), row["laid"],
		row["total"], str(figures), str(film_row)]
	return H.result("width_box_bare_reaches_wall", ok, msg)


static func _test_width_box_with_boundary_levels_to_wall() -> Dictionary:
	## The film's front as the game runs a tick (amendment 2 of the
	## design, 2026-12-21, C27; the settling design's 6.11): the box of
	## width_box_bare_reaches_wall, the same 22 cells, 23 068 672 q
	## in 176 eighths at rest, with the tick's boundary after every twelfth
	## substep (front_box(true): the twin's apply, whose walk divides a
	## particle above SIZE_MAX_Q, and one above an eighth in a cell that
	## holds fewer than four, 6.11, and since amendment 3 a lone one by
	## S33). The film reaches the far wall, 16 of 16 columns, (16, 3)
	## holding liquid, with no particle above SIZE_MAX_Q. The amount (22
	## cells, 23 068 672 q) is counted from the layout, and a reach of 16
	## of 16 is the whole row; the count above SIZE_MAX_Q (0), the tick,
	## the hash, the largest particle and the live count are replay pins
	## (FRONT_BOUNDARY): under the flat law of amendment 3 asleep at tick
	## 69, the largest 155 238 q, 190 live (14 more than were laid); under
	## the stage's first law tick 67, 131 072 q and 199 live. Under the
	## flat law the bare box reaches the wall too
	## (width_box_bare_reaches_wall), so the pin that says what
	## the boundary is for is the count above SIZE_MAX_Q: 0 here, 4 bare.
	## Break: the boundary's call removed (the replay is then
	## front_box(false), the bare test's, with its pins), or the walk's
	## division switched off, the mend and the merge left (run under the
	## flat law in a scratch copy for Task F6's review, 2026-12-26: asleep
	## at tick 70, the film at 15 of 16 columns with the column at the far
	## wall dry, the largest particle 414 627 q, 4 above SIZE_MAX_Q, 165
	## live: neither this test's pins nor the bare test's). The mutants'
	## logs under diagnosis/pump/pincheck/ (pin_check_mutant_a.log and
	## _b.log) are the first law's.
	var row := front_box(true)
	var figures: Array[int] = row["figures"]
	var film_row: PackedInt64Array = row["film"]
	var ok: bool = row["laid"] == FRONT_TOTAL and row["total"] == FRONT_TOTAL and figures == FRONT_BOUNDARY and film_row[FRONT_WIDTH - 1] > 0
	var msg := ("expected %d q laid and kept, [first tick asleep, hash, film columns reached, largest particle, above SIZE_MAX_Q, live] = %s "
		+ "and liquid in the column at the far wall; got laid %d, kept %d, %s, the film's row %s") % [FRONT_TOTAL, str(FRONT_BOUNDARY),
		row["laid"], row["total"], str(figures), str(film_row)]
	return H.result("width_box_with_boundary_levels_to_wall", ok, msg)
