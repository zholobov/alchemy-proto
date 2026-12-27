class_name TestSettlingCompare
extends RefCounted
## Unit tests for the settling probe's log reader and H9's comparer
## (SettlingCompare; amendment 3 of the settling design, 8.4, C34 and
## C38; the plan's Task F5 and its review's fix round). Each test writes
## small made-up folders of logs under the user directory and reads the
## comparer's lines and status.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_compare_h9_compares_by_scene(),
		_test_compare_h9_scene_twice(),
		_test_compare_reader_refuses_a_large_log(),
		_test_compare_h9_runner_hash(),
		_test_compare_h9_reference_without_stop(),
		_test_compare_h9_unreadable_lines(),
		_test_compare_h9_row_and_crsr_disagree(),
		_test_compare_h9_no_folder_and_build_twice(),
		_test_compare_rows_of_read_the_past(),
	]


## H9's made-up folders (amendment 3, 8.4), written under the user
## directory and emptied by each test that writes them.
const H9_DIR := "user://test_settling_h9/"


static func _logs_at(folder: String, files: Dictionary) -> String:
	## The folder H9_DIR + folder emptied and holding `files`, name to
	## text; its path.
	var path := H9_DIR + folder
	DirAccess.make_dir_recursive_absolute(path)
	for old in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(old))
	for file_name: String in files:
		var f := FileAccess.open(path.path_join(file_name), FileAccess.WRITE)
		f.store_string(files[file_name])
		f.close()
	return path


static func _row_line(scene: String, fields: Dictionary, drop: String = "") -> String:
	## A probe's ROW line: the scene's row with H9's fields (stop 60, rest
	## 95, first_sleep 95, ticks_run 196, hash 5, twin_hash 7) and a field
	## H9 does not read, `fields` over them, the key `drop` taken out.
	var row := {"set": "pours", "scene": scene, "stop": 60, "rest": 95, "first_sleep": 95, "ticks_run": 196, "hash": 5, "twin_hash": 7, "still_from": 73}
	row.merge(fields, true)
	row.erase(drop)
	return "ROW " + var_to_str(row).replace("\n", " ") + "\n"


static func _crsr_line(scene: String, figures: Array) -> String:
	## A CRSR line, spike 7's form, with `figures` [stop, rest, first_sleep,
	## ticks_run, hash].
	return "CRSR %s | stop %d | rest %d | sorted_from -9 | books 0 | first_sleep %d | ticks_run %d | hash %d | over 0 | holes 0 | short 0 | spread 0 | unsorted 0 | live 9\n" % [
		scene, figures[0], figures[1], figures[2], figures[3], figures[4]]


