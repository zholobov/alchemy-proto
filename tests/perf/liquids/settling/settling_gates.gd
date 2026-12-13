class_name SettlingGates
extends RefCounted
## The settling probe's gates (settling design 2026-11-23, 10.3; the
## settling plan's Task 13; rulings R196 and R198): each of the hard gates
## H1 to H8 and the counted gates K1 to K9 as a function of a set's rows,
## returning its line, "GATE <name> <set>: PASS" or "... FAIL", with what
## it read in brackets; and the counted gates' floors as constants. The
## floors are spike 4's arm AX (design 10.3) until the measuring task
## (Task 14) replaces them by the wired tree's counts. Not a test; a
## library of the probe (tests/perf/liquids/settling/), with no entry
## point. Every figure an integer.
##
## A row is the Dictionary the probe makes of one scene's run (its keys,
## each read here with a default where a set has no such figure):
##   set, scene      the set's and the scene's names;
##   stop            the tick of the scene's last input;
##   rest            the tick at rest from (SettlingMeasure.rest_tick), -1
##                   for a scene never at rest;
##   sorted_from     SettlingMeasure.sorted_from over the run's ticks;
##   m               the end measure (SettlingMeasure.measure_state at the
##                   run's last hash point);
##   fixed           the fixed point at the end: 1 held, 0 broken, -1 not
##                   checked (a scene not at rest);
##   form            SettlingScenes' form of the scene (FORM_TICK when
##                   absent);
##   books           the ticks whose conservation identity failed: the
##                   tick's ledger identity (tick_booked) for FORM_TICK, a
##                   bare twin's amounts by substance against its start
##                   for FORM_TWIN (ruling R199);
##   books_checked, books_why  false and the reason where no identity
##                   could be formed (absent: checked; FORM_STATE is
##                   checked by the stage's own books, books_bad, at
##                   every substep);
##   books_bad, passes_closed  the stage's tally (0 until the twin is
##                   handed one: Task 14); plain, the sliver's PLAIN walk;
##   script_errors   the SCRIPT ERROR lines of the set's log, set by
##                   --gates when it reads the rows back (H2's assert
##                   half);
##   over_ticks      the pours: the ticks whose end held a cell over;
##   pit             the pours: [the pit cell's fill, 1 when the cell
##                   above it is a hole];
##   flat_from       the heap: the first tick from which the spread is at
##                   most the top rows' largest particle to the run's end;
##   hash, hash_reversed  the order set: the state hash at the end with the
##                   walk in force and reversed;
##   capped          the eruption: the live particles at VEL_CAP_Q;
##   clauses         the game set: LiquidScenarios96.rest_clauses' lines;
##   credit_tick, landing_speed  the motion set (K7);
##   escaped, gas_start, gas_end  the trap (ruling R196);
##   arrived, whole, first_move, risen  the sink set's tracer (K9; whole:
##                   the tracer still one particle of its placed amount,
##                   or the cell's all in the floor row).
## "At rest" is rest >= 0: H3 to H5 read the scenes at rest (a scene never
## at rest is K1's), and the counted gates count a scene not at rest as
## not met.
##
## No gate passes on a set it did not see whole (ruling R199 (2)): each
## reads the scenes of its sets (SettlingScenes.names) and FAILs when a
## row is missing, its line beginning "incomplete:" with the count and
## the names. A --scene run's gate lines read FAIL so: a gate over one
## scene is no gate. K8 reads H1 to H5 on each of its rows without the
## coverage (_hard).

