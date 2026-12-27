class_name SettlingGates
extends RefCounted
## The settling probe's gates (settling design 2026-11-23, 10.3; the
## settling plan's Task 13; rulings R196 and R198): each of the hard gates
## H1 to H8 and the counted gates K1 to K9 as a function of a set's rows,
## returning its line, "GATE <name> <set>: PASS" or "... FAIL", with what
## it read in brackets; and the counted gates' floors as constants. The
## floors are the run of record's counts (the plan amendment's Task A6,
## 2026-12-20, logs/record/gates.log) where they are at or above the
## design's (10.3, spike 4's arm AX), the design's floor beside each in
## its comment (the plan amendment's Task A7). Not a test; a library of
## the probe (tests/perf/liquids/settling/), with no entry point. Every
## figure an integer.
##
## Amendment 1 of the design (2026-12-14, 8.3, 8.4, 8.7 and 8.8; the plan
## amendment's Task A2): H4 gains the sealed box's verdict (C14) and reads
## the trap's fullest corridor cell (C15); K8 is four readings (C22); K10
## is added over the set `rows` (C20). H8's clauses (C12, C13) are
## LiquidScenarios96.rest_clauses'.
##
## Amendment 3 of the design (2026-12-26, 8.1 to 8.4; the plan's Task F5):
## a clause that names the tick of a sleep (K1's 50 and the slack probe's
## 60, K8's 100 of C22, K6's 50 and K10's 100) is met when the scene is
## still by that tick (C31: still_by, the picture and the velocities read
## to the run's end), the sleep printed beside it, "met by C31" where the
## sleep alone is late; at rest by the run's end is a record (_end_record),
## a scene that ends its run not still a FAIL; K5's pit reads the dead band
## (C32); H4 at every tick's end of the pours reads the size rule's largest
## particle (C33). And H9, the law built held to the law measured: the
## comparer of a build's logs against a reference's (compare_dirs), over
## the gate reader (read_logs), which refuses a log above LOG_MOST_BYTES.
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
##   fill_most_tick  the pours: [the fullest open cell's fill at any tick's
##                   end, the tick] (amendment 3, C33);
##   still_from, motion0_from  the tick of the last drawn change (the stop
##                   when none follows it) and the first tick from which no
##                   live particle has a velocity word not 0 to the run's
##                   end, -1 when one has at the end (amendment 3, C31;
##                   SettlingSeen);
##   flat_from       the heap: the first tick from which the spread is at
##                   most the top rows' largest particle to the run's end;
##   hash, hash_reversed  the order set: the state hash at the end with the
##                   walk in force and reversed;
##   capped          the eruption: the live particles at VEL_CAP_Q;
##   clauses         the game set: LiquidScenarios96.rest_clauses' lines;
##   credit_tick, landing_speed  the motion set (K7);
##   escaped, gas_start, gas_end  the trap (ruling R196);
##   corridor_most_q the trap: the fullest corridor cell at the end
##                   (amendment 1, C15);
##   sealed_spreads, sealed_least_q  odd:sealed: each interior row's
##                   largest fill less its least, and the least fill of an
##                   open cell, at the end (amendment 1, C14);
##   last_nonzero    the two-liquid pours: the last tick at whose end a
##                   live particle has a velocity word not 0, -1 for none
##                   (amendment 1, C22; K8 reads it with m's nonzero, the
##                   same count at the run's end);
##   asleep_from, above_q, record  the set rows (amendment 1, C20): the
##                   first tick of the last unbroken run of wholly skipped
##                   ticks reaching the run's end (-1 for none), the lower
##                   substance's amount above the interface row at the end,
##                   and true on the two records (for the reader of the
##                   log: K10 knows a record by its name);
##   arrived, whole, first_move, risen  the sink set's tracer (K9; whole:
##                   the tracer still one particle of its placed amount,
##                   or the cell's all in the floor row).
## "At rest" is rest >= 0: H3 to H5 read the scenes at rest (a scene never
## at rest is K1's), and the counted gates count a scene not at rest as
## not met, but where C31 reads it (amendment 3): there a scene not at rest
## by the run's end that ends still is met and named, and one that ends
## not still fails.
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
## K1 Asleep, read by C31 (amendment 3, 8.1): the family still within N
## ticks of the stop; the slack probe's ticks; the playtest pours' ticks
## from the stop. The count is the record's: the family within 50 ticks 58
## (the design's 53). The family's and the outside's "at rest by the run's
## end" (the record's 58 of 58 and 8 of 8) is a record since amendment 3.
const K1_FAMILY_WITHIN_50 := 58
const K1_SLACK_TICKS := 60
const K1_POUR_TICKS := 50
## K2 Flat, one liquid: the step of the level law, 2 * SHARE_MIN_Q - 1 =
## 2047 q a column (design 6.10): (n - 1) * 2047 over n columns, 65_504
## over the pours' 33 and 20_470 over the heap's 11.
const K2_STEP_Q := 2 * LiquidConstants.SHARE_MIN_Q - 1
## K3 Flat, every scene: the scenes under a sixteenth of the 66 of the
## family and the eight outside (the count within a 64th printed beside
## it, not gated). The record's count, 66 of 66 (the design's floor 64).
const K3_UNDER_SIXTEENTH := 66
const K3_SCENES := 66
## K4 Sorted: the family with no unsorted amount; the eight outside at
## most a 64th. The record's counts, 58 of 58 and 8 of 8 (the design's
## floors 58 and 8).
const K4_FAMILY_SORTED := 58
const K4_OUTSIDE_SORTED := 8
## K6 Viscosity: the heap's ticks to still (C31), and its order on the
## ticks to flat and to asleep.
const K6_TICKS := 50
## K6's order: a scene never asleep is later than any tick.
const NEVER := 1 << 40
## K5 (amendment 3, C32): the pit cell holds less than a cell and the dead
## band, 1_049_600 q.
const K5_PIT_BELOW_Q := FixedMath.FRAC_ONE + LiquidConstants.SHARE_MIN_Q
## H4 at every tick's end of the pours (amendment 3, C33): no cell's fill
## above a cell, the size rule's largest particle at a boundary (a quarter
## of a cell) and the over measure's 256 q of slack, 1_310_976 q.
const H4_POUR_MOST_Q := FixedMath.FRAC_ONE + LiquidConstants.SIZE_MAX_Q + SettlingMeasure.OVER_Q
## C31's two readings: a row without either is not still.
const C31_READINGS: Array[String] = ["still_from", "motion0_from"]
## The gate reader (amendment 3, C38; ruling R352): no log above this many
## bytes is read; the reader refuses it by its length, before it is
## opened.
const LOG_MOST_BYTES := 200 * 1048576
## H9's fields (amendment 3, 8.4), each compared where the reference has
## it.
const H9_FIELDS: Array[String] = ["stop", "rest", "first_sleep", "ticks_run", "hash", "twin_hash"]
const HEAP_ORDER: PackedStringArray = ["heap:Mercury", "heap:Water", "heap:Acid", "heap:Oil"]
## K7 Motion kept: the bubble's credit tick under the laws in force, and
## the critical landing speed of sand in water.
const K7_BUBBLE_TICK := 7
const K7_LANDING_SPEED := 64_210
## K8 The two-liquid pours: sorted from, still from and asleep, ticks
## after the stop (amendment 1, C22: the sleep's 100 is read and reported,
## no verdict).
const K8_SORTED_TICKS := 30
const K8_STILL_TICKS := 50
const K8_ASLEEP_TICKS := 100
## The readings K8 needs of a row (fix round 1 of Task A2): a row without
## one is not met; "m.<name>" is a figure of the end measure (a missing
## figure is not a 0).
const K8_READINGS: Array[String] = ["stop", "sorted_from", "rest", "last_nonzero", "m.nonzero", "m.unsorted_q", "m.unsorted_columns", "still_from",
	"motion0_from"]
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
## K10 The set rows (amendment 1, 8.7): asleep from at most this tick
## (scenario 2's window) through the run's end.
const K10_ASLEEP_BY := 100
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


