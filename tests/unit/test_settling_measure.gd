class_name TestSettlingMeasure
extends RefCounted
## Unit tests for the settling probe's library (settling design
## 2026-11-23, 10.2's measures and scene sets; the settling plan's Task
## 12; rulings R176, R185 and R193 to R195): SettlingMeasure's measures on
## states laid by hand, each figure derived in the test's comment (exact
## T1), its two readers of a run's series, and SettlingScenes' sets, whole
## and buildable; and the sliver's row of eight run by the stage alone,
## pinned by replay (exact T4). The states are LiquidTestHelpers' (state:
## a walled grid of the cell fixture's substances; lay and add), every
## amount in FRAC_ONE = 2^20 = 1_048_576 a cell.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS := FixedMath.POS_ONE
const EIGHTH := FixedMath.FRAC_ONE / 8
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
## The sets and the count of scenes each holds, counted by hand from the
## spec's words, the spikes' encodings and the rulings (the test's
## comment).
const SET_COUNTS := {"pours": 2, "pours2": 2, "family": 58, "outside": 8, "heap": 4, "slack": 1, "sink": 9, "game": 6,
	"motion": 2, "eruption": 2, "trap": 1, "order": 4, "width": 21, "deep": 2, "odd": 4, "flips": 4, "sliver": 12, "rows": 19,
	"pockets": 40}
## The set `rows` (amendment 1, 8.7, C20), in the order of the plan
## amendment's table (Task A2), and each scene's interface row and lower
## substance, derived in _test_scenes_rows_are_laid_as_named's comment.
const ROWS_NAMES: Array[String] = ["rows:mix:3:5:half", "rows:mix:3:5:alt", "rows:mix:1:7:half", "rows:mix:0:8:half", "rows:mix:3:5:floor",
	"rows:mix:3:5:surface", "rows:mix:3:5:oil", "rows:mix:3:5:iron", "rows:film:1:3", "rows:film:0:3", "rows:film:0:1", "rows:film:0:4",
	"rows:film:0:4:oil", "rows:drop:floor", "rows:drop:layer", "rows:drop:oil", "rows:drop:eighth", "rows:rec:acid_water", "rows:rec:water_oil"]
const ROWS_INTERFACE: Array[int] = [5, 5, 5, 5, 7, 5, 5, 5, 5, 5, 5, 5, 5, 7, 5, 5, 7, 5, 5]
const ROWS_LOWER: Array[String] = ["Mercury", "Mercury", "Mercury", "Mercury", "Mercury", "Mercury", "Mercury", "Iron Filings", "Mercury",
	"Mercury", "Mercury", "Mercury", "Mercury", "Mercury", "Mercury", "Mercury", "Mercury", "Acid", "Water"]
## The width boxes' row over the floor (amendment 1, 8.5, C16), by width:
## [whole cells from the left, eighths in the next], for the boxes at
## three eighths of a cell a column and those at half a cell (R194).
const WIDTH_THREE_EIGHTHS := {16: [6, 0], 33: [12, 3], 64: [24, 0], 90: [33, 6]}
const WIDTH_HALF := {16: [8, 0], 33: [16, 4], 64: [32, 0], 90: [45, 0]}
## The width boxes' ticks by width (amendment 2, C26), each of the five
## boxes of a width run so.
const WIDTH_CAPS := {16: 400, 33: 400, 64: 800, 90: 1600}
## The sliver's row of eight with a 50 q sliver (rulings R185 and R197:
## the short row), run by the stage alone to SLIVER_SUBSTEPS, and its
## figures under the flat settle law, pinned by replay in amendment 3's
## Task F6 (2026-12-26; the test's comment, which counts them from the
## sliver's route as a trace of the replay shows it): each walk's ran,
## taking, last_take, transfers, exchanges_made, passes_closed, waits,
## books_bad and fixed (SettlingMeasure.settle_walk's keys). Under the
## stage's first law
## (the settling plan's Task 12) the walk's dictionary had that law's
## keys and read ran 6, taking 6, last_take 6, taken by kind [0, 0, 0,
## 0, 0, 0, 17, 116], pairs_capped 1, valuations_most 672, passes_closed
## 0, waits 0, no_receiver 0, books_bad 0, fixed 1.
const SLIVER_SCENE := "sliver:8:50"
const SLIVER_SUBSTEPS := 600
const SLIVER_WALK := {"ran": 312, "taking": 312, "last_take": 312, "transfers": 0, "exchanges_made": 546, "passes_closed": 0, "waits": 0,
	"books_bad": 0, "fixed": 1}
const SLIVER_PIN := {"walk": SLIVER_WALK, "plain": SLIVER_WALK, "equal": true}
## The row's mercury by cell when the stage stops, and the sliver's cell:
## the test's comment counts them from the traced route.
const SLIVER_END_MERCURY: Array[int] = [501_950, 502_000, 504_000, 506_000, 508_000, 510_000, 512_000, 512_050]
const SLIVER_END_CELL := 0
## The ticks the fixed point's rested pool is given to fall asleep.
const POOL_REST_TICKS := 100


static func run_tests() -> Array:
	return [
		_test_measure_over(),
		_test_measure_hole_and_short(),
		_test_measure_spread_and_beads(),
		_test_measure_unsorted_amount(),
		_test_measure_interface_row(),
		_test_measure_boundary_readings(),
		_test_measure_sizes(),
		_test_measure_velocity_nonzero(),
		_test_measure_top_leaves_gas_out(),
		_test_measure_departures_from_the_spike(),
		_test_measure_rest_tick_and_sorted_from(),
		_test_fixed_point_on_a_copy(),
		_test_fixed_point_spigot_on(),
		_test_step_second_pour(),
		_test_scenes_sets_are_whole(),
		_test_scenes_rows_are_laid_as_named(),
		_test_scenes_width_boxes_relaid(),
		_test_scenes_pockets_are_r152s_fixtures(),
		_test_measure_k10_and_h4_readings(),
		_test_measure_type_flips(),
		_test_measure_rest_push(),
		_test_trap_keeps_its_corridor(),
		_test_settle_sliver_row_of_eight(),
		_test_sliver_row_readings(),
		_test_substance_books(),
		_test_eruption_books(),
		_test_measure_copy_leaves_stage_work_clear(),
		_test_seen_still_from_and_motion0(),
		_test_seen_draws_as_the_layer(),
	]


static func _test_measure_over() -> Dictionary:
	## over (design 10.2): a cell whose fill is above FRAC_ONE plus its own
	## largest live particle plus 256 q. A 4x3 walled state, open cells 5 =
	## (1, 1) and 6 = (2, 1), each with eight water eighths (8 * 131_072 =
	## ONE) and two more particles. Cell 5: 200_000 and 256, fill ONE +
	## 200_256 = ONE + its largest (200_000) + 256: at the line, not over.
	## Cell 6: 131_072 and 257, fill ONE + 131_329 = ONE + its largest
	## (131_072) + 257: one quantum over. over = 1. Break: >= for > (cell 5
	## over, 2), the 256 left out (2), the pool's largest (200_000) for the
	## cell's own (cell 6 not over, 0).
	var s := L.state(4, 3)
	L.lay(s, 5, H.WATER, LIQUID, [EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 200_000, 256])
	L.lay(s, 6, H.WATER, LIQUID, [EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, EIGHTH, 131_072, 257])
	var got: int = SettlingMeasure.measure_state(s)["over"]
	return H.result("measure_over", got == 1, "expected 1 cell over (cell 6 by one quantum, cell 5 at the line); got %d" % got)


static func _hole_short_state(below: int) -> LiquidState:
	## A 4x5 walled state, open cells x 1 and 2 by y 1 to 3 (cell = 4 * y +
	## x): column 1 holds 65_536 in (1, 1), 65_535 in (1, 2) and two halves
	## in (1, 3); column 2 holds 1000 and 2000 in (2, 1), `below` in (2, 2)
	## and two halves in (2, 3).
	var s := L.state(4, 5)
	var halves: Array[int] = [ONE / 2, ONE / 2]
	L.lay(s, 5, H.WATER, LIQUID, [65_536])
	L.lay(s, 9, H.WATER, LIQUID, [65_535])
	L.lay(s, 13, H.WATER, LIQUID, halves)
	L.lay(s, 6, H.WATER, LIQUID, [1000, 2000])
	L.lay(s, 10, H.WATER, LIQUID, [below])
	L.lay(s, 14, H.WATER, LIQUID, halves)
	return s


static func _test_measure_hole_and_short() -> Dictionary:
	## hole (design 10.2): an open cell under a sixteenth of a cell (65_536)
	## with a cell of a sixteenth or more above it in its column; short: a
	## cell into which the smallest live particle of the cell above would
	## fit (fill + it <= FRAC_ONE, S16's fit; the two are counted each on
	## its own, as the design words them). The state of _hole_short_state
	## with below = 1_047_576: column 1: (1, 1) holds 65_536, a sixteenth,
	## so (1, 2) at 65_535 is a hole; it is short too (65_535 + 65_536 =
	## 131_071 <= ONE); (1, 3) at ONE is neither (ONE + 65_535 > ONE).
	## Column 2: (2, 1) holds 3000, under a sixteenth with nothing above it
	## (the wall): no hole; (2, 2) at 1_047_576 takes the 1000 above it
	## exactly (1_047_576 + 1000 = ONE): short; (2, 3) is neither. holes 1,
	## short 2. With below = 1_047_577 the 1000 is one quantum too many:
	## holes 1, short 1. Break: the spike's 256 q slack in the fit (short 1
	## in the first state), a hole not also short (1), a hole without a
	## sixteenth above ((2, 1) counted: holes 2), < for <= in the fit (1).
	var got: Array = []
	for below: int in [1_047_576, 1_047_577]:
		var m := SettlingMeasure.measure_state(_hole_short_state(below))
		got.append([m["holes"], m["short"]])
	var expected: Array = [[1, 2], [1, 1]]
	return H.result("measure_hole_and_short", got == expected, "expected [holes, short] %s; got %s" % [str(expected), str(got)])


static func _test_measure_spread_and_beads() -> Dictionary:
	## The surface (design 10.2): per column the height its liquid reaches
	## stacked from its floor (the lowest open cell, at (h - 1 - y) * ONE);
	## the pool's top the highest among the columns holding half a cell or
	## more; the spread that top less the lowest among the columns whose
	## floor lies under it; liquid in a column whose floor is at or above
	## the top is beads. A 6x5 walled state, open x 1 to 4 by y 1 to 3, and
	## (4, 2) and (4, 3) walled, so columns 1 to 3 stand on floor y 3, at
	## (5 - 1 - 3) * ONE = ONE, and column 4 on y 1, at 3 * ONE = 3_145_728.
	## Column 1: two halves in (1, 3) and a half in (1, 2), 1_572_864, so it
	## reaches 2_621_440; column 2: 1_000_000 in (2, 3), 2_048_576; column
	## 3: 100_000 in (3, 3), 1_148_576 (under half a cell: no top, but under
	## the top: in the low); column 4: 50_000 in (4, 1). The top is
	## 2_621_440; column 4's floor is above it, so its 50_000 is beads; the
	## lowest under it is column 3's: spread 2_621_440 - 1_148_576 =
	## 1_472_864. The top row, the highest row holding half a cell or more
	## in all, is 2 (row 1 holds 50_000, row 2 524_288), and the largest
	## particle of the rows to it 524_288. Break: the top over every wet
	## column (column 4's 3_195_728 the top, beads 0), the floor as the
	## grid's bottom (column 4 at ONE + 50_000 is the low: spread 1_522_864,
	## beads 0), columns under half a cell left out of the low (column 2 the
	## low: spread 572_864).
	var s := L.state(6, 5)
	s.obstacle[2 * 6 + 4] = 1
	s.obstacle[3 * 6 + 4] = 1
	L.lay(s, 3 * 6 + 1, H.WATER, LIQUID, [ONE / 2, ONE / 2])
	L.lay(s, 2 * 6 + 1, H.WATER, LIQUID, [ONE / 2])
	L.lay(s, 3 * 6 + 2, H.WATER, LIQUID, [1_000_000])
	L.lay(s, 3 * 6 + 3, H.WATER, LIQUID, [100_000])
	L.lay(s, 1 * 6 + 4, H.WATER, LIQUID, [50_000])
	var m := SettlingMeasure.measure_state(s)
	var got: Array = [m["spread_q"], m["beads_q"], m["top_row"], m["top_largest_q"]]
	var expected: Array = [1_472_864, 50_000, 2, 524_288]
	return H.result("measure_spread_and_beads", got == expected, "expected [spread, beads, top row, the top rows' largest] %s; got %s" % [str(expected), str(got)])


