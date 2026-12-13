class_name TestSettlingGates
extends RefCounted
## Unit tests for the settling probe's gates and the rest clauses
## (settling design 2026-11-23, 10.1 and 10.3; the settling plan's Task
## 13; rulings R198a and R199). Each gate of SettlingGates is run on rows
## made by hand: at its floor (PASS) and one under (FAIL); over its sets
## less one scene (FAIL, the missing scene named: R199 (2)); K9's window
## at both edges; each clause of LiquidScenarios96.rest_clauses met and
## unmet, with the reading of the layering clause on a state laid by
## hand. A row is the Dictionary the probe makes of a scene's run
## (SettlingGates' header). _row lays one with every figure met and the
## test changes the figure it is about; _set_rows lays one such row for
## every scene of a set (SettlingScenes.names), since a gate passes only
## on the sets it reads seen whole. Every figure is an integer, every
## comparison an equality.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")

const ONE := FixedMath.FRAC_ONE
const EIGHTH := FixedMath.FRAC_ONE / 8
const LIQUID := LiquidConstants.KIND_LIQUID
const G := preload("res://tests/perf/liquids/settling/settling_gates.gd")


static func run_tests() -> Array:
	return [
		_test_h1_books(),
		_test_h2_bounds(),
		_test_h3_fixed_point(),
		_test_h4_over(),
		_test_h5_holes(),
		_test_h6_order(),
		_test_h7_eruption(),
		_test_h8_game(),
		_test_k1_asleep(),
		_test_k2_flat_one_liquid(),
		_test_k3_flat_every_scene(),
		_test_k4_sorted(),
		_test_k5_pit(),
		_test_k6_viscosity(),
		_test_k7_motion(),
		_test_k8_two_liquid_pours(),
		_test_k9_window(),
		_test_k9_sink(),
		_test_k9_oil(),
		_test_gates_incomplete(),
		_test_gates_absent_and_unknown(),
		_test_rest_clauses_scenario_1(),
		_test_rest_clauses_flat(),
		_test_rest_clauses_scenario_2(),
		_test_rest_readings_layering(),
	]


static func _measure(fields: Dictionary) -> Dictionary:
	## A row's end measure (SettlingMeasure.measure_state's keys the gates
	## read) with every figure met: no over, hole or short cell, a flat
	## surface over a pool of seven columns all reached, nothing unsorted;
	## `fields` replaces what the test is about.
	var m := {"over": 0, "holes": 0, "short": 0, "spread_q": 0, "top_largest_q": EIGHTH, "pool_columns": 7, "top_reached": 7,
		"unsorted_q": 0, "unsorted_columns": 0}
	m.merge(fields, true)
	return m


static func _row(set_name: String, scene: String, fields: Dictionary = {}) -> Dictionary:
	## A row of a scene's run with every figure met: stopped at tick 10,
	## sorted from 20, at rest from 30 with its fixed point held, the books
	## whole, no pass closed, the end measure of _measure. A key "m" in
	## `fields` is merged into the measure; any other replaces the row's.
	var row := {"set": set_name, "scene": scene, "stop": 10, "sorted_from": 20, "rest": 30, "fixed": 1, "books": 0, "books_bad": 0,
		"passes_closed": 0, "m": _measure({})}
	for key: String in fields:
		if key == "m":
			row["m"] = _measure(fields["m"])
		else:
			row[key] = fields[key]
	return row


static func _set_rows(set_name: String, fields: Dictionary = {}) -> Array:
	## One _row with `fields` for every scene of the set
	## (SettlingScenes.names), in its order.
	var rows := []
	for scene in SettlingScenes.names(set_name):
		rows.append(_row(set_name, scene, fields))
	return rows


static func _put(rows: Array, scene: String, fields: Dictionary) -> Array:
	## A copy of rows with the row of `scene` laid again by _row with
	## `fields` (over the copy's own fields).
	var out := []
	for row: Dictionary in rows:
		if row["scene"] != scene:
			out.append(row)
			continue
		var merged := row.duplicate(true)
		merged.erase("m")
		var m: Dictionary = row["m"].duplicate()
		m.merge(fields.get("m", {}), true)
		merged.merge(fields, true)
		merged["m"] = m
		out.append(_row(row["set"], scene, merged))
	return out


static func _drop(rows: Array, scene: String) -> Array:
	## A copy of rows without the row of `scene`.
	var out := []
	for row: Dictionary in rows:
		if row["scene"] != scene:
			out.append(row)
	return out


static func _verdicts(lines: Array) -> Array:
	## Each gate line's verdict, the word after "GATE <name> <set>: ".
	var out := []
	for text: String in lines:
		out.append(text.get_slice(": ", 1).get_slice(" ", 0))
	return out


