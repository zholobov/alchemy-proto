class_name LiquidShaders
extends RefCounted
## The loader of the liquid solver's stage shaders (liquids design
## 2026-11-02, sections 3 and 8, P8; exact 3.3; plan Task 17). A stage is
## res://src/shaders/liquids/<name>.glsl, integer GLSL with Godot's
## #[compute] header, which names the shared integer routines as
## `#include "liquid_math.glslinc"`; load_stage reads the file and
## compile_stage splices the routines' text in place of that line, blanks
## the header line and compiles the text from source on the given
## RenderingDevice, as the exactness probe
## tests/perf/exact_arith/gpu_liquid_math.gd does by hand, so that the
## compiler's error text, if any, is printed. compile_stage takes the
## stage as a text, so a test compiles a stage it holds as a string, a
## failing one too, with no file in the walked directory. Under its
## include line a stage file carries a comment that names the routines'
## text by its hash, `// include-hash liquid_math.glslinc <md5>` (ruling
## R92 of 2026-11-11): the static guard holds it to the file, so that a
## change of the routines changes every stage's text and Godot's import,
## which the guard reads the compiled modules from, compiles the stages
## again; the loader compiles from the texts as they are at each call and
## reads the line as the comment it is.
##
## The routines' file is an include and not a stage: its extension,
## .glslinc, is one no Godot importer claims, where every .glsl of the
## project is imported as a shader file and must hold a stage. A stage's
## name is a plain name (is_stage_name: letters, digits, underscores): it
## names a file of the one directory the static guard walks, never a path
## out of it.
##
## The splice keeps the stage's line numbers: the header leaves an empty
## line, and the routines are bracketed by two #line directives, `#line 1
## 1` before them (they are source string 1, counted from their own first
## line) and `#line N 0` after them, N the number of the stage's line
## after the include (the stage is source string 0; in GLSL 3.30 and
## later the line after a #line directive takes the number it names). An
## error therefore reads `ERROR: 0:<line of the stage file>` or `ERROR:
## 1:<line of liquid_math.glslinc>`. Only a line that is the include
## directive is replaced; the same words quoted in a comment are not.
##
## Every failure is an error and an invalid RID, never a shader: a name
## that is no stage name, a file that cannot be read, no device, a source
## that does not compile, a text with no source in it (compile_fault: the
## device would make a shader with no stage of it, and say nothing), a
## module the device refuses.

const DIR := "res://src/shaders/liquids/"
const STAGE_EXTENSION := ".glsl"
## The shared routines' file and the line of a stage that names it.
const MATH_FILE := "liquid_math.glslinc"
const INCLUDE_LINE := "#include \"liquid_math.glslinc\""
## The first characters of Godot's stage marker, #[compute]: not GLSL.
const HEADER_PREFIX := "#["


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
	if not is_stage_name(name):
		push_error("LiquidShaders.load_stage: `%s` is not a stage name (letters, digits and underscores): a stage is a file of %s, not a path" % [name, DIR])
		return RID()
	var stage := _read(DIR + name + STAGE_EXTENSION)
	if stage.is_empty():
		return RID()
	return compile_stage(rd, name, stage)


static func compile_stage(rd: RenderingDevice, name: String, stage_text: String) -> RID:
	## The shader of a stage given as its source text, on rd: the text
	## spliced with the shared routines (splice) and compiled from source;
	## name labels the stage in an error and on the device. An invalid
	## RID, with an error, when the device is missing, the routines' file
	## cannot be read, the source does not compile (the compiler's text is
	## in the error), nothing is compiled because the text holds no source
	## (compile_fault) or the device refuses the SPIR-V. The caller owns
	## the RID and frees it on rd.
	if rd == null:
		push_error("LiquidShaders.compile_stage: no RenderingDevice for %s" % name)
		return RID()
	var math := _read(DIR + MATH_FILE)
	if math.is_empty():
		return RID()
	var source := RDShaderSource.new()
	source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute = splice(stage_text, math)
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


static func compile_fault(spirv: RDShaderSPIRV) -> String:
	## "" when spirv holds a compiled compute module; else what keeps it
	## from being one, worded to follow the stage's name in an error: the
	## compiler's text when the source did not compile, and that nothing
	## was compiled when it holds neither an error nor a module. The
	## device compiles nothing from an empty source text and reports no
	## error, and it makes a valid shader of that result, with no stage in
	## it (measured, Godot 4.6.2): a text with no source in it, the empty
	## text or a header line alone, would be a shader without this test.
	if not spirv.compile_error_compute.is_empty():
		return "does not compile:\n%s" % spirv.compile_error_compute
	if spirv.bytecode_compute.is_empty():
		return "compiled to no compute module: its source text is empty"
	return ""


static func splice(stage_text: String, math_text: String) -> String:
	## The stage's text ready to compile: each line that begins with the
	## header's marker is emptied, each line that is the include directive
	## (leading and trailing blanks aside) is replaced by `#line 1 1`, the
	## routines' text without its last line break and `#line N 0`, N the
	## number of the stage's next line; every other line is kept as it is,
	## so the text has the stage's lines at the stage's line numbers.
	var routines := math_text.trim_suffix("\n")
	var lines := stage_text.split("\n")
	var out := PackedStringArray()
	for k in range(lines.size()):
		var line := lines[k]
		if line.begins_with(HEADER_PREFIX):
			out.append("")
		elif line.strip_edges() == INCLUDE_LINE:
			out.append("#line 1 1")
			out.append(routines)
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