static func _column(upper: Array, lower: Array) -> LiquidState:
	## A 3x4 walled state, one open column x = 1, rows 1 and 2 (cells 4
	## and 7): each entry [substance, kind, amount] laid in the upper cell
	## or the lower one.
	var s := L.state(3, 4)
	for p: Array in upper:
		L.lay(s, 4, p[0], p[1], [p[2]])
	for p: Array in lower:
		L.lay(s, 7, p[0], p[1], [p[2]])
	return s


static func _test_measure_unsorted_amount() -> Dictionary:
	## The unsorted amount of a column (design 10.2): over its particles,
	## the lesser of the particle's amount and the lighter liquid in the
	## rows strictly below it, summed; the worst column kept, and the
	## columns holding any counted. "Liquid" is read as the kinds that are
	## not gas (liquid and sediment, the solver's fill_liquid), on both
	## sides. One column of a 3x4 state (_column). (a) 131_072 of mercury
	## over 262_144 of water: the mercury's lesser is 131_072, the water has
	## nothing lighter under it: 131_072 in 1 column. (b) The same sorted,
	## water over mercury: 0 in 0. (c) The mercury over 100_000 of water and
	## 50_000 of steam as gas: 100_000 (the steam is no liquid). (d)
	## Mercury and water of 131_072 each in one cell: 0 (not strictly
	## below). Break: the sum for the lesser ((a) 393_216), the heavier below
	## counted ((b) 131_072), gas counted ((c) 131_072), at or below for
	## strictly below ((d) 131_072).
	var mercury := [H.MERCURY, LIQUID, 131_072]
	var cases: Array = [
		_column([mercury], [[H.WATER, LIQUID, 262_144]]),
		_column([[H.WATER, LIQUID, 262_144]], [mercury]),
		_column([mercury], [[H.WATER, LIQUID, 100_000], [H.STEAM, GAS, 50_000]]),
		_column([mercury, [H.WATER, LIQUID, 131_072]], []),
	]
	var got: Array = []
	for s: LiquidState in cases:
		var m := SettlingMeasure.measure_state(s)
		got.append([m["unsorted_q"], m["unsorted_columns"]])
	var expected: Array = [[131_072, 1], [0, 0], [100_000, 1], [0, 0]]
	return H.result("measure_unsorted_amount", got == expected, "expected [unsorted amount, columns] for (a) to (d) %s; got %s" % [str(expected), str(got)])


static func _grid(cells: Dictionary) -> LiquidState:
	## A 5x6 walled state (cells y * 5 + x, open x 1 to 3 of rows 1 to
	## 4) with, for each cell of `cells`, its entries [substance, kind,
	## amount] laid.
	var s := L.state(5, 6)
	for cell: int in cells:
		for p: Array in cells[cell]:
			L.lay(s, cell, p[0], p[1], [p[2]])
	return s


static func _test_measure_interface_row() -> Dictionary:
	## Design 10.1's interface of scenario 2 as SettlingMeasure reads it:
	## the least row r with no cell above it holding a 64th of a cell,
	## 16_384, or more of the densest substance (not gas) and no cell
	## below it a 64th or more of the lighter ones; -1 for none; -2 where
	## there is no second density. A 5x6 state (_grid), M a cell of
	## mercury, W of water:
	##   (a) W in (1, 2) and (2, 2), M in (1, 3) and (2, 3): the lowest
	##       water row is 2 and the highest mercury row 3: row 2 (no
	##       water below it, no mercury above it; row 3 is one too, the
	##       least is taken);
	##   (b) (a) with 16_383 of mercury in (3, 2) and 16_383 of water in
	##       (3, 3), each a quantum under the 64th: row 2 still;
	##   (c) (a) with 16_384 of mercury in (3, 1): the mercury's highest
	##       row is 1, above the water's lowest, 2: -1;
	##   (d) (a) with 16_384 of water in (3, 4), under every mercury
	##       cell: the water's lowest row is 4, the mercury's highest 3:
	##       -1;
	##   (e) a bead beside a pocket, the state the settle stage can
	##       rest in: W in (1, 2), M in (1, 3) and (2, 3), with 20_000 of
	##       mercury in (2, 2) (a bead in the water's row) and 20_000 of
	##       water in (3, 3) (a pocket in the mercury's row): the water's
	##       lowest row is 3 and the mercury's highest 2: -1, though
	##       every column is sorted (the unsorted amount reads 0);
	##   (f) water alone: -2; (g) mercury under steam as gas alone: -2
	##       (gas is no liquid);
	##   (h) mercury over water, M in (1, 2) and W in (1, 3): -1.
	## Break: compare with > for >= ((b)'s edge: (c) and (d) read 2),
	## read the whole column for a cell ((e) reads a row), count gas
	## ((g) reads a row), or take the amounts' rows without the 64th
	## ((b) reads -1).
	var m := [H.MERCURY, LIQUID, ONE]
	var w := [H.WATER, LIQUID, ONE]
	var base := {11: [w], 12: [w], 16: [m], 17: [m]}
	var with_slack := base.duplicate()
	with_slack[13] = [[H.MERCURY, LIQUID, 16_383]]
	with_slack[18] = [[H.WATER, LIQUID, 16_383]]
	var mercury_above := base.duplicate()
	mercury_above[8] = [[H.MERCURY, LIQUID, 16_384]]
	var water_below := base.duplicate()
	water_below[23] = [[H.WATER, LIQUID, 16_384]]
	var bead := {11: [w], 16: [m], 17: [m], 12: [[H.MERCURY, LIQUID, 20_000]], 18: [[H.WATER, LIQUID, 20_000]]}
	var cases: Array = [
		_grid(base), _grid(with_slack), _grid(mercury_above), _grid(water_below), _grid(bead),
		_grid({11: [w]}), _grid({11: [[H.STEAM, GAS, ONE]], 16: [m]}), _grid({11: [m], 16: [w]}),
	]
	var got: Array[int] = []
	for s: LiquidState in cases:
		got.append(SettlingMeasure.interface_row(s))
	var bead_unsorted: int = SettlingMeasure.measure_state(cases[4])["unsorted_q"]
	var expected: Array[int] = [2, 2, -1, -1, -1, -2, -2, -1]
	var ok := got == expected and bead_unsorted == 0
	return H.result("measure_interface_row", ok, "expected the interface's row for (a) to (h) %s and the bead's unsorted amount 0; got %s and %d" % [
		str(expected), str(got), bead_unsorted])


static func _test_measure_boundary_readings() -> Dictionary:
	## The size rule's readings across a boundary (the settling plan's
	## Task 14): live_by_cell counts the live particles of each cell (a
	## dead one, amount 0, is none); largest_drop names the cell whose
	## count fell the most between two such readings, the lowest cell on
	## a tie; momentum is [the sum of amount * vel_x, of amount * vel_y]
	## over the particles. A 5x6 state: cell 11 holds three waters of
	## 100_000, 10_000 and 0 (dead), cell 12 two of 5000 each, cell 16
	## one of 131_072: the counts read 2, 2 and 1 there and 0 elsewhere.
	## With the particles of cell 11 at velocities (10, -20) and (-3, 7)
	## and the first of cell 12 at (100, 0): the momentum is 100_000 * 10
	## + 10_000 * -3 + 5000 * 100 = 1_470_000 by x and 100_000 * -20 +
	## 10_000 * 7 = -1_930_000 by y. Against a later reading in which
	## cell 11 holds one particle, cell 12 none and cell 16 two: the
	## falls are 1 in cell 11 and 2 in cell 12, so [2, 12, 2, 0]; two
	## equal readings give [0, -1, 0, 0]; and a fall of 1 in both cells
	## 11 and 12 names the lower, [1, 11, 2, 1]. Break: count the dead
	## particle (cell 11 reads 3), take the largest count for the largest
	## fall ([.., 16, ..]), take a rise for a fall, or leave the amount
	## out of the momentum (107 and -13).
	var s := _grid({11: [[H.WATER, LIQUID, 100_000], [H.WATER, LIQUID, 10_000], [H.WATER, LIQUID, 0]],
		12: [[H.WATER, LIQUID, 5000], [H.WATER, LIQUID, 5000]], 16: [[H.WATER, LIQUID, 131_072]]})
	var places: Array[int] = []
	for i in range(s.live):
		places.append(s.cell_of_particle(i))
	var velocities := {0: [10, -20], 1: [-3, 7], 3: [100, 0]}
	for i: int in velocities:
		s.set_particle(i, LiquidConstants.W_VEL_X, velocities[i][0])
		s.set_particle(i, LiquidConstants.W_VEL_Y, velocities[i][1])
	var before := SettlingMeasure.live_by_cell(s)
	var later := before.duplicate()
	later[11] = 1
	later[12] = 0
	later[16] = 2
	var tie := before.duplicate()
	tie[11] = 1
	tie[12] = 1
	var counts: Array[int] = [before[11], before[12], before[16], L.sum_of(before)]
	var got: Array = [places, counts, SettlingMeasure.momentum(s), SettlingMeasure.largest_drop(before, later),
		SettlingMeasure.largest_drop(before, before), SettlingMeasure.largest_drop(before, tie)]
	var expected: Array = [[11, 11, 11, 12, 12, 16], [2, 2, 1, 5], [1_470_000, -1_930_000], [2, 12, 2, 0], [0, -1, 0, 0], [1, 11, 2, 1]]
	return H.result("measure_boundary_readings", got == expected, "expected [the particles' cells, the counts of cells 11, 12 and 16 and in all, the momentum, the largest drop to the later reading, to itself, on a tie] %s; got %s" % [
		str(expected), str(got)])