static func _test_h1_books() -> Dictionary:
	## H1: no failed conservation identity (books: the tick's ledger
	## identity, or a bare twin's amounts by substance) and no run of the
	## stage whose books moved (books_bad, a PLAIN walk's too) in any
	## scene; a row that could not be checked (books_checked false) is not
	## counted as checked and the line says how many and why. Rows: the
	## family whole (PASS); fill:7/16 with books 1 (FAIL) and with
	## books_bad 1 (FAIL); the sliver whole with one row's PLAIN walk at
	## books_bad 1 (FAIL); the eruption's two rows unchecked (FAIL: H1
	## does not pass on rows it did not check, R200; the line saying "2 of
	## 2 rows not checked" and why); both checked (PASS); one of them
	## unchecked (FAIL, "1 of 2"). Break: one of the counts not read, the
	## PLAIN walk not read, an unchecked row counted as checked, passed or
	## left out of the line.
	var family := _set_rows("family")
	var sliver := _set_rows("sliver", {"form": SettlingScenes.FORM_STATE, "plain": {"books_bad": 0}})
	var eruption := _set_rows("eruption", {"form": SettlingScenes.FORM_ROW, "books_checked": false,
		"books_why": "the row's state is made and edited inside EruptionScene.row"})
	var formed := _set_rows("eruption", {"form": SettlingScenes.FORM_ROW, "books_checked": true})
	var lines := [
		G.h1("family", family),
		G.h1("family", _put(family, "fill:7/16", {"books": 1})),
		G.h1("family", _put(family, "fill:7/16", {"books_bad": 1})),
		G.h1("sliver", _put(sliver, "sliver:8:1", {"plain": {"books_bad": 1}})),
		G.h1("eruption", eruption),
		G.h1("eruption", formed),
		G.h1("eruption", _put(formed, "eruption:water", {"books_checked": false, "books_why": "a reason"})),
	]
	var ok: bool = (_verdicts(lines) == ["PASS", "FAIL", "FAIL", "FAIL", "FAIL", "PASS", "FAIL"] and lines[6].contains("1 of 2 rows not checked") and lines[0].begins_with("GATE H1 family: ")
		and lines[1].contains("fill:7/16") and lines[4].contains("2 of 2 rows not checked") and lines[4].contains("EruptionScene.row"))
	return H.result("gate_h1_books", ok, "got %s" % str(lines))


static func _test_h2_bounds() -> Dictionary:
	## H2, its two halves: no pass closed by N5 (the tally's
	## passes_closed) in any scene; no assert of 7.3 fired, read as the
	## SCRIPT ERROR lines of the set's log when --gates reads the rows back
	## (the row's "script_errors"); run in the probe, the line says that
	## half is read by --gates. Rows: the sink whole (PASS, the line naming
	## --gates); sink:1 with passes_closed 1 (FAIL); every row with
	## script_errors 0 (PASS, the line giving 0) and 1 (FAIL). Break: the
	## pass count not read, the log's count not read, the line silent on
	## where the assert half is read.
	var sink := _set_rows("sink")
	var lines := [G.h2("sink", sink), G.h2("sink", _put(sink, "sink:1", {"passes_closed": 1})),
		G.h2("sink", _set_rows("sink", {"script_errors": 0})), G.h2("sink", _set_rows("sink", {"script_errors": 1}))]
	var ok: bool = (_verdicts(lines) == ["PASS", "FAIL", "PASS", "FAIL"] and lines[0].contains("--gates")
		and lines[2].contains("script errors in the set's log: 0"))
	return H.result("gate_h2_bounds", ok, "got %s" % str(lines))


static func _test_h3_fixed_point() -> Dictionary:
	## H3: every scene at rest passes the fixed-point check. Rows: the
	## family whole with fill:7/16 never at rest (rest -1, fixed -1, not
	## checked) (PASS: a scene not at rest is K1's); the same with
	## fill:6/16's fixed 0 (FAIL). Break: a scene not at rest counted as a
	## failed fixed point, or fixed not read.
	var family := _put(_set_rows("family"), "fill:7/16", {"rest": -1, "fixed": -1})
	var lines := [G.h3("family", family), G.h3("family", _put(family, "fill:6/16", {"fixed": 0}))]
	return H.result("gate_h3_fixed_point", _verdicts(lines) == ["PASS", "FAIL"], "got %s" % str(lines))


static func _test_h4_over() -> Dictionary:
	## H4: at rest no cell over a cell and a particle (the end measure's
	## over); in the pours at every tick's end too (over_ticks); in the
	## trap, at rest, and at its end no gas escaped and the gas conserved
	## (ruling R196; R199: a trap not at rest cannot show the clause and
	## fails). Rows: (a) the family whole with fill:7/16 awake and over 3
	## (PASS: at rest only); (b) fill:6/16 at rest with over 1 (FAIL); (c)
	## the pours with over_ticks 0 (PASS) and pour:Water's 1 (FAIL); (d)
	## the trap at rest with escaped 0 and gas_start = gas_end = 4_718_592
	## (PASS), escaped 1 (FAIL), one quantum of gas lost (FAIL), and the
	## ends met but not at rest (FAIL). Break: an awake scene's over
	## counted, over_ticks not read, either end check of the trap left out,
	## an awake trap passed.
	var family := _put(_set_rows("family"), "fill:7/16", {"rest": -1, "fixed": -1, "m": {"over": 3}})
	var pours := _set_rows("pours", {"over_ticks": 0})
	var trap := {"escaped": 0, "gas_start": 4_718_592, "gas_end": 4_718_592}
	var lines := [
		G.h4("family", family),
		G.h4("family", _put(family, "fill:6/16", {"m": {"over": 1}})),
		G.h4("pours", pours),
		G.h4("pours", _put(pours, "pour:Water", {"over_ticks": 1})),
		G.h4("trap", [_row("trap", "trap", trap)]),
		G.h4("trap", [_row("trap", "trap", {"escaped": 1, "gas_start": 4_718_592, "gas_end": 4_718_591})]),
		G.h4("trap", [_row("trap", "trap", {"escaped": 0, "gas_start": 4_718_592, "gas_end": 4_718_591})]),
		G.h4("trap", [_row("trap", "trap", {"escaped": 0, "gas_start": 4_718_592, "gas_end": 4_718_592, "rest": -1, "fixed": -1})]),
	]
	var want := ["PASS", "FAIL", "PASS", "FAIL", "PASS", "FAIL", "FAIL", "FAIL"]
	return H.result("gate_h4_over", _verdicts(lines) == want, "expected %s; got %s" % [str(want), str(lines)])