static func _test_compare_h9_compares_by_scene() -> Dictionary:
	## H9 (amendment 3, 8.4), SettlingCompare.compare_dirs(build, reference):
	## each reference scene (its ROW and CRSR lines, by the scene's name)
	## held to the build's in stop, rest, first_sleep, ticks_run, hash and
	## twin_hash, each where the reference has it; a line a reference
	## scene, "H9 <scene>: EQUAL" or "H9 <scene>: DIFFERS <field>: <build>
	## for <reference>", "H9 <scene>: MISSING ..." for one the build lacks,
	## and "GATE H9: PASS|FAIL (<n> scenes, <m> differ, <k> missing)";
	## status 0 on PASS, 1 on FAIL. Folders: the reference holds
	## pour:Water's ROW (with its CRSR, as the probe prints both) and the
	## runner's g:fill CRSR. (a) The build the same, with other lines and
	## a field H9 does not read differing (PASS, both EQUAL, "2 scenes, 0
	## differ, 0 missing"). (b) The build's twin_hash 8 (FAIL, "DIFFERS
	## twin_hash: 8 for 7"). (c) The build without g:fill (FAIL, "H9
	## g:fill: MISSING", "2 scenes, 0 differ, 1 missing"). (d) The build's
	## row without twin_hash (FAIL, "DIFFERS twin_hash: none for 7"). (e)
	## A build scene the reference lacks is not judged (PASS). (f) An empty
	## reference (FAIL, "0 scenes": nothing compared is no pass). Break: a
	## field not read, a reference scene the build lacks passed, the CRSR
	## lines not read, a missing field read as equal, an empty comparison
	## passed.
	var fill := _crsr_line("g:fill", [30, -9, 40, 200, 9])
	var ref := _logs_at("a_ref", {"pours__pour_Water.log": "noise\n" + _row_line("pour:Water", {}) + _crsr_line("pour:Water", [60, 95, 95, 196, 5]),
		"run96__g_fill.log": "CRS g:fill | t 0\n" + fill})
	var got := []
	for case: Array in [
			[{"p.log": _row_line("pour:Water", {"still_from": 80, "ms": 12}), "r.log": "RUN96 g:fill\n" + fill}, ref],
			[{"p.log": _row_line("pour:Water", {"twin_hash": 8}), "r.log": fill}, ref],
			[{"p.log": _row_line("pour:Water", {})}, ref],
			[{"p.log": _row_line("pour:Water", {}, "twin_hash"), "r.log": fill}, ref],
			[{"p.log": _row_line("pour:Water", {}) + _row_line("pour:Mercury", {"hash": 1}), "r.log": fill}, ref],
			[{"p.log": _row_line("pour:Water", {})}, _logs_at("a_empty", {})]]:
		var build := _logs_at("a_build", case[0])
		got.append(SettlingCompare.compare_dirs(build, case[1]))
	var lines := []
	var status := []
	for r: Dictionary in got:
		lines.append(r.get("lines", PackedStringArray()))
		status.append(int(r.get("status", -1)))
	var want_status := [0, 1, 1, 1, 0, 1]
	var ok: bool = status == want_status
	ok = ok and str(lines[0]).contains("H9 g:fill: EQUAL") and str(lines[0]).contains("H9 pour:Water: EQUAL") and str(lines[0]).contains("GATE H9: PASS (2 scenes, 0 differ, 0 missing)")
	ok = ok and str(lines[1]).contains("H9 pour:Water: DIFFERS twin_hash: 8 for 7") and str(lines[1]).contains("GATE H9: FAIL (2 scenes, 1 differ, 0 missing)")
	ok = ok and str(lines[2]).contains("H9 g:fill: MISSING") and str(lines[2]).contains("GATE H9: FAIL (2 scenes, 0 differ, 1 missing)")
	ok = ok and str(lines[3]).contains("DIFFERS twin_hash: none for 7") and str(lines[4]).contains("GATE H9: PASS (2 scenes") and not str(lines[4]).contains("pour:Mercury")
	ok = ok and str(lines[5]).contains("GATE H9: FAIL (0 scenes")
	return H.result("compare_h9_compares_by_scene", ok, "expected the statuses %s and the lines named in the comment; got %s, %s" % [str(want_status), str(status), str(lines)])