const ONE := FixedMath.FRAC_ONE
const SIXTEENTH_Q := FixedMath.FRAC_ONE / 16
const SIXTY_FOURTH_Q := FixedMath.FRAC_ONE / 64
## N, the liquids design's window for scenario 1 and the spikes' count.
const N_TICKS := 50
## K1 Asleep: the family at rest by the run's end, and within N ticks of
## the stop; the eight outside at rest; the slack probe's ticks; the
## playtest pours' ticks from the stop.
const K1_FAMILY_AT_REST := 58
const K1_FAMILY_WITHIN_50 := 53
const K1_OUTSIDE_AT_REST := 8
const K1_SLACK_TICKS := 60
const K1_POUR_TICKS := 50
## K2 Flat, one liquid: the step of the level law, 2 * SHARE_MIN_Q - 1 =
## 2047 q a column (design 6.10): (n - 1) * 2047 over n columns, 65_504
## over the pours' 33 and 20_470 over the heap's 11.
const K2_STEP_Q := 2 * LiquidConstants.SHARE_MIN_Q - 1
## K3 Flat, every scene: the scenes under a sixteenth of the 66 of the
## family and the eight outside (the count within a 64th printed beside
## it, not gated).
const K3_UNDER_SIXTEENTH := 64
const K3_SCENES := 66
## K4 Sorted: the family with no unsorted amount; the eight outside at
## most a 64th.
const K4_FAMILY_SORTED := 58
const K4_OUTSIDE_SORTED := 8
## K6 Viscosity: the heap's ticks to asleep, and its order.
const K6_TICKS := 50
const HEAP_ORDER: PackedStringArray = ["heap:Mercury", "heap:Water", "heap:Acid", "heap:Oil"]
## K7 Motion kept: the bubble's credit tick under the laws in force, and
## the critical landing speed of sand in water.
const K7_BUBBLE_TICK := 7
const K7_LANDING_SPEED := 64_210
## K8 The two-liquid pours: sorted from and asleep, ticks after the stop.
const K8_SORTED_TICKS := 30
const K8_ASLEEP_TICKS := 100
## K9 The sink scenes: the pace's derived counts, ceil(R * POS_ONE / g)
## substeps for R rows (design 10.3): mercury in water 532, in acid 733,
## in oil 1221; sand, the eighth and the grain, 821; water rising in
## mercury 266; the cell of mercury 532; scene 1 78. The first moves
## derived: scene 1 at substep 13, oil rising in water at 61; and oil's
## rows risen by its 200 ticks, 39. The window: met >= derived and met *
## 100 <= derived * 102 (k9_within).
const K9_DERIVED := {"sink:1": 78, "sink:mercury_in_water": 532, "sink:mercury_in_acid": 733, "sink:mercury_in_oil": 1221,
	"sink:sand_in_water": 821, "sink:grain_in_water": 821, "sink:water_in_mercury": 266, "sink:cell_of_mercury_in_water": 532}
const K9_FIRST_MOVE := {"sink:1": 13, "sink:oil_in_water": 61}
const K9_OIL_ROWS := 39
const K9_OIL := "sink:oil_in_water"
## H8's scenes, the judges of fill, fill_10, laid_scaled and poured.
const H8_SCENES: PackedStringArray = ["game:fill", "game:fill_10", "game:laid_scaled", "game:poured"]
## The most scene names a line lists.
const LISTED := 6


static func line(gate: String, set_name: String, ok: bool, detail: String) -> String:
	## "GATE <gate> <set>: PASS (<detail>)" or FAIL.
	return "GATE %s %s: %s (%s)" % [gate, set_name, "PASS" if ok else "FAIL", detail]


static func at_rest(row: Dictionary) -> bool:
	return int(row.get("rest", -1)) >= 0


static func after_stop(row: Dictionary, key: String) -> int:
	## The ticks from the stop to the row's tick `key`, -1 when there is no
	## such tick.
	var tick := int(row.get(key, -1))
	return tick - int(row.get("stop", 0)) if tick >= 0 else -1


static func measure(row: Dictionary, key: String) -> int:
	## A figure of the row's end measure, 0 when absent.
	var m: Dictionary = row.get("m", {})
	return int(m.get(key, 0))


static func _names(rows: Array) -> String:
	## The scenes of the rows, at most LISTED, for a line's detail.
	var out := PackedStringArray()
	for row: Dictionary in rows:
		if out.size() == LISTED:
			out.append("...")
			break
		out.append(str(row.get("scene", "?")))
	return "none" if out.is_empty() else ", ".join(out)


static func _of_set(rows: Array, set_name: String) -> Array:
	var out := []
	for row: Dictionary in rows:
		if str(row.get("set", "")) == set_name:
			out.append(row)
	return out