static func _test_h5_holes() -> Dictionary:
	## H5: at rest no hole and no short cell. Rows: the outside whole with
	## lay:2:m awake with holes 2 (PASS); lay:6:m at rest with holes 1
	## (FAIL); with short 1 (FAIL). Break: short not read, an awake scene
	## counted.
	var outside := _put(_set_rows("outside"), "lay:2:m", {"rest": -1, "fixed": -1, "m": {"holes": 2}})
	var lines := [G.h5("outside", outside), G.h5("outside", _put(outside, "lay:6:m", {"m": {"holes": 1}})),
		G.h5("outside", _put(outside, "lay:6:m", {"m": {"short": 1}}))]
	return H.result("gate_h5_holes", _verdicts(lines) == ["PASS", "FAIL", "FAIL"], "got %s" % str(lines))


static func _test_h6_order() -> Dictionary:
	## H6: the reversed walk leaves the state hash of the walk in force.
	## Rows of the set order, whole: hash 7 and hash_reversed 7 in all
	## (PASS); hash_reversed 8 in order:a3:5 (FAIL). Break: only the first
	## row compared, or the hashes not compared.
	var order := _set_rows("order", {"hash": 7, "hash_reversed": 7})
	var lines := [G.h6(order), G.h6(_put(order, "order:a3:5", {"hash_reversed": 8}))]
	return H.result("gate_h6_order", _verdicts(lines) == ["PASS", "FAIL"] and lines[0].begins_with("GATE H6 order: "), "got %s" % str(lines))


static func _test_h7_eruption() -> Dictionary:
	## H7: in the eruption's two rows no particle at VEL_CAP_Q on an axis
	## after the substep (EruptionScene.row's "capped"). Rows: capped 0 in
	## both (PASS); capped 1 in the mercury row (FAIL). Break: the second
	## row not read.
	var rows := _set_rows("eruption", {"capped": 0})
	var lines := [G.h7(rows), G.h7(_put(rows, "eruption:mercury", {"capped": 1}))]
	return H.result("gate_h7_eruption", _verdicts(lines) == ["PASS", "FAIL"], "got %s" % str(lines))


static func _test_h8_game() -> Dictionary:
	## H8: every clause of the judges of fill, fill_10, laid_scaled and
	## poured met (rest_clauses empty, its lines in the row's "clauses");
	## calm and level are not H8's. Rows: the game set whole, the four with
	## no clause and calm with one (PASS); poured with one clause (FAIL);
	## laid_scaled with no clauses read (FAIL). Break: calm read, a clause
	## not read, a row without its clauses passed.
	var game := _set_rows("game", {"clauses": PackedStringArray()})
	game = _put(game, "game:calm", {"clauses": PackedStringArray(["rest: never"])})
	var unread := []
	for row: Dictionary in game:
		var copy := row.duplicate(true)
		if copy["scene"] == "game:laid_scaled":
			copy.erase("clauses")
		unread.append(copy)
	var lines := [G.h8(game), G.h8(_put(game, "game:poured", {"clauses": PackedStringArray(["layering: water under mercury"])})), G.h8(unread)]
	return H.result("gate_h8_game", _verdicts(lines) == ["PASS", "FAIL", "FAIL"], "got %s" % str(lines))


static func _test_k1_asleep() -> Dictionary:
	## K1. The pours: both at rest within K1_POUR_TICKS (50) of the stop:
	## stop 60, rest 110 (PASS), rest 111 in one (FAIL), rest -1 (FAIL).
	## The family: at rest in K1_FAMILY_AT_REST (58) of 58 and within 50
	## ticks of the stop in K1_FAMILY_WITHIN_50 (53): the first 53 scenes
	## at rest 50 after the stop and the last 5 at 51 (PASS); the first
	## never at rest (57 at rest, FAIL); the first at 51 (58 at rest, 52
	## within: FAIL). The eight outside: 8 at rest (PASS), 7 (FAIL). The
	## slack probe: at rest by tick 60 (stop 0, rest 60: PASS; 61: FAIL).
	## Break: < for <= at any edge, the family's within count read as its
	## at-rest count, a scene never at rest counted within.
	var pours := _set_rows("pours", {"stop": 60, "rest": 110})
	var lines := [G.k1("pours", pours), G.k1("pours", _put(pours, "pour:Water", {"rest": 111})), G.k1("pours", _put(pours, "pour:Water", {"rest": -1}))]
	var names := SettlingScenes.names("family")
	var family := _set_rows("family", {"stop": 10, "rest": 60})
	for k in range(53, 58):
		family = _put(family, names[k], {"rest": 61})
	lines.append_array([G.k1("family", family), G.k1("family", _put(family, names[0], {"rest": -1})),
		G.k1("family", _put(family, names[0], {"rest": 61}))])
	var outside := _set_rows("outside")
	lines.append_array([G.k1("outside", outside), G.k1("outside", _put(outside, "thin:6:m", {"rest": -1}))])
	lines.append_array([G.k1("slack", [_row("slack", "slack", {"stop": 0, "rest": 60})]), G.k1("slack", [_row("slack", "slack", {"stop": 0, "rest": 61})])])
	var want := ["PASS", "FAIL", "FAIL", "PASS", "FAIL", "FAIL", "PASS", "FAIL", "PASS", "FAIL"]
	return H.result("gate_k1_asleep", _verdicts(lines) == want, "expected %s; got %s" % [str(want), str(lines)])