static func still_by(row: Dictionary, ticks: int) -> bool:
	## Amendment 3, C31 (8.1): still by the stop + ticks, both of: the
	## picture still from a tick at or before it (still_from - stop <=
	## ticks) and no velocity from a tick at or before it (motion0_from -
	## stop <= ticks, motion0_from a tick, not -1). Both are read to the
	## run's end, so a scene that went still and changed again carries the
	## later tick. A row without either reading is not still.
	if not _unread(row, C31_READINGS).is_empty():
		return false
	var stop := int(row.get("stop", 0))
	var motion := int(row["motion0_from"])
	return int(row["still_from"]) - stop <= ticks and motion >= 0 and motion - stop <= ticks


static func ends_still(row: Dictionary) -> bool:
	## C31's "ends its run still": both readings carried and no velocity at
	## the run's end (motion0_from a tick, not -1). The picture's own
	## reading is still by the run's last tick by its definition (the tick
	## of the last drawn change is at most the last tick).
	return _unread(row, C31_READINGS).is_empty() and int(row["motion0_from"]) >= 0


static func _times(row: Dictionary, sleep_key: String) -> String:
	## C31's three times of a row against its stop: "still +a, no velocity
	## +b, asleep +c" ("never" for -1, "not read" for a row without it).
	var out := PackedStringArray()
	for pair: Array in [["still", "still_from"], ["no velocity", "motion0_from"], ["asleep", sleep_key]]:
		out.append("%s %s" % [pair[0], _from_stop(row, pair[1]) if row.has(pair[1]) else "not read"])
	return ", ".join(out)


