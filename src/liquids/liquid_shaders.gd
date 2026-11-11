class_name LiquidShaders
extends RefCounted
## The loader of the liquid solver's stage shaders (liquids design
## 2026-11-02, sections 3 and 8, P8; exact 3.3; plan Task 17). A stage is
## res://src/shaders/liquids/<name>.glsl, integer GLSL with Godot's
## #[compute] header, which names the shared integer routines as
## `#include "liquid_math.glsl"`; load_stage reads the file, splices the
## routines' text in place of that line, blanks the header line and
## compiles the text from source on the given RenderingDevice, as the
## exactness probe tests/perf/exact_arith/gpu_liquid_math.gd does by hand,
## so that the compiler's error text, if any, is printed.
##
## The splice keeps the stage's line numbers: the header leaves an empty
## line, and the routines are bracketed by two #line directives, `#line 1
## 1` before them (they are source string 1, counted from their own first
## line) and `#line N 0` after them, N the number of the stage's line
## after the include (the stage is source string 0; in GLSL 3.30 and
## later the line after a #line directive takes the number it names). An
## error therefore reads `ERROR: 0:<line of the stage file>` or `ERROR:
## 1:<line of liquid_math.glsl>`. Only a line that is the include
## directive is replaced; the same words quoted in a comment are not.

const DIR := "res://src/shaders/liquids/"
const EXTENSION := ".glsl"
## The shared routines' file, named without its extension as a stage is.
const MATH := "liquid_math"
const INCLUDE_LINE := "#include \"liquid_math.glsl\""
## The first characters of Godot's stage marker, #[compute]: not GLSL.
const HEADER_PREFIX := "#["


static func load_stage(rd: RenderingDevice, name: String) -> RID:
	## The shader of the stage res://src/shaders/liquids/<name>.glsl on rd,
	## compiled from the spliced source; an invalid RID when the device is
	## missing, a file cannot be read, the source does not compile (the
	## compiler's text is printed with the error) or the device refuses the
	## SPIR-V. The caller owns the RID and frees it on rd.
	if rd == null:
		push_error("LiquidShaders.load_stage: no RenderingDevice for %s" % name)
		return RID()
	var stage := _read(name)
	var math := _read(MATH)
	if stage.is_empty() or math.is_empty():
		return RID()
	var source := RDShaderSource.new()
	source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute = splice(stage, math)
	var spirv := rd.shader_compile_spirv_from_source(source)
	if spirv.compile_error_compute != "":
		push_error("LiquidShaders.load_stage: %s%s does not compile:\n%s" % [name, EXTENSION, spirv.compile_error_compute])
		return RID()
	var shader := rd.shader_create_from_spirv(spirv, name)
	if not shader.is_valid():
		push_error("LiquidShaders.load_stage: the device made no shader of %s%s (%d bytes of SPIR-V)" % [
			name, EXTENSION, spirv.bytecode_compute.size()])
	return shader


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


static func _read(name: String) -> String:
	## The text of res://src/shaders/liquids/<name>.glsl, "" with an error
	## when the file cannot be read or is empty.
	var path := DIR + name + EXTENSION
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("LiquidShaders: cannot read %s (%s)" % [path, error_string(FileAccess.get_open_error())])
	return text