static func _test_k2_flat_one_liquid() -> Dictionary:
	## K2: at rest the surface spread at most (n - 1) * K2_STEP_Q (2 *
	## SHARE_MIN_Q - 1 = 2047) over the pool's n columns (the measure's
	## pool_columns). The pours: n 33, spread 65_504 = 32 * 2047 (PASS),
	## 65_505 in one (FAIL), at the bound but one not at rest (FAIL). The
	## heap: n 11, 20_470 (PASS), 20_471 in one (FAIL). The family, its
	## fills alone: the fills at n 7 and 12_282 = 6 * 2047 beside the
	## two-liquid scenes at 900_000 (PASS: those are K3's), one fill at
	## 12_283 (FAIL). Break: n for n - 1, < for <=, an awake scene passed,
	## the family's two-liquid scenes read.
	var pours := _set_rows("pours", {"m": {"pool_columns": 33, "spread_q": 65_504}})
	var heap := _set_rows("heap", {"m": {"pool_columns": 11, "spread_q": 20_470}})
	var lines := [G.k2("pours", pours), G.k2("pours", _put(pours, "pour:Water", {"m": {"spread_q": 65_505}})),
		G.k2("pours", _put(pours, "pour:Water", {"rest": -1, "fixed": -1})), G.k2("heap", heap),
		G.k2("heap", _put(heap, "heap:Oil", {"m": {"spread_q": 20_471}}))]
	var family := []
	for row: Dictionary in _set_rows("family"):
		family.append(_row("family", row["scene"], {"m": {"spread_q": 12_282 if str(row["scene"]).begins_with("fill:") else 900_000}}))
	lines.append_array([G.k2("family", family), G.k2("family", _put(family, "fill:6/16", {"m": {"spread_q": 12_283}}))])
	var want := ["PASS", "FAIL", "FAIL", "PASS", "FAIL", "PASS", "FAIL"]
	return H.result("gate_k2_flat_one_liquid", _verdicts(lines) == want, "expected %s; got %s" % [str(want), str(lines)])


static func _test_k3_flat_every_scene() -> Dictionary:
	## K3: the surface spread under a sixteenth of a cell (65_536 q) at
	## rest in at least K3_UNDER_SIXTEENTH (64) of the 66 scenes of the
	## family and the eight outside. Rows: the two sets whole, all at
	## 65_535 but fill:6/16 and fill:7/16 at 65_536 (PASS); fill:8/16 too
	## (FAIL); the 64 under but thin:2:m awake (FAIL: an awake scene is not
	## flat at rest). Break: <= for <, an awake scene counted, the
	## outside's rows left out (58 rows cannot reach 64).
	var rows := _set_rows("family", {"m": {"spread_q": 65_535}})
	rows.append_array(_set_rows("outside", {"m": {"spread_q": 65_535}}))
	rows = _put(_put(rows, "fill:6/16", {"m": {"spread_q": 65_536}}), "fill:7/16", {"m": {"spread_q": 65_536}})
	var lines := [G.k3(rows), G.k3(_put(rows, "fill:8/16", {"m": {"spread_q": 65_536}})), G.k3(_put(rows, "thin:2:m", {"rest": -1, "fixed": -1}))]
	return H.result("gate_k3_flat_every_scene", _verdicts(lines) == ["PASS", "FAIL", "FAIL"] and lines[0].begins_with("GATE K3 family+outside: "),
		"got %s" % str(lines))


static func _test_k4_sorted() -> Dictionary:
	## K4. The family: no unsorted amount at the end in K4_FAMILY_SORTED
	## (58) of 58 (all 0: PASS; one at 1 q: FAIL). The eight outside: the
	## worst column at most a 64th (16_384 q) in K4_OUTSIDE_SORTED (8) of 8
	## (all 16_384: PASS; one 16_385: FAIL). Break: the family read with
	## the 64th, < for <= at 16_384.
	var family := _set_rows("family")
	var outside := _set_rows("outside", {"m": {"unsorted_q": 16_384, "unsorted_columns": 1}})
	var lines := [G.k4("family", family), G.k4("family", _put(family, "a1", {"m": {"unsorted_q": 1, "unsorted_columns": 1}})),
		G.k4("outside", outside), G.k4("outside", _put(outside, "a1w", {"m": {"unsorted_q": 16_385}}))]
	return H.result("gate_k4_sorted", _verdicts(lines) == ["PASS", "FAIL", "PASS", "FAIL"], "got %s" % str(lines))