static func missing(set_names: Array, rows: Array) -> PackedStringArray:
	## The scenes of the sets (SettlingScenes.names) that no row of that
	## set holds.
	var out := PackedStringArray()
	for set_name: String in set_names:
		var seen := {}
		for row: Dictionary in rows:
			if str(row.get("set", "")) == set_name:
				seen[str(row.get("scene", ""))] = true
		for scene in SettlingScenes.names(set_name):
			if not seen.has(scene):
				out.append(scene)
	return out


static func _covered(gate: String, label: String, set_names: Array, rows: Array, ok: bool, detail: String) -> String:
	## The gate's line over rows that must cover set_names: FAIL with
	## "incomplete: <k> of <n> scenes missing: <names>" when a scene is
	## missing, then what the rows given read on their own ("the rows
	## given read PASS" or FAIL) and the detail.
	for set_name: String in set_names:
		if SettlingScenes.names(set_name).is_empty():
			return line(gate, label, false, "incomplete: the set %s is unknown to SettlingScenes, no scene of it can be seen whole; the rows given read %s; %s" % [
				set_name, "PASS" if ok else "FAIL", detail])
	var gone := missing(set_names, rows)
	if gone.is_empty():
		return line(gate, label, ok, detail)
	var total := 0
	for set_name: String in set_names:
		total += SettlingScenes.names(set_name).size()
	var listed := gone.slice(0, LISTED)
	if gone.size() > LISTED:
		listed.append("...")
	return line(gate, label, false, "incomplete: %d of %d scenes missing: %s; the rows given read %s; %s" % [gone.size(), total, ", ".join(listed),
		"PASS" if ok else "FAIL", detail])


static func _checked(row: Dictionary) -> bool:
	## Whether the row's books were checked (the header's books_checked).
	return bool(row.get("books_checked", int(row.get("form", SettlingScenes.FORM_TICK)) != SettlingScenes.FORM_ROW))


static func _h1(rows: Array) -> Array:
	## H1's reading, [ok, detail].
	var bad := []
	var unchecked := []
	for row: Dictionary in rows:
		var plain: Dictionary = row.get("plain", {})
		if not _checked(row):
			unchecked.append(row)
		elif int(row.get("books", 0)) != 0:
			bad.append(row)
		if int(row.get("books_bad", 0)) != 0 or int(plain.get("books_bad", 0)) != 0:
			if not bad.has(row):
				bad.append(row)
	var detail := "scenes with a failed identity or books moved: %s" % _names(bad)
	if not unchecked.is_empty():
		detail += "; %d of %d rows not checked (%s: %s)" % [unchecked.size(), rows.size(), _names(unchecked),
			str(unchecked[0].get("books_why", "no identity formed"))]
	return [bad.is_empty() and unchecked.is_empty(), detail]


static func h1(set_name: String, rows: Array) -> String:
	## H1 Books: no run of the stage whose books moved (books_bad, the
	## PLAIN walk's too) and no failed conservation identity (books), in
	## any scene; a row that could not be checked is never counted as
	## checked: the line says how many and why, and H1 fails (ruling R200:
	## it does not pass on rows it did not check).
	var r := _h1(rows)
	return _covered("H1", set_name, [set_name], rows, r[0], r[1])


static func _h2(rows: Array) -> Array:
	## H2's reading, [ok, detail].
	var bad := []
	var read_log := false
	var errors := 0
	for row: Dictionary in rows:
		if int(row.get("passes_closed", 0)) != 0:
			bad.append(row)
		if row.has("script_errors"):
			read_log = true
			errors = maxi(errors, int(row["script_errors"]))
	var asserts := "the asserts of 7.3 are read by --gates from the set's log"
	if read_log:
		asserts = "script errors in the set's log: %d" % errors
	return [bad.is_empty() and errors == 0, "passes closed by N5 in: %s; %s" % [_names(bad), asserts]]


static func h2(set_name: String, rows: Array) -> String:
	## H2 Bounds, its two halves: no pass closed by N5 (the tally's
	## passes_closed, from the rows); no assert of 7.3 fired, read as the
	## SCRIPT ERROR lines of the set's log when --gates reads the rows back
	## (the rows' script_errors; any such line fails). Run in the probe,
	## the line says that half is read by --gates.
	var r := _h2(rows)
	return _covered("H2", set_name, [set_name], rows, r[0], r[1])