static func _test_measure_sizes() -> Dictionary:
	## sizes (design 10.2) and the motion counts: the live count, the dead
	## (amount 0, still holding a slot before the boundary's compaction:
	## Task 7's review), the least and largest live amount, the count under
	## SIZE_MIN_Q (16_384) and above SIZE_MAX_Q (262_144), the moving (a
	## live particle faster than REST_SPEED_Q = 655 on an axis, the
	## spike's count) and the live gas. A 4x3 walled state: in (1, 1)
	## water of 16_383 at vx 655, 16_384 at vy -656, 262_144 and a dead
	## one; in (2, 1) water of 262_145 and steam gas of 5000. live 5, dead
	## 1, least 5000, largest 262_145, under 2 (16_383, 5000), above 1,
	## moving 1 (vy -656; 655 is not over the rest speed), gas 1. Break: a
	## dead particle counted live (live 6, least 0), >= for the rest speed
	## (moving 2), the size bounds inclusive (under 3, above 2).
	var s := L.state(4, 3)
	var y := POS + POS / 2
	L.add(s, POS + POS / 8, y, 655, 0, H.WATER, LIQUID, 16_383, 0)
	L.add(s, POS + 3 * POS / 8, y, 0, -656, H.WATER, LIQUID, 16_384, 0)
	L.add(s, POS + 5 * POS / 8, y, 0, 0, H.WATER, LIQUID, 262_144, 0)
	L.add(s, POS + 7 * POS / 8, y, 0, 0, H.WATER, LIQUID, 0, 0)
	L.add(s, 2 * POS + POS / 4, y, 0, 0, H.WATER, LIQUID, 262_145, 0)
	L.add(s, 2 * POS + 3 * POS / 4, y, 0, 0, H.STEAM, GAS, 5000, 0)
	var m := SettlingMeasure.measure_state(s)
	var got: Array = [m["live"], m["dead"], m["least_q"], m["largest_q"], m["under_min"], m["above_max"], m["moving"], m["gas"]]
	var expected: Array = [5, 1, 5000, 262_145, 2, 1, 1, 1]
	return H.result("measure_sizes", got == expected, "expected [live, dead, least, largest, under min, above max, moving, gas] %s; got %s" % [str(expected), str(got)])


static func _test_measure_velocity_nonzero() -> Dictionary:
	## The velocity count of design 10.1's rest clause ("every particle
	## velocity is 0", ruling R198e (1)): "nonzero", the live particles
	## whose velocity is not (0, 0), beside "moving" (over REST_SPEED_Q on
	## an axis). A 4x3 walled state, in (1, 1): water of 131_072 at (1, 0),
	## at (0, -655), at (0, 0), and a dead particle (amount 0) at (900, 0);
	## in (2, 1): water at (-656, 0). nonzero 3 (the dead one is no
	## particle), moving 1 (-656 alone is over 655). Break: the dead one
	## counted (4), one axis read alone (vy's -655 lost: 2), the rest
	## speed for 0 (1).
	var s := L.state(4, 3)
	var y := POS + POS / 2
	L.add(s, POS + POS / 8, y, 1, 0, H.WATER, LIQUID, EIGHTH, 0)
	L.add(s, POS + 3 * POS / 8, y, 0, -655, H.WATER, LIQUID, EIGHTH, 0)
	L.add(s, POS + 5 * POS / 8, y, 0, 0, H.WATER, LIQUID, EIGHTH, 0)
	L.add(s, POS + 7 * POS / 8, y, 900, 0, H.WATER, LIQUID, 0, 0)
	L.add(s, 2 * POS + POS / 2, y, -656, 0, H.WATER, LIQUID, EIGHTH, 0)
	var m := SettlingMeasure.measure_state(s)
	var got: Array = [m["nonzero"], m["moving"]]
	return H.result("measure_velocity_nonzero", got == [3, 1], "expected [nonzero, moving] [3, 1]; got %s" % str(got))


static func _test_measure_top_leaves_gas_out() -> Dictionary:
	## top_row and top_largest_q read the kinds that are not gas, as the
	## surface does (ruling R198e (2)). A 4x5 walled state: in (1, 1) a gas
	## particle of steam of 600_000 (over half a cell); in (1, 3) water of
	## 524_288 (half a cell); in (2, 3) water of 300_000. The highest row
	## holding half a cell of liquid is 3, and the largest liquid particle
	## of rows 0 to 3 is 524_288. Break: gas counted (top row 1, the top
	## rows' largest 600_000).
	var s := L.state(4, 5)
	L.lay(s, 5, H.STEAM, GAS, [600_000])
	L.lay(s, 13, H.WATER, LIQUID, [ONE / 2])
	L.lay(s, 14, H.WATER, LIQUID, [300_000])
	var m := SettlingMeasure.measure_state(s)
	var got: Array = [m["top_row"], m["top_largest_q"]]
	return H.result("measure_top_leaves_gas_out", got == [3, 524_288], "expected [top row, the top rows' largest] [3, 524_288]; got %s" % str(got))


static func _departure_state(with_gas: bool) -> LiquidState:
	## A 5x5 walled state, open x 1 to 3 by y 1 to 3, with (3, 2) and (3, 3)
	## walled: columns 1 and 2 stand on floor y 3, at (5 - 1 - 3) * ONE =
	## ONE, column 3 on y 1, at 3 * ONE = 3_145_728, a ledge. Columns 1 and
	## 2 each hold five halves of water (two in y 3, two in y 2, one in y
	## 1): 2.5 cells, reaching ONE + 2_621_440 = 3_670_016. Column 3 is dry.
	## With with_gas, 200_000 of steam as gas in (2, 1).
	var s := L.state(5, 5)
	s.obstacle[2 * 5 + 3] = 1
	s.obstacle[3 * 5 + 3] = 1
	for x in [1, 2]:
		L.lay(s, 3 * 5 + x, H.WATER, LIQUID, [ONE / 2, ONE / 2])
		L.lay(s, 2 * 5 + x, H.WATER, LIQUID, [ONE / 2, ONE / 2])
		L.lay(s, 1 * 5 + x, H.WATER, LIQUID, [ONE / 2])
	if with_gas:
		L.lay(s, 1 * 5 + 2, H.STEAM, GAS, [200_000])
	return s


static func _test_measure_departures_from_the_spike() -> Dictionary:
	## Two of the three places where the measure takes design 10.2's words
	## over the spike's spike_measure.gd (the header; the third, short's
	## slack, is pinned in measure_hole_and_short), and the pool's columns
	## K2 and the flat clause read. _departure_state: the top is 3_670_016
	## (columns 1 and 2); column 3's floor, 3_145_728, lies under it, so it
	## is a pool column, dry at its floor: spread 3_670_016 - 3_145_728 =
	## 524_288. The spike left out of the low the columns whose floor lies
	## within the top rows' largest particle (524_288) of the top: column 3
	## (3_145_728 is not under 3_670_016 - 524_288), spread 0. The same
	## state with 200_000 of steam in (2, 1): the steam is no liquid, the
	## spread stays 524_288 (the spike's 724_288). pool_columns 3 (every
	## column's floor under the top) and top_reached 2 (the top row, 1,
	## holds liquid in columns 1 and 2, not in 3), in both. Break: the
	## spike's margin (spread 0), gas in the surface (724_288), a dry pool
	## column read as reached (3).
	var got: Array = []
	for with_gas in [false, true]:
		var m := SettlingMeasure.measure_state(_departure_state(with_gas))
		got.append([m["spread_q"], m["pool_columns"], m["top_reached"]])
	var want: Array = [[524_288, 3, 2], [524_288, 3, 2]]
	return H.result("measure_departures_from_the_spike", got == want, "expected [spread, pool columns, reached] %s; got %s" % [str(want), str(got)])


static func _bools(text: String) -> Array[bool]:
	## A series of ticks asleep from a string of T and F.
	var out: Array[bool] = []
	for c in text:
		out.append(c == "T")
	return out


static func _test_measure_rest_tick_and_sorted_from() -> Dictionary:
	## The two readers of a run's series (design 10.2). At rest: the first
	## tick from which every tick is asleep, held `hold` ticks more (that
	## tick and hold after it, as the spikes stopped a run at tick - from
	## >= 20); -1 when none. FTTF and 21 T: 4 (ticks 4 to 24); FTTF and 20
	## T: -1 (ticks 4 to 23 hold 19 more); FTTFTT with hold 1: 1 (ticks 1
	## and 2). Sorted from: the first tick from which the worst column's
	## unsorted amount is at most FRAC_ONE / 64 = 16_384 to the series' end;
	## -1 when the last is over, or for no series. [200_000, 16_384,
	## 16_385, 16_384, 0]: 3; [16_384, 16_385]: -1; [0, 0]: 0; []: -1.
	## Break: hold entries for hold + 1 (the second 4), the first asleep tick
	## for the held run (the first 1), < for <= (the first series 4), the
	## first tick at the bound in place of to the end (1).
	var got: Array = [
		SettlingMeasure.rest_tick(_bools("FTTF" + "T".repeat(21))),
		SettlingMeasure.rest_tick(_bools("FTTF" + "T".repeat(20))),
		SettlingMeasure.rest_tick(_bools("FTTFTT"), 1),
		SettlingMeasure.sorted_from(PackedInt64Array([200_000, 16_384, 16_385, 16_384, 0])),
		SettlingMeasure.sorted_from(PackedInt64Array([16_384, 16_385])),
		SettlingMeasure.sorted_from(PackedInt64Array([0, 0])),
		SettlingMeasure.sorted_from(PackedInt64Array()),
	]
	var expected: Array = [4, -1, 1, 3, -1, 0, -1]
	return H.result("measure_rest_tick_and_sorted_from", got == expected, "expected %s; got %s" % [str(expected), str(got)])


static func _built(scene: String) -> String:
	## Builds the scene by its form without running a tick, and returns ""
	## or what is wrong. A CellTick has a twin attached; a bare twin is set
	## up; a sliver state is exactly full in every open cell (R185's row);
	## the trap's middle cell holds more than a cell of gas and no liquid,
	## beside open cells (R193); an eruption row is a run and is not built
	## here (EruptionScene.row; its probe runs it).
	match SettlingScenes.form(scene):
		SettlingScenes.FORM_TICK:
			var t := SettlingScenes.build(scene)
			if t == null or not (t.solver is LiquidTwinSolver):
				return "no CellTick with a twin"
		SettlingScenes.FORM_TWIN:
			var solver := SettlingScenes.build_twin(scene)
			if solver == null or solver.unusable() != "":
				return "no twin"
			if scene == "trap":
				return _trap_wrong(solver.state)
		SettlingScenes.FORM_STATE:
			var s := SettlingScenes.build_sliver(scene)
			if s == null:
				return "no state"
			var fills := PackedInt64Array()
			fills.resize(s.cell_count)
			for i in range(s.live):
				fills[s.cell_of_particle(i)] += s.particle(i, LiquidConstants.W_AMOUNT)
			for c in range(s.cell_count):
				if s.obstacle[c] == 0 and fills[c] != ONE:
					return "cell %d holds %d" % [c, fills[c]]
		SettlingScenes.FORM_ROW:
			pass
		_:
			return "no form"
	return ""


static func _pool(stepped: bool) -> LiquidTwinSolver:
	## A bare twin, an 8x6 wall ring (interior 6 by 4), the registry's
	## water laid full and at rest in its two bottom rows (3 and 4, x 1 to
	## 6: SettlingScenes' eighths, eight a cell); with stepped, four eighths
	## more on (1, 2), a step that must flow.
	var props := SettlingScenes._registry()
	var water := props.id_of("Water")
	var solver := SettlingScenes._twin(8, 6, props, SettlingScenes._ring(8, 6))
	for y in [3, 4]:
		for x in range(1, 7):
			SettlingScenes._lay_eighths(solver, props, x, y, water, LIQUID, 8)
	if stepped:
		SettlingScenes._lay_eighths(solver, props, 1, 2, water, LIQUID, 4)
	return solver


static func _to_rest(solver: LiquidTwinSolver) -> bool:
	## Runs ticks of SUBSTEPS_PER_TICK substeps until one is skipped whole
	## (the twin asleep), at most POOL_REST_TICKS; whether it slept.
	for tick in range(POOL_REST_TICKS):
		var skipped := solver.substeps_skipped()
		solver.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		if solver.substeps_skipped() - skipped == LiquidConstants.SUBSTEPS_PER_TICK:
			return true
	return false