static func _test_k5_pit() -> Dictionary:
	## K5: in both pours at rest the pit cell (48, 70) holds at most a cell
	## and the cell above it is not a hole (the row's "pit": [the pit's
	## fill, 1 when the cell above is a hole]). Rows: both [ONE, 0] (PASS);
	## one [ONE + 1, 0] (FAIL); one [ONE, 1] (FAIL); one awake with [ONE,
	## 0] (FAIL). Break: < for <=, the hole not read, an awake pour passed.
	var pours := _set_rows("pours", {"pit": [ONE, 0]})
	var lines := [G.k5(pours), G.k5(_put(pours, "pour:Water", {"pit": [ONE + 1, 0]})), G.k5(_put(pours, "pour:Water", {"pit": [ONE, 1]})),
		G.k5(_put(pours, "pour:Water", {"rest": -1, "fixed": -1}))]
	return H.result("gate_k5_pit", _verdicts(lines) == ["PASS", "FAIL", "FAIL", "FAIL"], "got %s" % str(lines))


static func _heap(rests: Array, flats: Array) -> Array:
	## The heap's four rows in HEAP's order (mercury, water, acid, oil),
	## stop 0, at rest at `rests` and flat within a particle from `flats`.
	var rows := []
	var names := ["heap:Mercury", "heap:Water", "heap:Acid", "heap:Oil"]
	for k in range(4):
		rows.append(_row("heap", names[k], {"stop": 0, "rest": rests[k], "flat_from": flats[k]}))
	return rows


static func _test_k6_viscosity() -> Dictionary:
	## K6: each of the heap's four asleep within K6_TICKS (50) of its stop,
	## and neither the ticks to flat within a particle nor the ticks to
	## asleep fall from mercury to water to acid to oil. Rows: rests 5, 5,
	## 17, 50 and flats 2, 4, 4, 10 (PASS: equal is no fall); oil at 51
	## (FAIL); water flat at 1, under mercury's 2 (FAIL); water at rest at
	## 4, under mercury's 5 (FAIL). Break: < for <= at 50, a fall not
	## caught in either series, equal read as a fall.
	var lines := [G.k6(_heap([5, 5, 17, 50], [2, 4, 4, 10])), G.k6(_heap([5, 5, 17, 51], [2, 4, 4, 10])),
		G.k6(_heap([5, 5, 17, 50], [2, 1, 4, 10])), G.k6(_heap([5, 4, 17, 50], [2, 4, 4, 10]))]
	return H.result("gate_k6_viscosity", _verdicts(lines) == ["PASS", "FAIL", "FAIL", "FAIL"], "got %s" % str(lines))


static func _test_k7_motion() -> Dictionary:
	## K7: scenario 4's bubble credited no earlier than K7_BUBBLE_TICK (7)
	## and scenario 5's first landing speed above K7_LANDING_SPEED (64_210).
	## Rows: credit 7 and speed 64_211 (PASS); credit 6 (FAIL); speed
	## 64_210 (FAIL); never credited, -1 (FAIL). Break: > for >= at the
	## credit, >= for > at the speed, a bubble never credited passed.
	var lines := []
	for pair: Array in [[7, 64_211], [6, 64_211], [7, 64_210], [-1, 64_211]]:
		lines.append(G.k7([_row("motion", "motion:bubble", {"credit_tick": pair[0]}), _row("motion", "motion:wash", {"landing_speed": pair[1]})]))
	return H.result("gate_k7_motion", _verdicts(lines) == ["PASS", "FAIL", "FAIL", "FAIL"], "got %s" % str(lines))


static func _test_k8_two_liquid_pours() -> Dictionary:
	## K8: each two-liquid pour sorted from at most K8_SORTED_TICKS (30)
	## after its stop (a tick before the stop is met: R199), asleep within
	## K8_ASLEEP_TICKS (100), nothing unsorted at the end (0 q in 0
	## columns), and H1 to H5 on its row. Rows: stop 120, sorted from 150,
	## at rest 220 (PASS); sorted from 100, before the stop (PASS); 151
	## (FAIL); never sorted, -1 (FAIL); at rest 221 (FAIL); 1 q unsorted
	## (FAIL); its fixed point failed (FAIL). Break: < for <= at either
	## edge, an early tick read as never (or never as early), the end's
	## unsorted amount not read, the hard gates not read.
	var good := {"stop": 120, "sorted_from": 150, "rest": 220}
	var lines := []
	for change: Dictionary in [{}, {"sorted_from": 100}, {"sorted_from": 151}, {"sorted_from": -1}, {"rest": 221},
			{"m": {"unsorted_q": 1, "unsorted_columns": 1}}, {"fixed": 0}]:
		var fields := good.duplicate()
		fields.merge(change, true)
		lines.append(G.k8([_row("pours2", "pour2:wm", good), _row("pours2", "pour2:mw", fields)]))
	var want := ["PASS", "PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"]
	return H.result("gate_k8_two_liquid_pours", _verdicts(lines) == want, "expected %s; got %s" % [str(want), str(lines)])