static func _late(row: Dictionary, sleep_key: String, ticks: int) -> bool:
	## Whether the sleep alone misses the clause's ticks: never asleep (-1,
	## or no reading), or asleep later than stop + ticks.
	var tick := int(row.get(sleep_key, -1))
	return tick < 0 or tick - int(row.get("stop", 0)) > ticks


static func _c31(rows: Array, ticks: int, sleep_key: String) -> Dictionary:
	## C31 over rows: "met", the rows still by stop + ticks; "late", the
	## rest; "text", each row's three times where the rows are few (four
	## or fewer), else those of the rows met by C31 alone and not met, with
	## "met by C31" on each row met whose sleep alone is late.
	var met := []
	var late := []
	var texts := PackedStringArray()
	for row: Dictionary in rows:
		var ok := still_by(row, ticks)
		var by_c31 := ok and _late(row, sleep_key, ticks)
		if ok:
			met.append(row)
		else:
			late.append(row)
		if rows.size() <= 4 or by_c31 or not ok:
			var gone := _unread(row, C31_READINGS)
			texts.append("%s: %s%s%s" % [row.get("scene", "?"), _times(row, sleep_key), ", met by C31" if by_c31 else "",
				(" (without %s)" % ", ".join(gone)) if not gone.is_empty() else ""])
	return {"met": met, "late": late, "text": "; ".join(texts) if not texts.is_empty() else "none to name"}


static func _end_record(rows: Array, sleep_key: String) -> Dictionary:
	## C31's counts (amendment 3, 8.1): at rest by the run's end is a record
	## ("ok" true), the scenes that end their run still (ends_still) and not
	## asleep (the row's sleep_key below 0) named with their times; a scene
	## that ends its run not still makes "ok" false and is named.
	var asleep := 0
	var awake := PackedStringArray()
	var moving := []
	for row: Dictionary in rows:
		if int(row.get(sleep_key, -1)) >= 0:
			asleep += 1
		if not ends_still(row):
			moving.append(row)
		elif int(row.get(sleep_key, -1)) < 0:
			awake.append("%s (%s)" % [row.get("scene", "?"), _times(row, sleep_key)])
	var text := "at rest by the run's end %d of %d (a record); still and not asleep: %s; not still at the end: %s" % [asleep, rows.size(),
		", ".join(awake) if not awake.is_empty() else "none", _all_names(moving)]
	return {"ok": moving.is_empty(), "text": text}


static func _names(rows: Array) -> String:
	## The scenes of the rows, at most LISTED, for a line's detail.
	var out := PackedStringArray()
	for row: Dictionary in rows:
		if out.size() == LISTED:
			out.append("...")
			break
		out.append(str(row.get("scene", "?")))
	return "none" if out.is_empty() else ", ".join(out)


static func _all_names(rows: Array) -> String:
	## The scenes of the rows, every one, for a line's detail (K10's "not
	## met": fix round 1 of Task A2).
	var out := PackedStringArray()
	for row: Dictionary in rows:
		out.append(str(row.get("scene", "?")))
	return "none" if out.is_empty() else ", ".join(out)


static func _unread(row: Dictionary, keys: Array) -> PackedStringArray:
	## The keys of `keys` the row does not carry; a key "m.<name>" is read
	## in the row's end measure.
	var out := PackedStringArray()
	var m: Dictionary = row.get("m", {})
	for key: String in keys:
		var held := m.has(key.substr(2)) if key.begins_with("m.") else row.has(key)
		if not held:
			out.append(key)
	return out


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


