extends SceneTree
## Exact-arithmetic probe 5: what a driver path makes of a value formed
## from a buffer read and used behind a store to its word (liquids
## rulings R162 of 2026-11-15 and R165 of 2026-11-16; the safety item's
## part 3, fix rounds 1 and 1b; after the forms the source review of
## that item put on a device). A local RenderingDevice needs a real
## driver, so this probe is NOT headless: it opens a window briefly and
## quits itself. Headless it prints one SKIP line. Not a unit test and
## in no runner: run it by hand on a new machine or a new engine
## version, on each driver:
##   godot --path . -d --script tests/perf/exact_arith/gpu_reread_forms.gd
##   godot --path . -d --rendering-driver vulkan --script tests/perf/exact_arith/gpu_reread_forms.gd
## and, for the record alone, the second line with
## --generate-spirv-debug-info before --script: the switch keeps the
## engine's Vulkan driver from optimizing a module, every form then equals
## its source, and so no parity of record is ever run with it.
##
## A liquid stage is right GLSL on every driver. On the Vulkan path of
## the machine the liquids were built on (Godot 4.6.2 over the MoltenVK
## it carries) a value the source reads once from a buffer can be read
## again where it is used, behind a store the translator to Metal's
## language does not see: the value is then what the store left. The
## stages' rule (R165; src/shaders/liquids/liq_merge_split.glsl's
## header) asks that a value the source assigns once from a buffer read,
## directly, by an expression or through a function that stores nothing,
## not be used behind a store to its word; its one exception is a value
## one of whose uses stands, in the text, behind a plain store of the
## function's own text to the buffer. This probe says what a path does
## with each form of such a use, so that the rule's ground can be
## measured again where the path changes.
##
## Each form is a compute shader of one invocation over buffers of eight
## words, a and b declared `restrict` and c not, compiled from its text by
## LiquidShaders.compile_stage, as a stage is (a module with a float type
## is refused there), dispatched once and read back. a starts as A0, c as
## C0 and every word of b as BLANK; a form first stores MARK plus its
## place in the list in b[MARK_WORD], so that a form that did not run is
## told from one that stored nothing, and then runs its body. What its
## source says b holds is worked by hand in forms(). No loop of a form
## runs more than two turns and no form holds a float.
##
## Two sets, by what the stages do with a form (the record of this
## machine's rows is tests/perf/exact_arith/REPORT.md, probe 5; the
## stages' own reading is tests/perf/exact_arith/STAGES_REREAD.md):
##   LEAN   the forms the stages lean on. Each must equal its source on
##          every driver: the GATE line reads FAIL and the exit code is 1
##          when one differs. F04, F19, F20 and F26 are the rule's
##          exception, what liq_cell_sort's two standing values lean on;
##          F07, F15 and F16 are what stands outside the rule.
##   NEVER  the forms no stage may hold. Each is reported as equal or
##          differing and is never a failure: a driver that takes the
##          module as it is should compute it as the source says, and the
##          path above does not.
## One line a form: `FORM <name> <set> <= or DIFFERS> | what it is | by
## the source b = [...] | on <driver> b = [...]`; then the GATE line of
## the first set, the REPORT line of the second and one RESULT line,
## which says whether the run had the switch above. The engine keeps its
## own switches from a script, so the probe asks the system for its
## command line (switch_state) and says so where it cannot.

const LEAN := "LEAN"
const NEVER := "NEVER"
const WORDS := 8
const A0: Array[int] = [5, 9, 8, 0, 0, 0, 0, 0]
const C0: Array[int] = [5, 0, 0, 0, 0, 0, 0, 0]
const BLANK := -1
const MARK := 1000
const MARK_WORD := 7
## The switch that turns the engine's optimizing step off (the record's
## third run). The RESULT line says whether the run had it (switch_state).
const DEBUG_INFO_SWITCH := "--generate-spirv-debug-info"
const SWITCH_ON := "on"
const SWITCH_OFF := "off"
const SWITCH_UNKNOWN := "unknown"

const HEAD := """#version 450
layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) restrict buffer A { int a[]; };
layout(set = 0, binding = 1, std430) restrict buffer B { int b[]; };
"""
const HEAD_C := "layout(set = 0, binding = 2, std430) buffer C { int c[]; };\n"
## The functions a form calls: stores to a word of a, a read of one, a
## function that stores and reads, the same on c, and a function that
## takes a value by value, stores and then uses it.
const PUT := "void put(int v) { a[0] = v; }\n"
const PUT1 := "void put1(int v) { a[1] = v; }\n"
const GET := "int get() { return a[0]; }\n"
const AMOUNT_OF := "int amount_of(int p) { return a[p]; }\n"
const TAKE := "int take() { b[3] = 1; return a[0]; }\n"
const PUTC := "void putc(int v) { c[0] = v; }\n"
const GETC := "int getc() { return c[0]; }\n"
const USE := "void use(int v) { put(7); b[0] = v; }\n"