static func _test_compare_h9_scene_twice() -> Dictionary:
	## H9 on a scene met twice (four scenes are in both family and flips):
	## two rows equal in H9's fields read as one scene, one line; unequal
	## rows are reported by name, whether in the build ("TWICE IN THE
	## BUILD") or in the reference ("TWICE IN THE REFERENCE"), and counted
	## as differing; never a silent pass. Folders: the reference holds
	## fill:7/16 in family.log and flips.log, equal. (a) The build the same
	## (PASS, one line "H9 fill:7/16: EQUAL", "1 scenes, 0 differ"). (b)
	## The build's flips row with hash 6 (FAIL, "H9 fill:7/16: TWICE IN THE
	## BUILD" naming hash, "1 differ"). (c) The reference's own two rows
	## unequal (rest 96 in flips; FAIL, "TWICE IN THE REFERENCE"). Break:
	## the second row of a scene dropped or let override the first, a scene
	## met twice counted twice.
	var twice := {"family.log": _row_line("fill:7/16", {"set": "family"}), "flips.log": _row_line("fill:7/16", {"set": "flips"})}
	var ref := _logs_at("b_ref", twice)
	var lines := []
	var status := []
	var unequal := twice.duplicate()
	unequal["flips.log"] = _row_line("fill:7/16", {"set": "flips", "hash": 6})
	for pair: Array in [[twice, ref], [unequal, ref]]:
		var r := SettlingCompare.compare_dirs(_logs_at("b_build", pair[0]), pair[1])
		lines.append(r.get("lines", PackedStringArray()))
		status.append(int(r.get("status", -1)))
	var ref_unequal := twice.duplicate()
	ref_unequal["flips.log"] = _row_line("fill:7/16", {"set": "flips", "rest": 96})
	var r3 := SettlingCompare.compare_dirs(_logs_at("b_build", twice), _logs_at("b_ref2", ref_unequal))
	lines.append(r3.get("lines", PackedStringArray()))
	status.append(int(r3.get("status", -1)))
	var ok: bool = status == [0, 1, 1] and (lines[0] as PackedStringArray).size() == 2 and str(lines[0]).contains("H9 fill:7/16: EQUAL")
	ok = ok and str(lines[0]).contains("GATE H9: PASS (1 scenes, 0 differ, 0 missing)")
	ok = ok and str(lines[1]).contains("H9 fill:7/16: TWICE IN THE BUILD") and str(lines[1]).contains("hash") and str(lines[1]).contains("1 differ")
	ok = ok and str(lines[2]).contains("H9 fill:7/16: TWICE IN THE REFERENCE") and str(lines[2]).contains("rest")
	return H.result("compare_h9_scene_twice", ok, "expected the statuses [0, 1, 1] and the lines named in the comment; got %s, %s" % [str(status), str(lines)])


static func _test_compare_reader_refuses_a_large_log() -> Dictionary:
	## The gate reader (amendment 3, C38; ruling R352),
	## SettlingCompare.read_logs(dir, most): the .log files of the folder by
	## name, each [name, text]; a log longer than `most` bytes (by default
	## LOG_MOST_BYTES, 200 MB) refuses the whole folder by its length, read
	## before any file is opened: one line naming it, no log read; the
	## comparer then gives that line alone and status 2, and so does the
	## probe's --gates. Folders: (a) two logs of 200 and 201 bytes, most
	## 201 (both read, in name order); (b) most 200 (refused, the line
	## naming b.log and "201 bytes", no log); (c) compare_dirs over (b)'s
	## limit (one line, status 2); (d) a sparse log one byte past 200 MB
	## with the default bound (refused; made by a seek, so it takes no room,
	## and removed). Break: the bound read as >=, the length read after the
	## text, a refused folder's other logs still read, the default bound
	## not 200 MB.
	var path := _logs_at("c_logs", {"a.log": "x".repeat(200), "b.log": "y".repeat(201), "c.txt": "z".repeat(900)})
	var whole := SettlingCompare.read_logs(path, 201)
	var cut := SettlingCompare.read_logs(path, 200)
	var compared := SettlingCompare.compare_dirs(path, path, 200)
	var logs: Array = whole.get("logs", [])
	var names := []
	for entry: Array in logs:
		names.append(entry[0])
	var ok: bool = str(whole.get("refused", "?")).is_empty() and names == ["a.log", "b.log"] and str(logs[1][1] if logs.size() > 1 else "").length() == 201
	ok = ok and str(cut.get("refused", "")).contains("b.log") and str(cut.get("refused", "")).contains("201 bytes") and (cut.get("logs", [0]) as Array).is_empty()
	ok = ok and int(compared.get("status", -1)) == 2 and (compared.get("lines", PackedStringArray()) as PackedStringArray).size() == 1
	var big := _logs_at("c_big", {})
	var f := FileAccess.open(big.path_join("huge.log"), FileAccess.WRITE)
	f.seek(SettlingCompare.LOG_MOST_BYTES)
	f.store_8(10)
	f.close()
	var size := FileAccess.get_size(big.path_join("huge.log"))
	var refused := SettlingCompare.read_logs(big)
	DirAccess.remove_absolute(big.path_join("huge.log"))
	ok = ok and SettlingCompare.LOG_MOST_BYTES == 200 * 1048576 and size == SettlingCompare.LOG_MOST_BYTES + 1 and str(refused.get("refused", "")).contains("huge.log")
	return H.result("compare_reader_refuses_a_large_log", ok, "expected a and b read under 201, b refused under 200 (\"201 bytes\"), the comparer's one line and status 2, the 200 MB + 1 log refused; got %s, %s, %s, %d bytes, %s" % [
		str(names), str(cut.get("refused", "")), str(compared), size, str(refused.get("refused", ""))])