static func _sealed_wrong(row: Dictionary) -> bool:
	## C14's verdict of a closed region laid with more than its room (the
	## sealed box), on a row carrying both readings (_h4 fails one that
	## does not): at rest, no cell under a cell (sealed_least_q at least
	## FRAC_ONE) and each of the box's SettlingScenes.SEALED_ROWS rows read
	## (a shorter list fails) with its fills within (n - 1) * K2_STEP_Q
	## over its n = SettlingScenes.SEALED_COLUMNS cells (5 * 2047 = 10_235
	## q).
	var bound := (SettlingScenes.SEALED_COLUMNS - 1) * K2_STEP_Q
	var spreads: Array = row["sealed_spreads"]
	if not at_rest(row) or int(row["sealed_least_q"]) < ONE or spreads.size() != SettlingScenes.SEALED_ROWS:
		return true
	for spread: int in spreads:
		if spread > bound:
			return true
	return false


## The readings each scene's own H4 verdict needs (fix round 1 of Task
## A2): a row of the scene without one fails, the key named in the line.
const H4_READINGS := {
	"trap": ["corridor_most_q", "escaped", "gas_start", "gas_end"],
	"odd:sealed": ["sealed_spreads", "sealed_least_q"],
	"pour:Water": ["fill_most_tick"],
	"pour:Mercury": ["fill_most_tick"],
}


static func _h4(set_name: String, rows: Array) -> Array:
	## H4's reading, [ok, detail]. The verdict is the scene's, chosen by its
	## name (fix round 1 of Task A2), never by the keys a row carries: the
	## trap (C15 and R196), odd:sealed (C14), every other scene the
	## measure's over at rest.
	var bad := []
	var checked := 0
	var unread := PackedStringArray()
	var fullest := PackedStringArray()
	for row: Dictionary in rows:
		var scene := str(row.get("scene", ""))
		var gone := _unread(row, H4_READINGS.get(scene, []))
		var wrong := false
		checked += 1 if at_rest(row) else 0
		if not gone.is_empty():
			wrong = true
			unread.append("%s without %s" % [scene, ", ".join(gone)])
		elif scene == "odd:sealed":
			wrong = _sealed_wrong(row)
		elif scene == "trap":
			wrong = not at_rest(row) or int(row["corridor_most_q"]) > ONE or int(row["escaped"]) != 0 or int(row["gas_end"]) != int(row["gas_start"])
		elif at_rest(row):
			wrong = measure(row, "over") != 0
		if set_name == "pours" and gone.is_empty() and row.has("fill_most_tick"):
			var most: Array = row["fill_most_tick"]
			fullest.append("%s %d q at tick %d" % [scene, int(most[0]), int(most[1])])
			if int(most[0]) > H4_POUR_MOST_Q:
				wrong = true
		if wrong:
			bad.append(row)
	var what := "over in"
	if set_name == "trap":
		what = "over (the fullest corridor cell over a cell), gas escaped or lost, or not at rest in"
	elif set_name == "odd":
		what = "over (odd:sealed: not at rest, a cell under a cell or a row's spread over (n - 1) * %d) in" % K2_STEP_Q
	var detail := "%d at rest, %s: %s" % [checked, what, _names(bad)]
	if set_name == "pours":
		detail += "; at every tick's end no cell above %d q (C33), the fullest cell at a tick's end: %s" % [H4_POUR_MOST_Q,
			", ".join(fullest) if not fullest.is_empty() else "none read"]
	if not unread.is_empty():
		detail += "; a reading missing: %s" % "; ".join(unread)
	return [bad.is_empty(), detail]


