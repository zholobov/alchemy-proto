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
##
## Amendment 1 of the settling design (2026-12-14, 8.1 to 8.8; the plan
## amendment's Task A2): K8's four readings (C22), K10 over the set
## `rows` (C20), H4's verdicts of the sealed box (C14) and of the trap's
## corridor (C15), and the layering clause of scenario 2 read by the
## laws' grain (C12) inside scenario 2's own window (C13).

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
		_test_gates_k8_four_readings(),
		_test_k9_window(),
		_test_k9_sink(),
		_test_k9_oil(),
		_test_gates_k10_reads_sleep_and_the_row(),
		_test_gates_h4_sealed_reads_its_rows(),
		_test_gates_h4_trap_reads_a_cell(),
		_test_gates_h4_pours_read_a_quarter(),
		_test_gates_h4_pours2_read_the_accepted_figure(),
		_test_gates_h4_tick_end_rows_read_by_set(),
		_test_gates_c31_still_by(),
		_test_gates_c31_ends_quiet(),
		_test_gates_k6_prints_never(),
		_test_gates_c31_reads_past(),
		_test_gates_incomplete(),
		_test_gates_absent_and_unknown(),
		_test_rest_clauses_scenario_1(),
		_test_rest_clauses_flat(),
		_test_rest_clauses_layering_reads_the_grain(),
		_test_rest_clauses_window_is_scenario_2s(),
		_test_rest_readings_layering(),
	]


static func _measure(fields: Dictionary) -> Dictionary:
	## A row's end measure (SettlingMeasure.measure_state's keys the gates
	## read) with every figure met: no over, hole or short cell, a flat
	## surface over a pool of seven columns all reached, nothing unsorted,
	## no live particle with a velocity word not 0 (nonzero, K8's end);
	## `fields` replaces what the test is about.
	var m := {"over": 0, "holes": 0, "short": 0, "spread_q": 0, "top_largest_q": EIGHTH, "pool_columns": 7, "top_reached": 7,
		"unsorted_q": 0, "unsorted_columns": 0, "nonzero": 0}
	m.merge(fields, true)
	return m


static func _row(set_name: String, scene: String, fields: Dictionary = {}) -> Dictionary:
	## A row of a scene's run with every figure met: stopped at tick 10,
	## sorted from 20, the picture still and no velocity from 25
	## (still_from, motion0_from: amendment 3, C31) in a run of 1001 ticks
	## (ticks_run: its last picture tick 1000) which went on 100 ticks past
	## its rest (past: Task F5's review, M8), at rest from 30 with
	## its fixed point held, the books whole, no pass closed, the end
	## measure of _measure. A key "m" in `fields` is merged into the
	## measure; any other replaces the row's.
	var row := {"set": set_name, "scene": scene, "stop": 10, "sorted_from": 20, "rest": 30, "fixed": 1, "books": 0, "books_bad": 0,
		"passes_closed": 0, "still_from": 25, "motion0_from": 25, "ticks_run": 1001, "past": 100, "m": _measure({})}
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


