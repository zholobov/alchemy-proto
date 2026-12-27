class_name SettlingCompare
extends RefCounted
## The settling probe's log reader and H9's comparer (amendment 3 of the
## settling design, 2026-12-26, 8.4, C34 and C38; the plan's Task F5,
## moved out of SettlingGates in its review's fix round, M9). The reader
## (read_logs) is the one the probe's --gates and --compare go through:
## it refuses a folder holding a log above LOG_MOST_BYTES by the log's
## length, before any file is opened (ruling R352). The comparer
## (compare_dirs, h9) holds a build's ROW and CRSR lines to a reference's,
## scene by scene, in H9_FIELDS.

## The gate reader (amendment 3, C38; ruling R352): no log above this many
## bytes is read; the reader refuses it by its length, before it is
## opened.
const LOG_MOST_BYTES := 200 * 1048576
## H9's fields (amendment 3, 8.4), each compared where the reference has
## it.
const H9_FIELDS: Array[String] = ["stop", "rest", "first_sleep", "ticks_run", "hash", "twin_hash"]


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


static func _crsr_fields(text_line: String) -> Dictionary:
	## A CRSR line read: {"scene", "fields"} (H9_FIELDS it holds, as
	## integers), or {} when it cannot be read: no scene, a field after the
	## scene that is not "<key> <integer>", or a line that does not end at
	## its "live" field (spike 7's form always does: a line cut short).
	var parts := text_line.substr(5).split(" | ")
	var scene := parts[0].strip_edges()
	if parts.size() < 2 or scene.is_empty():
		return {}
	var fields := {}
	var last := ""
	for k in range(1, parts.size()):
		var pair := parts[k].strip_edges().split(" ")
		if pair.size() != 2 or not pair[1].is_valid_int():
			return {}
		last = pair[0]
		if H9_FIELDS.has(pair[0]):
			fields[pair[0]] = int(pair[1])
	if last != "live":
		return {}
	return {"scene": scene, "fields": fields}


static func h9_records(logs: Array) -> Dictionary:
	## H9's reading of logs ([name, text] each, read_logs'): "by", by
	## scene, the records of its ROW lines (the row's "scene") and CRSR
	## lines (the line's first field), each {"file": the log's name,
	## "kind": "ROW" or "CRSR", "fields": the H9_FIELDS the line holds, as
	## integers}, in the order met; "unread", by log name, [the ROW lines,
	## the CRSR lines] that could not be read (a ROW that is no dictionary
	## or names no scene, a CRSR as _crsr_fields refuses: Task F5's
	## review, M3).
	var by := {}
	var unread := {}
	for entry: Array in logs:
		for text_line in str(entry[1]).split("\n"):
			var scene := ""
			var fields := {}
			var kind := ""
			if text_line.begins_with("ROW "):
				kind = "ROW"
				var row: Variant = str_to_var(text_line.substr(4))
				if row is Dictionary and not str((row as Dictionary).get("scene", "")).is_empty():
					scene = str((row as Dictionary)["scene"])
					for key in H9_FIELDS:
						if (row as Dictionary).has(key):
							fields[key] = int(row[key])
			elif text_line.begins_with("CRSR "):
				kind = "CRSR"
				var read := _crsr_fields(text_line)
				if not read.is_empty():
					scene = read["scene"]
					fields = read["fields"]
			else:
				continue
			if scene.is_empty():
				if not unread.has(entry[0]):
					unread[entry[0]] = [0, 0]
				var counts: Array = unread[entry[0]]
				counts[0 if kind == "ROW" else 1] += 1
				continue
			if not by.has(scene):
				by[scene] = []
			(by[scene] as Array).append({"file": entry[0], "kind": kind, "fields": fields})
	return {"by": by, "unread": unread}


static func _merged(records: Array) -> Dictionary:
	## A scene's records as one: "fields", every field any of them holds;
	## "unequal", "" or the first field two of them hold with different
	## values, named with both and their lines; "within", whether those two
	## are a ROW and a CRSR line of one log (Task F5's review, M5), else
	## the scene met twice.
	var fields := {}
	var seen_in := {}
	for record: Dictionary in records:
		var own: Dictionary = record["fields"]
		for key: String in own:
			if fields.has(key) and int(fields[key]) != int(own[key]):
				var first: Dictionary = seen_in[key]
				return {"fields": fields, "within": first["file"] == record["file"] and first["kind"] != record["kind"],
					"unequal": "%s %d in %s's %s, %d in %s's %s" % [key, int(fields[key]), first["file"], first["kind"], int(own[key]), record["file"],
					record["kind"]]}
			fields[key] = own[key]
			seen_in[key] = record
	return {"fields": fields, "unequal": "", "within": false}


static func _unequal_line(scene: String, merged: Dictionary, folder: String) -> String:
	## The line of a scene whose records disagree in a folder ("BUILD" or
	## "REFERENCE").
	if bool(merged["within"]):
		return "H9 %s: ROW AND CRSR DISAGREE IN THE %s: %s" % [scene, folder, merged["unequal"]]
	return "H9 %s: TWICE IN THE %s with unequal rows: %s" % [scene, folder, merged["unequal"]]


static func _unread_lines(unread: Dictionary, folder: String) -> PackedStringArray:
	## A line a log of the folder with lines that could not be read.
	var out := PackedStringArray()
	var names: Array = unread.keys()
	names.sort()
	for file_name: String in names:
		var counts: Array = unread[file_name]
		out.append("H9 unread in the %s: %s: %d lines (ROW %d, CRSR %d)" % [folder, file_name, int(counts[0]) + int(counts[1]), counts[0], counts[1]])
	return out