static func h4(set_name: String, rows: Array) -> String:
	## H4 Over: at rest no cell over a cell and a particle; in the pours at
	## every tick's end as well, read by C33 (amendment 3, 8.3): no cell's
	## fill above H4_POUR_MOST_Q (fill_most_tick, a row of the pours without
	## it failing, the key named), the fullest cell recorded with its tick;
	## in the trap at rest the fullest corridor
	## cell at most a cell (corridor_most_q, amendment 1's C15; the
	## measure's over not read), and at its end no gas escaped and the gas
	## conserved (ruling R196; a trap not at rest cannot show the clause and
	## fails: R199). A closed region laid with more than its room
	## (odd:sealed) has its own verdict in the design 7.4's words
	## (amendment 1, C14): at rest, no cell under a cell, and each row's
	## fills within (n - 1) * (2 * SHARE_MIN_Q - 1) over its n cells; its
	## over is not read. The trap's and the sealed box's verdicts are
	## chosen by the scene's name, and a row of either without a reading
	## of H4_READINGS fails, the key named (fix round 1 of Task A2: a
	## pre-A2 log's trap row is not judged by the over C15 retired).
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
	## K1 Asleep, read by C31 (amendment 3, 8.1): the pours each still
	## within K1_POUR_TICKS of the stop; the family still within N_TICKS of
	## the stop in K1_FAMILY_WITHIN_50; the slack probe still within
	## K1_SLACK_TICKS; the outside's clause is its sleep by the run's end
	## alone. In every set at rest by the run's end is a record and a scene
	## that ends its run not still fails (_end_record).
	var limit := K1_SLACK_TICKS if set_name == "slack" else (K1_POUR_TICKS if set_name == "pours" else N_TICKS)
	var c := _c31(rows, limit, "rest")
	var within: int = (c["met"] as Array).size()
	var record := _end_record(rows, "rest")
	var ok := false
	match set_name:
		"family":
			ok = within >= K1_FAMILY_WITHIN_50
		"outside":
			ok = true
		_:
			ok = not rows.is_empty() and within == rows.size()
	ok = ok and bool(record["ok"])
	return _covered("K1", set_name, [set_name], rows, ok, "still within %d ticks of the stop %d of %d (C31): %s; not within: %s; %s" % [limit, within,
		rows.size(), c["text"], _names(c["late"]), record["text"]])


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
	## holds less than a cell and the dead band, K5_PIT_BELOW_Q (amendment
	## 3, C32), and the cell above it is not a hole.
	var bad := []
	var pits := PackedStringArray()
	for row: Dictionary in rows:
		var pit: Array = row.get("pit", [K5_PIT_BELOW_Q, 1])
		pits.append("%s %d q" % [row.get("scene", "?"), int(pit[0])])
		if not at_rest(row) or int(pit[0]) >= K5_PIT_BELOW_Q or int(pit[1]) != 0:
			bad.append(row)
	return _covered("K5", "pours", ["pours"], rows, bad.is_empty() and not rows.is_empty(), "the pit under %d q (C32): %s; not met in: %s" % [
		K5_PIT_BELOW_Q, ", ".join(pits), _names(bad)])


static func k6(rows: Array) -> String:
	## K6 Viscosity: each of the heap's four still within K6_TICKS of its
	## stop (C31, amendment 3, 8.1), and neither the ticks to flat within a
	## particle nor the ticks to asleep falling from mercury to water to
	## acid to oil (the order clause stays on those two, G6's: a scene
	## never asleep is later than any tick, NEVER); at rest by the run's
	## end a record, a scene that ends its run not still failing.
	var by_scene := {}
	for row: Dictionary in rows:
		by_scene[str(row.get("scene", ""))] = row
	var ok := true
	var rests := []
	var flats := []
	var order := []
	for scene in HEAP_ORDER:
		if not by_scene.has(scene):
			ok = false
			rests.append(-1)
			flats.append(-1)
			order.append(-1)
			continue
		var row: Dictionary = by_scene[scene]
		var waited := after_stop(row, "rest")
		var flat := after_stop(row, "flat_from")
		var by_order := waited if waited >= 0 else NEVER
		if not still_by(row, K6_TICKS) or flat < 0:
			ok = false
		if not rests.is_empty() and (by_order < int(order[-1]) or flat < int(flats[-1])):
			ok = false
		rests.append(waited)
		flats.append(flat)
		order.append(by_order)
	var c := _c31(rows, K6_TICKS, "rest")
	var record := _end_record(rows, "rest")
	ok = ok and bool(record["ok"])
	return _covered("K6", "heap", ["heap"], rows, ok, "ticks to asleep %s and to flat within a particle %s, mercury to oil; still within %d ticks (C31): %s; %s" % [
		str(rests), str(flats), K6_TICKS, c["text"], record["text"]])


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


static func _still(row: Dictionary) -> String:
	## K8's still reading in its line: the last tick with a velocity against
	## the stop, "none" for no such tick, "not read" for a row without it.
	if not row.has("last_nonzero"):
		return "not read"
	return "none" if int(row["last_nonzero"]) < 0 else _from_stop(row, "last_nonzero")