static func _view(solver: LiquidTwinSolver) -> Array:
	## What the solver exposes of itself: its state hash, its substeps run
	## and skipped, its readbacks run, its skip switch, its live count, and
	## its state's verdict words and flag.
	var s := solver.state
	return [solver.state_hash(), solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run(), solver.skip_enabled,
		solver.live_count(), s.flag, s.changed[0], s.changed[1]]


static func _test_fixed_point_on_a_copy() -> Dictionary:
	## Design 10.2's fixed point, checked on a copy (ruling R197): a pool
	## at rest reads true, a pool with a step of four eighths reads false,
	## and in both the twin asked about is afterwards what it was. Two
	## twins are built alike, `asked` and `beside`, each brought to the
	## same point (the rested pool run to its first tick skipped whole; the
	## stepped pool fresh) and read back once; only `asked` is asked. Then
	## `asked`'s view (_view: hash, substeps run and skipped, readbacks run,
	## skip switch, live, verdict words and flag) is what it was before;
	## at rest its readback is the one it held (the same object, no
	## readback run: the held readback kept, no substep run since, asleep
	## and not woken); and a tick more on both leaves `asked` and `beside`
	## with equal views (at rest, both skip its 12 substeps: the wake flag
	## kept). Break: the check run on the twin itself (its substeps run
	## rise by 24, its readback is dropped, a stepped pool is left 24
	## substeps on), a copy that drops the obstacles (the rested pool falls
	## through its ring and reads false), the skip left off.
	var got := []
	var wrong := PackedStringArray()
	for stepped in [false, true]:
		var asked := _pool(stepped)
		var beside := _pool(stepped)
		if not stepped and not (_to_rest(asked) and _to_rest(beside)):
			wrong.append("the pool did not rest in %d ticks" % POOL_REST_TICKS)
			continue
		var held := asked.readback()
		beside.readback()
		var before := _view(asked)
		got.append(SettlingMeasure.fixed_point_of(asked))
		if _view(asked) != before:
			wrong.append("stepped %s: the view moved %s -> %s" % [str(stepped), str(before), str(_view(asked))])
		var again := asked.readback()
		beside.readback()
		if not stepped and not is_same(again, held):
			wrong.append("the held readback was dropped")
		asked.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		beside.run_substeps(0, LiquidConstants.SUBSTEPS_PER_TICK)
		if _view(asked) != _view(beside):
			wrong.append("stepped %s: a tick on, %s against %s" % [str(stepped), str(_view(asked)), str(_view(beside))])
	var ok := got == [true, false] and wrong.is_empty()
	return H.result("fixed_point_on_a_copy", ok, "expected [true, false] and each twin as it was; got %s, %s" % [str(got), str(wrong)])


static func _test_fixed_point_spigot_on() -> Dictionary:
	## fixed_point_of's early return: a twin whose spigot is on is no rest
	## (the skip rule never sleeps with it on) and reads false unrun. The
	## rested pool of _pool brought to sleep, its state's spigot then set
	## on: false, and its substeps run, skipped and hash as before (no copy
	## was run: a copy run would read true, the spigot's stage aside, or
	## move the counts were the twin itself run). Break: the early return
	## left out (true, as the pool is at rest), the check run on the twin
	## (its substeps run rise).
	var solver := _pool(false)
	if not _to_rest(solver):
		return H.result("fixed_point_spigot_on", false, "the pool did not rest in %d ticks" % POOL_REST_TICKS)
	solver.state.spigot["on"] = true
	var before := [solver.substeps_run(), solver.substeps_skipped(), solver.state_hash()]
	var got := SettlingMeasure.fixed_point_of(solver)
	var after := [solver.substeps_run(), solver.substeps_skipped(), solver.state_hash()]
	return H.result("fixed_point_spigot_on", got == false and after == before, "expected false and %s unmoved; got %s and %s" % [str(before), str(got), str(after)])


static func _second_pour(scene: String, skipped_by_tick: Dictionary, last: int) -> Array:
	## SettlingScenes.step on the two-liquid pour `scene`, called at ticks
	## 0 to `last` with the run's "skipped" set before each call so the
	## tick's twelve substeps read as skipped where skipped_by_tick says so
	## (the twin's count stays 0, so a value of -12 reads 12 skipped and 0
	## none). Returns [second_start, second_stop, the last two events
	## queued as [tick, substance, on]], -1 for a key not set.
	var t := SettlingScenes.build(scene)
	var run := {}
	for tick in range(last + 1):
		if tick > 0:
			run["skipped"] = -LiquidConstants.SUBSTEPS_PER_TICK if skipped_by_tick.get(tick, false) else 0
		SettlingScenes.step(t, scene, tick, run)
	var queued := []
	for e: Dictionary in t.pending.slice(t.pending.size() - 2):
		queued.append([int(e["tick"]), int(e["substance"]), bool(e["on"])])
	return [int(run.get("second_start", -1)), int(run.get("second_stop", -1)), queued]