static func _test_k9_window() -> Dictionary:
	## K9's window (design 10.3): no fewer substeps than the derived count
	## and at most 2 percent more, met >= derived and met * 100 <= derived
	## * 102. At derived 50: 50 is in (met == derived), 49 not (one under),
	## 51 in (5100 == 5100, the top edge exactly), 52 not (one past). At
	## the pace's 532 (mercury in water): 531 not, 532 in, 542 in (54_200
	## <= 54_264), 543 not (54_300). Break: > for >=, < for <=, the 2
	## percent taken of met.
	var got := [G.k9_within(50, 50), G.k9_within(49, 50), G.k9_within(51, 50), G.k9_within(52, 50),
		G.k9_within(531, 532), G.k9_within(532, 532), G.k9_within(542, 532), G.k9_within(543, 532)]
	var want := [true, false, true, false, false, true, true, false]
	return H.result("gate_k9_window", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _sink(change: Dictionary) -> Array:
	## The sink set's nine rows as the probe makes them, every tracer met:
	## each but oil arrived at its derived count (K9_DERIVED) and whole
	## (one particle of its placed amount, the cell's all in the floor
	## row); scene 1's first move at 13; oil, as spec 10.3 has it, not
	## arrived (arrived -1), still one particle of its placed amount (whole
	## true: the probe's whole reads the tracer, not its arrival), its
	## first move at 61 and 39 rows risen at the run's end. `change` maps a
	## scene to the fields it replaces.
	var rows := []
	for scene: String in SettlingScenes.names("sink"):
		var fields := {"arrived": int(G.K9_DERIVED.get(scene, -1)), "whole": true, "first_move": int(G.K9_FIRST_MOVE.get(scene, 1)), "risen": 0}
		if scene == G.K9_OIL:
			fields["risen"] = G.K9_OIL_ROWS
		fields.merge(change.get(scene, {}), true)
		rows.append(_row("sink", scene, fields))
	return rows


static func _test_k9_sink() -> Dictionary:
	## K9 on the sink set's rows: each tracer arrives whole within the
	## window of its derived count; scene 1's first move within the window
	## of 13. Rows: all met (PASS); mercury in water at 531 (FAIL) and at
	## 543 (FAIL); the grain not whole (FAIL); scene 1's first move at 12
	## (FAIL); mercury in oil never arrived (FAIL). Break: a scene's own
	## derived count not read, whole not read, the first move not read, an
	## arrival of -1 passed.
	var lines := [G.k9(_sink({})), G.k9(_sink({"sink:mercury_in_water": {"arrived": 531}})), G.k9(_sink({"sink:mercury_in_water": {"arrived": 543}})),
		G.k9(_sink({"sink:grain_in_water": {"whole": false}})), G.k9(_sink({"sink:1": {"first_move": 12}})),
		G.k9(_sink({"sink:mercury_in_oil": {"arrived": -1}}))]
	var want := ["PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"]
	return H.result("gate_k9_sink", _verdicts(lines) == want, "expected %s; got %s" % [str(want), str(lines)])


static func _test_k9_oil() -> Dictionary:
	## K9 on oil rising in water (spec 10.3; R199 (1)): it does not arrive
	## in the 200 ticks; it first moves within the window of 61 (derived
	## 61) and has risen at least K9_OIL_ROWS (39) rows by tick 200, and
	## its tracer is still one particle of its placed amount; no arrival
	## asked. Rows (the rest of the set met): oil as the spec describes it,
	## arrived -1, whole, first move 61, risen 39 (PASS); risen 38 (FAIL);
	## its tracer lost amount or split, whole false (FAIL); its first move
	## at 63 (6300 > 6222: FAIL). Break: an arrival asked of oil (the first
	## fails), the rows or the wholeness not read.
	var lines := [G.k9(_sink({})), G.k9(_sink({G.K9_OIL: {"risen": 38}})), G.k9(_sink({G.K9_OIL: {"whole": false}})),
		G.k9(_sink({G.K9_OIL: {"first_move": 63}}))]
	var want := ["PASS", "FAIL", "FAIL", "FAIL"]
	return H.result("gate_k9_oil", _verdicts(lines) == want, "expected %s; got %s" % [str(want), str(lines)])


static func _floors() -> Array:
	## Each gate's floor rows (PASS) and the call that reads them, as
	## [name, callable, rows]: H1 to H5 over the family, H6 to H8 over
	## their sets, K1 to K9 over theirs (K3 the family and the outside).
	var order := _set_rows("order", {"hash": 7, "hash_reversed": 7})
	var family := _set_rows("family")
	var fills := []
	for row: Dictionary in family:
		fills.append(_row("family", row["scene"], {"m": {"spread_q": 0}}))
	var both := _set_rows("family")
	both.append_array(_set_rows("outside"))
	var motion := [_row("motion", "motion:bubble", {"credit_tick": 7}), _row("motion", "motion:wash", {"landing_speed": 64_211})]
	var pours2 := _set_rows("pours2", {"stop": 120, "sorted_from": 150, "rest": 220})
	return [
		["H1", func(r: Array) -> String: return G.h1("family", r), family],
		["H2", func(r: Array) -> String: return G.h2("family", r), family],
		["H3", func(r: Array) -> String: return G.h3("family", r), family],
		["H4", func(r: Array) -> String: return G.h4("family", r), family],
		["H5", func(r: Array) -> String: return G.h5("family", r), family],
		["H6", func(r: Array) -> String: return G.h6(r), order],
		["H7", func(r: Array) -> String: return G.h7(r), _set_rows("eruption", {"capped": 0})],
		["H8", func(r: Array) -> String: return G.h8(r), _set_rows("game", {"clauses": PackedStringArray()})],
		["K1", func(r: Array) -> String: return G.k1("outside", r), _set_rows("outside")],
		["K2", func(r: Array) -> String: return G.k2("family", r), fills],
		["K3", func(r: Array) -> String: return G.k3(r), both],
		["K4", func(r: Array) -> String: return G.k4("family", r), family],
		["K5", func(r: Array) -> String: return G.k5(r), _set_rows("pours", {"pit": [ONE, 0]})],
		["K6", func(r: Array) -> String: return G.k6(r), _heap([5, 5, 17, 50], [2, 4, 4, 10])],
		["K7", func(r: Array) -> String: return G.k7(r), motion],
		["K8", func(r: Array) -> String: return G.k8(r), pours2],
		["K9", func(r: Array) -> String: return G.k9(r), _sink({})],
	]


static func _test_gates_incomplete() -> Dictionary:
	## R199 (2): no gate passes on a set it did not see whole. For each of
	## the seventeen gates, its floor rows (PASS) and the same less one
	## scene, the last of its rows (FAIL), the line saying "incomplete",
	## naming the missing scene and saying what the rows given read. Break: a gate that reads only the rows it
	## is given (a --scene run, or a set cut by its timeout, passed), or a
	## line that does not name what is missing.
	var bad := []
	for entry: Array in _floors():
		var gate: Callable = entry[1]
		var rows: Array = entry[2]
		var missing: String = rows[-1]["scene"]
		var whole := gate.call(rows) as String
		var cut := gate.call(_drop(rows, missing)) as String
		if not whole.contains(": PASS") or not cut.contains(": FAIL") or not cut.contains("incomplete") or not cut.contains(missing) \
				or not cut.contains("the rows given read "):
			bad.append("%s: whole %s | less %s: %s" % [entry[0], whole, missing, cut])
	return H.result("gates_incomplete", bad.is_empty(), "gates not met: %s" % str(bad))


static func _test_gates_absent_and_unknown() -> Dictionary:
	## Two guards of R200 (4). K3 reads the family and the outside: over
	## the family alone, whole and met, gates_of_run prints K3 and it reads
	## FAIL, incomplete, naming the outside's scenes (8 of 66 missing); with
	## the outside alone, the family's (58 of 66). A set SettlingScenes does
	## not know has no names, so no rows can show it whole: H1 over a row
	## of the set "nonesuch" reads FAIL and says the set is unknown. Break:
	## K3 left out when one of its sets has no row, an empty name list read
	## as a whole set.
	var family := _set_rows("family")
	var outside := _set_rows("outside")
	var k3_lines := []
	for rows: Array in [family, outside]:
		var found := ""
		for text: String in G.gates_of_run(rows):
			if text.begins_with("GATE K3 "):
				found = text
		k3_lines.append(found)
	var unknown := G.h1("nonesuch", [_row("nonesuch", "x")])
	var ok: bool = (k3_lines[0].contains(": FAIL (incomplete: 8 of 66") and k3_lines[0].contains("lay:2:m")
		and k3_lines[1].contains(": FAIL (incomplete: 58 of 66") and unknown.contains(": FAIL") and unknown.contains("unknown"))
	return H.result("gates_absent_and_unknown", ok, "got K3 %s; H1 %s" % [str(k3_lines), unknown])


static func _facts(ticks: int, last_on: int, rest_from: int, readings: Dictionary) -> Dictionary:
	## A run's facts as rest_clauses reads them, laid by hand: `ticks` hash
	## points; the spigot handing its rate at 0 to last_on; every substep
	## of the ticks to rest_from run, and the pool falling asleep in the
	## middle of the tick before rest_from (rows[rest_from] = [3, 9]),
	## every later tick's twelve skipped; particles moving (5) before
	## rest_from and none from it (rest_from -1: moving to the end, never
	## asleep); no gas; `readings` merged over readings that meet every
	## clause (a pool of seven columns all reached, flat, layered).
	var f := {"rows": [], "moving": [], "handed": [], "gas": []}
	for i in range(ticks):
		var row := [LiquidConstants.SUBSTEPS_PER_TICK, 0]
		if i == 0:
			row = [0, 0]
		elif rest_from >= 0 and i == rest_from:
			row = [3, 9]
		elif rest_from >= 0 and i > rest_from:
			row = [0, LiquidConstants.SUBSTEPS_PER_TICK]
		f["rows"].append(row)
		f["moving"].append(0 if rest_from >= 0 and i >= rest_from else 5)
		f["handed"].append(L.POUR_RATE_Q if i <= last_on else 0)
		f["gas"].append(0)
	var r := {"over": 0, "holes": 0, "spread_q": 0, "top_largest_q": EIGHTH, "pool_columns": 7, "top_reached": 7, "mercury_top": 69,
		"water_low": 68}
	r.merge(readings, true)
	f["readings"] = r
	return f


static func _keys(lines: PackedStringArray) -> Array:
	## Each clause line's name, the word before its first colon.
	var out := []
	for text in lines:
		out.append(text.get_slice(":", 0))
	return out


static func _test_rest_clauses_scenario_1() -> Dictionary:
	## Scenario 1's clauses (design 10.1) on fill and fill_10: within 50
	## ticks of the stop every velocity 0 and the solver asleep to the
	## run's end (counted as the judges count: fill's hash point 79 is the
	## fiftieth after its spigot's last tick, 29); no gas particle at the
	## end; no cell over; no hole. Facts (_facts): 80 hash points, the
	## spigot on to 29, at rest from 79 (the last, asleep in the middle of
	## the tick before) and every reading met: no clause. At rest from 80
	## of 90 hash points: "rest". Never at rest: "rest". A gas particle at
	## the end: "gas"; over 1: "over"; holes 1: "hole"; all three at once
	## on fill_10: the three. Break: the window counted from the spigot's
	## off tick (80 passes), the last hash point read as awake (79 fails),
	## a reading not read.
	var cases := [
		C.rest_clauses("fill", _facts(80, 29, 79, {})),
		C.rest_clauses("fill", _facts(90, 29, 80, {})),
		C.rest_clauses("fill", _facts(80, 29, -1, {})),
	]
	var gas := _facts(80, 29, 79, {})
	gas["gas"][79] = 1
	cases.append(C.rest_clauses("fill", gas))
	cases.append(C.rest_clauses("fill", _facts(80, 29, 79, {"over": 1})))
	cases.append(C.rest_clauses("fill", _facts(80, 29, 79, {"holes": 1})))
	var three := _facts(75, 9, 30, {"over": 2, "holes": 3})
	three["gas"][74] = 2
	cases.append(C.rest_clauses("fill_10", three))
	var got := []
	for lines: PackedStringArray in cases:
		got.append(_keys(lines))
	var want := [[], ["rest"], ["rest"], ["gas"], ["over"], ["hole"], ["gas", "over", "hole"]]
	return H.result("rest_clauses_scenario_1", got == want, "expected %s; got %s" % [str(want), str(cases)])


static func _test_rest_clauses_flat() -> Dictionary:
	## The flat clause in 10.1's words: the spread at most the largest
	## particle of the top rows, and at most (n - 1) * (2 * SHARE_MIN_Q -
	## 1) over the pool's n columns where the top layer reaches every one
	## of them. Readings over a met run of fill: spread 131_072 at a top
	## largest of 131_072 with the layer short of a column (6 of 7: the n
	## bound not applied): met; 131_073: "flat". The layer reaching all 7:
	## 12_282 = 6 * 2047 met, 12_283 "flat". Break: < for <= at either
	## bound, the n bound applied where the layer does not reach every
	## column, n for n - 1.
	var cases := [{"spread_q": 131_072, "top_reached": 6}, {"spread_q": 131_073, "top_reached": 6}, {"spread_q": 12_282}, {"spread_q": 12_283}]
	var got := []
	for readings: Dictionary in cases:
		got.append(_keys(C.rest_clauses("fill", _facts(80, 29, 79, readings))))
	var want := [[], ["flat"], [], ["flat"]]
	return H.result("rest_clauses_flat", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_rest_clauses_scenario_2() -> Dictionary:
	## laid_scaled's and poured's clauses: the run ends at rest (every
	## velocity 0 and the solver asleep to the end) and the layering in
	## 10.1's words, a row r with no cell above it holding a 64th or more
	## of mercury and none below it a 64th or more of water: the lowest
	## such water row (water_low) at or above the highest such mercury row
	## (mercury_top). Facts: laid_scaled at rest from 60 of 100 with water
	## low 68 and mercury top 68 (one row holds both, r = 68): none;
	## water_low 69 (a 64th of water under the mercury's top): "layering";
	## poured never at rest and no mercury at all (mercury_top at the
	## grid's height): "rest" alone. Break: water_low < mercury_top for <=,
	## the rest read within a window (laid_scaled has no spigot).
	var cases := [
		C.rest_clauses("laid_scaled", _facts(100, -1, 60, {"water_low": 68, "mercury_top": 68})),
		C.rest_clauses("laid_scaled", _facts(100, -1, 60, {"water_low": 69, "mercury_top": 68})),
		C.rest_clauses("poured", _facts(90, 39, -1, {"water_low": 68, "mercury_top": 72})),
	]
	var got := []
	for lines: PackedStringArray in cases:
		got.append(_keys(lines))
	var want := [[], ["layering"], ["rest"]]
	return H.result("rest_clauses_scenario_2", got == want, "expected %s; got %s" % [str(want), str(cases)])


static func _test_rest_readings_layering() -> Dictionary:
	## rest_readings' layering on a state laid by hand: a 3x6 walled state,
	## one open column x = 1, rows 1 to 4. Row 1: 16_383 of mercury (under
	## a 64th, 16_384: not counted) and 500_000 of water; row 2: water ONE;
	## row 3: 16_384 of mercury (a 64th: counted) and water 1000; row 4:
	## mercury ONE less 16_383 and 16_383 of water (not counted). So the
	## highest row holding a 64th of mercury is 3 (mercury_top) and the
	## lowest holding a 64th of water is 2 (row 3's 1000 and row 4's
	## 16_383 are under it: water_low 2): layered, r = 2 or 3. With row
	## 4's water at 16_384 (its mercury ONE less that) water_low is 4 > 3:
	## not layered.
	## Break: > for >= at the 64th (row 1's mercury counted: mercury_top
	## 1), the threshold left out (row 3's 1000 of water counted, water_low
	## 3; row 4's 16_383 counted, 4).
	var got := []
	for low_water: int in [16_383, 16_384]:
		var s := L.state(3, 6)
		L.lay(s, 4, H.MERCURY, LIQUID, [16_383])
		L.lay(s, 4, H.WATER, LIQUID, [500_000])
		L.lay(s, 7, H.WATER, LIQUID, [ONE])
		L.lay(s, 10, H.MERCURY, LIQUID, [16_384])
		L.lay(s, 10, H.WATER, LIQUID, [1000])
		L.lay(s, 13, H.MERCURY, LIQUID, [ONE - low_water])
		L.lay(s, 13, H.WATER, LIQUID, [low_water])
		var r := C.rest_readings(s)
		got.append([r["mercury_top"], r["water_low"]])
	var want := [[3, 2], [3, 4]]
	return H.result("rest_readings_layering", got == want, "expected [mercury_top, water_low] %s; got %s" % [str(want), str(got)])
