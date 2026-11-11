class_name LiquidShaders
extends RefCounted
## The loader of the liquid solver's stage shaders (liquids design
## 2026-11-02, sections 3 and 8, P8; exact 3.3; plan Task 17). A stage is
## res://src/shaders/liquids/<name>.glsl, integer GLSL with Godot's
## #[compute] header, which names each file of shared code it reads on a
## line of its own, `#include "<file>"`: the shared integer routines,
## liquid_math.glslinc, and the grid as every stage reads it,
## liquid_grid.glslinc (the push constant block, the scales and the twin's
## shared predicates; Task 18's fix round 1 of 2026-11-11), or any other
## (includes_of, as many as the stage has lines). load_stage reads the
## file and compile_stage splices each include's text in place of its
## line, blanks the header line and compiles the text from source on the
## given RenderingDevice, as the exactness probe
## tests/perf/exact_arith/gpu_liquid_math.gd does by hand, so that the
## compiler's error text, if any, is printed. compile_stage takes the
## stage as a text, so a test compiles a stage it holds as a string, a
## failing one too, with no file in the walked directory. Under each
## include line a stage file carries a comment that names the include's
## text by its hash, `// include-hash <file> <md5>` (ruling R92 of
## 2026-11-11): the static guard holds it to the file, so that a change
## of an include changes the text of every stage that names it and
## Godot's import, which the guard reads the compiled modules from,
## compiles those stages again; the loader compiles from the texts as they
## are at each call and reads the line as the comment it is.
##
## An include is not a stage: its extension, .glslinc, is one no Godot
## importer claims, where every .glsl of the project is imported as a
## shader file and must hold a stage. It is named as Godot's stage
## importer resolves it (include_path): a res:// path as it is, any other
## name in the stages' directory. An include holds no #include of its own:
## the importer and this loader resolve a stage's own lines alone, so the
## compiler would be handed the directive as it is (measured: "'#include'
## : required extension not requested"). The loader refuses a stage whose
## include holds one itself, before it compiles anything (nested_fault;
## Task 19's fix round 1), and the static guard refuses it by name on the
## files of the directory. A stage's name
## is a plain name (is_stage_name: letters, digits, underscores): it names
## a file of the one directory the static guard walks, never a path out
## of it.
##
## The splice keeps the stage's line numbers: the header leaves an empty
## line, and each include's text is bracketed by two #line directives,
## `#line 1 n` before it (it is source string n, counted from its own
## first line: 1 for the stage's first include line, 2 for its second,
## and so on) and `#line N 0` after it, N the number of the stage's line
## after the include (the stage is source string 0; in GLSL 3.30 and
## later the line after a #line directive takes the number it names). An
## error therefore reads `ERROR: 0:<line of the stage file>` or `ERROR:
## n:<line of the stage's n-th include>`. Only a line that is an include
## directive is replaced; the same words quoted in a comment are not.
##
## Every failure is an error and an invalid RID, never a shader: a name
## that is no stage name, a file that cannot be read, a stage's own or one
## it includes, no device, a source that does not compile, a text with no
## source in it (compile_fault: the device would make a shader with no
## stage of it, and say nothing), a module that declares a float type, a
## module the device refuses, a file the stage includes that includes
## another (nested_fault).
##
## Integer GLSL, at the loader too (liquids design P8; plan Task 18). The
## static guard reads the module Godot's import compiled from each stage
## file; the loader compiles a text at run time, by another road and from
## any string, so compile_stage refuses a module that declares a float
## type itself, by the one scan the guard uses (spirv_float_types, which
## lives here and which the guard calls): a windowed run cannot run a
## float stage the unit suite has not seen.
##
## What a stage binds is read from its text (bindings_of): the solver
## builds a stage's uniform set from the stage's own declarations, each
## buffer bound under the name of the array it declares, so the
## declarations are the one list of what a stage binds.