static func _h3(rows: Array) -> Array:
	## H3's reading, [ok, detail].
	var bad := []
	var checked := 0
	for row: Dictionary in rows:
		if at_rest(row):
			checked += 1
			if int(row.get("fixed", -1)) != 1:
				bad.append(row)
	return [bad.is_empty(), "%d at rest, fixed point broken in: %s" % [checked, _names(bad)]]


static func h3(set_name: String, rows: Array) -> String:
	## H3 Fixed point: every scene at rest passes the fixed-point check.
	var r := _h3(rows)
	return _covered("H3", set_name, [set_name], rows, r[0], r[1])


static func _h4(set_name: String, rows: Array) -> Array:
	## H4's reading, [ok, detail].
	var bad := []
	var checked := 0
	for row: Dictionary in rows:
		var wrong := false
		if at_rest(row):
			checked += 1
			wrong = measure(row, "over") != 0
		if set_name == "pours" and int(row.get("over_ticks", 0)) != 0:
			wrong = true
		if row.has("gas_start") and (int(row.get("escaped", 0)) != 0 or int(row["gas_end"]) != int(row["gas_start"]) or not at_rest(row)):
			wrong = true
		if wrong:
			bad.append(row)
	var what := "over in"
	if set_name == "trap":
		what = "over, gas escaped or lost, or not at rest in"
	return [bad.is_empty(), "%d at rest, %s: %s" % [checked, what, _names(bad)]]


static func h4(set_name: String, rows: Array) -> String:
	## H4 Over: at rest no cell over a cell and a particle; in the pours at
	## every tick's end as well; in the trap at rest, and at its end no gas
	## escaped and the gas conserved (ruling R196; a trap not at rest
	## cannot show the clause and fails: R199).
	var r := _h4(set_name, rows)
	return _covered("H4", set_name, [set_name], rows, r[0], r[1])


static func _h5(rows: Array) -> Array:
	## H5's reading, [ok, detail].
	var bad := []
	var checked := 0
	for row: Dictionary in rows:
		if at_rest(row):
			checked += 1
			if measure(row, "holes") != 0 or measure(row, "short") != 0:
				bad.append(row)
	return [bad.is_empty(), "%d at rest, a hole or a short cell in: %s" % [checked, _names(bad)]]


static func h5(set_name: String, rows: Array) -> String:
	## H5 Holes: at rest no hole and no short cell.
	var r := _h5(rows)
	return _covered("H5", set_name, [set_name], rows, r[0], r[1])


static func h6(rows: Array) -> String:
	## H6 Order-free: the reversed walk leaves the hash of the walk in
	## force, in each of the order set's scenes.
	var bad := []
	for row: Dictionary in rows:
		if int(row.get("hash", 0)) != int(row.get("hash_reversed", 1)):
			bad.append(row)
	return _covered("H6", "order", ["order"], rows, bad.is_empty() and not rows.is_empty(), "%d scenes, the hashes differ in: %s" % [rows.size(), _names(bad)])


static func h7(rows: Array) -> String:
	## H7 The eruption: no particle at VEL_CAP_Q on an axis after the
	## substep, in both rows.
	var bad := []
	for row: Dictionary in rows:
		if int(row.get("capped", 1)) != 0:
			bad.append(row)
	return _covered("H7", "eruption", ["eruption"], rows, bad.is_empty() and not rows.is_empty(), "%d rows, a particle at the cap in: %s" % [rows.size(),
		_names(bad)])


static func h8(rows: Array) -> String:
	## H8 The game's size: every clause of the judges of fill, fill_10,
	## laid_scaled and poured met (rest_clauses empty); a scene of the four
	## not run is no pass.
	var bad := []
	var found := 0
	for row: Dictionary in rows:
		if not H8_SCENES.has(str(row.get("scene", ""))):
			continue
		found += 1
		var clauses: PackedStringArray = row.get("clauses", PackedStringArray(["no clauses read"]))
		if not clauses.is_empty():
			bad.append(row)
	var ok := bad.is_empty() and found == H8_SCENES.size()
	return _covered("H8", "game", ["game"], rows, ok, "%d of %d scenes run, a clause unmet in: %s" % [found, H8_SCENES.size(), _names(bad)])


