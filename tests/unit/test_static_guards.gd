class_name TestStaticGuards
extends RefCounted
## Static guards of the exact arithmetic design: T5 and P8 for the update
## path (the sources under src/cells outside the display allowlist and
## every source of the liquid solver, under src/liquids and
## src/liquids/twin, are float-free and random-free, and the solver's
## shaders under src/shaders/liquids are integer GLSL), T1 for the suites
## (no approximate comparison in a cell-world test) and D5 for the project
## (the integer-division warning off and no @warning_ignore anywhere in the
## cell world, the liquid solver or the unit suites). Each guard reads the
## files as text and scans every line with its comment text removed (in
## GDScript from the first # outside a string literal, in GLSL a //
## comment and a /* */ comment) and its string literals (messages, an
## #include's file name) blanked, so a pattern counts only in code; and
## each proves itself on a fixture string the scanner must reject.

const H := preload("res://tests/unit/cell_test_helpers.gd")

const SOURCE_DIR := "res://src/cells/"
## The liquid solver's sources (liquids design 2026-11-02, section 2's
## anti-goals and P8; plan Task 17): the state, the constants, the shared
## routines, the solvers and the twin's stages, update path every one,
## walked with no allowlist.
const LIQUID_DIRS: PackedStringArray = ["res://src/liquids/", "res://src/liquids/twin/"]
## The liquid solver's shaders (liquids design P8, exact T5): integer GLSL,
## walked with no allowlist. The float shaders beside the directory, in
## src/shaders, are the legacy float solver's and are not walked.
const SHADER_DIR := "res://src/shaders/liquids/"
const TEST_DIR := "res://tests/unit/"
## Display code converts to float at its boundary: the renderer, the
## inspector and the sandbox. Every other file under src/cells is update
## path.
const SOURCE_ALLOWLIST: PackedStringArray = ["cell_renderer.gd", "cell_inspector.gd", "cells_sandbox.gd"]
## Suites outside the cell world: the legacy rasterizer, and the substance
## suite whose one legacy-getter test compares floats the legacy simulation
## reads.
const TEST_SKIP: PackedStringArray = ["test_polygon_rasterizer.gd", "test_substance_data.gd"]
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
## The shader walk's patterns (plan Task 17), by index: 0 to 4 the plan's
## five names, the float type (a declaration or a cast), a float vector, a
## double, a float uniform and a sampler; 5 to 7 a float literal in each of
## GLSL's forms, digits and a point (1.0, 1., 2.5f; the boundary keeps a
## name that ends in a digit clear, v2.x), a point and a digit (.5, and
## the fraction of 0.25; integer code has no digit after a point, since a
## member is a name) and an exponent with no point (1e5; the boundary
## keeps the hex literal 0x1E5 and a name such as x1e5 clear); 8 and 9 the
## float types' other spellings, a matrix (float or double) and a double
## vector; 10 and 11 GLSL's float helpers, the built-ins that have no
## integer form and turn an integer argument into a float without a float
## being named (int(sqrt(n)) converts on the way in and on the way out),
## and the bit casts between a word and a float. The integer vectors
## (ivec2, uvec3) and the integer built-ins (min, max, abs, clamp,
## umulExtended and the rest) pass: no boundary stands before the vec of
## ivec2, and none of them is listed.
const GLSL_PATTERNS: PackedStringArray = [
	"\\bfloat\\b", "\\bvec[234]\\b", "\\bdouble\\b", "\\buniform float\\b", "\\bsampler",
	"\\b\\d+\\.", "\\.\\d", "\\b\\d+[eE][+-]?\\d",
	"\\bd?mat[234]", "\\bdvec[234]\\b",
	"\\b(sqrt|inversesqrt|pow|exp2?|log2?|floor|ceil|round|roundEven|trunc|fract|mod|a?(sin|cos|tan)h?)\\(",
	"\\b(u?intBitsToFloat|floatBitsTo(Int|Uint))\\b",
]
## The index of the float helpers in GLSL_PATTERNS and the helpers' names,
## written out apart from the pattern so that each is proven on a line of
## its own.
const GLSL_HELPERS_AT := 10
const GLSL_HELPER_NAMES: PackedStringArray = [
	"sqrt", "inversesqrt", "pow", "exp", "exp2", "log", "log2", "floor", "ceil", "round", "roundEven", "trunc", "fract", "mod",
	"sin", "cos", "tan", "asin", "acos", "atan", "sinh", "cosh", "tanh", "asinh", "acosh", "atanh",
]
## Lines the shader walk must reject, [the index in GLSL_PATTERNS, the
## line]: the pattern at the index, alone, finds the line once, so every
## pattern is proven by itself; the helpers' lines are built from
## GLSL_HELPER_NAMES.
const GLSL_REJECTED: Array[Array] = [
	[0, "float x = y;"], [0, "int n = int(float(a) * b);"],
	[1, "vec2 v = w;"], [1, "vec3 v;"], [1, "vec4 colour = c;"],
	[2, "double d = e;"],
	[3, "uniform float gain;"],
	[4, "uniform sampler2D tex;"],
	[5, "int n = int(a * 0.5);"], [5, "x = 1.;"], [5, "y = 2.5f;"], [5, "#define HALF 0.5"],
	[6, "x = .5;"], [6, "y = a * (.25);"],
	[7, "n = int(1e5);"], [7, "m = int(2E-3 * a);"],
	[8, "mat2 m;"], [8, "mat3x4 m;"], [8, "dmat4 m;"],
	[9, "dvec2 d;"],
	[11, "x = intBitsToFloat(n);"], [11, "x = uintBitsToFloat(u);"], [11, "n = floatBitsToInt(x);"], [11, "u = floatBitsToUint(x);"],
]
## Integer GLSL the shader walk must pass: the float words in a // comment,
## in a /* */ comment across two lines and in an #include's file name, the
## integer vectors, a hex literal with the digits 1E5, a member access
## after an index and after a name that ends in a digit, names that hold a
## float word (floater, vector2, doubled, x1e5, round_down, my_sqrt), the
## array length method and the shared integer routines.
const GLSL_CLEAN := """#version 450
#include "v1.5/liquid_math.glsl"  // float 1.5 vec2 in a comment
/* a block comment: double x = 2.5;
   still inside it: vec3 sampler2D .5 1e5 sqrt(2) */ int after_block = 3;
layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer P { int particles[]; };
ivec2 cell = ivec2(3, 4);
uvec3 id = gl_GlobalInvocationID;
uint mask = 0x1E5u;
int a = rows[0].x + v2.y + int(id.x);
int floating = floater + vector2 + doubled + x1e5;
uint n = uint(particles.length());
uint m = umod64_32(hi, lo, d) + udiv64_32(hi, lo, d);
int shifted = (1 << 20) + round_down(a) + floor_div(a, b) + my_sqrt(a) + min(a, b) + abs(a);
"""
## The approximate comparison, the float helpers' tolerance test and the
## absolute difference that a tolerance test is built on.
const TOLERANCE_PATTERNS: PackedStringArray = ["\\bis_equal_approx\\b", "\\bnear\\(", "\\babsf\\("]
## The warning suppression CLAUDE.md forbids and design D5 keeps forbidden.
const IGNORE_PATTERNS: PackedStringArray = ["@warning_ignore\\b"]
## The project setting of D5: 0 is Ignore for a GDScript warning.
const INTEGER_DIVISION_SETTING := "debug/gdscript/warnings/integer_division"