static func _test_step_second_pour() -> Dictionary:
	## step's two branches (SettlingScenes' header; ruling R193): the
	## second pour of a two-liquid pour is queued once the first has
	## stopped and slept POURS2_ASLEEP (3) ticks in a row, or at the first
	## stop + POURS2_REST_CAP (150). pour2:wm pours mercury for 60 ticks
	## and then water for 60. (a) Ticks 61 to 64 read asleep: the call at
	## tick 61 does not count (61 - 1 = 60 is the stop, not after it), 62,
	## 63 and 64 do, so the call at 64 queues water on at 64 and off at
	## 124: [64, 124]. (b) Ticks 62 and 63 asleep and 64 not: the count
	## restarts, nothing is queued (the last two events are still the
	## mercury's, on at 0 and off at 60). (c) Never asleep: nothing to 209, water on at 210 = 60 + 150 and
	## off at 270. The queued events are the scene's water (the registry's
	## id) on, then off. Break: the stop's tick counted as asleep (queued
	## at 63 in (a)), the count not reset (b), the cap off by one (209 or
	## 211), the second liquid's ticks taken from the first's.
	var t := SettlingScenes.build("pour2:wm")
	var water := t.props.id_of("Water")
	var asleep_61_64 := {61: true, 62: true, 63: true, 64: true}
	var got := [
		_second_pour("pour2:wm", asleep_61_64, 64),
		_second_pour("pour2:wm", {62: true, 63: true}, 64),
		_second_pour("pour2:wm", {}, 209)[0],
		_second_pour("pour2:wm", {}, 210),
	]
	var want := [[64, 124, [[64, water, true], [124, water, false]]], [-1, -1, [[0, SettlingScenes._registry().id_of("Mercury"), true],
		[60, SettlingScenes._registry().id_of("Mercury"), false]]], -1, [210, 270, [[210, water, true], [270, water, false]]]]
	return H.result("step_second_pour", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _trap_wrong(s: LiquidState) -> String:
	## "" when the trap (SettlingScenes' header; ruling R196) is laid as
	## C11's gate: the corridor, row 1's cells x 1 to 7, open under the
	## ring's top wall; its trap cell (SettlingScenes.TRAP_CELL) holding
	## more than a cell of gas; no liquid or sediment in the corridor; and
	## no corridor cell one stage 15 would convert a gas particle in, read
	## from the stage on the fields as a substep forms them
	## (LiquidTestHelpers.settle_fields on a copy, then LiqSurface's own
	## test: fill_liquid at LIQ_MIN_Q or more, or _covered, which under an
	## obstacle is fill_all at FLUID_FILL_Q or more).
	var f := SettlingMeasure._copy(s)
	L.settle_fields(f)
	var gas := 0
	var other := 0
	for i in range(f.live):
		var c := f.cell_of_particle(i)
		if f.particle(i, LiquidConstants.W_AMOUNT) == 0 or c / f.width != 1:
			continue
		if f.particle(i, LiquidConstants.W_KIND) != GAS:
			other += f.particle(i, LiquidConstants.W_AMOUNT)
		elif c == SettlingScenes.TRAP_CELL:
			gas += f.particle(i, LiquidConstants.W_AMOUNT)
	var why := PackedStringArray()
	if gas <= ONE:
		why.append("trap cell's gas %d" % gas)
	if other != 0:
		why.append("liquid or sediment %d in the corridor" % other)
	for x in range(1, SettlingScenes.TRAP_WIDTH - 1):
		var c := f.width + x
		if f.obstacle[c] != 0 or f.obstacle[c - f.width] != 1:
			why.append("cell %d not open under the plate" % c)
		elif f.fill_liquid[c] < CellWorld.LIQ_MIN_Q and not LiqSurface._covered(f, c):
			why.append("cell %d converts (fill_all %d)" % [c, f.fill_all[c]])
	return ", ".join(why)


static func _test_trap_keeps_its_corridor() -> Dictionary:
	## The trap as built (ruling R196): a 9x3 ring, the corridor row 1's x
	## 1 to 7 under the ring's top wall (the plate); in its middle cell (4,
	## 1), cell 13, LiqSpawn's two particles of 786_432 (R79: 1.5 cells =
	## 1_572_864 > FRAC_ONE as ceil(1.5) = 2 particles); in each of the six
	## other cells one gas particle of air of FLUID_FILL_Q = 524_288. So
	## every corridor cell holds fill_all >= 524_288 under an obstacle,
	## which stage 15 keeps (_covered), and the corridor holds 1_572_864 +
	## 6 * 524_288 = 4_718_592 = 4.5 cells of gas in 7, no liquid.
	## Break: the corridor laid without its gas (R193's first lay: every
	## cell beside the trap one stage 15 converts), a cell's gas under
	## FLUID_FILL_Q, the trap cell at a cell or less, liquid laid in the
	## corridor.
	var why := _trap_wrong(SettlingScenes.build_twin("trap").state)
	return H.result("trap_keeps_its_corridor", why == "", "expected the corridor under the plate, the trap cell over a cell of gas, no liquid, no cell stage 15 converts; got: %s" % why)


static func _test_scenes_sets_are_whole() -> Dictionary:
	## The sets of design 10.2 and 12 (and rulings R185, R193 to R195) hold
	## their scenes, each name once, and every name builds by its form
	## without a tick run (ruling R176). The counts, by hand: pours 2
	## (mercury, water); pours2 2 (water on mercury, mercury into water);
	## family 58 (11 fills, 16b's 11: a1, a3:0 to a3:5, a5, a6, a7, a8, and
	## gen over 2 depths, 3 amounts, 3 nozzles, 2 rates: 36); outside 8;
	## heap 4 liquids; slack 1; sink 9 (scene 1 and the well's eight);
	## game 6 (fill, fill_10, laid_scaled, poured, calm, level); motion 2;
	## eruption 2 rows; trap 1; order 4; width 4 widths by 4 liquids, the 4
	## boxes at half a cell in water (amendment 1, C16) and the vessel, 21;
	## deep 2; odd 4; flips 4; sliver 3 widths by 4 slivers, 12; rows 19
	## (amendment 1, C20: eight rows of mixed leaders, five films, four
	## drops, two records); pockets 40 (ruling R152's fixtures, the
	## settling plan's Task 15: 2 depths by 2 pocket counts by 6 layings
	## laid cold, 24, and by 4 layings made at rest, 16).
	## The test's time is in its message (R176: over 10 s, the build check
	## moves to the probe). Break: a scene left out of its set or named
	## twice, a builder that runs a tick or returns null, the trap laid as
	## it must not be (_trap_wrong; its own test names the breaks).
	var began := Time.get_ticks_msec()
	var counts := {}
	var wrong := PackedStringArray()
	for set_name: String in SettlingScenes.SETS:
		var names := SettlingScenes.names(set_name)
		counts[set_name] = names.size()
		var seen := {}
		for scene in names:
			if seen.has(scene):
				wrong.append("%s twice in %s" % [scene, set_name])
			seen[scene] = true
			var why := _built(scene)
			if why != "":
				wrong.append("%s: %s" % [scene, why])
	var ms := Time.get_ticks_msec() - began
	var ok := counts == SET_COUNTS and wrong.is_empty()
	return H.result("scenes_sets_are_whole", ok, "expected the counts %s and every scene built; got %s, wrong %s (built in %d ms)" % [
		str(SET_COUNTS), str(counts), str(wrong), ms])


static func _cell_amounts(s: LiquidState, substance: int) -> PackedInt64Array:
	## Each cell's live amount of the substance (every substance for -1).
	var out := PackedInt64Array()
	out.resize(s.cell_count)
	for i in range(s.live):
		if substance < 0 or s.particle(i, LiquidConstants.W_SUBSTANCE) == substance:
			out[s.cell_of_particle(i)] += s.particle(i, LiquidConstants.W_AMOUNT)
	return out


static func _test_scenes_rows_are_laid_as_named() -> Dictionary:
	## The set `rows` (amendment 1, 8.7, C20; the plan amendment's Task A2
	## table), laid as the diagnosis's mix_trace.gd and film_trace.gd lay
	## them: a 16-wide interior in a wall ring (18 wide), seven interior
	## rows (1 to 7) for a mix or a drop and six (1 to 6) for a film, a
	## FORM_TWIN of 150 ticks from a stop at 0. The nineteen names in the
	## table's order (ROWS_NAMES). The interface row, the highest row laid
	## with any of the lower substance (ROWS_INTERFACE): a mix's mixed row,
	## 7 less its base rows, 7 - 2 = 5, and 7 - 0 = 7 on the floor
	## (rows:mix:3:5:floor); a film's pool top, the upper of its two full
	## rows 6 and 5: 5; a drop's own row, 7 less its base: 7 on the floor
	## (drop:floor, drop:eighth), 5 on a layer (drop:layer, drop:oil); the
	## records 5. The lower substance (ROWS_LOWER): mercury but iron
	## filings, acid and water. Facts laid: rows:mix:3:5:half's row 5 holds
	## 3 eighths of mercury in each of columns 1 to 8 and 5 in 9 to 16, 8 *
	## 3 + 8 * 5 = 64 eighths = 8 cells = 8_388_608 q, and each of its 16
	## cells exactly a cell (the rest water); rows:mix:3:5:floor's
	## interface row 7 is the last interior row (row 8 the ring's wall);
	## rows:drop:floor holds one mercury particle, of 262_144 q (a quarter
	## of a cell); rows:film:0:4 holds no water in columns 1 to 8 and 4
	## eighths, 524_288 q, in each of 9 to 16. Break: a scene left out or
	## out of order, the interface row of the floor or the drops read as
	## the mix's, the drop laid as eighths, the film's halves swapped, a
	## cell of the mixed row over or under a cell.
	var wrong := PackedStringArray()
	var names := SettlingScenes.names("rows")
	if names != PackedStringArray(ROWS_NAMES):
		wrong.append("names %s" % str(names))
	var props := SettlingScenes._registry()
	for k in range(ROWS_NAMES.size()):
		var scene := ROWS_NAMES[k]
		if not names.has(scene):
			continue
		var got := [SettlingScenes.form(scene), SettlingScenes.ticks(scene), SettlingScenes.stop_tick(scene), SettlingScenes.rows_interface_row(scene),
			SettlingScenes.rows_lower(scene)]
		var want := [SettlingScenes.FORM_TWIN, 150, 0, ROWS_INTERFACE[k], props.id_of(ROWS_LOWER[k])]
		if got != want:
			wrong.append("%s: [form, ticks, stop, interface row, lower] %s, expected %s" % [scene, str(got), str(want)])
	var mercury := props.id_of("Mercury")
	var water := props.id_of("Water")
	if names.has("rows:mix:3:5:half"):
		var s := SettlingScenes.build_twin("rows:mix:3:5:half").state
		var lower := _cell_amounts(s, mercury)
		var every := _cell_amounts(s, -1)
		var in_row := 0
		for x in range(1, 17):
			in_row += lower[5 * s.width + x]
			if every[5 * s.width + x] != ONE:
				wrong.append("mix:3:5:half cell (%d, 5) holds %d" % [x, every[5 * s.width + x]])
		if in_row != 8 * ONE or s.width != 18 or s.height != 9:
			wrong.append("mix:3:5:half: mercury in row 5 %d, grid %d x %d" % [in_row, s.width, s.height])
	if names.has("rows:mix:3:5:floor"):
		var s := SettlingScenes.build_twin("rows:mix:3:5:floor").state
		if SettlingScenes.rows_interface_row("rows:mix:3:5:floor") != s.height - 2 or s.obstacle[(s.height - 1) * s.width + 1] != 1:
			wrong.append("mix:3:5:floor: the interface row is not the last interior row of %d" % s.height)
	if names.has("rows:drop:floor"):
		var s := SettlingScenes.build_twin("rows:drop:floor").state
		var drops := []
		for i in range(s.live):
			if s.particle(i, LiquidConstants.W_SUBSTANCE) == mercury:
				drops.append(s.particle(i, LiquidConstants.W_AMOUNT))
		if drops != [262_144]:
			wrong.append("drop:floor's mercury particles %s" % str(drops))
	if names.has("rows:film:0:4"):
		var s := SettlingScenes.build_twin("rows:film:0:4").state
		var by_column := PackedInt64Array()
		by_column.resize(s.width)
		var w := _cell_amounts(s, water)
		for c in range(s.cell_count):
			by_column[c % s.width] += w[c]
		for x in range(1, 17):
			if by_column[x] != (0 if x <= 8 else ONE / 2):
				wrong.append("film:0:4 column %d water %d" % [x, by_column[x]])
	return H.result("scenes_rows_are_laid_as_named", wrong.is_empty(), "wrong: %s" % str(wrong))


static func _box_wrong(scene: String, w: int, liquid: int, laid: Array) -> String:
	## "" when the width box is laid as C16 and R194 say: a w-wide interior
	## of WIDTH_ROWS rows (1 to 4) in a wall ring, the floor row 4 a full
	## cell in every column, row 3 laid[0] full cells from the left and
	## laid[1] eighths in the next, every particle an eighth of the
	## liquid, and no other cell holding anything.
	var s := SettlingScenes.build_twin(scene).state
	if s.width != w + 2 or s.height != SettlingScenes.WIDTH_ROWS + 2:
		return "%s: grid %d x %d" % [scene, s.width, s.height]
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) != liquid or s.particle(i, LiquidConstants.W_AMOUNT) != EIGHTH:
			return "%s: particle %d not an eighth of the liquid" % [scene, i]
	var want := PackedInt64Array()
	want.resize(s.cell_count)
	for x in range(1, w + 1):
		want[4 * s.width + x] = ONE
		if x <= int(laid[0]):
			want[3 * s.width + x] = ONE
		elif x == int(laid[0]) + 1:
			want[3 * s.width + x] = int(laid[1]) * EIGHTH
	var got := _cell_amounts(s, -1)
	for c in range(s.cell_count):
		if got[c] != want[c]:
			return "%s: cell (%d, %d) holds %d, expected %d" % [scene, c % s.width, c / s.width, got[c], want[c]]
	return ""


static func _test_scenes_width_boxes_relaid() -> Dictionary:
	## The width boxes re-laid (amendment 1, 8.5, C16): width:<w>:<liquid>
	## holds its floor row full and 3 * w eighths in the row above, as
	## whole cells from the left and the remainder in the next cell
	## (WIDTH_THREE_EIGHTHS): 16: 48 eighths = 6 cells; 33: 99 = 12 * 8 +
	## 3, 12 cells and 3 eighths; 64: 192 = 24 cells; 90: 270 = 33 * 8 +
	## 6, 33 cells and 6 eighths; in each of water, oil, acid and mercury.
	## width:half:<w> is the box as R194 laid it, in water (WIDTH_HALF): 4 *
	## w eighths, 16: 8 cells; 33: 132 = 16 * 8 + 4; 64: 32; 90: 45; its
	## name in the set. Every one of the twenty boxes (the four liquids'
	## and the half box, at each width) is a FORM_TWIN of its width's ticks
	## (WIDTH_CAPS; amendment 2, C26): 400 at 16 and 33 columns, 800 at 64
	## and 1 600 at 90, since with the boundary the 90 box of oil is first
	## asleep at tick 1 291 and a rest is a sleep held 20 ticks, so a cap of
	## 800 would cut it. The twenty take the tick's boundary and no other
	## scene of any set does (C25): width:vessel, in the width set, is a
	## FORM_TICK scene, whose form has the boundary already. Break: half a
	## cell left in the re-laid boxes, the remainder dropped or put in the
	## first cell, a half box in another liquid or of another width's
	## ticks, a box that takes no boundary, a scene of another set that
	## takes one, the 90 boxes cut at 800.
	var wrong := PackedStringArray()
	var props := SettlingScenes._registry()
	var names := SettlingScenes.names("width")
	var boxes := PackedStringArray()
	for w: int in SettlingScenes.WIDTHS:
		for liquid_name in SettlingScenes.WIDTH_LIQUIDS:
			var box_why := _box_wrong("width:%d:%s" % [w, liquid_name], w, props.id_of(liquid_name), WIDTH_THREE_EIGHTHS[w])
			if box_why != "":
				wrong.append(box_why)
			boxes.append("width:%d:%s" % [w, liquid_name])
		var half := "width:half:%d" % w
		boxes.append(half)
		if not names.has(half):
			wrong.append("%s not in the set" % half)
			continue
		var why := _box_wrong(half, w, props.id_of("Water"), WIDTH_HALF[w])
		if why != "":
			wrong.append(why)
	for box in boxes:
		var w := SettlingScenes._box_width(box.split(":"))
		if (SettlingScenes.form(box) != SettlingScenes.FORM_TWIN or SettlingScenes.ticks(box) != int(WIDTH_CAPS[w])
				or not SettlingScenes.takes_boundary(box)):
			wrong.append("%s: form %d ticks %d boundary %s" % [box, SettlingScenes.form(box), SettlingScenes.ticks(box),
				str(SettlingScenes.takes_boundary(box))])
	var bounded := PackedStringArray()
	for set_name in SettlingScenes.SETS:
		for scene in SettlingScenes.names(set_name):
			if SettlingScenes.takes_boundary(scene):
				bounded.append(scene)
	bounded.sort()
	var want := boxes.duplicate()
	want.sort()
	if bounded != want:
		wrong.append("the scenes that take the boundary %s, expected %s" % [str(bounded), str(want)])
	return H.result("scenes_width_boxes_relaid", wrong.is_empty(), "wrong: %s" % str(wrong))