static func k8(rows: Array) -> String:
	## K8 The two-liquid pours, four readings of each under C22 (amendment
	## 1, 8.8; the stop the second pour's): (a) sorted from at most
	## K8_SORTED_TICKS after the stop (a tick before the stop is met: R199;
	## never sorted, the sentinel -1, is not); (b) no live particle with a
	## velocity word not 0 at the end of any tick from the stop +
	## K8_STILL_TICKS to the run's end, read as last_nonzero at most stop +
	## K8_STILL_TICKS - 1 (-1, no such tick, is met) and, at the run's end,
	## the end measure's nonzero 0 (fix round 1 of Task A2: a run cut at a
	## held rest before stop + K8_STILL_TICKS, its velocities frozen by the
	## skip, is not met); (c) asleep by the run's end, read by C31
	## (amendment 3, 8.1) as a record: a pour still and not asleep is named,
	## one that ends its run not still fails; (d) the ticks from the stop to
	## the sleep against K8_ASLEEP_TICKS, read by C31: met when the pour is
	## still by stop + K8_ASLEEP_TICKS (still_by), the sleep's own ticks in
	## the line beside it (risk 2's measure) and "met by C31" where the
	## sleep alone is late. As in force, nothing
	## unsorted at the end and H1 to H5 on its row. A row without a reading
	## of K8_READINGS is not met, the key named in the line.
	var bad := []
	var read := PackedStringArray()
	for row: Dictionary in rows:
		var sorted_tick := int(row.get("sorted_from", -1))
		var stop := int(row.get("stop", 0))
		var waited := after_stop(row, "rest")
		var sleep := "not asleep" if waited < 0 else ("over" if waited > K8_ASLEEP_TICKS else "within")
		var gone := _unread(row, K8_READINGS)
		var by_sleep := still_by(row, K8_ASLEEP_TICKS)
		var text := "%s sorted %s, last velocity %s, at the end %s moving, asleep %s (the design's %d: %s), unsorted %d q in %d, %s%s" % [row.get("scene", "?"),
			_from_stop(row, "sorted_from"), _still(row), str(measure(row, "nonzero")) if gone.find("m.nonzero") < 0 else "not read",
			_from_stop(row, "rest"), K8_ASLEEP_TICKS, sleep, measure(row, "unsorted_q"), measure(row, "unsorted_columns"), _times(row, "rest"),
			", met by C31" if by_sleep and _late(row, "rest", K8_ASLEEP_TICKS) else ""]
		if not gone.is_empty():
			text += " (without %s)" % ", ".join(gone)
		read.append(text)
		var still := gone.is_empty() and int(row["last_nonzero"]) < stop + K8_STILL_TICKS and measure(row, "nonzero") == 0
		var ok := sorted_tick >= 0 and sorted_tick <= stop + K8_SORTED_TICKS and still and by_sleep and ends_still(row)
		ok = ok and measure(row, "unsorted_q") == 0 and measure(row, "unsorted_columns") == 0 and _hard(row)
		if not ok:
			bad.append(row)
	var record := _end_record(rows, "rest")
	return _covered("K8", "pours2", ["pours2"], rows, bad.is_empty() and not rows.is_empty() and bool(record["ok"]), "%s; %s; not met: %s" % [
		"; ".join(read), record["text"], _names(bad)])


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


static func k10(rows: Array) -> String:
	## K10 The set rows (amendment 1, 8.7, C20): every scene but the two
	## records (known by the scene's name, SettlingScenes.rows_record, never
	## by a row's own "record": fix round 1 of Task A2) asleep from a tick
	## at or before K10_ASLEEP_BY, read by C31 (amendment 3, 8.1): still by
	## K10_ASLEEP_BY (still_by, the stop 0), the sleep (asleep_from: the
	## last unbroken sleep reaching the end, -1 for none) printed beside it
	## and "met by C31" where it alone is late; asleep at the run's end a
	## record, a scene that ends its run not still failing; and holding not
	## one quantum of its lower substance above its interface row at the
	## end (above_q 0). A row without a reading of asleep_from, above_q,
	## still_from or motion0_from fails. The records are read in the line,
	## with no verdict; the line names every scene not met.
	var bad := []
	var read := PackedStringArray()
	var records := PackedStringArray()
	var judged := []
	for row: Dictionary in rows:
		var from := int(row.get("asleep_from", -1))
		var above := int(row.get("above_q", -1))
		var scene := str(row.get("scene", "?"))
		var gone := _unread(row, ["asleep_from", "above_q", "still_from", "motion0_from"])
		var by_sleep := still_by(row, K10_ASLEEP_BY)
		var text := "%s from %d above %d q, %s" % [scene, from, above, _times(row, "asleep_from")]
		if SettlingScenes.rows_record(scene):
			records.append(text + ((" (without %s)" % ", ".join(gone)) if not gone.is_empty() else ""))
			continue
		if by_sleep and _late(row, "asleep_from", K10_ASLEEP_BY):
			text += ", met by C31"
		if not gone.is_empty():
			text += " (without %s)" % ", ".join(gone)
		read.append(text)
		judged.append(row)
		if not gone.is_empty() or not by_sleep or not ends_still(row) or above != 0:
			bad.append(row)
	var record := _end_record(judged, "asleep_from")
	return _covered("K10", "rows", ["rows"], rows, bad.is_empty() and not read.is_empty(), "still by %d with nothing above: %s; records, no verdict: %s; %s; not met: %s" % [
		K10_ASLEEP_BY, "; ".join(read), "; ".join(records) if not records.is_empty() else "none", record["text"], _all_names(bad)])