static func _count_unread(unread: Dictionary) -> int:
	var n := 0
	for counts: Array in unread.values():
		n += int(counts[0]) + int(counts[1])
	return n


static func h9(build_logs: Array, reference_logs: Array) -> Dictionary:
	## H9 The law built is the law measured (amendment 3, 8.4, C34): every
	## scene of the reference's logs held to the build's, in H9_FIELDS,
	## each field where the reference has it. "lines": first a line for
	## each log of either folder with lines that could not be read ("H9
	## unread in the build|reference: <log>: <n> lines (ROW a, CRSR b)");
	## then a line a reference scene by sorted name: "H9 <scene>: EQUAL",
	## "H9 <scene>: DIFFERS <field>: <build> for <reference>[; ...]"
	## ("none" for a field the build lacks), "H9 <scene>: MISSING from the
	## build's logs", "H9 <scene>: NOT COMPARABLE: the reference's lines
	## hold no stop (fields read: ...)" (Task F5's review, M2), or, for a
	## scene whose records disagree, "H9 <scene>: TWICE IN THE
	## REFERENCE|BUILD with unequal rows: ..." or "H9 <scene>: ROW AND CRSR
	## DISAGREE IN THE REFERENCE|BUILD: ..." (a scene of the build alone so
	## too, the build's other scenes not judged); then "GATE H9: PASS|FAIL
	## (<n> scenes, <m> differ, <k> missing)", with ", <u> lines unread"
	## before the ")" when some are. PASS only when n is above 0 and m, k
	## and u are 0; "status" 0 on PASS, 1 on FAIL.
	var built_read := h9_records(build_logs)
	var refs_read := h9_records(reference_logs)
	var built: Dictionary = built_read["by"]
	var refs: Dictionary = refs_read["by"]
	var lines := _unread_lines(built_read["unread"], "build")
	lines.append_array(_unread_lines(refs_read["unread"], "reference"))
	var unread := _count_unread(built_read["unread"]) + _count_unread(refs_read["unread"])
	var differ := 0
	var gone := 0
	var scenes: Array = refs.keys()
	scenes.sort()
	for scene: String in scenes:
		var ref := _merged(refs[scene])
		if not str(ref["unequal"]).is_empty():
			lines.append(_unequal_line(scene, ref, "REFERENCE"))
			differ += 1
			continue
		var want: Dictionary = ref["fields"]
		if not want.has("stop"):
			var held := PackedStringArray()
			for key in H9_FIELDS:
				if want.has(key):
					held.append(key)
			lines.append("H9 %s: NOT COMPARABLE: the reference's lines hold no stop (fields read: %s)" % [scene, ", ".join(held) if not held.is_empty() else "none"])
			differ += 1
			continue
		if not built.has(scene):
			lines.append("H9 %s: MISSING from the build's logs" % scene)
			gone += 1
			continue
		var got := _merged(built[scene])
		if not str(got["unequal"]).is_empty():
			lines.append(_unequal_line(scene, got, "BUILD"))
			differ += 1
			continue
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
			lines.append(_unequal_line(scene, got, "BUILD"))
			differ += 1
	var ok := differ == 0 and gone == 0 and unread == 0 and not scenes.is_empty()
	lines.append("GATE H9: %s (%d scenes, %d differ, %d missing%s)" % ["PASS" if ok else "FAIL", scenes.size(), differ, gone,
		(", %d lines unread" % unread) if unread > 0 else ""])
	return {"lines": lines, "status": 0 if ok else 1}


static func compare_dirs(build_dir: String, reference_dir: String, most: int = LOG_MOST_BYTES) -> Dictionary:
	## H9 over two directories of logs (the probe's --compare and
	## --against), each read by read_logs: a refused one (above `most`, or
	## no such directory) gives its line alone and "status" 2, nothing
	## compared; else h9's lines and status.
	var against := read_logs(reference_dir, most)
	var build := read_logs(build_dir, most)
	for read: Dictionary in [build, against]:
		if not str(read["refused"]).is_empty():
			return {"lines": PackedStringArray([read["refused"]]), "status": 2}
	return h9(build["logs"], against["logs"])


static func rows_of(logs: Array) -> Array:
	## The rows the probe's --gates reads from logs ([name, text] each,
	## read_logs'): each ROW line's row, given "script_errors", the log's
	## SCRIPT ERROR lines, and "past", the N of the log's header "=== settling
	## probe: ..., past N ticks ..." (-1 when the header has none, a log
	## made before the run rule: Task F5's review, M8), so that the gates
	## read no C31 clause on a run that did not go on past its rest.
	var rows := []
	var past_of := RegEx.create_from_string("past (\\d+) ticks")
	for entry: Array in logs:
		var text: String = entry[1]
		var errors := 0
		var past := -1
		for text_line in text.split("\n"):
			if text_line.begins_with("SCRIPT ERROR"):
				errors += 1
			elif text_line.begins_with("=== settling probe: set "):
				var found := past_of.search(text_line)
				if found != null:
					past = int(found.get_string(1))
		for text_line in text.split("\n"):
			if text_line.begins_with("ROW "):
				var row: Variant = str_to_var(text_line.substr(4))
				if row is Dictionary:
					row["script_errors"] = errors
					row["past"] = past
					rows.append(row)
	return rows