static func k1(set_name: String, rows: Array) -> String:
	## K1 Asleep: the pours each at rest within K1_POUR_TICKS of the stop;
	## the family at rest in K1_FAMILY_AT_REST and within N_TICKS of the
	## stop in K1_FAMILY_WITHIN_50; the eight outside at rest in
	## K1_OUTSIDE_AT_REST; the slack probe at rest within K1_SLACK_TICKS.
	var resting := 0
	var within := 0
	var limit := K1_SLACK_TICKS if set_name == "slack" else (K1_POUR_TICKS if set_name == "pours" else N_TICKS)
	var late := []
	for row: Dictionary in rows:
		if at_rest(row):
			resting += 1
		var waited := after_stop(row, "rest")
		if waited >= 0 and waited <= limit:
			within += 1
		else:
			late.append(row)
	var ok := false
	match set_name:
		"family":
			ok = resting >= K1_FAMILY_AT_REST and within >= K1_FAMILY_WITHIN_50
		"outside":
			ok = resting >= K1_OUTSIDE_AT_REST
		_:
			ok = not rows.is_empty() and within == rows.size()
	return _covered("K1", set_name, [set_name], rows, ok, "at rest %d of %d, within %d ticks of the stop %d; not within: %s" % [resting, rows.size(), limit, within, _names(late)])


static func k2(set_name: String, rows: Array) -> String:
	## K2 Flat, one liquid: in the pours, the family's eleven fills and the
	## heap, at rest the surface spread at most (n - 1) * K2_STEP_Q over
	## the pool's n columns (the measure's pool_columns).
	var bad := []
	var read := 0
	var worst := 0
	for row: Dictionary in rows:
		if set_name == "family" and not str(row.get("scene", "")).begins_with("fill:"):
			continue
		read += 1
		var spread := measure(row, "spread_q")
		worst = maxi(worst, spread)
		if not at_rest(row) or spread > maxi(measure(row, "pool_columns") - 1, 0) * K2_STEP_Q:
			bad.append(row)
	return _covered("K2", set_name, [set_name], rows, bad.is_empty() and read > 0, "%d scenes, the largest spread %d q; over the bound or awake: %s" % [read, worst, _names(bad)])


static func k3(rows: Array) -> String:
	## K3 Flat, every scene: of the family's and the outside's rows, at
	## rest with the spread under a sixteenth of a cell in at least
	## K3_UNDER_SIXTEENTH; the count within a 64th beside it.
	var under := 0
	var within := 0
	var read := 0
	var bad := []
	for row: Dictionary in rows:
		var set_name := str(row.get("set", ""))
		if set_name != "family" and set_name != "outside":
			continue
		read += 1
		var spread := measure(row, "spread_q")
		if at_rest(row) and spread < SIXTEENTH_Q:
			under += 1
		else:
			bad.append(row)
		if at_rest(row) and spread <= SIXTY_FOURTH_Q:
			within += 1
	return _covered("K3", "family+outside", ["family", "outside"], rows, under >= K3_UNDER_SIXTEENTH, "under a sixteenth %d of %d (floor %d of %d), within a 64th %d; not: %s" % [
		under, read, K3_UNDER_SIXTEENTH, K3_SCENES, within, _names(bad)])


static func k4(set_name: String, rows: Array) -> String:
	## K4 Sorted: the family with no unsorted amount in any column at the
	## end, K4_FAMILY_SORTED of them; the eight outside with the worst
	## column at most a 64th, K4_OUTSIDE_SORTED.
	var outside := set_name == "outside"
	var sorted := 0
	var worst := 0
	var bad := []
	for row: Dictionary in rows:
		var q := measure(row, "unsorted_q")
		worst = maxi(worst, q)
		if q <= (SIXTY_FOURTH_Q if outside else 0):
			sorted += 1
		else:
			bad.append(row)
	var floor_count := K4_OUTSIDE_SORTED if outside else K4_FAMILY_SORTED
	return _covered("K4", set_name, [set_name], rows, sorted >= floor_count, "sorted %d of %d (floor %d), the worst column %d q; unsorted: %s" % [
		sorted, rows.size(), floor_count, worst, _names(bad)])