static func gates_of(set_name: String, rows: Array) -> PackedStringArray:
	## The gates that read the set: H1 to H5 for every set, and each set's
	## own (H6 order, H7 eruption, H8 game; K1 pours, family, outside and
	## slack; K2 pours, family and heap; K4 family and outside; K5 pours;
	## K6 heap; K7 motion; K8 pours2; K9 sink; K10 rows). K3 reads two sets
	## and is gates_of_run's.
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
		"rows":
			out.append(k10(rows))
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


static func _path_of(dir_path: String) -> String:
	## A directory as the reader takes it: as it stands when it is a
	## Godot path or absolute (res://, user://, /), else under the project.
	if dir_path.begins_with("res://") or dir_path.begins_with("user://") or dir_path.begins_with("/"):
		return dir_path
	return "res://" + dir_path.trim_prefix("./")


static func read_logs(dir_path: String, most: int = LOG_MOST_BYTES) -> Dictionary:
	## The gate reader (amendment 3, C38; ruling R352): "logs", the .log
	## files of the directory by sorted name, each [name, text]; "path",
	## the directory read; "refused", "" or the one line that refuses the
	## whole directory: one that does not open, or one holding a .log
	## longer than `most` bytes (by default LOG_MOST_BYTES, 200 MB), read
	## by its length (FileAccess.get_size) before any file is opened. A
	## refused directory reads no log.
	var path := _path_of(dir_path)
	var out := {"path": path, "refused": "", "logs": []}
	var dir := DirAccess.open(path)
	if dir == null:
		out["refused"] = "settling_probe: no directory %s" % path
		return out
	var files := dir.get_files()
	files.sort()
	var names := PackedStringArray()
	for file_name in files:
		if file_name.ends_with(".log"):
			names.append(file_name)
	for file_name in names:
		var size := FileAccess.get_size(path.path_join(file_name))
		if size > most:
			out["refused"] = "settling_probe: %s is %d bytes, above the %d bytes a log read here may hold (ruling R352): refused, no log read" % [
				path.path_join(file_name), size, most]
			return out
	var logs: Array = out["logs"]
	for file_name in names:
		logs.append([file_name, FileAccess.get_file_as_string(path.path_join(file_name))])
	return out


static func h9_records(logs: Array) -> Dictionary:
	## H9's reading of logs ([name, text] each, read_logs'): by scene, the
	## records of its ROW lines (the row's "scene") and CRSR lines (the
	## line's first field), each {"file": the log's name, "fields": the
	## H9_FIELDS the line holds, as integers}, in the order met.
	var by := {}
	for entry: Array in logs:
		for text_line in str(entry[1]).split("\n"):
			var scene := ""
			var fields := {}
			if text_line.begins_with("ROW "):
				var row: Variant = str_to_var(text_line.substr(4))
				if not (row is Dictionary):
					continue
				scene = str((row as Dictionary).get("scene", ""))
				for key in H9_FIELDS:
					if (row as Dictionary).has(key):
						fields[key] = int(row[key])
			elif text_line.begins_with("CRSR "):
				var parts := text_line.substr(5).split(" | ")
				scene = parts[0].strip_edges()
				for k in range(1, parts.size()):
					var key := parts[k].get_slice(" ", 0)
					if H9_FIELDS.has(key):
						fields[key] = int(parts[k].get_slice(" ", 1))
			else:
				continue
			if scene.is_empty():
				continue
			if not by.has(scene):
				by[scene] = []
			(by[scene] as Array).append({"file": entry[0], "fields": fields})
	return by