static func _joined(result: Dictionary) -> String:
	## The comparer's lines as one text, a line each (str() of the array
	## would escape the lines' apostrophes).
	return "\n".join(result.get("lines", PackedStringArray()))


static func _test_compare_h9_runner_hash() -> Dictionary:
	## M1 (Task F5's review): a runner scene's fields come from its CRSR
	## line alone, so its hash differing in the build reads "DIFFERS hash".
	## Reference g:fill CRSR hash 9; build hash 10 (FAIL, "H9 g:fill:
	## DIFFERS hash: 10 for 9"); build first_sleep 41 (FAIL, "first_sleep:
	## 41 for 40"). Break: the CRSR fields not parsed (the runner scenes
	## pass on their names).
	var ref := _logs_at("d_ref", {"run96__g_fill.log": _crsr_line("g:fill", [30, -9, 40, 200, 9])})
	var hashed := SettlingCompare.compare_dirs(_logs_at("d_build", {"r.log": _crsr_line("g:fill", [30, -9, 40, 200, 10])}), ref)
	var slept := SettlingCompare.compare_dirs(_logs_at("d_build2", {"r.log": _crsr_line("g:fill", [30, -9, 41, 200, 9])}), ref)
	var ok := int(hashed.get("status", -1)) == 1 and str(hashed.get("lines", "")).contains("H9 g:fill: DIFFERS hash: 10 for 9")
	ok = ok and int(slept.get("status", -1)) == 1 and str(slept.get("lines", "")).contains("first_sleep: 41 for 40")
	return H.result("compare_h9_runner_hash", ok, "expected DIFFERS hash: 10 for 9 and first_sleep: 41 for 40, status 1; got %s; %s" % [str(hashed), str(slept)])


static func _test_compare_h9_reference_without_stop() -> Dictionary:
	## M2: a reference scene whose lines yield none of H9's fields, or no
	## stop, is named and fails the gate, never EQUAL on nothing. Reference:
	## x:1's ROW with none of the six, x:2's ROW without stop, pour:Water
	## whole; build: the three with every field. Lines "H9 x:1: NOT
	## COMPARABLE: the reference's lines hold no stop (fields read: none)",
	## "H9 x:2: NOT COMPARABLE ... (fields read: rest, first_sleep,
	## ticks_run, hash, twin_hash)", pour:Water EQUAL, "GATE H9: FAIL (3
	## scenes, 2 differ, 0 missing)". Break: an empty want read as EQUAL.
	var bare := "ROW " + var_to_str({"set": "x", "scene": "x:1"}).replace("\n", " ") + "\n"
	var ref := _logs_at("e_ref", {"x.log": bare + _row_line("x:2", {}, "stop"), "p.log": _row_line("pour:Water", {})})
	var build := _logs_at("e_build", {"x.log": _row_line("x:1", {}) + _row_line("x:2", {}), "p.log": _row_line("pour:Water", {})})
	var r := SettlingCompare.compare_dirs(build, ref)
	var text := _joined(r)
	var ok := int(r.get("status", -1)) == 1 and text.contains("H9 x:1: NOT COMPARABLE: the reference's lines hold no stop (fields read: none)")
	ok = ok and text.contains("H9 x:2: NOT COMPARABLE: the reference's lines hold no stop (fields read: rest, first_sleep, ticks_run, hash, twin_hash)")
	ok = ok and text.contains("H9 pour:Water: EQUAL") and text.contains("GATE H9: FAIL (3 scenes, 2 differ, 0 missing)")
	return H.result("compare_h9_reference_without_stop", ok, "expected x:1 and x:2 NOT COMPARABLE and FAIL (3 scenes, 2 differ); got %s" % str(r))