static func k5(rows: Array) -> String:
	## K5 The playtest's own words: in both pours at rest the pit cell
	## holds at most a cell and the cell above it is not a hole.
	var bad := []
	for row: Dictionary in rows:
		var pit: Array = row.get("pit", [ONE + 1, 1])
		if not at_rest(row) or int(pit[0]) > ONE or int(pit[1]) != 0:
			bad.append(row)
	return _covered("K5", "pours", ["pours"], rows, bad.is_empty() and not rows.is_empty(), "not met in: %s" % _names(bad))


static func k6(rows: Array) -> String:
	## K6 Viscosity: each of the heap's four asleep within K6_TICKS of its
	## stop, and neither the ticks to flat within a particle nor the ticks
	## to asleep falling from mercury to water to acid to oil.
	var by_scene := {}
	for row: Dictionary in rows:
		by_scene[str(row.get("scene", ""))] = row
	var ok := true
	var rests := []
	var flats := []
	for scene in HEAP_ORDER:
		if not by_scene.has(scene):
			ok = false
			rests.append(-1)
			flats.append(-1)
			continue
		var row: Dictionary = by_scene[scene]
		var waited := after_stop(row, "rest")
		var flat := after_stop(row, "flat_from")
		if waited < 0 or waited > K6_TICKS or flat < 0:
			ok = false
		if not rests.is_empty() and (waited < int(rests[-1]) or flat < int(flats[-1])):
			ok = false
		rests.append(waited)
		flats.append(flat)
	return _covered("K6", "heap", ["heap"], rows, ok, "ticks to asleep %s and to flat within a particle %s, mercury to oil" % [str(rests), str(flats)])


static func k7(rows: Array) -> String:
	## K7 Motion kept: the bubble credited no earlier than K7_BUBBLE_TICK,
	## the wash's first landing speed above K7_LANDING_SPEED.
	var credit := -1
	var speed := 0
	for row: Dictionary in rows:
		if str(row.get("scene", "")) == "motion:bubble":
			credit = int(row.get("credit_tick", -1))
		elif str(row.get("scene", "")) == "motion:wash":
			speed = int(row.get("landing_speed", 0))
	var ok := credit >= K7_BUBBLE_TICK and speed > K7_LANDING_SPEED
	return _covered("K7", "motion", ["motion"], rows, ok, "the bubble credited at tick %d (no earlier than %d), the first landing speed %d (above %d)" % [
		credit, K7_BUBBLE_TICK, speed, K7_LANDING_SPEED])


static func _hard(row: Dictionary) -> bool:
	## H1 to H5 on one row, without the coverage (K8's reading of a pour).
	var set_name := str(row.get("set", ""))
	for r: Array in [_h1([row]), _h2([row]), _h3([row]), _h4(set_name, [row]), _h5([row])]:
		if not r[0]:
			return false
	return true


static func _from_stop(row: Dictionary, key: String) -> String:
	## The row's tick `key` against its stop, "+k" or "-k", or "never"
	## for no such tick (the sentinel -1 kept apart from an early tick).
	var tick := int(row.get(key, -1))
	if tick < 0:
		return "never"
	var k := tick - int(row.get("stop", 0))
	return ("+%d" % k) if k >= 0 else str(k)


static func k8(rows: Array) -> String:
	## K8 The two-liquid pours: each sorted from at most K8_SORTED_TICKS
	## after the stop (a tick before the stop is met: R199; never sorted,
	## the sentinel -1, is not), asleep within K8_ASLEEP_TICKS, nothing
	## unsorted at the end, and H1 to H5.
	var bad := []
	var read := PackedStringArray()
	for row: Dictionary in rows:
		var sorted_tick := int(row.get("sorted_from", -1))
		var stop := int(row.get("stop", 0))
		var waited := after_stop(row, "rest")
		read.append("%s sorted %s asleep %s unsorted %d q in %d" % [row.get("scene", "?"), _from_stop(row, "sorted_from"), _from_stop(row, "rest"),
			measure(row, "unsorted_q"), measure(row, "unsorted_columns")])
		var ok := sorted_tick >= 0 and sorted_tick <= stop + K8_SORTED_TICKS and waited >= 0 and waited <= K8_ASLEEP_TICKS
		ok = ok and measure(row, "unsorted_q") == 0 and measure(row, "unsorted_columns") == 0 and _hard(row)
		if not ok:
			bad.append(row)
	return _covered("K8", "pours2", ["pours2"], rows, bad.is_empty() and not rows.is_empty(), "%s; not met: %s" % ["; ".join(read), _names(bad)])


