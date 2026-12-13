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
	"motion": 2, "eruption": 2, "trap": 1, "order": 4, "width": 17, "deep": 2, "odd": 4, "flips": 4, "sliver": 12}
## The sliver's row of eight with a 50 q sliver (rulings R185 and R197:
## the short row; the 1 q row's 326 substeps are the probe's, Task 13),
## run by the stage alone to SLIVER_SUBSTEPS, and its figures, pinned by
## replay at the settling plan's Task 12 (the test's comment): each
## walk's [ran, taking, last_take, taken by kind (NONE, MOVE_AB, MOVE_BA,
## SWAP, EXCHANGE, SHARE, XSHARE, CHANGE), pairs_capped, valuations_most,
## passes_closed, waits, no_receiver, books_bad, fixed].
const SLIVER_SCENE := "sliver:8:50"
const SLIVER_SUBSTEPS := 600
const SLIVER_WALK := {"ran": 6, "taking": 6, "last_take": 6, "taken": [0, 0, 0, 0, 0, 0, 17, 116], "pairs_capped": 1,
	"valuations_most": 672, "passes_closed": 0, "waits": 0, "no_receiver": 0, "books_bad": 0, "fixed": 1}
const SLIVER_PIN := {"walk": SLIVER_WALK, "plain": SLIVER_WALK, "equal": true}
## The ticks the fixed point's rested pool is given to fall asleep.
const POOL_REST_TICKS := 100


static func run_tests() -> Array:
	return [
		_test_measure_over(),
		_test_measure_hole_and_short(),
		_test_measure_spread_and_beads(),
		_test_measure_unsorted_amount(),
		_test_measure_sizes(),
		_test_measure_velocity_nonzero(),
		_test_measure_top_leaves_gas_out(),
		_test_measure_departures_from_the_spike(),
		_test_measure_rest_tick_and_sorted_from(),
		_test_fixed_point_on_a_copy(),
		_test_fixed_point_spigot_on(),
		_test_step_second_pour(),
		_test_scenes_sets_are_whole(),
		_test_trap_keeps_its_corridor(),
		_test_settle_sliver_row_of_eight(),
		_test_sliver_row_readings(),
		_test_substance_books(),
		_test_eruption_books(),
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
	## eruption 2 rows; trap 1; order 4; width 4 widths by 4 liquids and the
	## vessel, 17; deep 2; odd 4; flips 4; sliver 3 widths by 4 slivers, 12.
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


static func _test_settle_sliver_row_of_eight() -> Dictionary:
	## The sliver's row of eight (rulings R185 and R197; the Task 8
	## review's Important 1 and its model row.py): a 10x3 walled state
	## whose one open row holds eight cells, each exactly full: mercury
	## 500_000 + 2000 * x and water ONE less that in cell x (x 0 to 7), and
	## in cell 0 one sand sliver of 50 q as sediment, the water 50 q less.
	## Run by the stage alone (settle_fields, then LiqSettle.run) a substep
	## at a time to its fixed point or SLIVER_SUBSTEPS, with the
	## deduplicating walk and PLAIN. Pinned by replay at Task 12 (exact
	## T4): the substeps that took anything, the substep of the last take,
	## the candidates taken by kind, the pairs capped, the most valuations
	## of a pair in a phase, and the fixed point; the two walks equal in
	## every figure and in the words they leave. Replayed: 6 substeps, each
	## taking, the last take at 6, 116 changes (CHANGE) and 17 exchange
	## shares (XSHARE), 1 pair-phase at the pass cap, 672 valuations at the
	## most, no pass closed, no wait, no change refused, the books whole, a
	## fixed point at the 7th. The review's model (row.log: 5 substeps; 116
	## changes, 17 exchange shares; 1 capped; 672 valuations) agrees in
	## every take; its 5 substeps against 6 are its phase alignment (the
	## twin's phase 0 pairs grid x even, and the row's cell 0 is grid x 1:
	## row_phases.py, the model in the twin's order, gives 6). Break: a
	## change to any law the row exercises (S11, S12, S15, S17), to the walk
	## or to its deduplication's equality with PLAIN.
	var r := SettlingMeasure.settle_alone(SettlingScenes.build_sliver(SLIVER_SCENE), SLIVER_SUBSTEPS)
	var got := {"walk": r["walk"], "plain": r["plain"], "equal": r["equal"]}
	return H.result("settle_sliver_row_of_eight", got == SLIVER_PIN, "pinned by replay %s; got %s" % [str(SLIVER_PIN), str(got)])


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