var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return true
	if not _started:
		_started = true
		quit(_run())
	return false


static func forms() -> Array[Dictionary]:
	## The 24 forms: name, set, what it is, the functions it calls, whether
	## it binds c, main's body, and the words of b its source gives (index:
	## value), by hand: a[0] is 5 when it is read, 7 is what a store through
	## put leaves there.
	return [
		_form("F01", NEVER, "a bare read, used once behind a store made through a call", PUT, false,
			"int x = a[0]; put(7); b[0] = x;", {0: 5}),
		_form("F02", NEVER, "the result of a function that stores nothing, used once behind a store made through a call", GET + PUT, false,
			"int x = get(); put(7); b[0] = x;", {0: 5}),
		_form("F02b", NEVER, "the same through a function of a parameter, its result used once", AMOUNT_OF + PUT, false,
			"int x = amount_of(0); put(7); b[0] = x;", {0: 5}),
		_form("F03", LEAN, "the result of a function that stores nothing, used twice behind the call", GET + PUT, false,
			"int x = get(); put(7); b[0] = x; b[1] = x;", {0: 5, 1: 5}),
		_form("F04", LEAN, "a bare read, used behind the function's own plain store to its word", "", false,
			"int x = a[0]; a[0] = 7; b[0] = x;", {0: 5}),
		_form("F05", NEVER, "a bare read before a loop, used in the loop before the loop's own store to its word, no use behind it in the text", "",
			false, "int x = a[0]; for (int n = 0; n < 2; n++) { b[n] = x; a[0] = 7; }", {0: 5, 1: 5}),
		_form("F06", NEVER, "a bare read, used behind the function's own atomic on its word", "", false,
			"int x = a[0]; atomicAdd(a[0], 2); b[0] = x;", {0: 5}),
		_form("F07", LEAN, "a parameter by value, used behind a store made through a call", PUT + USE, false,
			"use(a[0]);", {0: 5}),
		_form("F08", NEVER, "an expression over a read, used once behind a store made through a call", PUT, false,
			"int x = a[0] + 1; put(7); b[0] = x;", {0: 6}),
		_form("F09", LEAN, "an expression over a read, used twice behind the call", PUT, false,
			"int x = a[0] + 1; put(7); b[0] = x; b[1] = x;", {0: 6, 1: 6}),
		_form("F10", NEVER, "a bare read, used twice behind the call", PUT, false,
			"int x = a[0]; put(7); b[0] = x; b[1] = x;", {0: 5, 1: 5}),
		_form("F11", LEAN, "an expression over a read formed before a loop, used once in it, a call in the loop storing", PUT, false,
			"int x = a[0] + 1; for (int n = 0; n < 2; n++) { b[n] = x; put(7); }", {0: 6, 1: 6}),
		_form("F12", NEVER, "a bare read before a loop, used in it, a call in the loop storing", PUT, false,
			"int x = a[0]; for (int n = 0; n < 2; n++) { b[n] = x; put(7); }", {0: 5, 1: 5}),
		_form("F13", LEAN, "a function's result, used once behind the function's own plain store to the word it read", GET, false,
			"int x = get(); a[0] = 7; b[0] = x;", {0: 5}),
		_form("F14", LEAN, "a function's result formed before a loop, used once in it, a call in the loop storing", GET + PUT, false,
			"int x = get(); for (int n = 0; n < 2; n++) { b[n] = x; put(7); }", {0: 5, 1: 5}),
		_form("F15", LEAN, "the result of a function that itself stores, used once behind a store made through a call", TAKE + PUT, false,
			"int x = take(); put(7); b[0] = x;", {0: 5, 3: 1}),
		_form("F16", LEAN, "a local assigned twice, used behind a store made through a call", PUT, false,
			"int x = a[0]; x += 0; put(7); b[0] = x;", {0: 5}),
		_form("F17", LEAN, "a bare read, used behind a call that stores to another word of its buffer", PUT1, false,
			"int x = a[0]; put1(7); b[0] = x;", {0: 5}),
		_form("F19", LEAN, "the sort's exchange: an entry kept across the function's own plain store over it", "", false,
			"int largest = a[0]; a[0] = a[1]; a[1] = largest; b[0] = a[0]; b[1] = a[1];", {0: 9, 1: 5}),
		_form("F20", LEAN, "the sort's sinking entry: read before a walk whose turns store over it, tested in the walk, stored behind it", "", false,
			"int value = a[0]; int at = 0; for (int n = 1; n < 3; n++) { if (a[n] <= value) { break; } a[at] = a[n]; at = n; } a[at] = value; b[0] = a[0]; b[1] = a[1]; b[2] = a[2];",
			{0: 9, 1: 8, 2: 5}),
		_form("F23", LEAN, "a bare read of a buffer that is not restrict, used behind a store made through a call", PUTC, true,
			"int x = c[0]; putc(7); b[0] = x;", {0: 5}),
		_form("F24", LEAN, "a function's result over a buffer that is not restrict, used once behind the call", GETC + PUTC, true,
			"int x = getc(); putc(7); b[0] = x;", {0: 5}),
		_form("F26", LEAN, "a bare read, the function's own plain store to another word of its buffer, then a store to its word through a call", PUT,
			false, "int x = a[0]; a[1] = 3; put(7); b[0] = x;", {0: 5}),
		_form("F27", LEAN, "the spigot's order: the first slot read, calls storing other words, its own word stored last", PUT1, false,
			"int first = a[0]; for (int n = 0; n < 2; n++) { put1(first + n); } a[0] = first + 2; b[0] = a[0]; b[1] = a[1];",
			{0: 7, 1: 6}),
	]