static func _merged(records: Array) -> Dictionary:
	## A scene's records as one: "fields", every field any of them holds;
	## "unequal", "" or the first field two of them hold with different
	## values, named with both and their logs (a scene met twice with
	## unequal rows).
	var fields := {}
	var seen_in := {}
	for record: Dictionary in records:
		var own: Dictionary = record["fields"]
		for key: String in own:
			if fields.has(key) and int(fields[key]) != int(own[key]):
				return {"fields": fields, "unequal": "%s %d in %s, %d in %s" % [key, int(fields[key]), seen_in[key], int(own[key]), record["file"]]}
			fields[key] = own[key]
			seen_in[key] = record["file"]
	return {"fields": fields, "unequal": ""}


static func h9(build_logs: Array, reference_logs: Array) -> Dictionary:
	## H9 The law built is the law measured (amendment 3, 8.4, C34): every
	## scene of the reference's logs held to the build's, in H9_FIELDS,
	## each field where the reference has it. "lines": a line a reference
	## scene by sorted name, "H9 <scene>: EQUAL", "H9 <scene>: DIFFERS
	## <field>: <build> for <reference>[; ...]" ("none" for a field the
	## build lacks), "H9 <scene>: MISSING from the build's logs", or, for a
	## scene met twice with unequal rows, "H9 <scene>: TWICE IN THE
	## REFERENCE|BUILD with unequal rows: ..." (a scene of the build alone
	## so too, the build's other scenes not judged); then "GATE H9:
	## PASS|FAIL (<n> scenes, <m> differ, <k> missing)", PASS only when n
	## is above 0 and m and k are 0; "status" 0 on PASS, 1 on FAIL.
	var built := h9_records(build_logs)
	var refs := h9_records(reference_logs)
	var lines := PackedStringArray()
	var differ := 0
	var gone := 0
	var scenes: Array = refs.keys()
	scenes.sort()
	for scene: String in scenes:
		var ref := _merged(refs[scene])
		if not str(ref["unequal"]).is_empty():
			lines.append("H9 %s: TWICE IN THE REFERENCE with unequal rows: %s" % [scene, ref["unequal"]])
			differ += 1
			continue
		if not built.has(scene):
			lines.append("H9 %s: MISSING from the build's logs" % scene)
			gone += 1
			continue
		var got := _merged(built[scene])
		if not str(got["unequal"]).is_empty():
			lines.append("H9 %s: TWICE IN THE BUILD with unequal rows: %s" % [scene, got["unequal"]])
			differ += 1
			continue
		var want: Dictionary = ref["fields"]
		var have: Dictionary = got["fields"]
		var diffs := PackedStringArray()
		for key in H9_FIELDS:
			if want.has(key) and (not have.has(key) or int(have[key]) != int(want[key])):
				diffs.append("%s: %s for %d" % [key, str(int(have[key])) if have.has(key) else "none", int(want[key])])
		if diffs.is_empty():
			lines.append("H9 %s: EQUAL" % scene)
		else:
			lines.append("H9 %s: DIFFERS %s" % [scene, "; ".join(diffs)])
			differ += 1
	var extra: Array = built.keys()
	extra.sort()
	for scene: String in extra:
		if refs.has(scene):
			continue
		var got := _merged(built[scene])
		if not str(got["unequal"]).is_empty():
			lines.append("H9 %s: TWICE IN THE BUILD with unequal rows: %s" % [scene, got["unequal"]])
			differ += 1
	var ok := differ == 0 and gone == 0 and not scenes.is_empty()
	lines.append("GATE H9: %s (%d scenes, %d differ, %d missing)" % ["PASS" if ok else "FAIL", scenes.size(), differ, gone])
	return {"lines": lines, "status": 0 if ok else 1}


static func compare_dirs(build_dir: String, reference_dir: String, most: int = LOG_MOST_BYTES) -> Dictionary:
	## H9 over two directories of logs (the probe's --compare and
	## --against), each read by read_logs: a refused one gives its line
	## alone and "status" 2, nothing compared; else h9's lines and status.
	var against := read_logs(reference_dir, most)
	var build := read_logs(build_dir, most)
	for read: Dictionary in [build, against]:
		if not str(read["refused"]).is_empty():
			return {"lines": PackedStringArray([read["refused"]]), "status": 2}
	return h9(build["logs"], against["logs"])