static func run_tests() -> Array:
	return [
		_test_no_floats_in_update_path(),
		_test_liquids_shaders_integer_only(),
		_test_no_tolerances_in_cell_tests(),
		_test_integer_division_off_no_warning_ignore(),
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


static func glsl_code_lines(text: String) -> PackedStringArray:
	## A GLSL text's code, line by line: a // comment is dropped to the end
	## of its line, a /* */ comment is replaced by a space wherever it ends
	## (lines later, if so) and a string literal ("...", an #include's file
	## name) by a space; a preprocessor line is code (a float in a #define
	## counts). The lines are the text's own, so a finding's line number is
	## the file's.
	var lines := PackedStringArray()
	var out := ""
	var in_block := false
	var i := 0
	var n := text.length()
	while i < n:
		var ch := text[i]
		if ch == "\n":
			lines.append(out)
			out = ""
			i += 1
		elif in_block:
			if ch == "*" and i + 1 < n and text[i + 1] == "/":
				in_block = false
				out += " "
				i += 2
			else:
				i += 1
		elif ch == "/" and i + 1 < n and text[i + 1] == "/":
			while i < n and text[i] != "\n":
				i += 1
		elif ch == "/" and i + 1 < n and text[i + 1] == "*":
			in_block = true
			i += 2
		elif ch == "\"":
			i += 1
			while i < n and text[i] != "\"" and text[i] != "\n":
				i += 1
			if i < n and text[i] == "\"":
				i += 1
			out += " "
		else:
			out += ch
			i += 1
	lines.append(out)
	return lines


static func findings(text: String, patterns: PackedStringArray, label: String) -> PackedStringArray:
	## "label:line: pattern in `code`" for every pattern that matches the
	## code of a GDScript line, in line order.
	var codes := PackedStringArray()
	for line in text.split("\n"):
		codes.append(code_of(line))
	return _findings_in(codes, patterns, label)


static func glsl_findings(text: String, patterns: PackedStringArray, label: String) -> PackedStringArray:
	## The same for a GLSL text, whose code is glsl_code_lines'.
	return _findings_in(glsl_code_lines(text), patterns, label)


static func _findings_in(codes: PackedStringArray, patterns: PackedStringArray, label: String) -> PackedStringArray:
	## "label:line: pattern in `code`" for every pattern that matches a
	## line's code, in line order.
	var found := PackedStringArray()
	var regexes: Array[RegEx] = []
	for p in patterns:
		regexes.append(RegEx.create_from_string(p))
	for k in range(codes.size()):
		for r in range(regexes.size()):
			if regexes[r].search(codes[k]) != null:
				found.append("%s:%d: %s in `%s`" % [label, k + 1, patterns[r], codes[k].strip_edges()])
	return found


static func _files(dir_path: String, extension: String) -> PackedStringArray:
	## The names of a directory's files that end with the extension, sorted.
	var names := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return names
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(extension):
			names.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	names.sort()
	return names


static func scan_dir(dir_path: String, prefix: String, skip: PackedStringArray, patterns: PackedStringArray, label_prefix: String = "") -> Dictionary:
	## Scans every .gd file of the directory whose name starts with prefix
	## and is not in skip; returns the findings, each labelled label_prefix
	## and the file's name, and the names scanned.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for file_name in _files(dir_path, ".gd"):
		if not file_name.begins_with(prefix) or skip.has(file_name):
			continue
		var text := FileAccess.get_file_as_string(dir_path + file_name)
		scanned.append(file_name)
		found.append_array(findings(text, patterns, label_prefix + file_name))
	return {"found": found, "scanned": scanned}


static func scan_shaders(dir_path: String, patterns: PackedStringArray) -> Dictionary:
	## Scans every .glsl file of the directory as GLSL, none skipped;
	## returns the findings and the names scanned.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for file_name in _files(dir_path, ".glsl"):
		var text := FileAccess.get_file_as_string(dir_path + file_name)
		scanned.append(file_name)
		found.append_array(glsl_findings(text, patterns, file_name))
	return {"found": found, "scanned": scanned}


static func scan_liquids(patterns: PackedStringArray) -> Dictionary:
	## Scans every .gd file of the liquid solver's directories, none
	## skipped, each finding labelled with its directory under src; returns
	## the findings and the names scanned.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for dir_path in LIQUID_DIRS:
		var scan := scan_dir(dir_path, "", PackedStringArray(), patterns, dir_path.trim_prefix("res://src/"))
		var dir_found: PackedStringArray = scan["found"]
		var dir_scanned: PackedStringArray = scan["scanned"]
		found.append_array(dir_found)
		scanned.append_array(dir_scanned)
	return {"found": found, "scanned": scanned}


static func _test_no_floats_in_update_path() -> Dictionary:
	## T5, P8: no file under src/cells outside the allowlist, and no file
	## under src/liquids or src/liquids/twin at all (the liquid solver's
	## state, constants and routines, the twin's stages and the GPU
	## solver's frame: liquids design 2's anti-goal, no allowlist; plan
	## Task 17), contains, in its code, float(, a : float or -> float
	## annotation, randf, randi, RandomNumberGenerator, PackedFloat32Array,
	## PackedFloat64Array, is_equal_approx, hash(, a float literal or one of
	## Godot's float helpers (sqrt, floor, ceil, round, lerp, pow, clampf,
	## maxf, minf, absf, lerpf, floorf, ceilf, roundf); cell_props.gd is
	## scanned like any other file now that its float columns are gone, and
	## liquid_state.gd, liquid_gpu_solver.gd, liquid_shaders.gd,
	## liquid_twin_solver.gd and stage_jacobi.gd are among the liquid files
	## scanned. The scanner proves itself: `var x := a * 0.5` is rejected,
	## as are a float cast, the engine hash and `sqrt(a)`, while a comment,
	## a message string, state_hash(, fnv1a64( and isqrt( pass. Break:
	## divide by 1000.0 in the tick, take ceil( of a chunk count, or scale a
	## velocity by 0.95 in a twin stage.
	var scan := scan_dir(SOURCE_DIR, "", SOURCE_ALLOWLIST, FLOAT_PATTERNS)
	var found: PackedStringArray = scan["found"]
	var scanned: PackedStringArray = scan["scanned"]
	var liquids := scan_liquids(FLOAT_PATTERNS)
	var liquid_found: PackedStringArray = liquids["found"]
	var liquid_scanned: PackedStringArray = liquids["scanned"]
	found.append_array(liquid_found)
	var rejects := (findings("var x := a * 0.5\n", FLOAT_PATTERNS, "fixture").size() == 1
		and findings("var y := float(a)\n", FLOAT_PATTERNS, "fixture").size() == 1
		and findings("var s := hash([a, b])\n", FLOAT_PATTERNS, "fixture").size() == 1
		and findings("var r := sqrt(a)\n", FLOAT_PATTERNS, "fixture").size() == 1)
	var passes := findings(
		"var s := \"0.5 float(\"  ## float( 1.5\nh = w.state_hash()\nh = FixedMath.fnv1a64(h, 2)\nvar q := FixedMath.isqrt(n)\n",
		FLOAT_PATTERNS, "fixture").is_empty()
	var witnesses := (scanned.has("cell_props.gd") and liquid_scanned.has("liquid_state.gd") and liquid_scanned.has("liquid_gpu_solver.gd")
		and liquid_scanned.has("liquid_shaders.gd") and liquid_scanned.has("liquid_twin_solver.gd") and liquid_scanned.has("stage_jacobi.gd"))
	var ok := found.is_empty() and rejects and passes and witnesses and scanned.size() > 0
	var msg := "expected no finding in %d scanned files of src/cells (cell_props.gd among them) and %d of src/liquids and src/liquids/twin (liquid_state.gd, liquid_gpu_solver.gd, liquid_shaders.gd, liquid_twin_solver.gd and stage_jacobi.gd among them: %s), the fixtures rejected (%s) and the clean fixture passed (%s); got %d finding(s): %s" % [
		scanned.size(), liquid_scanned.size(), str(witnesses), str(rejects), str(passes), found.size(), "; ".join(found)]
	return H.result("guard_no_floats_in_update_path", ok, msg)


static func _test_liquids_shaders_integer_only() -> Dictionary:
	## T5 and P8 for the GLSL (liquids design 2026-11-02, section 2's
	## anti-goal "a float, vec, double or float constant anywhere in the
	## solver's state or update path, GLSL included"; plan Task 17): no
	## .glsl file under src/shaders/liquids contains, in its code, a
	## pattern of GLSL_PATTERNS, the float type, a float vector, a double,
	## a float uniform, a sampler, a float literal in any of its three
	## forms, a matrix or a double vector, a float helper or a bit cast to
	## or from a float; no file is skipped (no allowlist) and
	## liquid_math.glsl is among those scanned. The scanner proves itself
	## pattern by pattern: each line of GLSL_REJECTED is found once by the
	## pattern at its index alone and at least once by the whole list (`vec2
	## v = w;` by the vector pattern, `x = .5;` by the leading point, `n =
	## int(1e5);` by the exponent), every pattern has a line, and each of
	## the 26 helper names is rejected in `n = int(name(a));`; a float in a
	## #define counts (a preprocessor line is code); GLSL_CLEAN,
	## integer code with the float words in its comments, in an include's
	## file name and inside longer names, passes whole; and a finding
	## carries the file's own line number, a float declared on the third
	## line after a comment of two lines reading fixture:3. Break: declare
	## a vec2 in a stage, scale by 0.5, take sqrt of a count, or drop a
	## pattern from the list (its line is no longer rejected).
	var scan := scan_shaders(SHADER_DIR, GLSL_PATTERNS)
	var found: PackedStringArray = scan["found"]
	var scanned: PackedStringArray = scan["scanned"]
	var missed := PackedStringArray()
	var proven := {}
	for row in GLSL_REJECTED:
		var at: int = row[0]
		var line: String = row[1]
		proven[at] = true
		var alone := glsl_findings(line + "\n", PackedStringArray([GLSL_PATTERNS[at]]), "fixture")
		if alone.size() != 1 or glsl_findings(line + "\n", GLSL_PATTERNS, "fixture").is_empty():
			missed.append(line)
	for helper in GLSL_HELPER_NAMES:
		var line := "n = int(%s(a));" % helper
		proven[GLSL_HELPERS_AT] = true
		var alone := glsl_findings(line + "\n", PackedStringArray([GLSL_PATTERNS[GLSL_HELPERS_AT]]), "fixture")
		if alone.size() != 1 or glsl_findings(line + "\n", GLSL_PATTERNS, "fixture").size() != 1:
			missed.append(line)
	var unproven := PackedInt32Array()
	for at in range(GLSL_PATTERNS.size()):
		if not proven.has(at):
			unproven.append(at)
	var clean := glsl_findings(GLSL_CLEAN, GLSL_PATTERNS, "fixture")
	var numbered := glsl_findings("/* a comment of\n   two lines */\nfloat x;\n", GLSL_PATTERNS, "fixture")
	var line_kept := numbered.size() == 1 and numbered[0].begins_with("fixture:3: ")
	var ok := (found.is_empty() and missed.is_empty() and unproven.is_empty() and clean.is_empty() and line_kept
		and scanned.has("liquid_math.glsl") and GLSL_HELPER_NAMES.size() == 26)
	var msg := "expected no finding in the %d .glsl file(s) of %s (liquid_math.glsl among them), every rejected line found by its own pattern (%d lines and 26 helpers) with no pattern left unproven, the clean fixture passed and the finding of the numbered fixture on line 3; got %d finding(s): %s; missed %s; unproven patterns %s; clean fixture findings %s; numbered %s" % [
		scanned.size(), SHADER_DIR, GLSL_REJECTED.size(), found.size(), "; ".join(found), str(missed), str(unproven), str(clean), str(numbered)]
	return H.result("guard_liquids_shaders_integer_only", ok, msg)


static func _test_no_tolerances_in_cell_tests() -> Dictionary:
	## T1: no tests/unit/test_*.gd outside the skip list contains, in its
	## code, is_equal_approx, near( or absf(; test_cell_props.gd is scanned
	## like any other suite now that it reads quanta alone. The scanner
	## proves itself on the three, while a message string naming near(
	## passes. Break: assert a conduction result within a tolerance.
	var scan := scan_dir(TEST_DIR, "test_", TEST_SKIP, TOLERANCE_PATTERNS)
	var found: PackedStringArray = scan["found"]
	var scanned: PackedStringArray = scan["scanned"]
	var rejects := (findings("var ok := is_equal_approx(a, b)\n", TOLERANCE_PATTERNS, "fixture").size() == 1
		and findings("ok = H.near(a, b, tol)\n", TOLERANCE_PATTERNS, "fixture").size() == 1
		and findings("if absf(a - b) <= tol:\n", TOLERANCE_PATTERNS, "fixture").size() == 1)
	var passes := findings("msg += \"near(\"\n", TOLERANCE_PATTERNS, "fixture").is_empty()
	var ok := found.is_empty() and rejects and passes and scanned.has("test_cell_props.gd") and scanned.size() > 0
	var msg := "expected no finding in %d scanned suites (test_cell_props.gd among them), the fixtures rejected (%s) and the message fixture passed (%s); got %d finding(s): %s" % [
		scanned.size(), str(rejects), str(passes), found.size(), "; ".join(found)]
	return H.result("guard_no_tolerances_in_cell_tests", ok, msg)


static func _test_integer_division_off_no_warning_ignore() -> Dictionary:
	## D5: the analyzer's INTEGER_DIVISION warning is off for the whole
	## project (project.godot holds debug/gdscript/warnings/integer_division
	## = 0, Ignore), and @warning_ignore appears in no file under src/cells,
	## none under src/liquids or src/liquids/twin (the liquid solver joined
	## the walk with plan Task 17) and no suite under tests/unit, the
	## allowlists included: the warning is off by the setting, never by a
	## suppression. The scanner proves itself on
	## `@warning_ignore("integer_division")` while a comment naming it
	## passes. Break: set the warning back on, or suppress one in a pass or
	## in a twin stage.
	var setting: int = int(ProjectSettings.get_setting(INTEGER_DIVISION_SETTING, 1))
	var sources := scan_dir(SOURCE_DIR, "", PackedStringArray(), IGNORE_PATTERNS)
	var liquids := scan_liquids(IGNORE_PATTERNS)
	var suites := scan_dir(TEST_DIR, "", PackedStringArray(), IGNORE_PATTERNS)
	var found: PackedStringArray = sources["found"]
	var found_liquids: PackedStringArray = liquids["found"]
	var found_suites: PackedStringArray = suites["found"]
	found.append_array(found_liquids)
	found.append_array(found_suites)
	var scanned_sources: PackedStringArray = sources["scanned"]
	var scanned_liquids: PackedStringArray = liquids["scanned"]
	var scanned_suites: PackedStringArray = suites["scanned"]
	var scanned := scanned_sources.size() + scanned_liquids.size() + scanned_suites.size()
	var rejects := findings("@warning_ignore(\"integer_division\")\nvar q := a / b\n", IGNORE_PATTERNS, "fixture").size() == 1
	var passes := findings("## never @warning_ignore here\n", IGNORE_PATTERNS, "fixture").is_empty()
	var ok := (setting == 0 and found.is_empty() and rejects and passes and scanned_sources.size() > 0 and scanned_suites.size() > 0
		and scanned_liquids.has("liquid_state.gd") and scanned_liquids.has("stage_jacobi.gd"))
	var msg := "expected the setting at 0, no @warning_ignore in %d scanned files (%d of the liquid solver, liquid_state.gd and stage_jacobi.gd among them), the fixture rejected (%s) and the comment fixture passed (%s); got setting %d, %d finding(s): %s" % [
		scanned, scanned_liquids.size(), str(rejects), str(passes), setting, found.size(), "; ".join(found)]
	return H.result("guard_integer_division_off_no_warning_ignore", ok, msg)