const DIR := "res://src/shaders/liquids/"
const STAGE_EXTENSION := ".glsl"
## What begins the line of a stage that names a file it includes
## (include_named), and the prefix of a name that is a whole path.
const INCLUDE_DIRECTIVE := "#include"
const RES_PREFIX := "res://"
## The first characters of Godot's stage marker, #[compute]: not GLSL.
const HEADER_PREFIX := "#["
## SPIR-V (the Khronos specification, 2.3 and 3.32.6): a module is 32-bit
## words, five of header, the first the magic number, then instructions,
## each led by a word that holds its length in words in its high half and
## its opcode in its low half; OpTypeFloat, opcode 22, declares a float
## type, and no float value, vector, matrix, image or constant exists in a
## module without one.
const SPIRV_MAGIC := 0x07230203
const SPIRV_HEADER_WORDS := 5
const SPIRV_OP_TYPE_FLOAT := 22
## The two shapes of a buffer's declaration in a stage (bindings_of), each
## a whole line: an array, `layout(set = 0, binding = N, std430) restrict
## [readonly ]buffer Name { int array_name[]; };`, bound under array_name,
## and the first line of the scalars' block, `layout(set = 0, binding = N,
## std430) restrict [readonly ]buffer Scalars {`, bound under SCALARS_NAME,
## the name of the solver's buffer for the state's scalars (the one
## definition of that name: LiquidGpuSolver.SCALARS_BUFFER is this
## constant).
const BINDING_ARRAY := "^layout\\(set = 0, binding = (\\d+), std430\\) restrict (?:readonly )?buffer \\w+ \\{ int (\\w+)\\[\\]; \\};$"
const BINDING_SCALARS := "^layout\\(set = 0, binding = (\\d+), std430\\) restrict (?:readonly )?buffer Scalars \\{$"
const BINDING_LEAD := "layout(set"
const SCALARS_NAME := "scalars"


static func is_stage_name(name: String) -> bool:
	## Whether name can name a stage: letters, digits and underscores, not
	## beginning with a digit, and so no path (no slash, no backslash, no
	## point): a stage is a file of DIR itself.
	return name.is_valid_ascii_identifier()


static func load_stage(rd: RenderingDevice, name: String) -> RID:
	## The shader of the stage res://src/shaders/liquids/<name>.glsl on rd:
	## the file's text compiled by compile_stage. An invalid RID, with an
	## error, when name is no stage name, the file cannot be read, or
	## compile_stage fails. The caller owns the RID and frees it on rd.
	var stage := read_stage(name)
	if stage.is_empty():
		return RID()
	return compile_stage(rd, name, stage)


static func read_stage(name: String) -> String:
	## The text of the stage file res://src/shaders/liquids/<name>.glsl;
	## "", with an error, when name is no stage name or the file cannot be
	## read. The solver reads a stage once and hands the text to
	## bindings_of and to compile_stage.
	if not is_stage_name(name):
		push_error("LiquidShaders: `%s` is not a stage name (letters, digits and underscores): a stage is a file of %s, not a path" % [name, DIR])
		return ""
	return _read(DIR + name + STAGE_EXTENSION)


static func compile_stage(rd: RenderingDevice, name: String, stage_text: String) -> RID:
	## The shader of a stage given as its source text, on rd: the text
	## spliced with the text of every file it includes (includes_of, each
	## read from include_path; splice) and compiled from source; name
	## labels the stage in an error and on the device. An invalid RID,
	## with an error, when the device is missing, a file the stage
	## includes cannot be read or holds an #include of its own
	## (nested_fault), the source does not compile (the compiler's text is
	## in the error), nothing is compiled because the text holds no source,
	## the module declares a float type (compile_fault) or the device
	## refuses the SPIR-V. The caller owns the RID and frees it on rd.
	if rd == null:
		push_error("LiquidShaders.compile_stage: no RenderingDevice for %s" % name)
		return RID()
	var include_texts := {}
	for include_name in includes_of(stage_text):
		var include_text := _read(include_path(include_name))
		if include_text.is_empty():
			return RID()
		include_texts[include_name] = include_text
	var nested := nested_fault(include_texts)
	if nested != "":
		push_error("LiquidShaders.compile_stage: %s %s" % [name, nested])
		return RID()
	var source := RDShaderSource.new()
	source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute = splice(stage_text, include_texts)
	var spirv := rd.shader_compile_spirv_from_source(source)
	var fault := compile_fault(spirv)
	if fault != "":
		push_error("LiquidShaders.compile_stage: %s %s" % [name, fault])
		return RID()
	var shader := rd.shader_create_from_spirv(spirv, name)
	if not shader.is_valid():
		push_error("LiquidShaders.compile_stage: the device made no shader of %s (%d bytes of SPIR-V)" % [
			name, spirv.bytecode_compute.size()])
	return shader