static func _test_compare_h9_unreadable_lines() -> Dictionary:
	## M3: a ROW or CRSR line that cannot be read (a ROW that is no
	## dictionary or names no scene; a CRSR whose fields are not
	## "<key> <integer>" each or which does not end at its "live" field,
	## a line cut short) is counted and named by its folder and file, and
	## fails the gate in either folder. Reference r.log: pour:Water whole
	## and a ROW cut short; build b.log: pour:Water whole and a CRSR cut
	## inside its hash. Lines "H9 unread in the build: b.log: 1 lines (ROW
	## 0, CRSR 1)", "H9 unread in the reference: r.log: 1 lines (ROW 1,
	## CRSR 0)", pour:Water EQUAL, "GATE H9: FAIL (1 scenes, 0 differ, 0
	## missing, 2 lines unread)"; the same build against a whole reference
	## FAIL with 1 line unread. Break: a cut line skipped without a word.
	var whole := _row_line("pour:Water", {})
	var cut_row := whole.substr(0, 30) + "\n"
	var cut_crsr := _crsr_line("g:fill", [30, -9, 40, 200, 9]).substr(0, 95) + "\n"
	var ref := _logs_at("f_ref", {"r.log": whole + cut_row})
	var build := _logs_at("f_build", {"b.log": whole + cut_crsr})
	var r := SettlingCompare.compare_dirs(build, ref)
	var text := str(r.get("lines", ""))
	var r2 := SettlingCompare.compare_dirs(build, _logs_at("f_ref2", {"r.log": whole}))
	var ok := int(r.get("status", -1)) == 1 and text.contains("H9 unread in the build: b.log: 1 lines (ROW 0, CRSR 1)")
	ok = ok and text.contains("H9 unread in the reference: r.log: 1 lines (ROW 1, CRSR 0)") and text.contains("H9 pour:Water: EQUAL")
	ok = ok and text.contains("GATE H9: FAIL (1 scenes, 0 differ, 0 missing, 2 lines unread)")
	ok = ok and int(r2.get("status", -1)) == 1 and str(r2.get("lines", "")).contains("GATE H9: FAIL (1 scenes, 0 differ, 0 missing, 1 lines unread)")
	return H.result("compare_h9_unreadable_lines", ok, "expected both cut lines named and counted, FAIL; got %s; %s (the cut CRSR: %s)" % [str(r), str(r2), cut_crsr])


static func _test_compare_h9_row_and_crsr_disagree() -> Dictionary:
	## M5: a ROW and a CRSR line of one log that disagree on a field are
	## reported as such, not as a scene met twice. Build p.log: pour:Water's
	## ROW hash 5 and its CRSR hash 6: "H9 pour:Water: ROW AND CRSR
	## DISAGREE IN THE BUILD: hash 5 in p.log's ROW, 6 in p.log's CRSR",
	## FAIL, no "TWICE"; the same in the reference: "... IN THE REFERENCE".
	## Break: the old label.
	var both := _row_line("pour:Water", {}) + _crsr_line("pour:Water", [60, 95, 95, 196, 6])
	var r := SettlingCompare.compare_dirs(_logs_at("g_build", {"p.log": both}), _logs_at("g_ref", {"p.log": _row_line("pour:Water", {})}))
	var r2 := SettlingCompare.compare_dirs(_logs_at("g_build2", {"p.log": _row_line("pour:Water", {})}), _logs_at("g_ref2", {"p.log": both}))
	var text := _joined(r)
	var ok := int(r.get("status", -1)) == 1 and text.contains("H9 pour:Water: ROW AND CRSR DISAGREE IN THE BUILD: hash 5 in p.log's ROW, 6 in p.log's CRSR")
	ok = ok and not text.contains("TWICE") and int(r2.get("status", -1)) == 1 and _joined(r2).contains("ROW AND CRSR DISAGREE IN THE REFERENCE")
	return H.result("compare_h9_row_and_crsr_disagree", ok, "expected ROW AND CRSR DISAGREE in the build and in the reference; got %s; %s" % [str(r), str(r2)])