static func _erased(rows: Array, scene: String, key: String) -> Array:
	## A copy of rows with `key` taken from the row of `scene`; a key
	## "m.<name>" is taken from that row's end measure.
	var out := []
	for row: Dictionary in rows:
		var copy := row.duplicate(true)
		if copy["scene"] == scene:
			if key.begins_with("m."):
				copy["m"].erase(key.substr(2))
			else:
				copy.erase(key)
		out.append(copy)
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
	## stage whose books moved (books_bad, the second walk's too) in any
	## scene; a row that could not be checked (books_checked false) is not
	## counted as checked and the line says how many and why. Rows: the
	## family whole (PASS); fill:7/16 with books 1 (FAIL) and with
	## books_bad 1 (FAIL); the sliver whole with one row's second walk at
	## books_bad 1 (FAIL); the eruption's two rows unchecked (FAIL: H1
	## does not pass on rows it did not check, R200; the line saying "2 of
	## 2 rows not checked" and why); both checked (PASS); one of them
	## unchecked (FAIL, "1 of 2"). Break: one of the counts not read, the
	## second walk not read, an unchecked row counted as checked, passed or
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
	## over); in the pours at every tick's end too, by C33's reading (held
	## by gates_h4_pours_read_a_quarter); in the
	## trap, at rest, and at its end no gas escaped and the gas conserved
	## (ruling R196; R199: a trap not at rest cannot show the clause and
	## fails). Rows: (a) the family whole with fill:7/16 awake and over 3
	## (PASS: at rest only); (b) fill:6/16 at rest with over 1 (FAIL); (c)
	## the pours with their fullest cell at a cell (PASS) and pour:Water's
	## over 1 at rest (FAIL); (d)
	## the trap at rest with escaped 0 and gas_start = gas_end = 4_718_592
	## (PASS), escaped 1 (FAIL), one quantum of gas lost (FAIL), and the
	## ends met but not at rest (FAIL); each trap row carries its fullest
	## corridor cell at a cell (corridor_most_q FRAC_ONE: C15's reading,
	## held by gates_h4_trap_reads_a_cell). Break: an awake scene's over
	## counted, the pours' over at rest not read, either end check of the
	## trap left out, an awake trap passed.
	var family := _put(_set_rows("family"), "fill:7/16", {"rest": -1, "fixed": -1, "m": {"over": 3}})
	var pours := _set_rows("pours", {"fill_most_tick": [ONE, 40]})
	var trap := {"escaped": 0, "gas_start": 4_718_592, "gas_end": 4_718_592, "corridor_most_q": ONE}
	var lines := [
		G.h4("family", family),
		G.h4("family", _put(family, "fill:6/16", {"m": {"over": 1}})),
		G.h4("pours", pours),
		G.h4("pours", _put(pours, "pour:Water", {"m": {"over": 1}})),
		G.h4("trap", [_row("trap", "trap", trap)]),
		G.h4("trap", [_row("trap", "trap", {"escaped": 1, "gas_start": 4_718_592, "gas_end": 4_718_591, "corridor_most_q": ONE})]),
		G.h4("trap", [_row("trap", "trap", {"escaped": 0, "gas_start": 4_718_592, "gas_end": 4_718_591, "corridor_most_q": ONE})]),
		G.h4("trap", [_row("trap", "trap", {"escaped": 0, "gas_start": 4_718_592, "gas_end": 4_718_592, "corridor_most_q": ONE, "rest": -1, "fixed": -1})]),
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
	## K1: the pours each still within K1_POUR_TICKS (50) of the stop; the
	## family still within 50 ticks of the stop in K1_FAMILY_WITHIN_50 (58,
	## the record's count; the design's floor 53); the slack probe within
	## K1_SLACK_TICKS (60). Amendment 3, C31 (the design's 8.1): a clause
	## that names the tick of a sleep is met when the scene is still by it, its
	## still_from - stop and its motion0_from - stop both at most the
	## clause's ticks; the line prints the three times (still, no velocity,
	## asleep) and says "met by C31" where the sleep alone is late; at rest
	## by the run's end is a record (the scenes still and not asleep listed
	## by name), and a scene that ends not still (motion0_from -1) fails.
	## The pours, stop 60, each still and with no velocity from 110: at rest
	## 110 (PASS); 111 in one, or never (PASS, "met by C31", the times
	## printed "still +50, no velocity +50, asleep +51"); still from 111 in
	## one (FAIL); no velocity from 111 (FAIL); a velocity at the end,
	## motion0_from -1 (FAIL). The family, all at 60 after a stop of 10
	## (PASS); the first still from 61 (FAIL: 57 within); the first never
	## asleep but still at 60 (PASS, listed as still and not asleep); the
	## first never asleep with a velocity at its end (FAIL, named as not
	## still at the end). The outside: whole (PASS); thin:6:m never asleep
	## and still (PASS, listed); and not still (FAIL). The slack probe,
	## stop 0: still at 60, asleep at 61 (PASS, met by C31); still at 61
	## (FAIL). Break: < for <= at either measure, the sleep still read as
	## the verdict, a velocity at the end passed, the times not printed.
	var still := {"stop": 60, "rest": 110, "still_from": 110, "motion0_from": 110}
	var pours := _set_rows("pours", still)
	var lines := [G.k1("pours", pours), G.k1("pours", _put(pours, "pour:Water", {"rest": 111})), G.k1("pours", _put(pours, "pour:Water", {"rest": -1})),
		G.k1("pours", _put(pours, "pour:Water", {"still_from": 111})), G.k1("pours", _put(pours, "pour:Water", {"motion0_from": 111})),
		G.k1("pours", _put(pours, "pour:Water", {"rest": -1, "motion0_from": -1}))]
	var names := SettlingScenes.names("family")
	var family := _set_rows("family", {"stop": 10, "rest": 60, "still_from": 60, "motion0_from": 60})
	lines.append_array([G.k1("family", family), G.k1("family", _put(family, names[0], {"still_from": 61})),
		G.k1("family", _put(family, names[0], {"rest": -1, "fixed": -1})), G.k1("family", _put(family, names[0], {"rest": -1, "fixed": -1, "motion0_from": -1}))])
	var outside := _set_rows("outside")
	lines.append_array([G.k1("outside", outside), G.k1("outside", _put(outside, "thin:6:m", {"rest": -1, "fixed": -1})),
		G.k1("outside", _put(outside, "thin:6:m", {"rest": -1, "fixed": -1, "motion0_from": -1}))])
	lines.append_array([G.k1("slack", [_row("slack", "slack", {"stop": 0, "rest": 61, "still_from": 60, "motion0_from": 60})]),
		G.k1("slack", [_row("slack", "slack", {"stop": 0, "rest": 60, "still_from": 61, "motion0_from": 60})])])
	var want := ["PASS", "PASS", "PASS", "FAIL", "FAIL", "FAIL", "PASS", "FAIL", "PASS", "FAIL", "PASS", "PASS", "FAIL", "PASS", "FAIL"]
	var ok: bool = (_verdicts(lines) == want and not lines[0].contains("met by C31") and lines[1].contains("met by C31")
		and lines[1].contains("still +50, no velocity +50, asleep +51") and lines[2].contains("asleep never") and lines[8].contains(names[0])
		and lines[8].contains("still and not asleep") and lines[9].contains("not still at the end") and lines[9].contains(names[0])
		and lines[11].contains("thin:6:m") and lines[13].contains("met by C31"))
	return H.result("gate_k1_asleep", ok, "expected %s, the lines saying \"met by C31\" with the times where the sleep alone is late and naming the scenes still and not asleep and not still at the end; got %s" % [
		str(want), str(lines)])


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
	## rest in at least K3_UNDER_SIXTEENTH (66, the record's count; the
	## design's floor 64) of the 66 scenes of the family and the eight
	## outside. Rows: the two sets whole, all at 65_535 (PASS); fill:6/16
	## at 65_536 (FAIL); all under but thin:2:m awake (FAIL: an awake
	## scene is not flat at rest). Break: <= for <, an awake scene
	## counted, the outside's rows left out (58 rows cannot reach 66).
	var rows := _set_rows("family", {"m": {"spread_q": 65_535}})
	rows.append_array(_set_rows("outside", {"m": {"spread_q": 65_535}}))
	var lines := [G.k3(rows), G.k3(_put(rows, "fill:6/16", {"m": {"spread_q": 65_536}})), G.k3(_put(rows, "thin:2:m", {"rest": -1, "fixed": -1}))]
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
	## K5: in both pours at rest the pit cell (48, 70) holds less than a
	## cell and the dead band, FRAC_ONE + SHARE_MIN_Q = 1_049_600 q
	## (amendment 3, C32), and the cell above it is not a hole (the row's
	## "pit": [the pit's fill, 1 when the cell above is a hole]). Rows:
	## both [1_049_599, 0] (PASS); one [1_049_600, 0] (FAIL); one [ONE, 1]
	## (FAIL); one awake with [ONE, 0] (FAIL). Break: <= for <, the bound
	## left at a cell (the first fails), the hole not read, an awake pour
	## passed.
	var pours := _set_rows("pours", {"pit": [1_049_599, 0]})
	var lines := [G.k5(pours), G.k5(_put(pours, "pour:Water", {"pit": [1_049_600, 0]})), G.k5(_put(pours, "pour:Water", {"pit": [ONE, 1]})),
		G.k5(_put(pours, "pour:Water", {"rest": -1, "fixed": -1, "pit": [ONE, 0]}))]
	var ok: bool = _verdicts(lines) == ["PASS", "FAIL", "FAIL", "FAIL"] and ONE + LiquidConstants.SHARE_MIN_Q == 1_049_600
	return H.result("gate_k5_pit", ok, "got %s" % str(lines))


static func _heap(rests: Array, flats: Array, stills: Array = [5, 5, 17, 50]) -> Array:
	## The heap's four rows in HEAP's order (mercury, water, acid, oil),
	## stop 0, at rest at `rests`, flat within a particle from `flats`, and
	## the picture still and no velocity from `stills` (amendment 3, C31;
	## -1 in `stills` is a velocity at the run's end: motion0_from -1).
	var rows := []
	var names := ["heap:Mercury", "heap:Water", "heap:Acid", "heap:Oil"]
	for k in range(4):
		var still: int = stills[k]
		rows.append(_row("heap", names[k], {"stop": 0, "rest": rests[k], "fixed": 1 if int(rests[k]) >= 0 else -1, "flat_from": flats[k],
			"still_from": maxi(still, 0), "motion0_from": still}))
	return rows


static func _test_k6_viscosity() -> Dictionary:
	## K6: each of the heap's four still within K6_TICKS (50) of its stop
	## (amendment 3, C31: still_from and motion0_from at most 50 after the
	## stop; the line printing the three times and "met by C31" where the
	## sleep alone is late), and neither the ticks to flat within a
	## particle nor the ticks to asleep fall from mercury to water to acid
	## to oil (the order clause stays on those two: never asleep is later
	## than any tick); at rest by the run's end a record, a scene that ends
	## not still failing. Rows: rests 5, 5, 17, 50, still at the same
	## ticks, flats 2, 4, 4, 10 (PASS: equal is no fall); oil asleep at 51,
	## still at 50 (PASS, met by C31); oil still at 51 (FAIL); oil with no
	## velocity from 51 only (FAIL); water flat at 1, under mercury's 2
	## (FAIL); water at rest at 4, under mercury's 5 (FAIL: the order on
	## the ticks to asleep stands); mercury never asleep, still at 5 (FAIL:
	## never is later than water's 5); oil never asleep, still at 50 (PASS,
	## listed as still and not asleep); oil never asleep with a velocity at
	## the end (FAIL). Break: < for <= at 50, a fall not caught in either
	## series, equal read as a fall, the sleep still the verdict at 50,
	## never read as early.
	var lines := [G.k6(_heap([5, 5, 17, 50], [2, 4, 4, 10])), G.k6(_heap([5, 5, 17, 51], [2, 4, 4, 10])),
		G.k6(_heap([5, 5, 17, 50], [2, 4, 4, 10], [5, 5, 17, 51])), G.k6(_put(_heap([5, 5, 17, 50], [2, 4, 4, 10]), "heap:Oil", {"motion0_from": 51})),
		G.k6(_heap([5, 5, 17, 50], [2, 1, 4, 10])), G.k6(_heap([5, 4, 17, 50], [2, 4, 4, 10])), G.k6(_heap([-1, 5, 17, 50], [2, 4, 4, 10])),
		G.k6(_heap([5, 5, 17, -1], [2, 4, 4, 10])), G.k6(_heap([5, 5, 17, -1], [2, 4, 4, 10], [5, 5, 17, -1]))]
	var want := ["PASS", "PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "PASS", "FAIL"]
	var ok: bool = (_verdicts(lines) == want and lines[1].contains("met by C31") and lines[1].contains("still +50, no velocity +50, asleep +51")
		and lines[7].contains("still and not asleep") and lines[8].contains("not still at the end"))
	return H.result("gate_k6_viscosity", ok, "expected %s; got %s" % [str(want), str(lines)])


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


static func _test_gates_k8_four_readings() -> Dictionary:
	## K8 under C22 (amendment 8.8), the stop the second pour's: (a) sorted
	## from at most K8_SORTED_TICKS (30) after the stop (a tick before the
	## stop is met: R199); (b) no live particle with a velocity word not 0
	## at the end of any tick from the stop + K8_STILL_TICKS (50) to the
	## run's end, read as the row's last_nonzero (the last such tick, -1
	## for none) at most stop + 49; (c) asleep by the run's end (rest at 0
	## or more); (d) the ticks from the stop to the sleep against
	## K8_ASLEEP_TICKS (100), in the line and no verdict; and, as in force,
	## nothing unsorted at the end and H1 to H5 on its row. Clause (b) is
	## read twice (fix round 1 of Task A2): last_nonzero at most stop + 49
	## and the run's end measure with no such particle (m's nonzero 0), so a
	## run cut at a held rest before stop + 50, its velocities frozen by the
	## skip, does not pass; a row without either reading fails. Rows, with
	## the stop at 120 and pour2:wm met throughout: pour2:mw sorted from
	## 150, last_nonzero 169, at rest 220 (PASS); sorted from 100, before
	## the stop (PASS); 151 = 120 + 31 (FAIL); never sorted, -1 (FAIL);
	## last_nonzero 170 = 120 + 50, a velocity at the end of the 50th tick
	## after the stop (FAIL); last_nonzero -1, no velocity at any tick's end
	## (PASS); no last_nonzero read (FAIL: the clause is not passed on a row
	## that does not carry it); never asleep, rest -1 (PASS under C31,
	## below); at rest 230, 110 after the stop (PASS, met by C31), the line saying
	## "asleep +110 (the design's 100: over)"; 1 q unsorted (FAIL); its
	## fixed point failed (FAIL); a run ended at tick 140 (asleep from 120,
	## held 20), last_nonzero 140 and m's nonzero 3 at its end (FAIL); the
	## same with nonzero 0 and last_nonzero 139 (PASS); no m nonzero read
	## (FAIL); no unsorted_q read and no unsorted_columns read in m (FAIL
	## each: a missing figure is not a 0). Break: < for <= at either edge,
	## the sleep bound still a verdict (230 fails), the still clause not
	## read (170 passes), the end's velocities not read (the run ended at
	## 140 passes), a missing reading passed, a pour never asleep passed,
	## the end's unsorted amount or the hard gates not read.
	## Amendment 3, C31 (the design's 8.1): (c) and (d) are clauses that
	## name a sleep. (d) is met when the pour is still by the stop + 100:
	## still_from - stop and motion0_from - stop both at most
	## K8_ASLEEP_TICKS, the line saying "met by C31" where the sleep alone is
	## late; (c), at rest by the run's end, is a record, the pour still and
	## not asleep listed by name, and one that ends not still (motion0_from
	## -1) failing. The good row is still from 200 and has no velocity from
	## 170. So, beside the rows above: never asleep (PASS now, listed); at
	## rest 230 (PASS, "met by C31"); still from 221 (FAIL); still from 220
	## at rest 230 (PASS: the bound); no velocity from 221 only (FAIL);
	## never asleep with a velocity at the end (FAIL, "not still at the
	## end"); no still_from read (FAIL, the key named). Break: < for <= at
	## 100, the sleep still the verdict, (d) left without a verdict (221
	## passes), a pour that ends moving passed. Each row carries its
	## fullest cell at a tick's end at a cell (fill_most_tick), since H4,
	## which K8 reads on each row, reads the two-liquid pours at tick ends
	## (2026-12-27, ruling R444: gates_h4_pours2_read_the_accepted_figure).
	var good := {"stop": 120, "sorted_from": 150, "last_nonzero": 169, "rest": 220, "still_from": 200, "motion0_from": 170, "fill_most_tick": [ONE, 40]}
	var cut := {"sorted_from": 130, "rest": 120, "ticks_run": 141, "still_from": 130}
	var lines := []
	for change: Dictionary in [{}, {"sorted_from": 100}, {"sorted_from": 151}, {"sorted_from": -1}, {"last_nonzero": 170}, {"last_nonzero": -1},
			{"last_nonzero": null}, {"rest": -1, "fixed": -1}, {"rest": 230}, {"m": {"unsorted_q": 1, "unsorted_columns": 1}}, {"fixed": 0},
			cut.merged({"last_nonzero": 140, "motion0_from": -1, "m": {"nonzero": 3}}), cut.merged({"last_nonzero": 139, "motion0_from": 140, "m": {"nonzero": 0}}),
			{"m": {"nonzero": null}}, {"m": {"unsorted_q": null}}, {"m": {"unsorted_columns": null}}, {"still_from": 221}, {"still_from": 220, "rest": 230},
			{"motion0_from": 221}, {"rest": -1, "fixed": -1, "motion0_from": -1}, {"still_from": null}]:
		var fields := good.duplicate()
		fields.merge(change, true)
		var pair := [_row("pours2", "pour2:wm", good), _row("pours2", "pour2:mw", fields)]
		for key: String in change:
			if change[key] == null:
				pair = _erased(pair, "pour2:mw", key)
		var in_m: Dictionary = change.get("m", {})
		for key: String in in_m:
			if in_m[key] == null:
				pair = _erased(pair, "pour2:mw", "m." + key)
		lines.append(G.k8(pair))
	var want := ["PASS", "PASS", "FAIL", "FAIL", "FAIL", "PASS", "FAIL", "PASS", "PASS", "FAIL", "FAIL", "FAIL", "PASS", "FAIL", "FAIL", "FAIL",
		"FAIL", "PASS", "FAIL", "FAIL", "FAIL"]
	var ok: bool = (_verdicts(lines) == want and lines[8].contains("asleep +110 (the design's 100: over)") and lines[8].contains("met by C31")
		and not lines[0].contains("met by C31") and lines[7].contains("still and not asleep") and lines[19].contains("not still at the end")
		and lines[20].contains("still_from"))
	return H.result("gates_k8_four_readings", ok, "expected %s, the line of rest 230 saying \"asleep +110 (the design's 100: over)\" and \"met by C31\", the pour never asleep listed and the one moving at its end named; got %s" % [
		str(want), str(lines)])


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


static func _rows_set(fields: Dictionary = {}) -> Array:
	## The set `rows` whole (SettlingScenes.names), each row asleep, still
	## and with no velocity from K10_ASLEEP_BY (100) (amendment 3, C31) with
	## nothing of the lower substance above its
	## interface row (above_q 0), the two records marked as the probe marks
	## them ("record": true); `fields` over every row.
	var rows := []
	for scene in SettlingScenes.names("rows"):
		var row := _row("rows", scene, {"stop": 0, "asleep_from": 100, "above_q": 0, "still_from": 100, "motion0_from": 100})
		if scene.begins_with("rows:rec:"):
			row["record"] = true
		for key: String in fields:
			row[key] = fields[key]
		rows.append(row)
	return rows


static func _test_gates_k10_reads_sleep_and_the_row() -> Dictionary:
	## K10 (amendment 8.7, C20): every scene of the set `rows` but the two
	## records asleep from a tick at or before 100 through the run's end
	## (the row's asleep_from: the first tick of the last unbroken run of
	## wholly skipped ticks that reaches the run's end, -1 for none, so a
	## scene that sleeps and wakes inside the run reads -1) and not one
	## quantum of the lower substance above its interface row at the end
	## (above_q 0). The set holds nineteen scenes. Rows: all nineteen at
	## asleep_from 100 and above_q 0 (PASS: 100 is at the bound); one at
	## 101 and one at -1, it woke (each PASS under C31, below); one with
	## above_q 1 (FAIL);
	## the record rows:rec:acid_water at asleep_from -1 and above_q 5
	## (PASS: a record has no verdict of K10's); the set less
	## rows:drop:eighth (FAIL, "incomplete", naming it). Fix round 1 of
	## Task A2: a record is known by its name (SettlingScenes.rows_record),
	## not by the row's own "record": rows:rec:water_oil without the key at
	## asleep_from -1 (PASS), rows:mix:3:5:half with "record": true laid in
	## it at asleep_from -1 (FAIL: judged all the same); rows:drop:layer
	## without asleep_from (FAIL) and without above_q (FAIL); the eight
	## scenes the as-built run did not meet (the seven mixes but the floor,
	## and rows:film:0:4:oil) failing at once, the line's "not met:" naming
	## all eight and no "...". Break: < for <= at 100, -1 read as early,
	## the row's above_q not read or read with a tolerance, a record judged,
	## a row's own mark exempting it, a missing reading passed, the list
	## cut at six, a set not seen whole passed.
	## Amendment 3, C31 (the design's 8.1): the sleep by 100 is met when the
	## scene is still by 100 (still_from - stop and motion0_from - stop at
	## most 100, the stop 0), the line saying "met by C31" where the sleep
	## alone is late; asleep at the run's end is a record, the scenes still
	## and not asleep listed by name, one that ends not still failing (the
	## records excepted: no verdict of K10's). So the rows above read: one
	## asleep from 101 still at 100 (PASS, met by C31); one still from 101
	## (FAIL); one with no velocity from 101 only (FAIL); one that woke,
	## asleep_from -1, still at 100 (PASS, listed); one that woke with a
	## velocity at the end (FAIL, "not still at the end"); a record awake
	## and moving (PASS); rows:mix:3:5:half marked a record by its row,
	## awake and moving (FAIL); a row without still_from (FAIL, naming it);
	## the eight unmet still from 101.
	var rows := _rows_set()
	var eight: PackedStringArray = ["rows:mix:3:5:half", "rows:mix:3:5:alt", "rows:mix:1:7:half", "rows:mix:0:8:half", "rows:mix:3:5:surface",
		"rows:mix:3:5:oil", "rows:mix:3:5:iron", "rows:film:0:4:oil"]
	var unmet := rows
	for scene in eight:
		unmet = _put(unmet, scene, {"asleep_from": -1, "still_from": 101})
	var moving := {"asleep_from": -1, "motion0_from": -1}
	var lines := [
		G.k10(rows),
		G.k10(_put(rows, "rows:mix:3:5:alt", {"asleep_from": 101})),
		G.k10(_put(rows, "rows:film:0:4", {"asleep_from": -1})),
		G.k10(_put(rows, "rows:drop:oil", {"above_q": 1})),
		G.k10(_put(rows, "rows:rec:acid_water", {"asleep_from": -1, "motion0_from": -1, "above_q": 5})),
		G.k10(_drop(rows, "rows:drop:eighth")),
		G.k10(_erased(_put(rows, "rows:rec:water_oil", moving), "rows:rec:water_oil", "record")),
		G.k10(_put(rows, "rows:mix:3:5:half", {"asleep_from": -1, "motion0_from": -1, "record": true})),
		G.k10(_erased(rows, "rows:drop:layer", "asleep_from")),
		G.k10(_erased(rows, "rows:drop:layer", "above_q")),
		G.k10(unmet),
		G.k10(_put(rows, "rows:mix:3:5:alt", {"still_from": 101})),
		G.k10(_put(rows, "rows:mix:3:5:alt", {"motion0_from": 101})),
		G.k10(_put(rows, "rows:film:0:4", moving)),
		G.k10(_erased(rows, "rows:drop:layer", "still_from")),
	]
	var want := ["PASS", "PASS", "PASS", "FAIL", "PASS", "FAIL", "PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"]
	var listed := Array(lines[10].get_slice("not met: ", 1).trim_suffix(")").split(", "))
	listed.sort()
	var expected := Array(eight)
	expected.sort()
	var ok: bool = (rows.size() == 19 and _verdicts(lines) == want and lines[0].begins_with("GATE K10 rows: ") and lines[5].contains("incomplete")
		and lines[5].contains("rows:drop:eighth") and listed == expected and lines[1].contains("met by C31") and not lines[0].contains("met by C31")
		and lines[2].contains("still and not asleep: rows:film:0:4") and lines[13].contains("not still at the end: rows:film:0:4")
		and lines[14].contains("still_from"))
	return H.result("gates_k10_reads_sleep_and_the_row", ok, "expected 19 rows (got %d), %s and the eight named %s; got %s, named %s" % [rows.size(),
		str(want), str(expected), str(lines), str(listed)])


static func _test_gates_h4_sealed_reads_its_rows() -> Dictionary:
	## H4's verdict of the sealed box (amendment 8.3, C14: a closed region
	## laid with more than its room, the design's 7.4): at rest, no cell
	## under a cell (sealed_least_q, the least fill of an open cell, at
	## least FRAC_ONE) and in each row the fills differing by at most
	## (n - 1) * (2 * SHARE_MIN_Q - 1) over its n cells: n = 6 columns,
	## 5 * (2 * 1024 - 1) = 5 * 2047 = 10_235 q; the row's over is not read
	## (the excess rests over a cell by design). Rows: the odd set whole,
	## odd:sealed at rest with least FRAC_ONE and spreads [7985, 8011, 958,
	## 0] (the as-built figures) and over 1 (PASS); a spread of 10_235, at
	## the bound (PASS); 10_236 (FAIL); least FRAC_ONE - 1 (FAIL); not at
	## rest (FAIL). Fix round 1 of Task A2: the verdict is the scene's,
	## odd:sealed by its name, not the row's keys: the row without
	## sealed_spreads (FAIL, the line naming the key; the over 0 not read
	## in its place), without sealed_least_q (FAIL, naming it), and with
	## three spreads for the box's SEALED_ROWS (4) rows (FAIL: a row of the
	## box not read). Break: the over still read (the first fails), < for
	## <= at the bound, n for n - 1, the least not read, an awake box
	## passed, a row without its readings judged by over, a short list of
	## spreads passed.
	var odd := _set_rows("odd")
	var sealed := {"sealed_least_q": ONE, "sealed_spreads": [7985, 8011, 958, 0], "m": {"over": 1}}
	var lines := [
		G.h4("odd", _put(odd, "odd:sealed", sealed)),
		G.h4("odd", _put(odd, "odd:sealed", {"sealed_least_q": ONE, "sealed_spreads": [7985, 10_235, 958, 0]})),
		G.h4("odd", _put(odd, "odd:sealed", {"sealed_least_q": ONE, "sealed_spreads": [7985, 10_236, 958, 0]})),
		G.h4("odd", _put(odd, "odd:sealed", {"sealed_least_q": ONE - 1, "sealed_spreads": [7985, 8011, 958, 0]})),
		G.h4("odd", _put(odd, "odd:sealed", {"sealed_least_q": ONE, "sealed_spreads": [7985, 8011, 958, 0], "rest": -1, "fixed": -1})),
		G.h4("odd", _put(odd, "odd:sealed", {"sealed_least_q": ONE})),
		G.h4("odd", _put(odd, "odd:sealed", {"sealed_spreads": [7985, 8011, 958, 0]})),
		G.h4("odd", _put(odd, "odd:sealed", {"sealed_least_q": ONE, "sealed_spreads": [7985, 8011, 958]})),
	]
	var want := ["PASS", "PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"]
	var ok: bool = _verdicts(lines) == want and lines[5].contains("sealed_spreads") and lines[6].contains("sealed_least_q")
	return H.result("gates_h4_sealed_reads_its_rows", ok, "expected %s, the sixth naming sealed_spreads and the seventh sealed_least_q; got %s" % [
		str(want), str(lines)])


static func _test_gates_h4_trap_reads_a_cell() -> Dictionary:
	## H4's trap clause (amendment 8.4, C15): at rest the fullest corridor
	## cell holds at most a cell (the row's corridor_most_q), beside the
	## clause in force (no gas escaped, the gas conserved, at rest). The
	## mutant without C11 leaves one cell bunched at 1_572_864 q, which the
	## old reading (over a cell and a particle of 786_432) passed. Rows:
	## corridor_most_q 1_048_576 = FRAC_ONE (PASS); 1_048_577 (FAIL). Fix
	## round 1 of Task A2: the verdict is the scene's, the trap by its
	## name, not the row's keys: a trap row without corridor_most_q at rest
	## with over 0 (FAIL, the line naming the key: the old over is not read
	## in its place, as a pre-A2 log's row would be), and one without
	## gas_start (FAIL, naming it: the gas clause is not skipped). Break: <
	## for <=, the reading left out (the second passes), the over read for
	## a row without the key, the gas clause keyed on the row.
	var trap := {"escaped": 0, "gas_start": 4_718_592, "gas_end": 4_718_592, "corridor_most_q": ONE}
	var lines := []
	for most: int in [ONE, ONE + 1]:
		var fields := trap.duplicate()
		fields["corridor_most_q"] = most
		lines.append(G.h4("trap", [_row("trap", "trap", fields)]))
	lines.append(G.h4("trap", _erased([_row("trap", "trap", trap)], "trap", "corridor_most_q")))
	lines.append(G.h4("trap", _erased([_row("trap", "trap", trap)], "trap", "gas_start")))
	var ok: bool = _verdicts(lines) == ["PASS", "FAIL", "FAIL", "FAIL"] and lines[2].contains("corridor_most_q") and lines[3].contains("gas_start")
	return H.result("gates_h4_trap_reads_a_cell", ok, "expected PASS, FAIL, FAIL naming corridor_most_q, FAIL naming gas_start; got %s" % str(lines))


static func _test_gates_h4_pours_read_a_quarter() -> Dictionary:
	## H4's clause for a running pour (amendment 3, C33, the design's 8.3):
	## at every tick's end of a pour set no cell's fill above FRAC_ONE +
	## SIZE_MAX_Q + 256 = 1_310_976 q (the row's fill_most_tick: [the
	## fullest cell at any tick's end, its tick], recorded in the line); at
	## rest H4 as it stands (the end measure's over). Rows: the pours at
	## rest with the fullest cell at 1_310_976 at tick 56 (PASS, the line
	## saying "1310976 q at tick 56"); 1_310_977 in one (FAIL); one without
	## fill_most_tick (FAIL, the key named: the old over_ticks is not read
	## in its place, over_ticks 3 laid beside it); the fullest at a cell
	## with over_ticks 9 (PASS: a cell over a cell and its own largest
	## particle while pouring is no longer H4's). Break: < for <= at the
	## bound, the particle's quarter read as the cell's own largest, a row
	## without the reading passed, over_ticks still read.
	var bound := ONE + LiquidConstants.SIZE_MAX_Q + 256
	var pours := _set_rows("pours", {"fill_most_tick": [bound, 56]})
	var lines := [G.h4("pours", pours), G.h4("pours", _put(pours, "pour:Water", {"fill_most_tick": [bound + 1, 56]})),
		G.h4("pours", _erased(_put(pours, "pour:Water", {"over_ticks": 3}), "pour:Water", "fill_most_tick")),
		G.h4("pours", _set_rows("pours", {"fill_most_tick": [ONE, 56], "over_ticks": 9}))]
	var ok: bool = (bound == 1_310_976 and _verdicts(lines) == ["PASS", "FAIL", "FAIL", "PASS"] and lines[0].contains("1310976 q at tick 56")
		and lines[2].contains("fill_most_tick"))
	return H.result("gates_h4_pours_read_a_quarter", ok, "expected the bound 1310976 (got %d), PASS, FAIL, FAIL naming fill_most_tick, PASS, the first recording \"1310976 q at tick 56\"; got %s" % [
		bound, str(lines)])


static func _test_gates_h4_pours2_read_the_accepted_figure() -> Dictionary:
	## H4 reads the two-liquid pours at every tick's end too (the owner's
	## decision of 2026-12-27, ruling R444; amendment 3's C33 and its limit
	## 51 as amended that day): the row's fill_most_tick, [the fullest open
	## cell at any tick's end, its tick]. pour2:mw is held to C33's bound,
	## FRAC_ONE + SIZE_MAX_Q + 256 = 1_048_576 + 262_144 + 256 = 1_310_976
	## q; pour2:wm, water poured onto mercury, is the accepted exception and
	## is held to its record figure, SettlingGates.H4_POUR2_WM_MOST_Q =
	## 1_580_945 q (logs/amendment3/h9/pours2__pour2_wm.log, at tick 128).
	## Rows, the set at rest with the other scene's fullest cell at a cell:
	## (0) pour2:wm at 1_580_945 at tick 128 and pour2:mw at 1_310_976 at
	## tick 71 (PASS, the line recording both, "pour2:wm 1580945 q at tick
	## 128" and "pour2:mw 1310976 q at tick 71"); (1) pour2:wm at 1_580_946
	## (FAIL); (2) pour2:mw at 1_310_977 (FAIL); (3) pour2:wm without
	## fill_most_tick (FAIL, the key named); (4) pour2:mw without it (FAIL,
	## named); the set pours as before: (5) at 1_310_976 (PASS, its line
	## with C33's words and no word of the exception) and (6) pour:Water at
	## 1_580_945 (FAIL: the exception is pour2:wm's alone). And the
	## constant's figure, read from the script's constant map. Break: the
	## two-liquid pours not read at tick ends (1 and 2 pass), the
	## exception's figure read for pour2:mw (2 passes) or for the pours (6
	## passes), C33's bound read for pour2:wm (0 fails), < for <= at either
	## figure (0 fails), a row without the reading passed (3 or 4 passes).
	var wm := 1_580_945
	var bound := ONE + LiquidConstants.SIZE_MAX_Q + 256
	var pours2 := _put(_put(_set_rows("pours2", {"fill_most_tick": [ONE, 40]}), "pour2:wm", {"fill_most_tick": [wm, 128]}), "pour2:mw",
		{"fill_most_tick": [bound, 71]})
	var pours := _set_rows("pours", {"fill_most_tick": [bound, 56]})
	var lines := [
		G.h4("pours2", pours2),
		G.h4("pours2", _put(pours2, "pour2:wm", {"fill_most_tick": [wm + 1, 128]})),
		G.h4("pours2", _put(pours2, "pour2:mw", {"fill_most_tick": [bound + 1, 71]})),
		G.h4("pours2", _erased(pours2, "pour2:wm", "fill_most_tick")),
		G.h4("pours2", _erased(pours2, "pour2:mw", "fill_most_tick")),
		G.h4("pours", pours),
		G.h4("pours", _put(pours, "pour:Water", {"fill_most_tick": [wm, 56]})),
	]
	var want := ["PASS", "FAIL", "FAIL", "FAIL", "FAIL", "PASS", "FAIL"]
	var script: Script = G
	var named: int = script.get_script_constant_map().get("H4_POUR2_WM_MOST_Q", -1)
	var ok: bool = (bound == 1_310_976 and named == wm and _verdicts(lines) == want and lines[0].contains("pour2:wm 1580945 q at tick 128")
		and lines[0].contains("pour2:mw 1310976 q at tick 71") and lines[3].contains("pour2:wm without fill_most_tick")
		and lines[4].contains("pour2:mw without fill_most_tick") and lines[5].contains("at every tick's end no cell above 1310976 q (C33)")
		and not lines[5].contains("1580945") and not lines[5].contains("pour2"))
	return H.result("gates_h4_pours2_read_the_accepted_figure", ok, "expected the constant 1580945 (got %d), %s, the first recording both figures, the fourth and fifth naming the key, the pours' line without the exception; got %s" % [
		named, str(want), str(lines)])


static func _test_gates_h4_tick_end_rows_read_by_set() -> Dictionary:
	## H4's tick-end reading is the set's, not the scene's (Task F10's
	## review, M-7, fix round 1; amendment 3's C33): in a set of
	## H4_TICK_END_SETS every row carries fill_most_tick, read as an array
	## of two integers [the fullest open cell at any tick's end, its tick]
	## whose fill is above 0. Rows: the two-liquid pours at their figures
	## with a third scene laid beside them, pour2:third, which H4_READINGS
	## does not name: (0) at C33's bound, 1_310_976 q at tick 40 (PASS, the
	## line recording "pour2:third 1310976 q at tick 40"); (1) one quantum
	## above (FAIL); (2) without fill_most_tick (FAIL, the line naming
	## "pour2:third without fill_most_tick"); (3) a fill of 0 (FAIL, the
	## line saying "a fill of 0 q"); in the pours, (4) a third scene without
	## the key (FAIL, named) and (5) pour:Water at a fill of 0 (FAIL). And,
	## once the gate has its reader h4_tick_end_fault (on a gate without it
	## the rows would stop the run with a script error, so they are not
	## run and the test fails): (6) a reading of one integer, [1_310_976]
	## (FAIL, the line saying "not an array of two integers"), (7) a
	## reading that is no array, 1_310_976 (FAIL, so), (8) [1_310_976,
	## "40"] (FAIL, so). Break: the key required by the scene's name (2
	## and 4 pass), a fill of 0 passed (3 and 5 pass), a malformed reading
	## read (a script error, or 6 to 8 pass).
	var wm := 1_580_945
	var bound := ONE + LiquidConstants.SIZE_MAX_Q + 256
	var pours2 := _put(_put(_set_rows("pours2", {"fill_most_tick": [ONE, 40]}), "pour2:wm", {"fill_most_tick": [wm, 128]}), "pour2:mw",
		{"fill_most_tick": [bound, 71]})
	var pours := _set_rows("pours", {"fill_most_tick": [bound, 56]})
	var lines := [
		G.h4("pours2", pours2 + [_row("pours2", "pour2:third", {"fill_most_tick": [bound, 40]})]),
		G.h4("pours2", pours2 + [_row("pours2", "pour2:third", {"fill_most_tick": [bound + 1, 40]})]),
		G.h4("pours2", pours2 + [_row("pours2", "pour2:third")]),
		G.h4("pours2", pours2 + [_row("pours2", "pour2:third", {"fill_most_tick": [0, 40]})]),
		G.h4("pours", pours + [_row("pours", "pour:third")]),
		G.h4("pours", _put(pours, "pour:Water", {"fill_most_tick": [0, 56]})),
	]
	var want := ["PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"]
	var script: Script = G
	var reader := false
	for method: Dictionary in script.get_script_method_list():
		reader = reader or str(method["name"]) == "h4_tick_end_fault"
	if reader:
		for bad: Variant in [[bound], bound, [bound, "40"]]:
			lines.append(G.h4("pours2", pours2 + [_row("pours2", "pour2:third", {"fill_most_tick": bad})]))
			want.append("FAIL")
	var ok: bool = (reader and lines.size() == 9 and _verdicts(lines) == want and lines[0].contains("pour2:third 1310976 q at tick 40")
		and lines[2].contains("pour2:third without fill_most_tick") and lines[3].contains("pour2:third") and lines[3].contains("a fill of 0 q")
		and lines[4].contains("pour:third without fill_most_tick") and lines[5].contains("pour:Water") and lines[5].contains("a fill of 0 q"))
	if ok:
		for k: int in range(6, 9):
			ok = ok and lines[k].contains("pour2:third fill_most_tick not an array of two integers")
	return H.result("gates_h4_tick_end_rows_read_by_set", ok, "expected the gate's reader h4_tick_end_fault (got %s), %s, the first recording the third scene, the third and fifth naming the key, the fourth and sixth a fill of 0 q, the last three \"not an array of two integers\"; got %s" % [
		str(reader), str(want), str(lines)])


static func _test_gates_c31_still_by() -> Dictionary:
	## C31's reading itself (amendment 3, 8.1), SettlingGates.still_by(row,
	## ticks): still by stop + ticks when still_from - stop and
	## motion0_from - stop are both at most `ticks` and motion0_from is a
	## tick (-1, a velocity at the run's end, is never still). Rows, stop
	## 60, 50 ticks: still and no velocity at 110 (true); still at 111
	## (false); no velocity from 111 (false); no velocity from 40, before
	## the stop (true); motion0_from -1 (false); a row that went still at
	## 100 and changed again at 115 carries the later tick, still_from 115
	## (false); without still_from (false), without motion0_from (false).
	## And ends_still(row): no velocity at the run's end (motion0_from 0 or
	## more) with both readings carried. Break: < for <=, -1 read as early,
	## a missing reading read as 0.
	var base := {"stop": 60, "still_from": 110, "motion0_from": 110, "ticks_run": 301, "past": 100}
	var got := []
	for change: Dictionary in [{}, {"still_from": 111}, {"motion0_from": 111}, {"motion0_from": 40}, {"motion0_from": -1}, {"still_from": 115}]:
		got.append(G.still_by(base.merged(change, true), 50))
	var no_still := base.duplicate()
	no_still.erase("still_from")
	var no_motion := base.duplicate()
	no_motion.erase("motion0_from")
	got.append_array([G.still_by(no_still, 50), G.still_by(no_motion, 50), G.ends_still(base), G.ends_still(base.merged({"motion0_from": -1}, true)),
		G.ends_still(no_still)])
	var want := [true, false, false, true, false, false, false, false, true, false, false]
	return H.result("gates_c31_still_by", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_gates_c31_ends_quiet() -> Dictionary:
	## C31's "ends its run still" (ruling R417, Task F5's review, M6): no
	## velocity at the run's end and no drawn change in the run's last
	## C31_QUIET (10) ticks, still_from <= last_tick - 10 (the run's last
	## picture: ticks_run - 1 on a FORM_TICK row, ticks_run on a FORM_TWIN
	## row, whose series counts the start as tick 0). FORM_TICK rows,
	## ticks_run 201 (last tick 200), no velocity from 150: the last drawn
	## change at 189, eleven ticks before the last (true); at 190, ten
	## before (true, the bound); at 191, nine before (false); without
	## ticks_run (false); a FORM_TWIN row of ticks_run 200 (last tick 200)
	## at 190 (true) and 191 (false). And K1 over
	## the pours, pour:Water's picture changing at tick 191 with every
	## velocity 0: FAIL, "not still at the end: pour:Water"; and a pour
	## still and not asleep at the end prints still_from, motion0_from and
	## ticks_run in the record. Break: the bound read as <, the picture
	## half dropped (the old reading), a twin row's last tick read as
	## ticks_run - 1.
	var base := {"stop": 60, "still_from": 189, "motion0_from": 150, "ticks_run": 201, "past": 100}
	var got := []
	var twin := {"form": SettlingScenes.FORM_TWIN, "ticks_run": 200}
	for change: Dictionary in [{}, {"still_from": 190}, {"still_from": 191}, twin.merged({"still_from": 190}), twin.merged({"still_from": 191})]:
		got.append(G.ends_still(base.merged(change, true)))
	var no_last := base.duplicate()
	no_last.erase("ticks_run")
	got.append(G.ends_still(no_last))
	var want := [true, true, false, true, false, false]
	var pours := _set_rows("pours", {"stop": 60, "rest": 95, "still_from": 73, "motion0_from": 79, "ticks_run": 201})
	var creeping: Array = []
	var awake: Array = []
	for row: Dictionary in pours:
		creeping.append(row.merged({"still_from": 191} if row["scene"] == "pour:Water" else {}, true))
		awake.append(row.merged({"rest": -1} if row["scene"] == "pour:Water" else {}, true))
	var lines := [G.k1("pours", pours), G.k1("pours", creeping), G.k1("pours", awake)]
	var ok: bool = got == want and lines[0].contains(": PASS") and lines[1].contains(": FAIL") and lines[1].contains("not still at the end: pour:Water")
	ok = ok and lines[2].contains("still and not asleep: pour:Water (still_from 73, motion0_from 79, ticks_run 201)")
	return H.result("gates_c31_ends_quiet", ok, "expected %s and K1 PASS, FAIL naming pour:Water not still at the end, the record naming pour:Water's three figures; got %s, %s" % [
		str(want), str(got), str(lines)])


static func _test_gates_k6_prints_never() -> Dictionary:
	## K6's order clause with a scene that never sleeps (ruling R418): later
	## than any tick, printed "never". The heap with oil still by +20 and
	## never asleep: PASS (still by 50, the order mercury to oil kept),
	## "ticks to asleep [5, 13, 17, never]", the oil named still and not
	## asleep; with mercury never asleep and water asleep at 13: FAIL (the
	## order broken). Break: -1 printed, -1 read as early in the order.
	var oil := G.k6(_heap([5, 13, 17, -1], [2, 4, 5, 10], [3, 8, 11, 20]))
	var mercury := G.k6(_heap([-1, 13, 17, 32], [2, 4, 5, 10], [3, 8, 11, 20]))
	var ok := oil.contains(": PASS") and oil.contains("ticks to asleep [5, 13, 17, never]") and oil.contains("still and not asleep: heap:Oil")
	ok = ok and mercury.contains(": FAIL") and mercury.contains("ticks to asleep [never, 13, 17, 32]")
	return H.result("gates_k6_prints_never", ok, "expected PASS with [5, 13, 17, never] and FAIL with [never, 13, 17, 32]; got %s; %s" % [oil, mercury])


static func _test_gates_c31_reads_past() -> Dictionary:
	## A C31 clause is read to the run's end past the rest (8.1; Task F5's
	## review, M8): a row whose run went on fewer than C31_PAST (100) ticks
	## past its rest (past, from the log's header; -1 when the header has
	## none) reads "not read: the run did not go on 100 ticks past the
	## rest (past N)" and is no PASS. K1 over the pours: past 100 (PASS);
	## past 0 on pour:Water (FAIL, "(past 0)"); past -1 (FAIL, "(past
	## none)"); past 99 (FAIL); still_by and ends_still false on a short
	## row. Break: the past not read, -1 read as enough, < for <=.
	var lines := []
	for past: int in [100, 0, -1, 99]:
		var rows: Array = []
		for row: Dictionary in _set_rows("pours"):
			rows.append(row.merged({"past": past} if row["scene"] == "pour:Water" else {}, true))
		lines.append(G.k1("pours", rows))
	var short := _row("pours", "pour:Water", {"past": 0})
	var ok: bool = lines[0].contains(": PASS") and lines[1].contains(": FAIL") and lines[1].contains("not read: the run did not go on 100 ticks past the rest (past 0)")
	ok = ok and lines[2].contains(": FAIL") and lines[2].contains("(past none)") and lines[3].contains(": FAIL") and lines[3].contains("(past 99)")
	ok = ok and not G.still_by(short, 50) and not G.ends_still(short)
	return H.result("gates_c31_reads_past", ok, "expected PASS at past 100, FAIL not read at 0, none and 99; got %s" % str(lines))


static func _floors() -> Array:
	## Each gate's floor rows (PASS) and the call that reads them, as
	## [name, callable, rows]: H1 to H5 over the family, H6 to H8 over
	## their sets, K1 to K10 over theirs (K3 the family and the outside).
	var order := _set_rows("order", {"hash": 7, "hash_reversed": 7})
	var family := _set_rows("family")
	var fills := []
	for row: Dictionary in family:
		fills.append(_row("family", row["scene"], {"m": {"spread_q": 0}}))
	var both := _set_rows("family")
	both.append_array(_set_rows("outside"))
	var motion := [_row("motion", "motion:bubble", {"credit_tick": 7}), _row("motion", "motion:wash", {"landing_speed": 64_211})]
	var pours2 := _set_rows("pours2", {"stop": 120, "sorted_from": 150, "last_nonzero": 169, "rest": 220, "still_from": 200, "motion0_from": 170,
		"fill_most_tick": [ONE, 40]})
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
		["K5", func(r: Array) -> String: return G.k5(r), _set_rows("pours", {"pit": [ONE, 0], "fill_most_tick": [ONE, 40]})],
		["K6", func(r: Array) -> String: return G.k6(r), _heap([5, 5, 17, 50], [2, 4, 4, 10])],
		["K7", func(r: Array) -> String: return G.k7(r), motion],
		["K8", func(r: Array) -> String: return G.k8(r), pours2],
		["K9", func(r: Array) -> String: return G.k9(r), _sink({})],
		["K10", func(r: Array) -> String: return G.k10(r), _rows_set()],
	]


static func _test_gates_incomplete() -> Dictionary:
	## R199 (2): no gate passes on a set it did not see whole. For each of
	## the eighteen gates, its floor rows (PASS) and the same less one
	## scene, the last of its rows (FAIL), the line saying "incomplete",
	## naming the missing scene and saying what the rows given read. Break: a gate that reads only the rows it
	## is given (a --scene run, or a set cut by its timeout, passed), or a
	## line that does not name what is missing.
	var bad := []
	for entry: Array in _floors():
		var gate: Callable = entry[1]
		var rows: Array = entry[2]
		if rows.is_empty():
			bad.append("%s: no floor rows (its set has no scene)" % entry[0])
			continue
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
	## clause (a pool of seven columns all reached, flat, layered as
	## _layered lays it, nothing unsorted).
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
	var r := {"over": 0, "holes": 0, "spread_q": 0, "top_largest_q": EIGHTH, "pool_columns": 7, "top_reached": 7, "unsorted_q": 0}
	r.merge(_layered({}, {}), true)
	r.merge(readings, true)
	f["readings"] = r
	return f


## The grain of the layered readings (_layered): the largest live
## particles of laid_scaled at rest in the amendment's scratch (8.1), of
## mercury 262_144 (a quarter of a cell) and of water 204_405.
const MERCURY_LARGEST := 262_144
const WATER_LARGEST := 204_405


static func _layered(mercury: Dictionary, water: Dictionary) -> Dictionary:
	## The layering's readings of a 72-row grid laid by hand (rest_readings'
	## keys): each row's largest cell amount of mercury and of water, and
	## each liquid's largest live particle (MERCURY_LARGEST,
	## WATER_LARGEST). Rows 0 to 66 hold neither; row 67 a cell of water
	## and mercury at the grain, MERCURY_LARGEST; row 68, the interface,
	## a cell of each; row 69 a cell of mercury and water at the grain,
	## WATER_LARGEST; row 70 a cell of mercury; row 71 nothing (the floor
	## wall). `mercury` and `water` map a row to the amount that replaces
	## its own. So a row r with no cell above it over the mercury's grain
	## and none below it over the water's: the least row whose mercury is
	## over MERCURY_LARGEST is 68 (rows 68 to 70 hold a cell), the greatest
	## whose water is over WATER_LARGEST is 68 (rows 67 and 68), and r = 68
	## alone (67: row 68's water is below it; 69: row 68's mercury above).
	var m := []
	var w := []
	for _y in range(72):
		m.append(0)
		w.append(0)
	m[67] = MERCURY_LARGEST
	w[67] = ONE
	m[68] = ONE
	w[68] = ONE
	m[69] = ONE
	w[69] = WATER_LARGEST
	m[70] = ONE
	for y: int in mercury:
		m[y] = mercury[y]
	for y: int in water:
		w[y] = water[y]
	return {"mercury_rows_most": m, "water_rows_most": w, "mercury_largest": MERCURY_LARGEST, "water_largest": WATER_LARGEST}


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


static func _test_rest_clauses_layering_reads_the_grain() -> Dictionary:
	## The layering clause re-worded by C12 (amendment 8.1), on laid_scaled
	## and on poured, each at rest inside its window: (1) no column holds an
	## unsorted amount above a 64th of a cell (16_384 q; the readings'
	## unsorted_q, SettlingMeasure's worst column), and (2) a row r such
	## that no cell above it holds more of the denser liquid (mercury) than
	## its largest live particle and no cell below it more of the lighter
	## (water) than its largest live particle. Readings (_layered): r = 68
	## alone, rows 67 and 69 at the grain exactly: met, no clause. Row
	## 67's mercury one quantum more, 262_145: the least row with mercury
	## over the grain is 67 and the greatest with water over it 68, so
	## every r fails one side: "layering". Row 69's water 204_406: the
	## greatest such water row is 69 > 68: "layering". unsorted_q 16_384:
	## met; 16_385: "layering". Break: < for <= at either grain (the first
	## fails), a fixed 64th in place of the grain (row 67's 262_144 of
	## mercury fails), the unsorted amount not read or read with < .
	var cases := [{}, {"mercury_rows_most": _layered({67: MERCURY_LARGEST + 1}, {})["mercury_rows_most"]},
		{"water_rows_most": _layered({}, {69: WATER_LARGEST + 1})["water_rows_most"]}, {"unsorted_q": 16_384}, {"unsorted_q": 16_385}]
	var got := []
	for readings: Dictionary in cases:
		got.append([_keys(C.rest_clauses("laid_scaled", _facts(130, -1, 95, readings))), _keys(C.rest_clauses("poured", _facts(160, 39, 117, readings)))])
	var want := [[[], []], [["layering"], ["layering"]], [["layering"], ["layering"]], [[], []], [["layering"], ["layering"]]]
	return H.result("rest_clauses_layering_reads_the_grain", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_rest_clauses_window_is_scenario_2s() -> Dictionary:
	## The rest clause of laid_scaled and poured re-worded by C13
	## (amendment 8.2): at rest (rest_index: every velocity 0 and the
	## solver asleep to the run's end) from at most 100 hash points after
	## the last input, the runs lengthened to 130 and 160 ticks in the
	## probe's own table (SettlingScenes.ticks, its GAME_TICKS). The last
	## input: laid_scaled's lay at LiquidScenarios96.LAID_TICK, 10, so at
	## rest from 110 is met and from 111 "rest"; poured's spigot's last
	## tick, the last hash point whose apply handed a rate (on from 10 and
	## off at POURED_OFF_TICK 40: hash point 39), so 139 is met, 140
	## "rest", and never at rest "rest". Break: the window counted from
	## the off tick (140 passes) or from the run's start, < for <=, the
	## old "the run ends at rest" (111 and 140 pass), the probe's runs at
	## 100 and 90.
	var got := [
		_keys(C.rest_clauses("laid_scaled", _facts(130, -1, 110, {}))),
		_keys(C.rest_clauses("laid_scaled", _facts(130, -1, 111, {}))),
		_keys(C.rest_clauses("poured", _facts(160, 39, 139, {}))),
		_keys(C.rest_clauses("poured", _facts(160, 39, 140, {}))),
		_keys(C.rest_clauses("poured", _facts(160, 39, -1, {}))),
		[SettlingScenes.ticks("game:laid_scaled"), SettlingScenes.ticks("game:poured")],
	]
	var want := [[], ["rest"], [], ["rest"], ["rest"], [130, 160]]
	return H.result("rest_clauses_window_is_scenario_2s", got == want, "expected %s; got %s" % [str(want), str(got)])


static func _test_rest_readings_layering() -> Dictionary:
	## rest_readings' layering readings (C12) on a state laid by hand: a
	## 4x5 walled state, open cells x 1 and 2 of rows 1 to 3 (cell y * 4 +
	## x). Row 1: cell 5 mercury [100, 200] (two particles, the cell 300),
	## cell 6 mercury [250]; row 2: cell 9 water [524_288, 262_144] (the
	## cell 786_432), cell 10 water [524_288] and mercury [5]; row 3: cell
	## 13 mercury [FRAC_ONE], cell 14 mercury [524_288] and water
	## [524_288]. Each row's largest cell amount: mercury [0, 300, 5,
	## 1_048_576, 0] (row 1's cell 5, not its particle 250 or the row's
	## 550), water [0, 0, 786_432, 524_288, 0]; the largest live particle
	## of mercury 1_048_576 and of water 524_288; and the worst column's
	## unsorted amount: column 1 min(100, 786_432) + min(200, 786_432) =
	## 300 (the mercury of row 1 over the water of row 2), column 2
	## min(250, 1_048_576) + min(5, 524_288) = 255, so 300. Break: a row's
	## largest read as its largest particle or its sum, the largest
	## particle read as a cell's fill, the unsorted amount not carried.
	var s := L.state(4, 5)
	L.lay(s, 5, H.MERCURY, LIQUID, [100, 200])
	L.lay(s, 6, H.MERCURY, LIQUID, [250])
	L.lay(s, 9, H.WATER, LIQUID, [524_288, 262_144])
	L.lay(s, 10, H.WATER, LIQUID, [524_288])
	L.lay(s, 10, H.MERCURY, LIQUID, [5])
	L.lay(s, 13, H.MERCURY, LIQUID, [ONE])
	L.lay(s, 14, H.MERCURY, LIQUID, [524_288])
	L.lay(s, 14, H.WATER, LIQUID, [524_288])
	var r := C.rest_readings(s)
	var got := [r.get("mercury_rows_most", []), r.get("water_rows_most", []), r.get("mercury_largest", -1), r.get("water_largest", -1),
		r.get("unsorted_q", -1)]
	var want := [[0, 300, 5, ONE, 0], [0, 0, 786_432, 524_288, 0], ONE, 524_288, 300]
	return H.result("rest_readings_layering", got == want, "expected [mercury by row, water by row, largest mercury, largest water, unsorted] %s; got %s" % [
		str(want), str(got)])