static func nested_fault(include_texts: Dictionary) -> String:
	## "" when no file a stage includes holds an #include of its own; else
	## the first that does, in the given order, worded to follow the
	## stage's name as the static guard words it: `includes X, which
	## includes Y: an include holds no #include of its own`. include_texts
	## maps the name of each file the stage includes (includes_of) to its
	## text. The splice replaces a stage's own include lines alone, so a
	## line inside an include would reach the compiler as it is; it is
	## refused here by name, not left to the compiler's error.
	for include_name: String in include_texts:
		var include_text: String = include_texts[include_name]
		var inner := includes_of(include_text)
		if not inner.is_empty():
			return "includes %s, which includes %s: an include holds no #include of its own" % [include_name, ", ".join(inner)]
	return ""


static func compile_fault(spirv: RDShaderSPIRV) -> String:
	## "" when spirv holds a compiled compute module; else what keeps it
	## from being one, worded to follow the stage's name in an error: the
	## compiler's text when the source did not compile, and that nothing
	## was compiled when it holds neither an error nor a module. The
	## device compiles nothing from an empty source text and reports no
	## error, and it makes a valid shader of that result, with no stage in
	## it (measured, Godot 4.6.2): a text with no source in it, the empty
	## text or a header line alone, would be a shader without this test.
	## And a module must be integer (design P8): bytes that cannot be
	## walked as SPIR-V, where a float type could not be ruled out, and a
	## module that declares one or more float types (spirv_float_types)
	## are faults too, so that no stage with float arithmetic runs.
	if not spirv.compile_error_compute.is_empty():
		return "does not compile:\n%s" % spirv.compile_error_compute
	if spirv.bytecode_compute.is_empty():
		return "compiled to no compute module: its source text is empty"
	var float_types := spirv_float_types(spirv.bytecode_compute)
	if float_types < 0:
		return "compiled to bytes that are no SPIR-V module"
	if float_types > 0:
		return "declares %d float type(s) (OpTypeFloat) in its SPIR-V: a stage of the solver is integer GLSL" % float_types
	return ""


static func spirv_float_types(bytecode: PackedByteArray) -> int:
	## The number of float types a SPIR-V module declares, its OpTypeFloat
	## instructions, found by walking the instructions from the sixth word
	## by their lengths, so that an operand that happens to read as the
	## opcode is not an instruction; -1 when the bytes are no module: fewer
	## than the header's five words, not whole words, another magic number,
	## or an instruction whose length is 0 or runs past the end. The one
	## scan of the static guard (tests/unit/test_static_guards.gd, on the
	## modules the import compiled) and of compile_fault (on the module a
	## text compiled to at run time).
	if bytecode.size() < SPIRV_HEADER_WORDS * 4 or bytecode.size() % 4 != 0:
		return -1
	var words := bytecode.to_int32_array()
	if words[0] & 0xFFFFFFFF != SPIRV_MAGIC:
		return -1
	var count := 0
	var i := SPIRV_HEADER_WORDS
	while i < words.size():
		var length := (words[i] >> 16) & 0xFFFF
		if length == 0 or i + length > words.size():
			return -1
		if words[i] & 0xFFFF == SPIRV_OP_TYPE_FLOAT:
			count += 1
		i += length
	return count


static func bindings_of(stage_text: String) -> PackedStringArray:
	## The buffers a stage binds, by binding: element b is the name the
	## stage declares the buffer of binding b of set 0 under, the array's
	## name for an array (the name of a LiquidState array, and so of a
	## buffer of the solver) and SCALARS_NAME for the scalars' block.
	## Empty when the declarations cannot be read as that (binding_fault
	## says why).
	var read := _read_bindings(stage_text)
	var names: PackedStringArray = read[0]
	return names


static func binding_fault(stage_text: String) -> String:
	## "" when bindings_of reads the stage's declarations; else what is
	## wrong, worded to follow the stage's name: a line that begins a
	## buffer declaration and has neither of the two shapes
	## (BINDING_ARRAY, BINDING_SCALARS), a binding or a name declared
	## twice, bindings that are not 0 to their count less one, or no
	## buffer at all.
	var read := _read_bindings(stage_text)
	var fault: String = read[1]
	return fault