static func _test_scenes_pockets_are_r152s_fixtures() -> Dictionary:
	## The set `pockets` (the design's risk 9 and amendment 1's risk 25;
	## the settling plan's Task 15): ruling R152's fixtures as the source
	## review of the liquids plan's Task 22s laid them (its probes
	## f10_fixture_pocket.gd and g7_pocket_pressure.gd), homed. A box 8
	## wide in a wall ring, the depth d (6 or 10) interior rows from row 3
	## to the floor, so the box is d + 4 rows tall (rows 0 and d + 3 the
	## ring, 1 and 2 empty); in each laid cell eight particles of an eighth
	## of the cell fixture's substances (LiquidTestHelpers.props), energy
	## 0, the n-th of the box (0 first, row by row, x 1 to 6, eight a cell)
	## at x * POS_ONE + 4000 + ((n + 31 * laying) * 7919) mod 57_000 and y
	## * POS_ONE + 4000 + ((n + 17 * laying) * 104_729) mod 57_000. The
	## pocket cells: the deep cell (d + 4 - 3) * 8 + 3, (3, d + 1), and
	## with two pockets that cell less 8 plus 2, (5, d): at d = 6 cells 59
	## and 53, at d = 10 cells 91 and 85. "cold": the pocket cells laid as
	## steam, gas, and the rest mercury, liquid (f10's 24: 2 depths by 1 or
	## 2 pockets by layings 0 to 5); "rest": every cell mercury (g7's 16:
	## layings 0 to 3), the twin's skip off as g7 ran it, run
	## POCKET_REST_SUBSTEPS (240) substeps by the probe before
	## make_pockets turns the particles then in the pocket cells to steam,
	## gas. Each a FORM_TWIN of POCKET_TICKS (20) ticks, 240 substeps as
	## the fixtures ran, from a stop at 0, bare (takes_boundary false: the
	## fixtures' figures are a bare twin's). Facts: d = 6 holds 6 * 6 * 8 =
	## 288 particles, d = 10 480; the first particle at laying 0 lies at
	## (65_536 + 4000, 3 * 65_536 + 4000) = (69_536, 200_608), at laying 5
	## at (69_536 + 155 * 7919 mod 57_000, 200_608 + 85 * 104_729 mod
	## 57_000) = (69_536 + 30_445, 200_608 + 9_965) = (99_981, 210_573), at
	## laying 3 at (69_536 + 93 * 7919 mod 57_000, 200_608 + 51 * 104_729
	## mod 57_000) = (69_536 + 52_467, 200_608 + 40_179) = (122_003,
	## 240_787). The order is held by two particles past the first: n = 8,
	## the first of the second cell of row 3 (x 2), and n = 48, the first of
	## row 4 (x 1). Laying 0: n = 8 at (2 * 65_536 + 4000 + 63_352 mod
	## 57_000, 3 * 65_536 + 4000 + 837_832 mod 57_000) = (131_072 + 4000 +
	## 6352, 196_608 + 4000 + 39_832) = (141_424, 240_440); n = 48 at
	## (65_536 + 4000 + 380_112 mod 57_000, 4 * 65_536 + 4000 + 5_026_992
	## mod 57_000) = (69_536 + 38_112, 266_144 + 10_992) = (107_648,
	## 277_136). Laying 5: n = 8 at (135_072 + 163 * 7919 mod 57_000,
	## 200_608 + 93 * 104_729 mod 57_000) = (135_072 + 36_797, 200_608 +
	## 49_797) = (171_869, 250_405); n = 48 at (69_536 + 203 * 7919 mod
	## 57_000, 266_144 + 133 * 104_729 mod 57_000) = (69_536 + 11_557,
	## 266_144 + 20_957) = (81_093, 287_101). Laying 3: n = 8 at (135_072 +
	## 101 * 7919 mod 57_000, 200_608 + 59 * 104_729 mod 57_000) = (135_072
	## + 1819, 200_608 + 23_011) = (136_891, 223_619); n = 48 at (69_536 +
	## 141 * 7919 mod 57_000, 266_144 + 99 * 104_729 mod 57_000) = (69_536 +
	## 33_579, 266_144 + 51_171) = (103_115, 317_315). Break: a scene left
	## out or out of order, the cells laid column by column (n = 8 in cell
	## (1, 4)) or the rows from the floor up (n = 0 in row d + 2), the depth read as
	## the box's height, a pocket cell a row off, the layings of one kind
	## given to the other, steam laid in a rest scene or none in a cold
	## one, a rest scene's skip left on, an energy other than 0, the
	## registry's substances for the fixture's, a box that takes the
	## boundary.
	var wrong := PackedStringArray()
	var want_names := PackedStringArray()
	for kind: String in ["cold", "rest"]:
		for d: int in [6, 10]:
			for n: int in [1, 2]:
				for laying in range(6 if kind == "cold" else 4):
					want_names.append("pockets:%s:%d:%d:%d" % [kind, d, n, laying])
	var names := SettlingScenes.names("pockets")
	if names != want_names:
		wrong.append("names %s" % str(names))
	for scene in want_names:
		var got := [SettlingScenes.form(scene), SettlingScenes.ticks(scene), SettlingScenes.stop_tick(scene), SettlingScenes.takes_boundary(scene),
			SettlingScenes.pockets_made_at_rest(scene)]
		var want := [SettlingScenes.FORM_TWIN, 20, 0, false, scene.begins_with("pockets:rest:")]
		if got != want:
			wrong.append("%s: [form, ticks, stop, boundary, made at rest] %s, expected %s" % [scene, str(got), str(want)])
	var cells := [SettlingScenes.pocket_cells("pockets:cold:6:2:0"), SettlingScenes.pocket_cells("pockets:rest:10:1:3"),
		SettlingScenes.pocket_cells("pockets:cold:10:2:5")]
	if cells != [PackedInt32Array([59, 53]), PackedInt32Array([91]), PackedInt32Array([91, 85])]:
		wrong.append("pocket cells %s" % str(cells))
	if SettlingScenes.POCKET_REST_SUBSTEPS != 240:
		wrong.append("the rest's substeps %d" % SettlingScenes.POCKET_REST_SUBSTEPS)
	# [scene, height, live, steam by cell, the places of particles 0, 8 and
	# 48, skip enabled]
	var boxes := [["pockets:cold:6:1:0", 10, 288, {59: 8}, [[69_536, 200_608], [141_424, 240_440], [107_648, 277_136]], true],
		["pockets:cold:10:2:5", 14, 480, {91: 8, 85: 8}, [[99_981, 210_573], [171_869, 250_405], [81_093, 287_101]], true],
		["pockets:rest:10:2:3", 14, 480, {}, [[122_003, 240_787], [136_891, 223_619], [103_115, 317_315]], false]]
	for box: Array in boxes:
		if not names.has(box[0]):
			wrong.append("%s not in the set" % box[0])
			continue
		var why := _gas_pool_wrong(box)
		if why != "":
			wrong.append(why)
	if names.has("pockets:rest:10:2:3"):
		var made := SettlingScenes.build_twin("pockets:rest:10:2:3")
		var count := SettlingScenes.make_pockets(made, "pockets:rest:10:2:3")
		var steam := _steam_by_cell(made.state)
		if count != 16 or steam != {91: 8, 85: 8}:
			wrong.append("make_pockets made %d, steam by cell %s; expected 16, {91: 8, 85: 8}" % [count, str(steam)])
	return H.result("scenes_pockets_are_r152s_fixtures", wrong.is_empty(), "wrong: %s" % str(wrong))


static func _gas_pool_wrong(box: Array) -> String:
	## What is wrong with the built pocket scene box[0] against [scene,
	## height, live, steam particles by cell, the places of particles 0, 8 and 48,
	## skip enabled] (_test_scenes_pockets_are_r152s_fixtures): "" when
	## nothing.
	var solver := SettlingScenes.build_twin(box[0])
	var s := solver.state
	var ring := 0
	for c in range(s.cell_count):
		ring += s.obstacle[c]
	var odd := 0
	for i in range(s.live):
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		var kind := s.particle(i, LiquidConstants.W_KIND)
		var right := (sub == H.STEAM and kind == GAS) or (sub == H.MERCURY and kind == LIQUID)
		if not right or s.particle(i, LiquidConstants.W_AMOUNT) != EIGHTH or s.particle(i, LiquidConstants.W_ENERGY) != 0:
			odd += 1
	var height: int = box[1]
	var places := []
	for i: int in [0, 8, 48]:
		places.append([s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y)])
	var got := [s.width, s.height, ring, s.live, odd, _steam_by_cell(s), places,
		solver.skip_enabled, s.substance_density[H.MERCURY] == L.props().density_q[H.MERCURY] and s.sub_cap == L.props().size()]
	var want := [8, height, 2 * 8 + 2 * (height - 2), box[2], 0, box[3], box[4], box[5], true]
	if got != want:
		return "%s: [width, height, ring, live, odd particles, steam by cell, places of 0, 8 and 48, skip, fixture's table] %s, expected %s" % [box[0], str(got),
			str(want)]
	return ""


static func _steam_by_cell(s: LiquidState) -> Dictionary:
	## The live steam particles of the state by cell.
	var out := {}
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.particle(i, LiquidConstants.W_SUBSTANCE) == H.STEAM:
			var c := s.cell_of_particle(i)
			out[c] = int(out.get(c, 0)) + 1
	return out


static func _test_measure_type_flips() -> Dictionary:
	## SettlingMeasure.type_flips (the design's risk 4; the settling plan's
	## Task 15): of two substeps' type fields (stage 3's, before and
	## after), the cells whose type turned between TYPE_AIR and TYPE_FLUID,
	## and of them those in the top row at both, the cell above (none in
	## row 0) TYPE_FLUID in neither field. A 3 by 3 grid, A air, F fluid,
	## W wall, before | after by cell: row 0: 0 A|F, 1 F|F, 2 W|A; row 1:
	## 3 A|F, 4 F|A, 5 A|W; row 2: 6 F|A, 7 A|F, 8 F|A. Flipped: 0, 3, 4,
	## 6, 7, 8 (1 keeps its type; 2 and 5 change to or from a wall, which
	## is no flip between AIR and FLUID). In the top row: 0 (row 0, no cell
	## above) and 8 (above it 5, A|W); not 3 (above it 0, F after), 4
	## (above it 1, F|F), 6 (above it 3, F after), 7 (above it 4, F
	## before). Break: the cell above read in the field before alone (6
	## counted), in the field after alone (7 counted), any change of type
	## counted (2 and 5 in both lists), the types read on one side alone
	## (5 counted by the field before, 2 by the field after), an unchanged
	## cell counted (1), row 0 read past the grid's top (0 read under the
	## wrapped row 2's 6, F before: not in the top row).
	var a := LiquidConstants.TYPE_AIR
	var f := LiquidConstants.TYPE_FLUID
	var w := LiquidConstants.TYPE_WALL
	var before := PackedInt32Array([a, f, w, a, f, a, f, a, f])
	var after := PackedInt32Array([f, f, a, f, a, w, a, f, a])
	var got := SettlingMeasure.type_flips(before, after, 3)
	var want := [PackedInt32Array([0, 3, 4, 6, 7, 8]), PackedInt32Array([0, 8])]
	return H.result("measure_type_flips", got == want, "expected [flipped, in the top row] %s; got %s" % [str(want), str(got)])


