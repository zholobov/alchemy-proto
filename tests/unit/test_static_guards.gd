class_name TestStaticGuards
extends RefCounted
## Static guards of the exact arithmetic design: T5 and P8 for the update
## path (the sources under src/cells are float-free and random-free outside
## the display allowlist) and T1 for the suites (no approximate comparison
## in a cell-world test). Each guard reads the files as text and scans every
## line with its comment text (from the first # outside a string literal)
## removed and its string literals (messages) blanked, so a pattern counts
## only in code; and each proves itself on a fixture string the scanner
## must reject.

const H := preload("res://tests/unit/cell_test_helpers.gd")

const SOURCE_DIR := "res://src/cells/"
const TEST_DIR := "res://tests/unit/"
## Display code converts to float at its boundary (the renderer, the
## inspector and the sandbox); cell_props.gd keeps its float columns for the
## float world until Task 12 removes both; the float originals (*_f.gd) are
## allowed by suffix until the same task deletes them.
const SOURCE_ALLOWLIST: PackedStringArray = ["cell_renderer.gd", "cell_inspector.gd", "cells_sandbox.gd", "cell_props.gd"]
## Suites outside the cell world, and the props suite that reads the legacy
## float getters until Task 12.
const TEST_SKIP: PackedStringArray = ["test_polygon_rasterizer.gd", "test_substance_data.gd", "test_cell_props.gd"]
## The float cast, the float annotations, the engine's random sources, the
## float packed arrays, the approximate comparison, the engine hash (a
## word boundary keeps state_hash( and fnv1a64( clear), a float literal,
## and Godot's float helpers (the boundary keeps isqrt( and div_floor(
## clear).
const FLOAT_PATTERNS: PackedStringArray = [
	"\\bfloat\\(", ": float\\b", "-> float\\b", "\\brandf", "\\brandi", "\\bRandomNumberGenerator\\b",
	"\\bPackedFloat32Array\\b", "\\bPackedFloat64Array\\b", "\\bis_equal_approx\\b", "\\bhash\\(",
	"\\b\\d+\\.\\d+\\b",
	"\\bsqrt\\(", "\\bfloor\\(", "\\bceil\\(", "\\bround\\(", "\\blerp\\(", "\\bpow\\(", "\\bclampf\\(",
	"\\bmaxf\\(", "\\bminf\\(", "\\babsf\\(", "\\blerpf\\(", "\\bfloorf\\(", "\\bceilf\\(", "\\broundf\\(",
]
## The approximate comparison, the float helpers' tolerance test and the
## absolute difference that a tolerance test is built on.
const TOLERANCE_PATTERNS: PackedStringArray = ["\\bis_equal_approx\\b", "\\bnear\\(", "\\babsf\\("]


static func run_tests() -> Array:
	return [
		_test_no_floats_in_update_path(),
		_test_no_tolerances_in_cell_tests(),
	]


static func code_of(line: String) -> String:
	## The line's code: string literals ("..." or '...', a backslash escaping
	## the next character) are replaced by a space and everything from the
	## first # outside a literal is dropped.
	var out := ""
	var i := 0
	var n := line.length()
	while i < n:
		var ch := line[i]
		if ch == "#":
			break
		if ch == "\"" or ch == "'":
			var quote := ch
			i += 1
			while i < n and line[i] != quote:
				if line[i] == "\\":
					i += 1
				i += 1
			i += 1
			out += " "
			continue
		out += ch
		i += 1
	return out


static func findings(text: String, patterns: PackedStringArray, label: String) -> PackedStringArray:
	## "label:line: pattern in `code`" for every pattern that matches the
	## code of a line, in line order.
	var found := PackedStringArray()
	var regexes: Array[RegEx] = []
	for p in patterns:
		regexes.append(RegEx.create_from_string(p))
	var lines := text.split("\n")
	for k in range(lines.size()):
		var code := code_of(lines[k])
		for r in range(regexes.size()):
			if regexes[r].search(code) != null:
				found.append("%s:%d: %s in `%s`" % [label, k + 1, patterns[r], code.strip_edges()])
	return found


static func _files(dir_path: String) -> PackedStringArray:
	## The .gd file names of a directory, sorted.
	var names := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return names
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".gd"):
			names.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	names.sort()
	return names