static func k9_within(met: int, derived: int) -> bool:
	## K9's window: no fewer substeps than derived and at most 2 percent
	## more.
	return met >= derived and met * 100 <= derived * 102


static func k9(rows: Array) -> String:
	## K9 The sink scenes: each tracer arrives whole (the row's "whole":
	## one particle of the amount it was placed with, or the cell of
	## mercury's 1_048_576 q all in the floor row) within the window of its
	## derived count; scene 1's first move within the window of 13. Oil
	## rising in water does not arrive in the 200 ticks (spec 10.3): its
	## tracer still one particle of its placed amount (whole), its first
	## move within the window of 61, at least K9_OIL_ROWS rows risen, and
	## no arrival asked (R199 (1)).
	var bad := []
	var read := PackedStringArray()
	for row: Dictionary in rows:
		var scene := str(row.get("scene", ""))
		var ok := bool(row.get("whole", false))
		var first := int(row.get("first_move", -1))
		if K9_FIRST_MOVE.has(scene):
			ok = ok and k9_within(first, int(K9_FIRST_MOVE[scene]))
		if scene == K9_OIL:
			ok = ok and int(row.get("risen", 0)) >= K9_OIL_ROWS
			read.append("%s first move %d risen %d whole %s" % [scene, first, int(row.get("risen", 0)), str(bool(row.get("whole", false)))])
		else:
			var met := int(row.get("arrived", -1))
			ok = ok and K9_DERIVED.has(scene) and k9_within(met, int(K9_DERIVED.get(scene, 0)))
			read.append("%s %d of %d" % [scene, met, int(K9_DERIVED.get(scene, 0))])
		if not ok:
			bad.append(row)
	return _covered("K9", "sink", ["sink"], rows, bad.is_empty() and not rows.is_empty(), "%s; not met: %s" % ["; ".join(read), _names(bad)])


static func gates_of(set_name: String, rows: Array) -> PackedStringArray:
	## The gates that read the set: H1 to H5 for every set, and each set's
	## own (H6 order, H7 eruption, H8 game; K1 pours, family, outside and
	## slack; K2 pours, family and heap; K4 family and outside; K5 pours;
	## K6 heap; K7 motion; K8 pours2; K9 sink). K3 reads two sets and is
	## gates_of_run's.
	var out := PackedStringArray([h1(set_name, rows), h2(set_name, rows), h3(set_name, rows), h4(set_name, rows), h5(set_name, rows)])
	match set_name:
		"order":
			out.append(h6(rows))
		"eruption":
			out.append(h7(rows))
		"game":
			out.append(h8(rows))
		"pours":
			out.append_array([k1(set_name, rows), k2(set_name, rows), k5(rows)])
		"family":
			out.append_array([k1(set_name, rows), k2(set_name, rows), k4(set_name, rows)])
		"outside":
			out.append_array([k1(set_name, rows), k4(set_name, rows)])
		"slack":
			out.append(k1(set_name, rows))
		"heap":
			out.append_array([k2(set_name, rows), k6(rows)])
		"motion":
			out.append(k7(rows))
		"pours2":
			out.append(k8(rows))
		"sink":
			out.append(k9(rows))
	return out


static func gates_of_run(rows: Array) -> PackedStringArray:
	## Every gate over a run's rows of any sets: each set's own
	## (gates_of), then K3 when the family or the outside is there (with
	## one of them absent it reads FAIL, incomplete: ruling R200).
	var sets := PackedStringArray()
	for row: Dictionary in rows:
		var set_name := str(row.get("set", ""))
		if not sets.has(set_name):
			sets.append(set_name)
	var out := PackedStringArray()
	for set_name in sets:
		out.append_array(gates_of(set_name, _of_set(rows, set_name)))
	if sets.has("family") or sets.has("outside"):
		out.append(k3(rows))
	return out