static func _form(form_name: String, set_name: String, what: String, helpers: String, uses_c: bool, body: String, wanted: Dictionary) -> Dictionary:
	return {"name": form_name, "set": set_name, "what": what, "helpers": helpers, "uses_c": uses_c, "body": body, "wanted": wanted}


static func text_of(form: Dictionary, place: int) -> String:
	## The form's whole text: the head, c's declaration when it binds c,
	## its functions, and a main that stores the mark and runs the body.
	var helpers: String = form["helpers"]
	var body: String = form["body"]
	var uses_c: bool = form["uses_c"]
	var main_text := "void main() { b[%d] = %d; %s }\n" % [MARK_WORD, MARK + place, body]
	return HEAD + (HEAD_C if uses_c else "") + helpers + main_text


static func wanted_of(form: Dictionary, place: int) -> PackedInt32Array:
	## The words of b the form's source gives: BLANK where it stores
	## nothing, its mark, and the words by hand.
	var want := PackedInt32Array()
	want.resize(WORDS)
	want.fill(BLANK)
	want[MARK_WORD] = MARK + place
	var wanted: Dictionary = form["wanted"]
	for at: int in wanted:
		var value: int = wanted[at]
		want[at] = value
	return want


static func line_of(form: Dictionary, driver: String, want: PackedInt32Array, got: PackedInt32Array) -> String:
	## A form's line: an empty `got` is a form that made no shader.
	var form_name: String = form["name"]
	var set_name: String = form["set"]
	var what: String = form["what"]
	if got.is_empty():
		return "FORM %s %s DID NOT RUN | %s | by the source b = %s | on %s the form made no shader" % [form_name, set_name, what, str(want), driver]
	return "FORM %s %s %s | %s | by the source b = %s | on %s b = %s" % [form_name, set_name, "=" if got == want else "DIFFERS", what, str(want),
		driver, str(got)]


static func switch_state() -> String:
	## Whether the engine was started with DEBUG_INFO_SWITCH: SWITCH_ON,
	## SWITCH_OFF or SWITCH_UNKNOWN. The engine keeps its own switches from
	## a script (OS.get_cmdline_args holds what it left over), so the
	## process's command line is asked of the system, where `ps` answers
	## (macOS, Linux); where it does not, the probe says it does not know.
	var output: Array = []
	var code := OS.execute("ps", ["-o", "args=", "-p", str(OS.get_process_id())], output)
	if code != 0 or output.is_empty():
		return SWITCH_UNKNOWN
	var command_line: String = output[0]
	return SWITCH_ON if command_line.contains(DEBUG_INFO_SWITCH) else SWITCH_OFF