static func _read_bindings(stage_text: String) -> Array:
	## [the names by binding, the fault]: the names are empty when there is
	## a fault. Every line that, blanks aside, begins `layout(set` is a
	## buffer declaration and must have one of the two shapes; the push
	## block and the local size begin otherwise and are not read.
	var none := PackedStringArray()
	var array_form := RegEx.create_from_string(BINDING_ARRAY)
	var scalars_form := RegEx.create_from_string(BINDING_SCALARS)
	var by_binding := {}
	var lines := stage_text.split("\n")
	for n in range(lines.size()):
		var line := lines[n].strip_edges()
		if not line.begins_with(BINDING_LEAD):
			continue
		var bound := SCALARS_NAME
		var found := array_form.search(line)
		if found != null:
			bound = found.get_string(2)
		else:
			found = scalars_form.search(line)
		if found == null:
			return [none, "declares a buffer on its line %d in neither of the shapes the loader reads: `%s`" % [n + 1, line]]
		var binding := int(found.get_string(1))
		if by_binding.has(binding):
			return [none, "declares binding %d twice (line %d)" % [binding, n + 1]]
		if by_binding.values().has(bound):
			return [none, "binds `%s` twice (line %d)" % [bound, n + 1]]
		by_binding[binding] = bound
	if by_binding.is_empty():
		return [none, "declares no buffer"]
	var names := PackedStringArray()
	for binding in range(by_binding.size()):
		if not by_binding.has(binding):
			return [none, "declares %d buffers whose bindings are not 0 to %d: binding %d is missing" % [by_binding.size(), by_binding.size() - 1, binding]]
		var bound: String = by_binding[binding]
		names.append(bound)
	return [names, ""]


static func include_named(line: String) -> String:
	## The file a line of a stage includes, read as Godot's stage importer
	## reads it: a line that, blanks aside, begins with #include names the
	## file between the quotes that the rest of it begins and ends with;
	## "" for any other line, one that merely quotes the directive in a
	## comment among them.
	var stripped := line.strip_edges()
	if not stripped.begins_with(INCLUDE_DIRECTIVE):
		return ""
	var quoted := stripped.trim_prefix(INCLUDE_DIRECTIVE).strip_edges()
	if quoted.length() < 2 or not quoted.begins_with("\"") or not quoted.ends_with("\""):
		return ""
	return quoted.substr(1, quoted.length() - 2).strip_edges()


static func includes_of(stage_text: String) -> PackedStringArray:
	## The files a stage's text includes, one per include line
	## (include_named) in the text's order, each as its line names it. The
	## one reading of a stage's includes: compile_stage splices these, and
	## the static guard holds the stage's content lines to the same files.
	var names := PackedStringArray()
	for line in stage_text.split("\n"):
		var include_name := include_named(line)
		if not include_name.is_empty():
			names.append(include_name)
	return names


static func include_path(include_name: String) -> String:
	## Where the file a stage names in an include line lies, as Godot's
	## stage importer resolves it for a stage of the solver's directory: a
	## res:// path as it is, any other name inside DIR.
	if include_name.begins_with(RES_PREFIX):
		return include_name
	return DIR.path_join(include_name)


static func splice(stage_text: String, include_texts: Dictionary) -> String:
	## The stage's text ready to compile, given the text of each file it
	## includes by the name its line has (includes_of): each line that
	## begins with the header's marker is emptied, each include line whose
	## file's text is given is replaced by `#line 1 n`, the text without
	## its last line break and `#line N 0`, n the include's place among the
	## stage's include lines from 1 and N the number of the stage's next
	## line; every other line is kept as it is, an include line whose text
	## is not given among them (compile_stage refuses the stage before it
	## comes to that), so the text has the stage's lines at the stage's
	## line numbers.
	var lines := stage_text.split("\n")
	var out := PackedStringArray()
	var place := 0
	for k in range(lines.size()):
		var line := lines[k]
		var include_name := include_named(line)
		if not include_name.is_empty():
			place += 1
		if line.begins_with(HEADER_PREFIX):
			out.append("")
		elif not include_name.is_empty() and include_texts.has(include_name):
			var include_text: String = include_texts[include_name]
			out.append("#line 1 %d" % place)
			out.append(include_text.trim_suffix("\n"))
			out.append("#line %d 0" % (k + 2))
		else:
			out.append(line)
	return "\n".join(out)


static func _read(path: String) -> String:
	## The text of the file at path, "" with an error when it cannot be
	## read or is empty.
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("LiquidShaders: cannot read %s (%s)" % [path, error_string(FileAccess.get_open_error())])
	return text