static func scan_dir(dir_path: String, prefix: String, skip: PackedStringArray, patterns: PackedStringArray) -> Dictionary:
	## Scans every .gd file of the directory whose name starts with prefix,
	## is not in skip and does not end with _f.gd; returns the findings and
	## the names scanned.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for file_name in _files(dir_path):
		if not file_name.begins_with(prefix) or file_name.ends_with("_f.gd") or skip.has(file_name):
			continue
		var text := FileAccess.get_file_as_string(dir_path + file_name)
		scanned.append(file_name)
		found.append_array(findings(text, patterns, file_name))
	return {"found": found, "scanned": scanned}


static func _test_no_floats_in_update_path() -> Dictionary:
	## T5, P8: no file under src/cells outside the allowlist contains, in
	## its code, float(, a : float or -> float annotation, randf, randi,
	## RandomNumberGenerator, PackedFloat32Array, PackedFloat64Array,
	## is_equal_approx, hash(, a float literal or one of Godot's float
	## helpers (sqrt, floor, ceil, round, lerp, pow, clampf, maxf, minf,
	## absf, lerpf, floorf, ceilf, roundf). The scanner proves itself:
	## `var x := a * 0.5` is rejected, as are a float cast, the engine hash
	## and `sqrt(a)`, while a comment, a message string, state_hash(,
	## fnv1a64( and isqrt( pass. Break: divide by 1000.0 in the tick, or
	## take ceil( of a chunk count.
	var scan := scan_dir(SOURCE_DIR, "", SOURCE_ALLOWLIST, FLOAT_PATTERNS)
	var found: PackedStringArray = scan["found"]
	var scanned: PackedStringArray = scan["scanned"]
	var rejects := (findings("var x := a * 0.5\n", FLOAT_PATTERNS, "fixture").size() == 1
		and findings("var y := float(a)\n", FLOAT_PATTERNS, "fixture").size() == 1
		and findings("var s := hash([a, b])\n", FLOAT_PATTERNS, "fixture").size() == 1
		and findings("var r := sqrt(a)\n", FLOAT_PATTERNS, "fixture").size() == 1)
	var passes := findings(
		"var s := \"0.5 float(\"  ## float( 1.5\nh = w.state_hash()\nh = FixedMath.fnv1a64(h, 2)\nvar q := FixedMath.isqrt(n)\n",
		FLOAT_PATTERNS, "fixture").is_empty()
	var ok := found.is_empty() and rejects and passes and scanned.size() > 0
	var msg := "expected no finding in %d scanned files, the fixtures rejected (%s) and the clean fixture passed (%s); got %d finding(s): %s" % [
		scanned.size(), str(rejects), str(passes), found.size(), "; ".join(found)]
	return H.result("guard_no_floats_in_update_path", ok, msg)


static func _test_no_tolerances_in_cell_tests() -> Dictionary:
	## T1: no tests/unit/test_*.gd outside the skip list contains, in its
	## code, is_equal_approx, near( or absf(. The scanner proves itself on
	## the three, while a message string naming near( passes. Break: assert
	## a conduction result within a tolerance.
	var scan := scan_dir(TEST_DIR, "test_", TEST_SKIP, TOLERANCE_PATTERNS)
	var found: PackedStringArray = scan["found"]
	var scanned: PackedStringArray = scan["scanned"]
	var rejects := (findings("var ok := is_equal_approx(a, b)\n", TOLERANCE_PATTERNS, "fixture").size() == 1
		and findings("ok = H.near(a, b, tol)\n", TOLERANCE_PATTERNS, "fixture").size() == 1
		and findings("if absf(a - b) <= tol:\n", TOLERANCE_PATTERNS, "fixture").size() == 1)
	var passes := findings("msg += \"near(\"\n", TOLERANCE_PATTERNS, "fixture").is_empty()
	var ok := found.is_empty() and rejects and passes and scanned.size() > 0
	var msg := "expected no finding in %d scanned suites, the fixtures rejected (%s) and the message fixture passed (%s); got %d finding(s): %s" % [
		scanned.size(), str(rejects), str(passes), found.size(), "; ".join(found)]
	return H.result("guard_no_tolerances_in_cell_tests", ok, msg)