static func summary_of(driver: String, debug_info: String, rows: Array[Dictionary]) -> Dictionary:
	## The probe's last lines and its verdict from the forms' rows, each
	## {"name", "set", "ran": bool, "equal": bool}: {"lines", "pass"}. It
	## passes when every form ran and every form of the first set equals
	## its source; a form of the second set that differs is said and no
	## more. `debug_info` is switch_state's word.
	var lean := 0
	var lean_wrong := PackedStringArray()
	var never := 0
	var never_differ := PackedStringArray()
	var not_run := PackedStringArray()
	var differ := 0
	for row in rows:
		var form_name: String = row["name"]
		var set_name: String = row["set"]
		var ran: bool = row["ran"]
		var equal: bool = row["equal"]
		if not ran:
			not_run.append(form_name)
		elif not equal:
			differ += 1
		if set_name == LEAN:
			lean += 1
			if not ran or not equal:
				lean_wrong.append(form_name)
		else:
			never += 1
			if ran and not equal:
				never_differ.append(form_name)
	var passes := lean_wrong.is_empty() and not_run.is_empty()
	var lines := PackedStringArray()
	if lean_wrong.is_empty():
		lines.append("GATE the forms the stages lean on: PASS (%d of %d equal their source on %s)" % [lean, lean, driver])
	else:
		lines.append("GATE the forms the stages lean on: FAIL (%d of %d equal their source on %s; not equal: %s): a stage that leans on one of these is not to be trusted on this path" % [
			lean - lean_wrong.size(), lean, driver, ", ".join(lean_wrong)])
	lines.append("REPORT the forms no stage may hold: %d of %d differ from their source on %s%s" % [never_differ.size(), never, driver,
		"" if never_differ.is_empty() else " (%s)" % ", ".join(never_differ)])
	if not not_run.is_empty():
		lines.append("NOT RUN %d form(s) made no shader: %s" % [not_run.size(), ", ".join(not_run)])
	var switch_words := "no %s" % DEBUG_INFO_SWITCH
	if debug_info == SWITCH_ON:
		switch_words = "%s is on: the engine's Vulkan driver optimizes no module in this run" % DEBUG_INFO_SWITCH
	elif debug_info != SWITCH_OFF:
		switch_words = "whether %s was given is not known here (the engine keeps its switches from a script and `ps` did not answer)" % DEBUG_INFO_SWITCH
	lines.append("RESULT reread forms: %d form(s), %d differ from their source | driver %s | %s" % [rows.size(), differ, driver, switch_words])
	return {"lines": lines, "pass": passes}


func _run() -> int:
	var driver := RenderingServer.get_current_rendering_driver_name()
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null:
		print("SKIP gpu_reread_forms: no local RenderingDevice (rendering driver '%s'; a headless run has none): run it windowed, on Metal and with --rendering-driver vulkan" % driver)
		return 0
	print("=== exact_arith probe 5: gpu_reread_forms ===")
	var version: Dictionary = Engine.get_version_info()
	print("Godot %s | OS %s %s | rendering driver '%s' | device '%s'" % [version["string"], OS.get_name(), OS.get_version(), driver, rd.get_device_name()])
	print("command line args: %s" % " ".join(OS.get_cmdline_args()))
	var debug_info := switch_state()
	var rows: Array[Dictionary] = []
	var listed := forms()
	for place in range(listed.size()):
		var form := listed[place]
		var want := wanted_of(form, place)
		var got := _dispatch(rd, form, place)
		rows.append({"name": form["name"], "set": form["set"], "ran": not got.is_empty(), "equal": got == want})
		print(line_of(form, driver, want, got))
	rd.free()
	var summary := summary_of(driver, debug_info, rows)
	var lines: PackedStringArray = summary["lines"]
	for line in lines:
		print(line)
	print("=== done ===")
	var passes: bool = summary["pass"]
	return 0 if passes else 1


func _dispatch(rd: RenderingDevice, form: Dictionary, place: int) -> PackedInt32Array:
	## The words of b after one dispatch of the form on rd; empty when the
	## form made no shader (LiquidShaders.compile_stage says why).
	var form_name: String = form["name"]
	var uses_c: bool = form["uses_c"]
	var shader := LiquidShaders.compile_stage(rd, "reread_form_%s" % form_name, text_of(form, place))
	if not shader.is_valid():
		return PackedInt32Array()
	var blank := PackedInt32Array()
	blank.resize(WORDS)
	blank.fill(BLANK)
	var buffer_a := _buffer(rd, PackedInt32Array(A0))
	var buffer_b := _buffer(rd, blank)
	var buffers: Array[RID] = [buffer_a, buffer_b]
	if uses_c:
		buffers.append(_buffer(rd, PackedInt32Array(C0)))
	var uniforms: Array[RDUniform] = []
	for binding in range(buffers.size()):
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = binding
		uniform.add_id(buffers[binding])
		uniforms.append(uniform)
	var uniform_set := rd.uniform_set_create(uniforms, shader, 0)
	var pipeline := rd.compute_pipeline_create(shader)
	var compute_list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(compute_list, pipeline)
	rd.compute_list_bind_uniform_set(compute_list, uniform_set, 0)
	rd.compute_list_dispatch(compute_list, 1, 1, 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	var got := rd.buffer_get_data(buffer_b).to_int32_array()
	var owned: Array[RID] = [pipeline, uniform_set, shader]
	owned.append_array(buffers)
	for rid in owned:
		if rid.is_valid():
			rd.free_rid(rid)
	return got


func _buffer(rd: RenderingDevice, words: PackedInt32Array) -> RID:
	var bytes := words.to_byte_array()
	return rd.storage_buffer_create(bytes.size(), bytes)