static func _test_compare_h9_no_folder_and_build_twice() -> Dictionary:
	## M10: a folder that does not exist gives its one line and status 2,
	## as the build and as the reference; a scene of the build alone met
	## twice with unequal rows is reported ("H9 extra:1: TWICE IN THE
	## BUILD") and fails the gate. Break: a missing folder read as empty,
	## the build's own scenes not read for doubles.
	var ref := _logs_at("h_ref", {"p.log": _row_line("pour:Water", {})})
	var no_ref := SettlingCompare.compare_dirs(_logs_at("h_build", {"p.log": _row_line("pour:Water", {})}), H9_DIR + "h_absent")
	var no_build := SettlingCompare.compare_dirs(H9_DIR + "h_absent", ref)
	var twice := SettlingCompare.compare_dirs(_logs_at("h_build2", {"p.log": _row_line("pour:Water", {}), "a.log": _row_line("extra:1", {}),
		"b.log": _row_line("extra:1", {"hash": 6})}), ref)
	var ok := int(no_ref.get("status", -1)) == 2 and (no_ref.get("lines", PackedStringArray()) as PackedStringArray).size() == 1
	ok = ok and str(no_ref.get("lines", "")).contains("no directory") and int(no_build.get("status", -1)) == 2
	ok = ok and int(twice.get("status", -1)) == 1 and str(twice.get("lines", "")).contains("H9 extra:1: TWICE IN THE BUILD")
	return H.result("compare_h9_no_folder_and_build_twice", ok, "expected status 2 with one line twice and the build's double named, status 1; got %s; %s; %s" % [
		str(no_ref), str(no_build), str(twice)])


static func _test_compare_rows_of_read_the_past() -> Dictionary:
	## The gates' rows of a folder's logs (SettlingCompare.rows_of; Task
	## F5's review, M8): each log's ROW lines, each row given the log's
	## script errors and "past", the N of its header's "past N ticks" (-1
	## when the header has none: a log made before the run rule). Logs:
	## a.log "past 100 ticks" and two rows, b.log "past 0 ticks", c.log a
	## header without past and a SCRIPT ERROR line. Break: the past of one
	## log given to another, a header without past read as 100.
	var head := "=== settling probe: set pours, 1 scenes%s ===\n"
	var logs := [["a.log", head % ", past 100 ticks" + _row_line("pour:Water", {}) + _row_line("pour:Mercury", {})],
		["b.log", head % ", past 0 ticks" + _row_line("sink:1", {})],
		["c.log", head % "" + "SCRIPT ERROR: x\n" + _row_line("heap:Oil", {})]]
	var rows := SettlingCompare.rows_of(logs)
	var got := []
	for row: Dictionary in rows:
		got.append([row.get("scene", "?"), row.get("past", "?"), row.get("script_errors", "?")])
	var want := [["pour:Water", 100, 0], ["pour:Mercury", 100, 0], ["sink:1", 0, 0], ["heap:Oil", -1, 1]]
	return H.result("compare_rows_of_read_the_past", str(got) == str(want), "expected %s; got %s" % [str(want), str(got)])