static func _test_measure_rest_push() -> Dictionary:
	## SettlingMeasure.rest_push (the design's risk 7; the settling plan's
	## Task 15): the velocity stage 13 gives a particle at rest (velocity 0)
	## at a place in a FLUID cell, before its rest rule: each axis's sample
	## of the new field (pic) and of the saved one (old), LiqG2p.sample at
	## LiqP2g's stencil, the still field's rule (all four under
	## REST_SPEED_Q, 655: old read as pic), and the blend from 0, (pic -
	## old) * 19 / 20 + pic * 1 / 20, each quotient by orientation. A 4x4
	## state whose four face arrays are each one value (a uniform field
	## samples to its value: the weighted mean of one value), the place
	## (2.5, 2.5) cells. (a) u = u_old = 1000, v = v_old = 0: pic_x 1000 is
	## not under 655, so no still field; x: (1000 - 1000) * 19 / 20 + 1000
	## / 20 = 50; y 0: [50, 0]. (b) u = 600, u_old = 0, v = -600, v_old =
	## 0: all four under 655, a still field, old := pic: x 600 / 20 = 30, y
	## -600 / 20 = -30: [30, -30]. (c) u = 600, u_old = -700, v = v_old =
	## 0: old_x 700 in magnitude, no still field: x (600 + 700) * 19 / 20
	## + 600 / 20 = 24_700 / 20 + 30 = 1235 + 30 = 1265: [1265, 0]. (d) A
	## field that is not uniform holds where each lattice is sampled: every
	## face of u and of v, at lattice place (i, j), holds 200 * i + 2000 *
	## j (u: i = index mod 5, j = index / 5, the lattice at (x, y - 1/2);
	## v: i = index mod 4, j = index / 4, at (x - 1/2, y)), and u_old = u,
	## v_old = v. u is sampled at (2.5, 2.0) lattice units: the faces (2,
	## 2) and (3, 2), weights equal, (4400 + 4600) / 2 = 4500, not under
	## 655, so x = (4500 - 4500) * 19 / 20 + 4500 / 20 = 225. v is sampled
	## at (2.0, 2.5): the faces (2, 2) and (2, 3), (4400 + 6400) / 2 =
	## 5400, y = 5400 / 20 = 270: [225, 270]. Break: the still field's
	## rule left out ((b) [600, -600]), the FLIP term left out ((c) 30),
	## the PIC term left out ((a) 0), the axes' lattices swapped ((b) [-30,
	## 30]), u sampled without its half step down ((d) x: (4400 + 4600 +
	## 6400 + 6600) / 4 = 5500, 275), v without its half step left ((d) y
	## 275), the half step taken on both axes of u ((d) x: the face (2, 2)
	## alone, 4400, 220), the two half steps swapped ((d) x: (4400 + 6400)
	## / 2 = 5400, 270; y: (4400 + 4600) / 2 = 4500, 225).
	var cases := [[1000, 1000, 0, 0], [600, 0, -600, 0], [600, -700, 0, 0]]
	var got := []
	for k: Array in cases:
		var s := L.state(4, 4)
		s.u.fill(k[0])
		s.u_old.fill(k[1])
		s.v.fill(k[2])
		s.v_old.fill(k[3])
		got.append(SettlingMeasure.rest_push(s, 2 * POS + POS / 2, 2 * POS + POS / 2))
	var ramp := L.state(4, 4)
	for i in range(ramp.u.size()):
		ramp.u[i] = 200 * (i % 5) + 2000 * (i / 5)
	for i in range(ramp.v.size()):
		ramp.v[i] = 200 * (i % 4) + 2000 * (i / 4)
	ramp.u_old = ramp.u.duplicate()
	ramp.v_old = ramp.v.duplicate()
	got.append(SettlingMeasure.rest_push(ramp, 2 * POS + POS / 2, 2 * POS + POS / 2))
	var want := [[50, 0], [30, -30], [1265, 0], [225, 270]]
	return H.result("measure_rest_push", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_measure_k10_and_h4_readings() -> Dictionary:
	## The readings K10 and H4 take (amendment 1, 8.3, 8.4 and 8.7), formed
	## in SettlingMeasure. asleep_from over a run's asleep series (index 0
	## the start, false): the first index of the last unbroken run of true
	## that reaches the series' end, -1 when the last is false: [false,
	## true, true] 1; [false, true, false, true, true] 3 (it slept and
	## woke: the last run counts); [false, true, true, false] -1; [false]
	## -1; [] -1. amount_above(s, substance, row), the substance's live
	## amount in the rows above `row`, and row_fill_bounds(s), each row with
	## an open cell as [row, the least fill of its open cells, the largest]
	## (every live particle, gas too), on a 4x5 walled state (open x 1 and
	## 2 of rows 1 to 3): cell 5 mercury 100 and water 300, cell 10
	## mercury 200, cell 13 mercury 400, cell 14 air as gas 50 and a dead
	## mercury particle (0). Mercury above row 3: 100 + 200 = 300; above 2:
	## 100; above 1: 0; water above 3: 300. Bounds: row 1 cells 5 (400) and
	## 6 (0): [1, 0, 400]; row 2 cells 9 (0) and 10 (200): [2, 0, 200];
	## row 3 cells 13 (400) and 14 (50): [3, 50, 400]; the wall rows 0 and
	## 4 have no open cell. Break: the first run of sleep taken (3 read as
	## 1), the row itself counted above, the gas left out of a fill, a wall
	## row read.
	var series := [[false, true, true], [false, true, false, true, true], [false, true, true, false], [false], []]
	var froms := []
	for list: Array in series:
		var asleep: Array[bool] = []
		for b: bool in list:
			asleep.append(b)
		froms.append(SettlingMeasure.asleep_from(asleep))
	var s := L.state(4, 5)
	L.lay(s, 5, H.MERCURY, LIQUID, [100])
	L.lay(s, 5, H.WATER, LIQUID, [300])
	L.lay(s, 10, H.MERCURY, LIQUID, [200])
	L.lay(s, 13, H.MERCURY, LIQUID, [400])
	L.lay(s, 14, H.AIR, GAS, [50])
	L.lay(s, 14, H.MERCURY, LIQUID, [0])
	var got := [froms, [SettlingMeasure.amount_above(s, H.MERCURY, 3), SettlingMeasure.amount_above(s, H.MERCURY, 2),
		SettlingMeasure.amount_above(s, H.MERCURY, 1), SettlingMeasure.amount_above(s, H.WATER, 3)], SettlingMeasure.row_fill_bounds(s)]
	var want := [[1, 3, -1, -1, -1], [300, 100, 0, 300], [[1, 0, 400], [2, 0, 200], [3, 50, 400]]]
	return H.result("measure_k10_and_h4_readings", got == want, "expected [asleep_from, amount_above, row_fill_bounds] %s; got %s" % [str(want), str(got)])


static func _test_settle_sliver_row_of_eight() -> Dictionary:
	## The sliver's row of eight (rulings R185 and R197; the Task 8
	## review's Important 1 and its model row.py): a 10x3 walled state
	## whose one open row holds eight cells, each exactly full: mercury
	## 500_000 + 2000 * x and water ONE less that in cell x (x 0 to 7), and
	## in cell 0 one sand sliver of 50 q as sediment, the water 50 q less.
	## Run by the stage alone (settle_fields, then LiqSettle.run) a substep
	## at a time to its fixed point or SLIVER_SUBSTEPS, with the walk in
	## force and with the order of the stage's threads reversed and
	## shuffled (SettlingMeasure.settle_alone; the second walk was PLAIN
	## under the stage's first law).
	## What the flat law of amendment 3 does on the row, and a known limit
	## of it (ruling R425, 2026-12-26; amendment 3's design, the
	## correction under its 8.4). Every cell is full, so nothing moves
	## but by exchange (S29), and the one thing out of place is the
	## sliver. It goes round the row: two cells a call to the right end,
	## then back (after each call it is in cell 1, 3, 5, 7, 6, 4, 2, 0,
	## and again), each step an exchange of its 50 q of sand for 50 q of
	## the next cell's mercury, so the cell it stands in holds 50 q of
	## mercury less and the cell it left has its own again. The route is
	## traced, not derived: it is read off a replay of the row call by
	## call, and S29 is not worked through here to give it. What follows
	## is arithmetic on that route. A round of eight calls and fourteen
	## exchanges leaves the row as it was but for 50 q of mercury carried
	## from the last cell to the first. The
	## staircase's inner steps are not touched; its two end steps fall
	## by 50 q a round, from 2000, and the going round ends when they
	## are down to the sliver's own 50 q: (2000 - 50) / 50 = 39 rounds,
	## 39 * 8 = 312 calls, each taking, and 39 * 14 = 546 exchanges, no
	## single transfer; the 313th call takes nothing and moves no word
	## (the fixed point). At the end the sliver is back in cell 0, the
	## mercury reads 501_950, 502_000 to 512_000 as laid, 512_050
	## (SLIVER_END_MERCURY: 1950 carried), every cell is exactly full
	## (no cell over, no hole), the books are whole, and the two walks
	## are equal in every figure and in the words they leave. Under the
	## stage's first law the row came to its fixed point in 6 substeps
	## (the constants' note).
	## The limit: the count is the step over the sliver, so a smaller
	## sliver keeps the stage awake longer. By the same count the 1 q
	## sliver of this row goes round 1999 times, 15_992 calls, and the
	## 7 q one floor(1993 / 7) = 284 times, 2272 calls, which are the
	## figures the controller's run of the spike's code found (R425:
	## 15_992 and 2272 in the row of eight, 31_984 in the row of sixteen
	## and 67_287 in the row of 33 for 1 q; the first law's 326, 14, 219
	## and 98): 8 of the settling probe's 12 sliver scenes reach no
	## fixed point within their 600 substeps, and all twelve reach one
	## with the cap raised, books exact, no cell over, no hole. "Long
	## awake", not "for ever"; the law, not a defect of the build (the
	## tree's stage equals the spike's on these rows call by call).
	## This row, at 50 q, is inside the 600. Break: a change to the
	## exchange law the row exercises (S29), to the walk or to its
	## equality with the reversed and shuffled order; an exchange that
	## loses a quantum (a cell off FRAC_ONE at the end).
	var s := SettlingScenes.build_sliver(SLIVER_SCENE)
	var r := SettlingMeasure.settle_alone(s, SLIVER_SUBSTEPS)
	var got := {"walk": r["walk"], "plain": r["plain"], "equal": r["equal"]}
	var mercury := SettlingMeasure.column_amounts(s, H.MERCURY)
	var sand := SettlingMeasure.cells_of(s, H.SAND)
	var fills := _cell_amounts(s, -1)
	var off_full := 0
	for x in range(8):
		if fills[s.width + 1 + x] != ONE:
			off_full += 1
	## The pins against the comment's arithmetic on the traced route: a
	## check of the constants, which no change of the law fails by itself
	## (the replay's equality with the pins is what holds the law).
	var counted := (int(SLIVER_WALK["ran"]) == 39 * 8 and int(SLIVER_WALK["exchanges_made"]) == 39 * 14
		and SLIVER_END_MERCURY[0] == 500_000 + 39 * 50 and SLIVER_END_MERCURY[7] == 514_000 - 39 * 50)
	var ok: bool = (got == SLIVER_PIN and counted and mercury == PackedInt64Array(SLIVER_END_MERCURY)
		and sand == PackedInt32Array([SLIVER_END_CELL]) and off_full == 0)
	return H.result("settle_sliver_row_of_eight", ok, "pinned by replay %s, the mercury by cell at the end %s, the sliver in cell %d and every cell exactly full; got %s, mercury %s, the sliver in %s, %d cells off a cell" % [
		str(SLIVER_PIN), str(SLIVER_END_MERCURY), SLIVER_END_CELL, str(got), str(mercury), str(sand), off_full])


static func _test_sliver_row_readings() -> Dictionary:
	## The sliver row's end readings (ruling R200; the probe's sliver
	## runner forms them from the state at the start and at the end). A
	## 6x3 walled state: one open row of four cells, cell x (0 to 3) at
	## grid (x + 1, 1), the row's place 0 the leftmost. Mercury 500_000,
	## 502_000, 504_000 and 506_000 q, water to ONE, a sand grain of 7 q in
	## place 2 (laid in its water's room). column_amounts(s, MERCURY) reads
	## [500_000, 502_000, 504_000, 506_000] (the walls' columns left out);
	## cells_of(s, SAND) reads [2]; a dead sand particle (amount 0) in
	## place 0 is not read. row_steps of that start against an end of
	## [500_000, 502_000, 505_000, 505_000]: spread 6000 at the start
	## (506_000 - 500_000) and 5000 at the end; the end's steps 2000, 3000
	## and 0, so least 0 and most 3000; of the three faces' signed steps
	## (2000, 2000, 2000 at the start) two changed (the second and the
	## third); the end's signed steps [2000, 3000, 0]; the row's reversed
	## step (start [0, 2000], end [2000, 0]) reads -2000 and changed.
	## Break: a wall column read, a dead particle read, the steps
	## taken unsigned for "changed" (a step of -2000 against 2000 would
	## read unchanged), the spread over the steps.
	var s := L.state(6, 3)
	var mercury: Array[int] = [500_000, 502_000, 504_000, 506_000]
	for x in range(4):
		L.lay(s, 7 + x, H.MERCURY, LIQUID, [mercury[x]])
		L.lay(s, 7 + x, H.WATER, LIQUID, [ONE - mercury[x] - (7 if x == 2 else 0)])
	L.lay(s, 9, H.SAND, LiquidConstants.KIND_SEDIMENT, [7])
	L.lay(s, 7, H.SAND, LiquidConstants.KIND_SEDIMENT, [0])
	var amounts := SettlingMeasure.column_amounts(s, H.MERCURY)
	var cells := SettlingMeasure.cells_of(s, H.SAND)
	var steps := SettlingMeasure.row_steps(amounts, PackedInt64Array([500_000, 502_000, 505_000, 505_000]))
	var want := {"spread_start": 6000, "spread_end": 5000, "step_least_end": 0, "step_most_end": 3000, "steps_changed": 2,
		"steps_end": PackedInt64Array([2000, 3000, 0])}
	var down := SettlingMeasure.row_steps(PackedInt64Array([0, 2000]), PackedInt64Array([2000, 0]))
	var ok: bool = (amounts == PackedInt64Array(mercury) and cells == PackedInt32Array([2]) and steps == want and down["steps_changed"] == 1
		and down["step_least_end"] == 2000 and down["steps_end"] == PackedInt64Array([-2000]))
	return H.result("sliver_row_readings", ok, "got amounts %s, cells %s, steps %s, the reversed step %s" % [str(amounts), str(cells), str(steps),
		str(down)])


static func _test_substance_books() -> Dictionary:
	## The conservation identity by substance (ruling R200; shared by the
	## settling probe's bare twin and EruptionScene.row):
	## LiquidTestHelpers.books_off(s, carried, start) is the first
	## substance whose live amount plus what escaped (the state's sums)
	## less what the spigot made plus `carried` differs from `start`, or
	## -1. A 4x3 state, water 300_000 q in cell 5, air 20_000 in cell 6;
	## the start is amounts_by_substance. Unchanged: -1. 1000 q of water
	## taken off and 1000 put in the escaped sum of cell 5: -1. Then 1 q
	## more taken off with no escape: water's id. Put back, and the spigot
	## set to water with 500 q made and 500 q added to the water: -1; the
	## same with the spigot's substance air: both differ (the made 500 q
	## is read off air), and the lower id of the two is named. carried of 1 q for water with that 1 q taken off: -1.
	## Break: the escaped sums not read, the spigot not taken off, the
	## spigot's substance not read, carried not added.
	var s := L.state(4, 3)
	var w := L.add(s, POS + POS / 2, POS + POS / 2, 0, 0, H.WATER, LIQUID, 300_000, 0)
	L.add(s, 2 * POS + POS / 2, POS + POS / 2, 0, 0, H.AIR, GAS, 20_000, 0)
	var start := L.amounts_by_substance(s)
	var none := PackedInt64Array()
	none.resize(s.sub_cap)
	var got := [L.books_off(s, none, start)]
	var at := w * LiquidConstants.PARTICLE_WORDS + LiquidConstants.W_AMOUNT
	s.particles[at] = 299_000
	s.escaped_amount[5 * s.sub_cap + H.WATER] = 1000
	got.append(L.books_off(s, none, start))
	s.particles[at] = 298_999
	got.append(L.books_off(s, none, start))
	s.particles[at] = 299_500
	s.spigot["substance"] = H.WATER
	s.spigot_amount = 500
	got.append(L.books_off(s, none, start))
	s.spigot["substance"] = H.AIR
	got.append(L.books_off(s, none, start))
	s.spigot["substance"] = H.WATER
	s.particles[at] = 299_499
	var carried := none.duplicate()
	carried[H.WATER] = 1
	got.append(L.books_off(s, carried, start))
	var want := [-1, -1, H.WATER, -1, mini(H.AIR, H.WATER), -1]
	return H.result("substance_books", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_eruption_books() -> Dictionary:
	## The eruption's row forms its books (ruling R200): at the end of each
	## of its REST_TICKS ticks of rest against the laid pool, and after its
	## substep against the state as edited (the particles taken out and the
	## air put in are the scene's inputs). The water row with a quarter of
	## air: books_checked true, books_ticks REST_TICKS + 1 = 41, books 0.
	## Break: the identity not formed (books_checked absent), a tick left
	## out, the edit counted as a loss (books 1).
	var r := EruptionScene.row(H.WATER, 2)
	var ok := bool(r.get("books_checked", false)) and int(r.get("books_ticks", -1)) == EruptionScene.REST_TICKS + 1 and int(r.get("books", -1)) == 0
	return H.result("eruption_books", ok, "expected books_checked true, books_ticks %d, books 0; got %s, %s, %s" % [EruptionScene.REST_TICKS + 1,
		str(r.get("books_checked")), str(r.get("books_ticks")), str(r.get("books"))])


static func _test_measure_copy_leaves_stage_work_clear() -> Dictionary:
	## SettlingMeasure._copy (the fixed point's and settle_alone's copy of a
	## state) leaves out the arrays LiquidState.STAGE_WORK names: a copy
	## starts clear (settle_orders, the settle stage's order words, is a
	## stage's working memory, all zero whenever no stage runs; decision 1
	## of amendment 3's plan and ruling R406). A state laid by hand, half a
	## cell of water in cell 6, p[6] = 17, settle_orders[3] = 5 and its last
	## word 7: the copy's settle_orders is of the same size and all zero,
	## its particles, live count and p equal to the state's. Break:
	## STAGE_WORK copied, the copy's array left unsized, another array left
	## out with it.
	var s := _grid({6: [[H.WATER, LIQUID, ONE / 2]]})
	s.p[6] = 17
	s.settle_orders[3] = 5
	s.settle_orders[s.settle_orders.size() - 1] = 7
	var c := SettlingMeasure._copy(s)
	var clear := c.settle_orders.size() == s.settle_orders.size() and c.settle_orders.count(0) == c.settle_orders.size()
	var ok := clear and c.particles == s.particles and c.live == s.live and c.p == s.p and LiquidState.STAGE_WORK.has("settle_orders") and s.settle_orders[3] == 5
	return H.result("measure_copy_leaves_stage_work_clear", ok, "expected the copy's settle_orders %d words all zero (got %d words, %d zero) and its particles, live and p the state's (got %s, %s, %s)" % [
		s.settle_orders.size(), c.settle_orders.size(), c.settle_orders.count(0), str(c.particles == s.particles), str(c.live == s.live), str(c.p == s.p)])


static func _test_seen_still_from_and_motion0() -> Dictionary:
	## The drawn picture's two readings of a run (amendment 3, C31: spike
	## 7's judge's still_from and motion0, tools/verdict.py), over series
	## indexed by tick from 0. SettlingSeen.still_from(changed, stop): the
	## tick of the last drawn change, the stop when none follows it (a stop
	## below 0 read as 0, as the judge reads it). Changes [0, 3, 0, 0, 2,
	## 0, 0] (still at 2, changed again at 4): stop 1 gives 4, the later
	## tick; stop 5 gives 5; no change and stop 0 gives 0; stop -1 gives 0.
	## SettlingSeen.motion0_from(nonzero): the first tick from which the
	## count of live particles with a velocity word not 0 is 0 to the
	## series' end, -1 when the last is not 0: [2, 0, 1, 0, 0] gives 3, [0,
	## 0, 0] gives 0, [0, 0, 1] gives -1, [] gives -1. Break: the first tick
	## without a change taken (one later), the first quiet tick taken
	## rather than the last change, the stop not read, -1 read as 0.
	var changes: Array[int] = [0, 3, 0, 0, 2, 0, 0]
	var none: Array[int] = [0, 0, 0]
	var got := [SettlingSeen.still_from(changes, 1), SettlingSeen.still_from(changes, 5), SettlingSeen.still_from(none, 0), SettlingSeen.still_from(none, -1)]
	var moving: Array[Array] = [[2, 0, 1, 0, 0], [0, 0, 0], [0, 0, 1], []]
	for series: Array in moving:
		var typed: Array[int] = []
		typed.assign(series)
		got.append(SettlingSeen.motion0_from(typed))
	var want := [4, 5, 0, 0, 3, 0, -1, -1]
	return H.result("seen_still_from_and_motion0", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_seen_draws_as_the_layer() -> Dictionary:
	## SettlingSeen.codes(s)[0], a cell's drawn state by the layer's own
	## rule (LiquidLayer.sums_of and encode, the compose shader's liquid
	## branch; spike 5's spk_seen.gd, amendment 3's C38): 0 when the cell's
	## fill (every live particle) is under FRAC_ONE / 16; else 2 *
	## dominant + partial, the dominant the substance of the largest summed
	## amount (the lower id on a tie), partial 1 when min(255, fill * 255 /
	## FRAC_ONE) <= 191. Cells of the 5x6 grid (water 4, mercury 8): (a) 6,
	## 65_535 q of water: 0; (b) 7, 65_536 q: 2 * 4 + 1 = 9; (c) 8, the
	## largest fill whose byte is 191, (192 * FRAC_ONE - 1) / 255 =
	## 789_516 q: 9; (d) 11, one quantum more: 8; (e) 12, half a cell of
	## each, a tie: water's, 8; (f) 13, 600_000 of mercury over 400_000 of
	## water: 16. And a run's series (tick): a first tick changes nothing;
	## half a cell of water more in cell 6 at the second (0 to 8) gives
	## changed [0, 1] and with the nonzero counts given, 0 and 3, row(1)
	## {still_from 1, motion0_from -1}. Break: <= for < at the sixteenth,
	## < for <= at 191, the higher id on a tie, the first tick counted as a
	## change.
	var top := (192 * ONE - 1) / 255
	var s := _grid({6: [[H.WATER, LIQUID, ONE / 16 - 1]], 7: [[H.WATER, LIQUID, ONE / 16]], 8: [[H.WATER, LIQUID, top]], 11: [[H.WATER, LIQUID, top + 1]],
		12: [[H.MERCURY, LIQUID, ONE / 2], [H.WATER, LIQUID, ONE / 2]], 13: [[H.MERCURY, LIQUID, 600_000], [H.WATER, LIQUID, 400_000]]})
	var code: PackedInt32Array = SettlingSeen.codes(s)[0]
	var got := [code[6], code[7], code[8], code[11], code[12], code[13], top]
	var want := [0, 9, 9, 8, 8, 16, 789_516]
	var seen := SettlingSeen.new()
	seen.tick(s, 0)
	L.lay(s, 6, H.WATER, LIQUID, [ONE / 2])
	seen.tick(s, 3)
	var row := seen.row(1)
	var ok: bool = got == want and str(seen.changed) == "[0, 1]" and str(seen.nonzero) == "[0, 3]" and row == {"still_from": 1, "motion0_from": -1}
	return H.result("seen_draws_as_the_layer", ok, "expected the codes and the byte's top fill %s, changed [0, 1], nonzero [0, 3], row {still_from 1, motion0_from -1}; got %s, %s, %s, %s" % [
		str(want), str(got), str(seen.changed), str(seen.nonzero), str(row)])
