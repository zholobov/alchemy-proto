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
## The sliver's row of eight with a 1 q sliver (ruling R185), run by the
## stage alone to SLIVER_SUBSTEPS, and its figures, pinned by replay at
## the commit of the settling plan's Task 12 (the test's comment): each
## walk's [ran, taking, last_take, taken by kind (NONE, MOVE_AB, MOVE_BA,
## SWAP, EXCHANGE, SHARE, XSHARE, CHANGE), pairs_capped, valuations_most,
## passes_closed, waits, no_receiver, books_bad, fixed].
const SLIVER_SCENE := "sliver:8:1"
const SLIVER_SUBSTEPS := 600
const SLIVER_WALK := {"ran": 326, "taking": 326, "last_take": 326, "taken": [0, 0, 0, 0, 0, 0, 39, 18_961], "pairs_capped": 537,
	"valuations_most": 673, "passes_closed": 0, "waits": 0, "no_receiver": 0, "books_bad": 0, "fixed": 1}
const SLIVER_PIN := {"walk": SLIVER_WALK, "plain": SLIVER_WALK, "equal": true}


static func run_tests() -> Array:
	return [
		_test_measure_over(),
		_test_measure_hole_and_short(),
		_test_measure_spread_and_beads(),
		_test_measure_unsorted_amount(),
		_test_measure_sizes(),
		_test_measure_rest_tick_and_sorted_from(),
		_test_scenes_sets_are_whole(),
		_test_settle_sliver_row_of_eight(),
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


static func _trap_wrong(s: LiquidState) -> String:
	## "" when the trap's cell (SettlingScenes.TRAP_CELL) holds more than a
	## cell of gas and no liquid or sediment and both its neighbours are
	## open, with an obstacle over it.
	var gas := 0
	var other := 0
	for i in range(s.live):
		if s.cell_of_particle(i) != SettlingScenes.TRAP_CELL:
			continue
		if s.particle(i, LiquidConstants.W_KIND) == GAS:
			gas += s.particle(i, LiquidConstants.W_AMOUNT)
		else:
			other += s.particle(i, LiquidConstants.W_AMOUNT)
	var c := SettlingScenes.TRAP_CELL
	var open_beside := s.obstacle[c - 1] == 0 and s.obstacle[c + 1] == 0 and s.obstacle[c - s.width] == 1
	if gas > ONE and other == 0 and open_beside:
		return ""
	return "trap cell: gas %d, other %d, open beside %s" % [gas, other, str(open_beside)]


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
	## twice, a builder that runs a tick or returns null, the trap laid
	## under a cell of gas or beside walls.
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
	## The sliver's row of eight (ruling R185; the Task 8 review's
	## Important 1 and its model row.py): a 10x3 walled state whose one
	## open row holds eight cells, each exactly full: mercury 500_000 +
	## 2000 * x and water ONE less that in cell x (x 0 to 7), and in cell 0
	## one sand sliver of 1 q as sediment, the water 1 q less. Run by the
	## stage alone (settle_fields, then LiqSettle.run) a substep at a time
	## to its fixed point or SLIVER_SUBSTEPS, with the deduplicating walk
	## and PLAIN. Pinned by replay at this task's commit (exact T4): the
	## substeps that took anything, the substep of the last take, the
	## candidates taken by kind, the pairs capped, the most valuations of a
	## pair in a phase, and the fixed point; the two walks equal in every
	## figure (the most valuations too, 673 in both) and in the words they
	## leave. Replayed: 326 substeps, every
	## one taking (27 ticks and 2 substeps), the last take at 326, 18_961
	## changes (CHANGE) and 39 exchange shares (XSHARE), 537 pair-phases at the
	## pass cap, 673 valuations at the most, no pass closed, no wait, no
	## change refused, the books whole, a fixed point at the end. The
	## review's model (row.log: 326 substeps with a take, 27 ticks; 18_961
	## changes, 39 exchange shares; 537 capped; 673 valuations) gave the
	## same figures, every one. Break: a change to any law the row
	## exercises (S11, S12, S15, S17), to the walk or to its deduplication's
	## equality with PLAIN.
	var r := SettlingMeasure.settle_alone(SettlingScenes.build_sliver(SLIVER_SCENE), SLIVER_SUBSTEPS)
	var got := {"walk": r["walk"], "plain": r["plain"], "equal": r["equal"]}
	return H.result("settle_sliver_row_of_eight", got == SLIVER_PIN, "pinned by replay %s; got %s" % [str(SLIVER_PIN), str(got)])
