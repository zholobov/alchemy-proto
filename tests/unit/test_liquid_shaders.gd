class_name TestLiquidShaders
extends RefCounted
## Unit tests for the loader of the liquid solver's stage shaders and for
## the stages' texts (liquids design 2026-11-02, sections 3, 8 and 13, P8;
## plan Tasks 17 and 18): LiquidShaders' splice of a stage with the files
## it includes, its rule for a stage's name, its reading of a compile's
## result and of a stage's bindings, and the stage files' agreement with
## the solver's words (the push block, the scalars, the constants, the
## local sizes, the parts). No device: what needs one is
## tests/integration/liquids/test_liquid_gpu_smoke.gd, windowed. The
## suite was part of test_liquid_gpu_frame.gd until Task 18's fix round 1
## (2026-11-11), when the loader learned to splice any number of includes
## and the stages' shared code moved into them. Every expected value is
## an integer or a string, compared by equality and derived by hand in
## its test's comment (exact T1).

const H := preload("res://tests/unit/cell_test_helpers.gd")

const MATH_PATH := "res://src/shaders/liquids/liquid_math.glslinc"
const GRID_PATH := "res://src/shaders/liquids/liquid_grid.glslinc"
const READBACK_PATH := "res://src/shaders/liquids/liquid_readback.glslinc"
const APPLY_PATH := "res://src/shaders/liquids/liquid_apply.glslinc"
const SETTLE_PATH := "res://src/shaders/liquids/liquid_settle.glslinc"
const SHADER_DIR := "res://src/shaders/liquids/"
## The includes as a stage names them: the two every stage has, and the
## readback buffer's, which the boundary's stages name below them.
const MATH_NAME := "liquid_math.glslinc"
const GRID_NAME := "liquid_grid.glslinc"
const READBACK_NAME := "liquid_readback.glslinc"
const APPLY_NAME := "liquid_apply.glslinc"
## The settle stage's own include (the settling plan's Task 19) and its
## stage file.
const SETTLE_NAME := "liquid_settle.glslinc"
const SETTLE_STAGE := "liq_settle"
## The constants of the settle stage's device form, by name: the constant
## map of LiquidSettlePack (tests/integration/liquids/
## liquid_settle_pack.gd) as it stood when the pack left with the stage's
## first law (settling amendment 3 of 2026-12-26, Task F6). The shader
## liq_settle.glsl and its include are that law's transcription and
## stand until the amendment's device tasks give the device the flat
## law, so their constants are held to these figures until then. Where a
## figure is still a constant of the twin's it is read from there; the
## pass cap (LiquidConstants.SETTLE_PASS_CAP, removed with the pass
## loop) and the eight candidate kinds (LiqSettleChoice's, removed) are
## the figures they had. Since amendment 3's Task F8 the map holds the
## flat law's constants too, which its two stages (liq_settle_plan and
## liq_settle_apply) read from the same include: the order words' layout
## and bits (LiqSettleOrders' WORDS, AMOUNT to GAIN and CROSS to SEAT,
## under the device's names), the device's own marks above the twin's
## eight bits (OP_ORDERED the three orders together, OP_FLAGS the eight
## bits, the class index at OP_CLASS_SHIFT under OP_CLASS_MASK, OP_OUT),
## and LiquidConstants' SETTLE_CLASSES, SETTLE_ROUNDS and SIZE_MIN_Q.
const SETTLE_DEVICE_CONSTANTS := {
	"WORDS": LiquidConstants.PARTICLE_WORDS,
	"W_POS_X": LiquidConstants.W_POS_X, "W_POS_Y": LiquidConstants.W_POS_Y,
	"W_VEL_X": LiquidConstants.W_VEL_X, "W_VEL_Y": LiquidConstants.W_VEL_Y,
	"W_SUBSTANCE": LiquidConstants.W_SUBSTANCE, "W_KIND": LiquidConstants.W_KIND,
	"W_AMOUNT": LiquidConstants.W_AMOUNT, "W_ENERGY": LiquidConstants.W_ENERGY,
	"W_SOLUTE_A": LiquidConstants.W_SOLUTE_A, "W_SOLUTE_AMT_A": LiquidConstants.W_SOLUTE_AMT_A,
	"W_SOLUTE_B": LiquidConstants.W_SOLUTE_B, "W_SOLUTE_AMT_B": LiquidConstants.W_SOLUTE_AMT_B,
	"W_CARRY_X": LiquidConstants.W_CARRY_X, "W_CARRY_Y": LiquidConstants.W_CARRY_Y,
	"W_SINK_CREDIT": LiquidConstants.W_SINK_CREDIT,
	"KIND_LIQUID": LiquidConstants.KIND_LIQUID, "KIND_GAS": LiquidConstants.KIND_GAS,
	"KIND_SEDIMENT": LiquidConstants.KIND_SEDIMENT,
	"TYPE_AIR": LiquidConstants.TYPE_AIR, "TYPE_FLUID": LiquidConstants.TYPE_FLUID,
	"FRAC_ONE": FixedMath.FRAC_ONE, "POS_ONE": FixedMath.POS_ONE, "POS_SHIFT": FixedMath.POS_SHIFT,
	"SETTLE_PASS_CAP": 32,
	"SETTLE_RHO_SHIFT": LiquidConstants.SETTLE_RHO_SHIFT, "SETTLE_PV_W": LiquidConstants.SETTLE_PV_W,
	"QUIET_SPEED_Q": LiquidConstants.QUIET_SPEED_Q, "SHARE_CEIL_Q": LiquidConstants.SHARE_CEIL_Q,
	"SHARE_MIN_Q": LiquidConstants.SHARE_MIN_Q, "SHARE_PACE_Q": LiquidConstants.SHARE_PACE_Q,
	"SINK_Q": LiquidConstants.SINK_Q,
	"PHASES": 4, "VERTICAL_FROM": 2, "RHO_END": 1 << 20, "GUARD_SHIFT": 20, "GUARD_LIMIT_HI": 256,
	"CAP_SHIFT": FixedMath.FRAC_SHIFT - FixedMath.POS_SHIFT,
	"NONE": 0, "MOVE_AB": 1, "MOVE_BA": 2, "SWAP": 3, "EXCHANGE": 4, "SHARE": 5, "XSHARE": 6, "CHANGE": 7,
	"PACED_KEYS": 64, "WORK_WORDS": 2, "WORK_GAIN_MASK": 0xFFFF, "WORK_OUT": 1 << 16, "WORK_UPPER": 1 << 17,
	"WORK_STALE": 0x2D2D2D2D, "CLASS_MEMO": 8, "UNDER_MEMO": 9,
	"SETTLE_ORDER_WORDS": LiqSettleOrders.WORDS, "ORDER_AMOUNT": LiqSettleOrders.AMOUNT, "ORDER_ENERGY": LiqSettleOrders.ENERGY,
	"ORDER_SOLUTE_A": LiqSettleOrders.SOLUTE_A, "ORDER_SOLUTE_B": LiqSettleOrders.SOLUTE_B, "ORDER_GAIN": LiqSettleOrders.GAIN,
	"OP_CROSS": LiqSettleOrders.CROSS, "OP_GIVE": LiqSettleOrders.GIVE, "OP_RECV": LiqSettleOrders.RECV,
	"OP_HOLDER": LiqSettleOrders.HOLDER, "OP_UPPER": LiqSettleOrders.UPPER, "OP_EVEN": LiqSettleOrders.EVEN,
	"OP_PAY": LiqSettleOrders.PAY, "OP_SEAT": LiqSettleOrders.SEAT,
	"OP_ORDERED": LiqSettleOrders.CROSS | LiqSettleOrders.GIVE | LiqSettleOrders.RECV, "OP_FLAGS": 2 * LiqSettleOrders.SEAT - 1,
	"OP_CLASS_SHIFT": 8, "OP_CLASS_MASK": 255, "OP_OUT": 1 << 16,
	"SETTLE_CLASSES": LiquidConstants.SETTLE_CLASSES, "SETTLE_ROUNDS": LiquidConstants.SETTLE_ROUNDS, "SIZE_MIN_Q": LiquidConstants.SIZE_MIN_Q,
}


static func run_tests() -> Array:
	return [
		_test_shaders_splice_text(),
		_test_shaders_stage_name_plain(),
		_test_shaders_compile_fault(),
		_test_shaders_nested_include_refused(),
		_test_shaders_bindings_of(),
		_test_shaders_every_submit_binds_the_driver_or_the_scalars(),
		_test_shaders_dominant_read_through_its_helper(),
		_test_shaders_stage_texts_agree(),
		_test_shaders_names_clear_of_metal_functors(),
		_test_shaders_settle_constants_agree(),
	]


static func _test_shaders_splice_text() -> Dictionary:
	## The loader's text (plan Task 17; the exactness probe's splice; any
	## number of includes since Task 18's fix round 1): each line of a
	## stage that names a file to include, `#include "<file>"`, is replaced
	## by that file's text and Godot's #[compute] header line is blanked,
	## the rest kept line for line, so the compiler's line numbers are the
	## stage file's own: an include's text is bracketed by `#line 1 n` (it
	## is source string n, counted from its own line 1, n its place among
	## the stage's include lines from 1) and `#line N 0` with N the stage's
	## line after the include (the stage is string 0), and the header
	## leaves an empty line rather than none. (a) A stage of six lines, the
	## header on 1, #version on 2, a comment that quotes the include on 3,
	## the include on 4 and main on 5 and 6, with routines of two lines:
	## the splice is the empty line, #version, the comment as it was (a
	## mention is not an include: only a line that is the directive is
	## replaced), `#line 1 1`, the two routines, `#line 5 0`, main. (b) An
	## indented include is one too (the stage of two lines gives `#line 3
	## 0`). (c) A text with neither line comes back as it was. (d) Two
	## includes: a stage of five lines, #version, `#include "a.glslinc"` on
	## 2, its content line on 3, `#include "res://x/b.glslinc"` on 4 and
	## main on 5, with a's text `int a;` and b's `int b;` and `int c;`:
	## `#line 1 1`, a's line, `#line 3 0`, the content line, `#line 1 2`,
	## b's two lines, `#line 5 0`, main; includes_of names the two files in
	## the stage's order, as their lines name them. (e) The same stage with
	## b's text alone: the line of a is kept as it is (the loader refuses a
	## stage whose include it cannot read before it comes to that) and b
	## is still source string 2, its place in the stage. include_named
	## reads a line as Godot's stage importer does: the two directives
	## name their files, indented or not; a comment that quotes one, a
	## directive followed by a comment, one in angle brackets, one with no
	## file name and a line of code name none. include_path leaves a res://
	## path as it is and puts any other name into the stages' directory.
	## And the real includes are spliced once each into a stage that names
	## both on its lines 3 and 4: udiv64_32's and kept's definitions each
	## appear once, with one `#line 1 1`, one `#line 4 0`, one `#line 1 2`
	## and one `#line 5 0`, and no line begins a header. Break: replace the
	## directive wherever it is quoted (the comment line is spliced as
	## well), drop the header line (main moves to line 4), leave the #line
	## directives out, number every include 1 (an error in the second
	## reads as the first's line), or give the second include the first's
	## text.
	var stage := "#[compute]\n#version 450\n// the routines: #include \"liquid_math.glslinc\" is spliced by the loader\n#include \"liquid_math.glslinc\"\nvoid main() {\n}\n"
	var routines := "uint one() { return 1u; }\nuint two() { return 2u; }\n"
	var expected := "\n#version 450\n// the routines: #include \"liquid_math.glslinc\" is spliced by the loader\n#line 1 1\nuint one() { return 1u; }\nuint two() { return 2u; }\n#line 5 0\nvoid main() {\n}\n"
	var got := LiquidShaders.splice(stage, {MATH_NAME: routines})
	var indented := LiquidShaders.splice("#version 450\n    #include \"liquid_math.glslinc\"  \nvoid main() {}", {MATH_NAME: "int k;"})
	var indented_expected := "#version 450\n#line 1 1\nint k;\n#line 3 0\nvoid main() {}"
	var plain := "#version 450\nvoid main() {\n}\n"
	var two := "#version 450\n#include \"a.glslinc\"\n// include-hash a.glslinc 0\n#include \"res://x/b.glslinc\"\nvoid main() {}"
	var b_text := "int b;\nint c;\n"
	var two_got := LiquidShaders.splice(two, {"a.glslinc": "int a;\n", "res://x/b.glslinc": b_text})
	var two_expected := "#version 450\n#line 1 1\nint a;\n#line 3 0\n// include-hash a.glslinc 0\n#line 1 2\nint b;\nint c;\n#line 5 0\nvoid main() {}"
	var one_got := LiquidShaders.splice(two, {"res://x/b.glslinc": b_text})
	var one_expected := "#version 450\n#include \"a.glslinc\"\n// include-hash a.glslinc 0\n#line 1 2\nint b;\nint c;\n#line 5 0\nvoid main() {}"
	var named: PackedStringArray = [
		LiquidShaders.include_named("#include \"a.glslinc\""), LiquidShaders.include_named("  #include  \"res://x/b.glslinc\"  "),
		LiquidShaders.include_named("// #include \"a.glslinc\""), LiquidShaders.include_named("#include \"a.glslinc\" // why"),
		LiquidShaders.include_named("#include <a.glslinc>"), LiquidShaders.include_named("#include"),
		LiquidShaders.include_named("void main() {}"),
	]
	var expected_named: PackedStringArray = ["a.glslinc", "res://x/b.glslinc", "", "", "", "", ""]
	var paths: PackedStringArray = [LiquidShaders.include_path(GRID_NAME), LiquidShaders.include_path("res://x/b.glslinc")]
	var expected_paths: PackedStringArray = [GRID_PATH, "res://x/b.glslinc"]
	var both := "#[compute]\n#version 450\n#include \"liquid_math.glslinc\"\n#include \"liquid_grid.glslinc\"\nvoid main() {\n}\n"
	var real := LiquidShaders.splice(both, {MATH_NAME: FileAccess.get_file_as_string(MATH_PATH), GRID_NAME: FileAccess.get_file_as_string(GRID_PATH)})
	var counts: Array[int] = [real.count("uint udiv64_32(uint hi, uint lo, uint d) {"), real.count("bool kept(int a, int b) {"),
		real.count("#line 1 1"), real.count("#line 4 0"), real.count("#line 1 2"), real.count("#line 5 0")]
	var headers := 0
	for line in real.split("\n"):
		if line.begins_with("#["):
			headers += 1
	var ok := (got == expected and indented == indented_expected and LiquidShaders.splice(plain, {MATH_NAME: routines}) == plain
		and two_got == two_expected and one_got == one_expected
		and LiquidShaders.includes_of(two) == PackedStringArray(["a.glslinc", "res://x/b.glslinc"]) and LiquidShaders.includes_of(plain).is_empty()
		and named == expected_named and paths == expected_paths and counts == [1, 1, 1, 1, 1, 1] and headers == 0)
	var msg := "expected the splice %s, the indented include's %s, a text with neither line unchanged, the two includes' %s and, with the first's text not given, %s, the includes [a.glslinc, res://x/b.glslinc] and none of the plain text, the files named %s, the paths %s, and the real includes spliced once each ([udiv64_32's definitions, kept's, `#line 1 1`, `#line 4 0`, `#line 1 2`, `#line 5 0`] = [1, 1, 1, 1, 1, 1], no line that begins a header); got %s, %s, unchanged %s, %s, %s, includes %s and %s, named %s, paths %s, %s, %d header lines" % [
		JSON.stringify(expected), JSON.stringify(indented_expected), JSON.stringify(two_expected), JSON.stringify(one_expected),
		str(expected_named), str(expected_paths), JSON.stringify(got), JSON.stringify(indented),
		str(LiquidShaders.splice(plain, {MATH_NAME: routines}) == plain), JSON.stringify(two_got), JSON.stringify(one_got),
		str(LiquidShaders.includes_of(two)), str(LiquidShaders.includes_of(plain)), str(named), str(paths), str(counts), headers]
	return H.result("shaders_splice_text", ok, msg)


static func _test_shaders_stage_name_plain() -> Dictionary:
	## A stage is a file of src/shaders/liquids named by a plain name
	## (Task 17's fix round 1, the review's M5): load_stage appends the
	## name to that directory, and the float guard walks that directory
	## alone, so a name that is a path would load a file the guard never
	## reads ("../pflip_advect" is the legacy float solver's advection).
	## LiquidShaders.is_stage_name takes letters, digits and underscores,
	## not beginning with a digit, and nothing else: liq_p2g, liq_clear,
	## _scratch and LiqP2g are names; the empty string, a parent path, a
	## subdirectory, a backslash, a drive or scheme, a file name with its
	## extension, a blank, a hyphen, a leading digit and the two points
	## are not. load_stage refuses such a name loudly, which the windowed
	## smoke test holds (an error cannot be raised in this suite, which
	## must print none). Break: refuse a slash alone (the two points, the
	## backslash and the extension pass), or take any name.
	var names: PackedStringArray = ["liq_p2g", "liq_clear", "_scratch", "LiqP2g", "", "../pflip_advect", "sub/liq_x", "sub\\liq_x",
		"res://src/shaders/pflip_advect", "liq_p2g.glsl", "liq p2g", "liq-p2g", "2g", ".."]
	var expected: Array[bool] = [true, true, true, true, false, false, false, false, false, false, false, false, false, false]
	var got: Array[bool] = []
	for stage_name in names:
		got.append(LiquidShaders.is_stage_name(stage_name))
	var ok := got == expected and names.size() == expected.size()
	var msg := "expected the names %s to be stage names %s; got %s" % [str(names), str(expected), str(got)]
	return H.result("shaders_stage_name_plain", ok, msg)


static func _compiled(bytecode: PackedByteArray, compile_error: String) -> RDShaderSPIRV:
	## What a compile hands back, built by hand: a compute module's bytes
	## and the compiler's error text.
	var spirv := RDShaderSPIRV.new()
	spirv.bytecode_compute = bytecode
	spirv.compile_error_compute = compile_error
	return spirv


static func _module(float_types: int) -> PackedByteArray:
	## A SPIR-V module by hand: the header's five words (the magic number,
	## version 1.0, generator 0, bound 10, schema 0), an OpTypeInt (4 << 16
	## | 21 with its id, width 32 and signedness 1) and `float_types`
	## OpTypeFloat instructions (3 << 16 | 22 with an id and the width 32).
	var words := PackedInt32Array([LiquidShaders.SPIRV_MAGIC, 0x00010000, 0, 10, 0, (4 << 16) | 21, 1, 32, 1])
	for n in range(float_types):
		words.append_array(PackedInt32Array([(3 << 16) | LiquidShaders.SPIRV_OP_TYPE_FLOAT, 2 + n, 32]))
	return words.to_byte_array()


static func _test_shaders_compile_fault() -> Dictionary:
	## What compile_stage makes a shader of (Task 17's fix round 1, the
	## review's M2): a compiled compute module and nothing else.
	## LiquidShaders.compile_fault reads the compile's result: a module and
	## no error is no fault, ""; an error is the fault, the compiler's text
	## after "does not compile:", whether or not bytes came with it; and
	## neither an error nor a module is a fault too, "compiled to no compute
	## module: its source text is empty". The last is the case the device
	## does not report: it compiles nothing from an empty source text, says
	## nothing and makes a valid shader with no stage of the result
	## (measured windowed, where the smoke test holds that compile_stage
	## gives no shader for such a text and says so). And the module must
	## be integer (design P8; plan Task 18): the loader refuses what the
	## static guard refuses, by the guard's own scan
	## (LiquidShaders.spirv_float_types), so that a stage compiled at run
	## time from any text cannot run float arithmetic. Modules by hand
	## (_module: the header's five words, an OpTypeInt and as many
	## OpTypeFloat as asked): none is no fault; one reads "declares 1 float
	## type(s) (OpTypeFloat) in its SPIR-V: a stage of the solver is
	## integer GLSL", two "declares 2"; four bytes that are no module read
	## "compiled to bytes that are no SPIR-V module" (a float type cannot
	## be ruled out of what cannot be walked); and an error comes first
	## whatever the bytes hold. The two texts with no
	## source in them, the empty text and a header line alone, splice to
	## the empty text; a header line with its line break splices to that
	## break, which the compiler is given and rejects. The compiler's text
	## here is a made-up one without the word the compiler leads its lines
	## with: this test's message quotes it, and a passing line of the
	## suite's log must not hold that word, so that a search of the log for
	## it finds errors alone (Task 17's fix round 2, N6). Break: test the
	## error alone (an empty text is a shader), test the bytes first (a
	## module with an error passes), leave the compiler's text out, or
	## leave the float scan out of the loader (a float module is a shader).
	var module := _module(0)
	var compiler := "Failed parse:\n0:9: 'y' : undeclared identifier \n"
	var got: PackedStringArray = [
		LiquidShaders.compile_fault(_compiled(module, "")),
		LiquidShaders.compile_fault(_compiled(PackedByteArray(), compiler)),
		LiquidShaders.compile_fault(_compiled(module, compiler)),
		LiquidShaders.compile_fault(_compiled(PackedByteArray(), "")),
		LiquidShaders.compile_fault(_compiled(_module(1), "")),
		LiquidShaders.compile_fault(_compiled(_module(2), "")),
		LiquidShaders.compile_fault(_compiled(PackedByteArray([3, 2, 35, 7]), "")),
		LiquidShaders.compile_fault(_compiled(_module(1), compiler)),
	]
	var expected: PackedStringArray = ["", "does not compile:\n" + compiler, "does not compile:\n" + compiler,
		"compiled to no compute module: its source text is empty",
		"declares 1 float type(s) (OpTypeFloat) in its SPIR-V: a stage of the solver is integer GLSL",
		"declares 2 float type(s) (OpTypeFloat) in its SPIR-V: a stage of the solver is integer GLSL",
		"compiled to bytes that are no SPIR-V module", "does not compile:\n" + compiler]
	var none := {}
	var spliced: PackedStringArray = [LiquidShaders.splice("", none), LiquidShaders.splice("#[compute]", none),
		LiquidShaders.splice("#[compute]\n", none)]
	var expected_spliced: PackedStringArray = ["", "", "\n"]
	var ok := got == expected and spliced == expected_spliced
	var msg := "expected the faults %s of an integer module, an error, a module with an error, neither, a module with one float type, with two, four bytes that are no module and a float module with an error, and the texts `` and `#[compute]` spliced to the empty text and the header line with its break to the break, %s; got %s and %s" % [
		JSON.stringify(expected), JSON.stringify(expected_spliced), JSON.stringify(got), JSON.stringify(spliced)]
	return H.result("shaders_compile_fault", ok, msg)


static func _test_shaders_nested_include_refused() -> Dictionary:
	## The loader refuses a stage whose include holds an #include of its
	## own (Task 19's fix round 1, the review's M7). LiquidShaders.splice
	## replaces a stage's own include lines; a line inside an include's
	## text would reach the compiler as it is, and until this round the
	## compiler's error was the loader's only refusal (the static guard
	## refuses such an include by name, on the files of the directory).
	## LiquidShaders.nested_fault reads the texts compile_stage is about to
	## splice, name -> text in the stage's order: none, or includes that
	## hold no directive, have no fault; an include m.glslinc whose second
	## line is `#include "n.glslinc"` reads "includes m.glslinc, which
	## includes n.glslinc: an include holds no #include of its own", the
	## guard's words; of two includes the one that includes is named, the
	## first in the stage's order when both do; one that names two files
	## lists both; a comment that quotes the directive is no include; and
	## the two real includes of the solver hold none. compile_stage asks
	## it before it compiles (the code of compile_stage holds one line that
	## calls nested_fault, read with the static guards' scanner; the smoke
	## test holds the refusal on a device, with the fixture
	## nested_include.glslinc). Break: read the stage's own lines again (a
	## nested line is never seen), name the stage's last include, or drop
	## the call from compile_stage.
	var nested := "int twice(int x) {\n    return 2 * x;\n}\n#include \"n.glslinc\"\n"
	var plain := "int once(int x) {\n    return x;\n}\n"
	var quoted := "// see #include \"n.glslinc\"\nint once(int x) {\n    return x;\n}\n"
	var two := "#include \"n.glslinc\"\n    #include \"res://x/o.glslinc\"\n"
	var refusal := "includes %s, which includes %s: an include holds no #include of its own"
	var got: PackedStringArray = [
		LiquidShaders.nested_fault({}),
		LiquidShaders.nested_fault({"a.glslinc": plain, "b.glslinc": quoted}),
		LiquidShaders.nested_fault({"m.glslinc": nested}),
		LiquidShaders.nested_fault({"a.glslinc": plain, "m.glslinc": nested}),
		LiquidShaders.nested_fault({"m.glslinc": nested, "t.glslinc": two}),
		LiquidShaders.nested_fault({"t.glslinc": two, "m.glslinc": nested}),
		LiquidShaders.nested_fault({MATH_NAME: FileAccess.get_file_as_string(MATH_PATH), GRID_NAME: FileAccess.get_file_as_string(GRID_PATH)}),
		LiquidShaders.nested_fault({"f.glslinc": FileAccess.get_file_as_string("res://tests/unit/shader_fixtures/nested_include.glslinc")}),
	]
	var expected: PackedStringArray = [
		"", "", refusal % ["m.glslinc", "n.glslinc"], refusal % ["m.glslinc", "n.glslinc"], refusal % ["m.glslinc", "n.glslinc"],
		refusal % ["t.glslinc", "n.glslinc, res://x/o.glslinc"], "", refusal % ["f.glslinc", "liquid_math.glslinc"],
	]
	var text := FileAccess.get_file_as_string("res://src/liquids/liquid_shaders.gd")
	var body := text.substr(text.find("\nstatic func compile_stage("))
	body = body.substr(0, body.find("\nstatic func ", 1))
	var calls := TestStaticGuards.findings(body, PackedStringArray(["\\bnested_fault\\("]), "compile_stage").size()
	var ok := got == expected and calls == 1
	var msg := "expected the faults %s of no include, two plain ones, a nested one, a plain and a nested one, a nested one before one that names two files, those two in the other order, the solver's two includes and the fixture nested_include.glslinc, and one line of compile_stage that calls nested_fault; got %s, %d calling line(s)" % [
		JSON.stringify(expected), JSON.stringify(got), calls]
	return H.result("shaders_nested_include_refused", ok, msg)


static func _stage_files_on_disk() -> PackedStringArray:
	## The names, without the extension, of the stage files (.glsl) of the
	## solver's shader directory, sorted.
	var names := PackedStringArray()
	var dir := DirAccess.open(SHADER_DIR)
	if dir == null:
		return names
	for file_name in dir.get_files():
		if file_name.ends_with(LiquidShaders.STAGE_EXTENSION):
			names.append(file_name.trim_suffix(LiquidShaders.STAGE_EXTENSION))
	names.sort()
	return names


static func _test_shaders_bindings_of() -> Dictionary:
	## What a stage binds is read from its own text (plan Task 18): the
	## solver builds a stage's uniform set from LiquidShaders.bindings_of,
	## so the stage's declarations are the one list of its buffers. A
	## buffer is declared on one line of one of two shapes: an array,
	## `layout(set = 0, binding = N, std430) restrict [readonly ]buffer
	## Name { int array_name[]; };`, bound under the array's name, and the
	## scalars' block, whose first line is `layout(set = 0, binding = N,
	## std430) restrict [readonly ]buffer Scalars {`, bound under
	## "scalars". A text with the scalars at binding 0, cell_start at 2 and,
	## indented and read-only, the particles at 1, its push block, its
	## local size and a declaration inside a comment: the names by binding
	## are scalars, particles, cell_start and there is no fault. The
	## faults, one text each: a declaration without std430 (its line, 2, is
	## named and quoted), a uint array, two arrays in one block and set 1
	## (none is one of the two shapes); binding 1 declared twice; cell_start
	## bound twice; bindings 0 and 2 with 1 missing; no buffer at all; each
	## gives no names. And the real stages: every file of the plan's
	## STAGE_FILES reads without a fault, binds only arrays the solver has
	## a buffer for (the names of buffer_rows and the solver's name for
	## the scalars' buffer, LiquidGpuFrame.SCALARS_BUFFER, which is the
	## loader's SCALARS_NAME by one definition: Task 18's fix round 1), and
	## those files are exactly the .glsl files of src/shaders/liquids, so
	## the solver compiles every stage there is and the guards walk every
	## stage the solver compiles. The frame's buffers that are no state
	## (LiquidGpuFrame.non_state_rows: the viscosity's two copies, plan
	## Task 19, and the substep driver's words, plan Task 20) are buffers
	## a stage may bind too. And the second uniform set of a file
	## that has one
	## (LiquidDispatchPlan.EXCHANGED; plan Task 19): exchanged_names gives
	## the buffers it binds, the stage's own names with the two exchanged
	## arrays standing for each other; of [scalars, p, type, p_next] with p
	## and p_next exchanged, [scalars, p_next, type, p]; nothing when one
	## of the two is not declared or the two are one name; and every file
	## of EXCHANGED declares both of its arrays, so setup can make its
	## second set. Break: read a declaration inside a
	## comment, take the block's name for the array's, accept any line
	## that names a binding (a float buffer is bound), or let two
	## bindings share a number.
	var head := "#[compute]\n#version 450\nlayout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;\nlayout(push_constant, std430) uniform Constants {\n    int width;\n} k;\n"
	var scalars := "layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {\n    int live; int flag;\n} sc;\n"
	var cells := "layout(set = 0, binding = 2, std430) restrict buffer CellStart { int cell_start[]; };\n"
	var particles := "    layout(set = 0, binding = 1, std430) restrict readonly buffer Particles { int particles[]; };  \n"
	var body := "void main() {}\n"
	var good := head + scalars + "// layout(set = 0, binding = 9, std430) restrict buffer Old { int old[]; };\n" + cells + particles + body
	var shape := "declares a buffer on its line %d in neither of the shapes the loader reads: `%s`"
	var texts: Array[String] = [
		good,
		"#version 450\nlayout(set = 0, binding = 0) buffer P { int particles[]; };\n",
		"layout(set = 0, binding = 0, std430) restrict buffer P { uint particles[]; };\n",
		"layout(set = 0, binding = 0, std430) restrict buffer P { int a[]; int b[]; };\n",
		"layout(set = 1, binding = 0, std430) restrict buffer P { int particles[]; };\n",
		head + scalars + cells.replace("binding = 2", "binding = 1") + particles + body,
		head + scalars + cells + cells.replace("binding = 2", "binding = 1") + body,
		head + scalars + cells + body,
		head + body,
	]
	var expected_faults: Array[String] = [
		"",
		shape % [2, "layout(set = 0, binding = 0) buffer P { int particles[]; };"],
		shape % [1, "layout(set = 0, binding = 0, std430) restrict buffer P { uint particles[]; };"],
		shape % [1, "layout(set = 0, binding = 0, std430) restrict buffer P { int a[]; int b[]; };"],
		shape % [1, "layout(set = 1, binding = 0, std430) restrict buffer P { int particles[]; };"],
		"declares binding 1 twice (line 11)",
		"binds `cell_start` twice (line 11)",
		"declares 2 buffers whose bindings are not 0 to 1: binding 1 is missing",
		"declares no buffer",
	]
	var faults: Array[String] = []
	var named: Array[int] = []
	for text in texts:
		faults.append(LiquidShaders.binding_fault(text))
		named.append(LiquidShaders.bindings_of(text).size())
	var good_names := LiquidShaders.bindings_of(good)
	var buffers := {LiquidGpuFrame.SCALARS_BUFFER: true}
	for row in LiquidGpuFrame.buffer_rows(3, 2, 2, LiquidGpuFrame.capacity_of(3, 2)):
		buffers[row[0]] = true
	for row in LiquidGpuFrame.non_state_rows(3, 2):
		buffers[row[0]] = true
	var declared := PackedStringArray(["scalars", "p", "type", "p_next"])
	var exchanged: Array[PackedStringArray] = [LiquidGpuFrame.exchanged_names(declared, "p", "p_next"),
		LiquidGpuFrame.exchanged_names(declared, "p", "div"), LiquidGpuFrame.exchanged_names(declared, "u", "p"),
		LiquidGpuFrame.exchanged_names(declared, "p", "p")]
	var expected_exchanged: Array[PackedStringArray] = [PackedStringArray(["scalars", "p_next", "type", "p"]), PackedStringArray(),
		PackedStringArray(), PackedStringArray()]
	var wrong := PackedStringArray()
	var bound := 0
	for file_name in LiquidDispatchPlan.STAGE_FILES:
		var text := FileAccess.get_file_as_string(SHADER_DIR + file_name + LiquidShaders.STAGE_EXTENSION)
		var fault := LiquidShaders.binding_fault(text)
		if text.is_empty() or fault != "":
			wrong.append("%s: %s" % [file_name, "cannot be read" if text.is_empty() else fault])
		for array_name in LiquidShaders.bindings_of(text):
			bound += 1
			if not buffers.has(array_name):
				wrong.append("%s binds `%s`, which is no buffer of the solver" % [file_name, array_name])
		if LiquidDispatchPlan.EXCHANGED.has(file_name):
			var pair: Array = LiquidDispatchPlan.EXCHANGED[file_name]
			if LiquidGpuFrame.exchanged_names(LiquidShaders.bindings_of(text), pair[0], pair[1]).is_empty():
				wrong.append("%s does not declare both `%s` and `%s`, which its second uniform set exchanges" % [file_name, pair[0], pair[1]])
	for file_name: String in LiquidDispatchPlan.EXCHANGED:
		if not LiquidDispatchPlan.STAGE_FILES.has(file_name):
			wrong.append("%s has an exchanged set and is no stage file" % file_name)
	var listed := PackedStringArray(LiquidDispatchPlan.STAGE_FILES)
	listed.sort()
	var ok := (faults == expected_faults and named == [3, 0, 0, 0, 0, 0, 0, 0, 0] and good_names == PackedStringArray(["scalars", "particles", "cell_start"])
		and wrong.is_empty() and bound > 0 and listed == _stage_files_on_disk() and listed.size() > 0 and exchanged == expected_exchanged)
	var msg := "expected the names [scalars, particles, cell_start] of the text that declares them at bindings 0, 1 and 2, the faults %s of the nine texts with 3 names for the first and none for the others, every stage file of the solver read without a fault and binding only the solver's buffers, every file with an exchanged set declaring both of its arrays, the exchanged names %s of [scalars, p, type, p_next] for (p, p_next), (p, div), (u, p) and (p, p), and the solver's stage files to be the .glsl files of %s; got %s, faults %s, names %s, wrong %s, %d buffers bound by the stages, exchanged %s, the solver's files %s and the directory's %s" % [
		JSON.stringify(expected_faults), str(expected_exchanged), SHADER_DIR, str(good_names), JSON.stringify(faults), str(named), str(wrong),
		bound, str(exchanged), str(listed), str(_stage_files_on_disk())]
	return H.result("shaders_bindings_of", ok, msg)


static func _test_shaders_every_submit_binds_the_driver_or_the_scalars() -> Dictionary:
	## The ground of the first two reads of the frame's proof (ruling R154
	## (2) of 2026-11-15; LiquidGpuFrame._prove): before a write behind a
	## wait in doubt the frame reads the seal of the driver's buffer and of
	## the scalars', each behind a stamp, and a read that brings its word
	## shows that the device ran everything submitted that uses that
	## buffer. That says something of every submit only if every submit of
	## the solver's holds a stage that binds one of the two. Held on the
	## stages' own declarations (LiquidShaders.bindings_of) and the plan's
	## rows: the dispatches of each name a stage or a call is recorded by
	## (the substep's nineteen names, the wall's stage standing twice
	## among its twenty, the settle stage among them since the settling
	## plan's Task 20, the cell lists' two parts, the driver's three and
	## the apply's four, 28 names; a call of substeps and an apply are
	## made of them), the readback's eight as one submit, the pressure
	## solve at one sweep and the stamp's own row, 31 lists: each holds a
	## file that binds `driver` or `scalars`. By hand, from the files: every stage
	## file binds the driver's buffer (idle(), sleeps() and halted() read
	## it) but three of the readback's, liq_merge_scatter, which binds the
	## scalars, and liq_merge_compact and liq_velocity_field, which bind
	## neither and are never submitted without the readback's other two.
	## Break: submit a stage that binds neither alone (a write staged in
	## its frame would be proved by reads that say nothing of it).
	var lists := {}
	var names := PackedStringArray(LiquidDispatchPlan.SUBSTEP_STAGES)
	names.append_array(PackedStringArray(["liq_cell_scatter", "liq_cell_sort", LiquidDispatchPlan.SPIGOT, LiquidDispatchPlan.OPEN,
		LiquidDispatchPlan.TURN, LiquidDispatchPlan.APPLY, LiquidDispatchPlan.COMPACT, LiquidDispatchPlan.SPAWN, LiquidDispatchPlan.MERGE_SPLIT]))
	for stage_name in names:
		lists[stage_name] = LiquidDispatchPlan.dispatches_of(stage_name)
	lists["the readback"] = LiquidDispatchPlan.readback_rows()
	lists["the pressure solve"] = LiquidDispatchPlan.jacobi_rows(1)
	lists["the stamp"] = [LiquidDispatchPlan.seal_row()]
	var neither := PackedStringArray()
	var binds := {}
	for file_name in LiquidDispatchPlan.STAGE_FILES:
		var bound := LiquidShaders.bindings_of(FileAccess.get_file_as_string(SHADER_DIR + file_name + LiquidShaders.STAGE_EXTENSION))
		binds[file_name] = bound.has(LiquidGpuFrame.DRIVER) or bound.has(LiquidGpuFrame.SCALARS_BUFFER)
		if not binds[file_name]:
			neither.append(file_name)
	neither.sort()
	var wrong := PackedStringArray()
	for list_name: String in lists:
		var rows: Array = lists[list_name]
		var held := false
		for row: Array in rows:
			held = held or bool(binds.get(row[0], false))
		if rows.is_empty() or not held:
			wrong.append(list_name)
	var ok := wrong.is_empty() and neither == PackedStringArray(["liq_merge_compact", "liq_velocity_field"]) and lists.size() == 31
	var msg := "expected each of the 31 lists of dispatches the solver submits (28 names, the readback, the pressure solve, the stamp) to hold a stage that binds `driver` or `scalars`, and the stage files that bind neither to be [liq_merge_compact, liq_velocity_field]; got %d lists, without one %s, binding neither %s" % [
		lists.size(), str(wrong), str(neither)]
	return H.result("shaders_every_submit_binds_the_driver_or_the_scalars", ok, msg)


static func _block_names(text: String, opening: String, closing: String) -> PackedStringArray:
	## The `int name;` members between the line that begins with `opening`
	## (blanks aside) and the line that begins with `closing`, in order;
	## empty when the text has no such block.
	var names := PackedStringArray()
	var member := RegEx.create_from_string("\\bint (\\w+);")
	var inside := false
	for line in text.split("\n"):
		var stripped := line.strip_edges()
		if not inside:
			inside = stripped.begins_with(opening)
			continue
		if stripped.begins_with(closing):
			return names
		for found in member.search_all(stripped):
			names.append(found.get_string(1))
	return PackedStringArray()


static func _constant_faults(text: String, known: Dictionary) -> PackedStringArray:
	## The constants of a GLSL text that are not the solver's: a line that
	## begins `const ` and is not written `const int NAME = <integer>;`, a
	## NAME that is no constant of `known`, a value that is not that
	## constant's.
	var faults := PackedStringArray()
	var literal := RegEx.create_from_string("^const int (\\w+) = (-?\\d+);$")
	for line in text.split("\n"):
		var stripped := line.strip_edges()
		if not stripped.begins_with("const "):
			continue
		var found := literal.search(stripped)
		if found == null:
			faults.append("`%s` is not `const int NAME = <integer>;`" % stripped)
		elif not known.has(found.get_string(1)):
			faults.append("%s is no constant of the solver" % found.get_string(1))
		elif int(known[found.get_string(1)]) != int(found.get_string(2)):
			faults.append("%s is %s, the solver's is %d" % [found.get_string(1), found.get_string(2), int(known[found.get_string(1)])])
	return faults


static func _grid_text_faults(text: String, known: Dictionary) -> PackedStringArray:
	## What the grid's include (liquid_grid.glslinc) holds that is not the
	## solver's: a push block whose members are not PUSH_FIELDS in order,
	## and a constant that is not the solver's (_constant_faults).
	var faults := PackedStringArray()
	if _block_names(text, "layout(push_constant, std430) uniform Constants {", "} k;") != LiquidGpuFrame.PUSH_FIELDS:
		faults.append("the push block's members are not the solver's")
	faults.append_array(_constant_faults(text, known))
	return faults


static func _stage_text_faults(text: String, known: Dictionary, local_size: String, parts: int) -> PackedStringArray:
	## What a stage's text holds that is not the solver's (the checks of
	## shaders_stage_texts_agree on one stage): a push block of its own
	## (the block is the grid include's, declared once); no line that
	## includes the grid's include, or one above the shared routines' (the
	## include calls mul_shr); a scalars' block, when there is one, whose
	## members are not the scalars' buffer's words in order; a constant
	## that is not the solver's (_constant_faults); a local size that is
	## not `local_size`; and a file of more than one part that never reads
	## k.part, or one of a single part that does.
	var faults := PackedStringArray()
	if text.contains("layout(push_constant"):
		faults.append("it declares a push block of its own")
	var includes := LiquidShaders.includes_of(text)
	if not includes.has(GRID_NAME):
		faults.append("it does not include %s" % GRID_NAME)
	elif includes.find(MATH_NAME) < 0 or includes.find(MATH_NAME) > includes.find(GRID_NAME):
		faults.append("it does not include %s above %s" % [MATH_NAME, GRID_NAME])
	var scalars := PackedStringArray(LiquidGpuFrame.SCALARS)
	for key in LiquidGpuFrame.SPIGOT_KEYS:
		scalars.append("spigot_" + key)
	scalars.append("listed")
	var declared := false
	for line in text.split("\n"):
		declared = declared or line.contains("buffer Scalars {")
	if declared and _block_names(text, "layout(set = 0, binding", "} sc;") != scalars:
		faults.append("the scalars' block's members are not the scalars' buffer's words")
	faults.append_array(_constant_faults(text, known))
	var size_line := RegEx.create_from_string("^layout\\(local_size_x = (\\d+), local_size_y = (\\d+), local_size_z = 1\\) in;$")
	var sizes := PackedStringArray()
	for line in text.split("\n"):
		var size_found := size_line.search(line.strip_edges())
		if size_found != null:
			sizes.append("%s, %s" % [size_found.get_string(1), size_found.get_string(2)])
	if sizes != PackedStringArray([local_size]):
		faults.append("the local size is %s, its dispatches cover %s" % [str(sizes), local_size])
	if text.contains("k.part") != (parts > 1):
		faults.append("it has %d part(s) and %s k.part" % [parts, "reads" if text.contains("k.part") else "does not read"])
	return faults


static func _code_index_after(lines: PackedStringArray, at: int) -> int:
	## The index of the first line after line `at` that holds code: a blank
	## line and a line that is a comment are passed over; -1 when there is
	## none.
	for k in range(at + 1, lines.size()):
		var stripped := lines[k].strip_edges()
		if not stripped.is_empty() and not stripped.begins_with("//"):
			return k
	return -1


static func _code_after(lines: PackedStringArray, at: int) -> String:
	## The first line after line `at` that holds code, blanks stripped: a
	## blank line and a line that is a comment are passed over; "" when
	## there is none.
	var k := _code_index_after(lines, at)
	return "" if k < 0 else lines[k].strip_edges()


static func _early_out_fault(text: String, is_turn: bool) -> String:
	## "" when a stage's text asks the substep driver first (plan Task 20;
	## design 6.4): it holds the test `if (idle()) {` once, and that test
	## is the first statement of main, the first line of code after the
	## line that opens it (Task 20's fix round 1, the tests review's M4: a
	## stage that stores a word before it asks has not asked first), and
	## its block is the return and nothing else, `return;` and then the
	## closing brace (Task 20's fix round 2, the re-review's M3: a test
	## whose block is empty asks and goes on); for the turn's file, the
	## driver's own step, no such test and a read of sleeps(). Else what
	## is wrong, worded to follow the file's name.
	if is_turn:
		if text.count("if (idle()) {") != 0:
			return "the turn holds a test `if (idle()) {`: it is the driver's own step and reads the fault and sleeps() itself"
		return "" if text.contains("sleeps()") else "the turn does not read sleeps()"
	return _asks_first_fault(text, "if (idle()) {", "the substep driver")


static func _halt_fault(text: String) -> String:
	## "" when an apply stage's text asks the fault first (plan Task 21b;
	## ruling R120 (4): an apply runs whole or not at all, so every stage
	## of it returns at once while a fault halts the solver): it holds
	## the test `if (halted()) {` once, as the first statement of main,
	## with the return alone in its block. Else what is wrong, worded to
	## follow the file's name.
	return _asks_first_fault(text, "if (halted()) {", "the fault")


static func _asks_first_fault(text: String, test: String, asked: String) -> String:
	## "" when a stage's text holds the line `test` once, as the first
	## statement of main, the first line of code after the line that opens
	## it, with `return;` and the closing brace as its block and nothing
	## else; else what is wrong, `asked` being what the test asks (the
	## shape _early_out_fault and _halt_fault share, each with its own
	## test).
	var tests := text.count(test)
	if tests != 1:
		return "its main does not ask %s first: it holds %d tests `%s`, not one" % [asked, tests, test]
	var lines := text.split("\n")
	var main_at := lines.find("void main() {")
	if main_at < 0 or text.find(test) < text.find("\nvoid main() {"):
		return "its test `%s` stands outside main" % test
	if _code_after(lines, main_at) != test:
		return "its test `%s` is not the first statement of main: `%s` stands before it" % [test, _code_after(lines, main_at)]
	var test_at := _code_index_after(lines, main_at)
	var return_at := _code_index_after(lines, test_at)
	if _code_after(lines, test_at) != "return;" or _code_after(lines, return_at) != "}":
		return "its test `%s` does not return at once: its block holds `%s` and then `%s`, not `return;` and the closing brace" % [
			test, _code_after(lines, test_at), _code_after(lines, return_at) if return_at >= 0 else ""]
	return ""


static func _boundary_fault(text: String, include_name: String) -> String:
	## "" when a boundary stage's text asks the substep driver nothing
	## (plan Tasks 21a and 21b; design 3 steps 1 and 4: the boundary runs
	## whatever the verdict): no line of code calls idle() or sleeps(). It
	## includes its own include, `include_name`, below the grid's: the
	## readback buffer's for a stage of the readback, the apply's for a
	## stage of the apply. Else what is wrong, worded to follow the file's
	## name.
	for line in TestStaticGuards.glsl_code_lines(text):
		if line.contains("idle()") or line.contains("sleeps()"):
			return "a boundary stage asks the substep driver: `%s`" % line.strip_edges()
	var includes := LiquidShaders.includes_of(text)
	if includes.find(include_name) < 0 or includes.find(include_name) < includes.find(GRID_NAME):
		return "it does not include %s below %s" % [include_name, GRID_NAME]
	return ""


static func _stamp_fault(text: String) -> String:
	## "" when the stamp's text (liq_seal; ruling R154 (1) of 2026-11-15:
	## the word of a plain read is stored by a dispatch, not written by the
	## CPU) is the one store it must be. It asks nothing: no line of code
	## calls idle(), sleeps() or halted(), since a read is stamped whatever
	## the driver holds, a fault too. And its main is one statement, the
	## store of the push block's word for a read at the place the block
	## carries, `driver[k.live] = k.substep;`, so that nothing is read from
	## the buffer and no value read before a store can be used behind it
	## (ruling R131: the Vulkan path's rule holds by there being one store
	## and no read). Else what is wrong, worded to follow the file's name.
	for line in TestStaticGuards.glsl_code_lines(text):
		if line.contains("idle()") or line.contains("sleeps()") or line.contains("halted()"):
			return "the stamp asks the driver: `%s`" % line.strip_edges()
	var lines := text.split("\n")
	var main_at := lines.find("void main() {")
	if main_at < 0:
		return "the stamp has no main"
	var store_at := _code_index_after(lines, main_at)
	if _code_after(lines, main_at) != "driver[k.live] = k.substep;" or _code_after(lines, store_at) != "}":
		return "the stamp's main is not the one store `driver[k.live] = k.substep;`: it holds `%s` and then `%s`" % [
			_code_after(lines, main_at), _code_after(lines, store_at) if store_at >= 0 else ""]
	return ""


static func _serial_part_fault(text: String, part: int) -> String:
	## "" when the part `part` of a stage's text, a serial walk dispatched
	## over one group of a file whose other parts are parallel, opens with
	## the test that lets the group's first invocation alone walk (ruling
	## R113 of 2026-11-11; Task 20's fix round 1, the tests review's I2):
	## the line that opens the part, `if (k.part == N) {` or `} else if
	## (k.part == N) {`, is followed, as its first line of code, by `if
	## (gl_GlobalInvocationID.x == 0u) {`, and that test's block is the
	## whole of the part: the first line of code after the test that
	## stands at the test's own indentation or left of it is a brace alone
	## at that indentation, the line that closes the test's block, and the
	## next line of code closes the part's branch (Task 20's fix round 2,
	## the re-review's M2: with the test kept, its block closed empty and
	## the walk moved after it, every invocation of the group walks; the
	## closing minors' C1: an `else` on the test, `} else {`, is no brace
	## alone, so a walk or a store moved into it, which every invocation
	## but the first would run, fails here). Else what is wrong, worded to
	## follow the file's name. A file all of whose dispatches cover one
	## group has no such line to hold: its local size is 1.
	var lines := text.split("\n")
	var opens := PackedStringArray(["if (k.part == %d) {" % part, "} else if (k.part == %d) {" % part])
	for k in range(lines.size()):
		if opens.has(lines[k].strip_edges()):
			var test_at := _code_index_after(lines, k)
			var first := _code_after(lines, k)
			if first != "if (gl_GlobalInvocationID.x == 0u) {":
				return "its part %d is a serial walk over one group and does not open with `if (gl_GlobalInvocationID.x == 0u) {`: `%s` stands there" % [part, first]
			var indent := lines[test_at].substr(0, lines[test_at].length() - lines[test_at].strip_edges(true, false).length())
			var close_at := -1
			for j in range(test_at + 1, lines.size()):
				var stripped := lines[j].strip_edges()
				if stripped.is_empty() or stripped.begins_with("//"):
					continue
				if lines[j].length() - lines[j].strip_edges(true, false).length() <= indent.length():
					close_at = j
					break
			var closing := lines[close_at].strip_edges() if close_at >= 0 else ""
			if closing != "}" or not lines[close_at].begins_with(indent + "}"):
				return "its part %d's first-invocation test is not closed by a brace alone at its own indentation: `%s` stands there" % [part, closing]
			var after := _code_after(lines, close_at)
			if not after.begins_with("}"):
				return "its part %d holds code after the block of its first-invocation test: `%s` stands there" % [part, after]
			return ""
	return "its part %d is a serial walk over one group and has no branch `k.part == %d` to open with the first-invocation test" % [part, part]


static func _dominant_read_faults(text: String) -> PackedStringArray:
	## The lines of a GLSL text that read the cell's dominant substance
	## past its helper (Task 20's fix round 1, the source review's M2): a
	## line of code that holds `dominant[` and is none of the buffer's
	## declaration, a store of the word (`dominant[c] = ...;`, stage 3's)
	## and the helper's own line, `return clamp(dominant[c], 0, k.sub_cap -
	## 1);`. Every other read goes through dominant_of, which holds the
	## word to the table's ids.
	var faults := PackedStringArray()
	var store := RegEx.create_from_string("^dominant\\[\\w+\\] = [^=]")
	for line in TestStaticGuards.glsl_code_lines(text):
		var stripped := line.strip_edges()
		if not stripped.contains("dominant["):
			continue
		if stripped.contains("{ int dominant[]; };") or stripped == "return clamp(dominant[c], 0, k.sub_cap - 1);" or store.search(stripped) != null:
			continue
		faults.append("`%s` reads dominant past dominant_of" % stripped)
	return faults


static func _test_shaders_dominant_read_through_its_helper() -> Dictionary:
	## The cell's dominant substance is held where it is read (Task 20's
	## fix round 1, the source review's M2): `dominant` is scratch a
	## substep's stage 3 writes before any reader, but a stage run alone on
	## an uploaded state finds whatever the upload held there, and the word
	## indexes the substance table. So every read goes through the grid
	## include's dominant_of, which clamps the word to the table's ids, 0
	## to sub_cap - 1, as the sort holds its starts and flag_word() the
	## flag. Held on the texts (_dominant_read_faults over the lines of
	## code): the grid's include and every stage file hold `dominant[` only
	## in the buffer's declaration, in stage 3's store and in the helper's
	## own line; the include does define the helper with that line; and two
	## stage files or more call it (liq_p2g for the mass stage and liq_g2p
	## for stages 13 and 13b; stage 14 reaches it through the include's
	## carried_below) and the include four times or more (its predicates).
	## The checker proves itself on a declaration, a store and the helper's
	## line (no fault) and on a table read, a comparison and a plain copy
	## of the word (a fault each). What the device then reads on a state
	## whose `dominant` holds full-word draws is the stage parity's clause
	## 11, windowed. Break: index the substance table by dominant[c] in a
	## stage, or drop the clamp from the helper.
	var right := ("layout(set = 0, binding = 5, std430) restrict readonly buffer Dominant { int dominant[]; };\n"
		+ "void store(int c, int best) {\n    dominant[c] = best;\n}\nint dominant_of(int c) {\n    return clamp(dominant[c], 0, k.sub_cap - 1);\n}\n"
		+ "// substance_density[dominant[c]] in a comment is no read\n")
	var wrong_lines: Array[String] = [
		"    return substance_density[dominant[below]] >= rho;\n",
		"    return particles[at] == dominant[c];\n",
		"    int sub = dominant[c];\n",
	]
	var proven: Array[int] = [_dominant_read_faults(right).size()]
	for line in wrong_lines:
		proven.append(_dominant_read_faults(right + line).size())
	var wrong := PackedStringArray()
	var grid_text := FileAccess.get_file_as_string(GRID_PATH)
	for fault in _dominant_read_faults(grid_text):
		wrong.append("%s: %s" % [GRID_NAME, fault])
	var callers := 0
	for file_name in LiquidDispatchPlan.STAGE_FILES:
		var text := FileAccess.get_file_as_string(SHADER_DIR + file_name + LiquidShaders.STAGE_EXTENSION)
		for fault in _dominant_read_faults(text):
			wrong.append("%s: %s" % [file_name, fault])
		if text.contains("dominant_of("):
			callers += 1
	var helper := grid_text.contains("int dominant_of(int c) {\n    return clamp(dominant[c], 0, k.sub_cap - 1);\n}")
	var include_calls := grid_text.count("dominant_of(") - 1
	var ok := proven == [0, 1, 1, 1] and wrong.is_empty() and helper and callers >= 2 and include_calls >= 4
	var msg := "expected the checker to find [0, 1, 1, 1] reads past the helper in a right text and in that text with a table read, a comparison and a copy of the word, no such read in the grid's include or a stage file, the helper defined with its clamp, and it called by two stage files or more and four times or more in the include; got %s, wrong %s, helper %s, %d stage files and %d calls in the include" % [
		str(proven), str(wrong), str(helper), callers, include_calls]
	return H.result("shaders_dominant_read_through_its_helper", ok, msg)


static func _test_shaders_stage_texts_agree() -> Dictionary:
	## Every stage reads the solver's words as the solver has them (plan
	## Task 18 and its fix round 1). What the stages share is declared
	## once, in the grid's include (liquid_grid.glslinc), and this test
	## holds every such line to the one place the solver keeps it: the
	## include's push block has LiquidGpuFrame.PUSH_FIELDS as its members,
	## in order (32, the words of push_words); every constant, there, in
	## the shared routines or in a stage, is written `const int NAME =
	## <integer>;` and NAME is a constant of FixedMath, LiquidConstants,
	## LiqP2g, LiquidMath (the two shifts of the ambient energy),
	## LiquidState (the motion words' mask) or LiquidSubstepDriver (the
	## words of the driver's buffer and the fault's bits; plan Task 20)
	## with that value, so that an offset or a scale cannot differ between
	## the twin and a stage. And every stage file: it declares no push
	## block of its own and includes the grid's include below the shared
	## routines'; its scalars' block, where it has one, lists the scalars'
	## buffer's words in order (SCALARS, the spigot's keys as spigot_<key>,
	## listed); its local size is the one its dispatches cover (16, 16 for
	## a stage over the nodes, 64, 1 for one over particles, entries or
	## rows, 1, 1 for a file of one group alone:
	## LiquidDispatchPlan.dispatches_of, GRID_GROUP and LINE_GROUP); it
	## reads k.part exactly when it holds more than one part (the parts of
	## every dispatch the plan can make: those of the stages and the
	## pressure solve's copy after an odd count of sweeps, which the count
	## in force may not run, and the driver's three steps, the spigot's
	## stage, the opening check and the turn); it asks the substep driver
	## first (plan Task 20; design 6.4: "every stage of a substep
	## early-outs"): its main holds the test `if (idle()) {` once, inside
	## main, and the one file that holds none is the turn's, the driver's
	## own step, which reads sleeps() itself (_early_out_fault, proven on a
	## right text, a text with no test, one whose test stands in another
	## function, one with two, one that stores a word before it asks, one
	## whose test has an empty block and does not return, and the turn's
	## shape with and without sleeps()); a serial walk is one invocation
	## (ruling R113 of 2026-11-11; Task 20's fix round 1): a file all of
	## whose dispatches cover one group has the local size 1, 1, so that
	## its one group is one invocation and no line that could be forgotten
	## makes it so (the spigot's file, the turn's and the stamp's), and a serial part in
	## a file whose other parts are parallel (the prefix sum of the cell
	## lists) opens with the first-invocation test, whose block is the
	## whole part (_serial_part_fault, proven on a right text, a text whose
	## part walks unguarded, one whose test stands behind a statement, one
	## with no such part, one whose test is kept with an empty block and
	## the walk after it, one with a second walk after the test's block,
	## one whose test is kept with an empty block and the walk in its
	## `else`, and one with a second walk in an `else` beside the first);
	## and the word a dispatch sets for its part (PUSH_PART_WORD) is the field
	## named part, 0 in push_words. The boundary's stage files
	## (LiquidDispatchPlan.BOUNDARY_FILES: the readback's four, plan Task 21a,
	## and the apply's five, plan Task 21b) are held to the same lines but
	## one: a boundary stage runs whatever the driver's verdict, so it asks
	## neither idle() nor sleeps(), and it names its own include below the
	## grid's (_boundary_fault, proven on a right text, one that asks idle(),
	## one that asks sleeps(), one without the include and one with the
	## include above the grid's): the readback buffer's
	## (liquid_readback.glslinc) for a stage of the readback (READBACK_FILES),
	## which a fault does not halt, and the apply's (liquid_apply.glslinc) for
	## a stage of the apply (APPLY_FILES), which asks the fault first: its
	## main opens with `if (halted()) {` and the return (_halt_fault, proven
	## on a right text, one with no test, one that stores a word before it
	## asks, one whose test does not return and one that asks idle() in its
	## place). The two includes' constants are LiquidReadbackLayout's,
	## LiquidApplyLayout's, LiquidConstants' and LiquidState's by name and
	## value, as the grid include's are the solver's. The serial parts in
	## files whose other parts are parallel are four: the cell lists' prefix
	## sum, the compaction's walk over the blocks (part 2 of
	## liq_compact_scan), the spawns' count (part 0 of liq_spawn) and the
	## splits' sum over the cells (part 1 of liq_merge_split). The rule of
	## a value formed from a buffer read and a store to its word (ruling
	## R131 as R165 words it) is held by no text here (the safety
	## item's part 3, 2026-11-15): until it a check held two names, a_i
	## and a_j, behind two stores of liq_merge_split's join and of its
	## scan, which the same order under other names, a store of another
	## spelling and any other value passed, and which refused a right
	## text (the fix re-review of plan Task 21b). The rule is one of data
	## flow, by word and across calls, and no headless test can see a
	## wrong form; what holds it (the windowed runs, the Vulkan one alone
	## failing on such a form, and two records under
	## tests/perf/exact_arith) is said in tests/unit/
	## test_static_guards.gd's header. And the stamp of a plain
	## read (ruling R154 (1) of 2026-11-15: LiquidDispatchPlan.seal_row,
	## liq_seal) is held to its own line in place of an early-out: it is
	## one invocation (the local size 1, 1 of a file of one group alone),
	## asks neither idle() nor sleeps() nor halted(), and its main is the
	## one store `driver[k.live] = k.substep;` (_stamp_fault, proven on a
	## right text, one that asks idle() first, one that asks halted(), one
	## with a second store, one whose store is of another word and one
	## that copies a word it read from the buffer). The checkers prove
	## themselves on texts that are right and on those texts with one fault
	## at a time: for the include, a member of the push block renamed,
	## POS_ONE written 65535, a constant the solver does not have and a
	## constant written as an expression; for a stage, a push block of its
	## own, the grid's include left out, the two includes in the other order,
	## the scalars' block cut short, a constant of its own with another value,
	## the local size of the other shape and k.part read by a file of one
	## part. Break: declare the push block's words in another order, give the
	## include another W_AMOUNT, declare the block again in one stage,
	## dispatch a 16 by 16 stage in rows of 64, give a serial file a group of
	## 64 invocations, let the prefix sum walk in every invocation of its
	## group, behind an empty test or with none, take the return out of a
	## stage's early-out, or let the stamp ask the driver before it stores.
	var known := {}
	for source: Script in [FixedMath, LiquidConstants, LiqP2g, LiquidMath, LiquidState, LiquidSubstepDriver, LiquidReadbackLayout, LiquidApplyLayout]:
		var constants := source.get_script_constant_map()
		for constant_name: String in constants:
			if constants[constant_name] is int:
				known[constant_name] = constants[constant_name]
	var fields := "    int " + "; int ".join(LiquidGpuFrame.PUSH_FIELDS) + ";\n"
	var right_grid := ("layout(push_constant, std430) uniform Constants {\n" + fields + "} k;\n"
		+ "const int POS_ONE = 65536;\nconst int W_AMOUNT = 6;\nbool kept(int a, int b) {\n    return a == b;\n}\n")
	var grid_mutated: Array[String] = [
		right_grid,
		right_grid.replace("int height;", "int tall;"),
		right_grid.replace("POS_ONE = 65536", "POS_ONE = 65535"),
		right_grid.replace("W_AMOUNT = 6", "W_WEIGHT = 6"),
		right_grid.replace("POS_ONE = 65536", "POS_ONE = 1 << 16"),
	]
	var grid_expected: Array[String] = [
		"",
		"the push block's members are not the solver's",
		"POS_ONE is 65535, the solver's is 65536",
		"W_WEIGHT is no constant of the solver",
		"`const int POS_ONE = 1 << 16;` is not `const int NAME = <integer>;`",
	]
	var grid_proven: Array[String] = []
	for text in grid_mutated:
		grid_proven.append("; ".join(_grid_text_faults(text, known)))
	var right := ("#[compute]\n#version 450\nlayout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;\n"
		+ "layout(set = 0, binding = 0, std430) restrict readonly buffer Scalars {\n    int live; int flag; int spigot_amount; int spigot_energy;\n"
		+ "    int spigot_on; int spigot_x_q; int spigot_y_q; int spigot_vel_x_q; int spigot_vel_y_q;\n"
		+ "    int spigot_substance; int spigot_rate_q; int spigot_carry; int listed;\n} sc;\n"
		+ "#include \"liquid_math.glslinc\"\n#include \"liquid_grid.glslinc\"\nvoid main() {}\n")
	var mutated: Array[String] = [
		right,
		right.replace("#include \"liquid_grid.glslinc\"\n", "layout(push_constant, std430) uniform Constants {\n" + fields + "} k;\n#include \"liquid_grid.glslinc\"\n"),
		right.replace("#include \"liquid_grid.glslinc\"\n", ""),
		right.replace("#include \"liquid_math.glslinc\"\n#include \"liquid_grid.glslinc\"\n", "#include \"liquid_grid.glslinc\"\n#include \"liquid_math.glslinc\"\n"),
		right.replace(" int listed;", ""),
		right.replace("void main() {}", "const int POS_ONE = 65535;\nvoid main() {}"),
		right.replace("local_size_x = 16, local_size_y = 16", "local_size_x = 64, local_size_y = 1"),
		right.replace("void main() {}", "void main() { int n = k.part; }"),
	]
	var expected: Array[String] = [
		"",
		"it declares a push block of its own",
		"it does not include liquid_grid.glslinc",
		"it does not include liquid_math.glslinc above liquid_grid.glslinc",
		"the scalars' block's members are not the scalars' buffer's words",
		"POS_ONE is 65535, the solver's is 65536",
		"the local size is [\"64, 1\"], its dispatches cover 16, 16",
		"it has 1 part(s) and reads k.part",
	]
	var proven: Array[String] = []
	for text in mutated:
		proven.append("; ".join(_stage_text_faults(text, known, "16, 16", 1)))
	var names := PackedStringArray(LiquidDispatchPlan.SUBSTEP_STAGES)
	names.append_array(PackedStringArray(["liq_cell_scatter", "liq_cell_sort", LiquidDispatchPlan.SPIGOT, LiquidDispatchPlan.OPEN,
		LiquidDispatchPlan.TURN]))
	# The settle stage (the settling plan's Task 19), no stage of the substep until Task 20: its four phases, the four parts of liq_settle.
	names.append_array(PackedStringArray(["liq_settle_0", "liq_settle_1", "liq_settle_2", "liq_settle_3"]))
	# The flat law's two files (amendment 3's Task F8), no stage of the substep until Task F9: a phase's plan and its apply, four parts each.
	for phase in range(LiqSettle.PHASES):
		names.append_array(PackedStringArray(["liq_settle_plan_%d" % phase, "liq_settle_apply_%d" % phase]))
	var plan_rows: Array[Array] = []
	for stage_name in names:
		plan_rows.append_array(LiquidDispatchPlan.dispatches_of(stage_name))
	# The pressure solve at an odd count: its copy, a part the count in force may not run.
	plan_rows.append_array(LiquidDispatchPlan.jacobi_rows(1))
	# The boundary's readback.
	plan_rows.append_array(LiquidDispatchPlan.readback_rows())
	# The boundary's apply.
	for stage_name: String in [LiquidDispatchPlan.APPLY, LiquidDispatchPlan.COMPACT, LiquidDispatchPlan.SPAWN, LiquidDispatchPlan.MERGE_SPLIT]:
		plan_rows.append_array(LiquidDispatchPlan.dispatches_of(stage_name))
	# The stamp of a plain read, the frame's own dispatch.
	plan_rows.append(LiquidDispatchPlan.seal_row())
	var parts := {}
	var covers := {}
	var serial_parts := {}
	var parallel := {}
	for row in plan_rows:
		var file_name: String = row[0]
		var part: int = row[1]
		var over: int = row[2]
		parts[file_name] = maxi(int(parts.get(file_name, 0)), part + 1)
		if over == LiquidDispatchPlan.OVER_ONE:
			# A serial walk: it fits either shape of group, and where the file has parallel parts its part must open with the first-invocation test.
			var held: Array = serial_parts.get(file_name, [])
			if not held.has(part):
				held.append(part)
			serial_parts[file_name] = held
			continue
		parallel[file_name] = true
		var size := "%d, %d" % [LiquidDispatchPlan.GRID_GROUP, LiquidDispatchPlan.GRID_GROUP] if over == LiquidDispatchPlan.OVER_NODES else "%d, 1" % LiquidDispatchPlan.LINE_GROUP
		if covers.has(file_name) and covers[file_name] != size:
			size = "two shapes"
		covers[file_name] = size
	var serial_files := PackedStringArray()
	for file_name: String in serial_parts:
		if not parallel.has(file_name):
			# Every dispatch of the file covers one group: one invocation by its local size.
			covers[file_name] = "1, 1"
			serial_files.append(file_name)
	var wrong := PackedStringArray()
	var grid_text := FileAccess.get_file_as_string(GRID_PATH)
	var math_text := FileAccess.get_file_as_string(MATH_PATH)
	var readback_text := FileAccess.get_file_as_string(READBACK_PATH)
	var apply_text := FileAccess.get_file_as_string(APPLY_PATH)
	var settle_text := FileAccess.get_file_as_string(SETTLE_PATH)
	var constants_read := (grid_text.count("\nconst int ") + math_text.count("\nconst int ") + readback_text.count("\nconst int ")
		+ apply_text.count("\nconst int ") + settle_text.count("\nconst int "))
	for fault in _grid_text_faults(grid_text, known):
		wrong.append("%s: %s" % [GRID_NAME, fault])
	for fault in _constant_faults(math_text, known):
		wrong.append("%s: %s" % [MATH_NAME, fault])
	for fault in _constant_faults(readback_text, known):
		wrong.append("%s: %s" % [READBACK_NAME, fault])
	for fault in _constant_faults(apply_text, known):
		wrong.append("%s: %s" % [APPLY_NAME, fault])
	# The settle stage's include: its constants are the device form's (SETTLE_DEVICE_CONSTANTS, LiquidSettlePack's as they stood) by name and value, beside the solver's;
	# shaders_settle_constants_agree holds that each is declared once among the stage's includes and against the twin.
	var settle_known := known.duplicate()
	var pack_constants := settle_pack_constants()
	for constant_name: String in pack_constants:
		if pack_constants[constant_name] is int:
			settle_known[constant_name] = pack_constants[constant_name]
	for fault in _constant_faults(settle_text, settle_known):
		wrong.append("%s: %s" % [SETTLE_NAME, fault])
	for file_name in LiquidDispatchPlan.STAGE_FILES:
		var text := FileAccess.get_file_as_string(SHADER_DIR + file_name + LiquidShaders.STAGE_EXTENSION)
		constants_read += text.count("\nconst int ")
		for fault in _stage_text_faults(text, known, str(covers.get(file_name, "no dispatch")), int(parts.get(file_name, 0))):
			wrong.append("%s: %s" % [file_name, fault])
		var early_out := ""
		if file_name == LiquidDispatchPlan.SEAL_FILE:
			early_out = _stamp_fault(text)
		elif LiquidDispatchPlan.READBACK_FILES.has(file_name):
			early_out = _boundary_fault(text, READBACK_NAME)
		elif LiquidDispatchPlan.APPLY_FILES.has(file_name):
			early_out = _boundary_fault(text, APPLY_NAME)
			if early_out == "":
				early_out = _halt_fault(text)
		else:
			early_out = _early_out_fault(text, file_name == LiquidDispatchPlan.TURN)
		if early_out != "":
			wrong.append("%s: %s" % [file_name, early_out])
		if parallel.has(file_name):
			var walks: Array = serial_parts.get(file_name, [])
			for part: int in walks:
				var serial := _serial_part_fault(text, part)
				if serial != "":
					wrong.append("%s: %s" % [file_name, serial])
	var asking := "void work() {\n}\nvoid main() {\n    if (idle()) {\n        return;\n    }\n    work();\n}\n"
	var turning := "void main() {\n    if (sleeps()) {\n        return;\n    }\n}\n"
	var early_proven: Array[String] = [
		_early_out_fault(asking, false),
		_early_out_fault(asking.replace("    if (idle()) {\n        return;\n    }\n", ""), false),
		_early_out_fault("void work() {\n    if (idle()) {\n        return;\n    }\n}\nvoid main() {\n    work();\n}\n", false),
		_early_out_fault(asking.replace("    work();\n", "    if (idle()) {\n        return;\n    }\n"), false),
		_early_out_fault(asking.replace("void main() {\n", "void main() {\n    // a comment is no statement\n\n"), false),
		_early_out_fault(asking.replace("void main() {\n", "void main() {\n    changed[0] = 1;\n"), false),
		_early_out_fault(asking.replace("    if (idle()) {\n        return;\n    }\n", "    if (idle()) {\n    }\n"), false),
		_early_out_fault(turning, true),
		_early_out_fault(turning.replace("sleeps()", "true"), true),
		_early_out_fault(asking, true),
	]
	var early_expected: Array[String] = [
		"",
		"its main does not ask the substep driver first: it holds 0 tests `if (idle()) {`, not one",
		"its test `if (idle()) {` stands outside main",
		"its main does not ask the substep driver first: it holds 2 tests `if (idle()) {`, not one",
		"",
		"its test `if (idle()) {` is not the first statement of main: `changed[0] = 1;` stands before it",
		"its test `if (idle()) {` does not return at once: its block holds `}` and then `work();`, not `return;` and the closing brace",
		"",
		"the turn does not read sleeps()",
		"the turn holds a test `if (idle()) {`: it is the driver's own step and reads the fault and sleeps() itself",
	]
	var walking := ("void main() {\n    int i = int(gl_GlobalInvocationID.x);\n    if (k.part == 0) {\n        clear(i);\n    } else if (k.part == 1) {\n"
		+ "        // the prefix sum, by the first invocation alone\n        if (gl_GlobalInvocationID.x == 0u) {\n            walk();\n        }\n    } else {\n        scatter(i);\n    }\n}\n")
	var serial_proven: Array[String] = [
		_serial_part_fault(walking, 1),
		_serial_part_fault(walking.replace("        if (gl_GlobalInvocationID.x == 0u) {\n            walk();\n        }\n", "        walk();\n"), 1),
		_serial_part_fault(walking.replace("        if (gl_GlobalInvocationID.x == 0u) {\n", "        sc.listed = sc.live;\n        if (gl_GlobalInvocationID.x == 0u) {\n"), 1),
		_serial_part_fault(walking, 2),
		_serial_part_fault(walking.replace("    if (k.part == 0) {\n        clear(i);\n    } else if (k.part == 1) {", "    if (k.part == 1) {"), 1),
		_serial_part_fault(walking.replace("        if (gl_GlobalInvocationID.x == 0u) {\n            walk();\n        }\n",
			"        if (gl_GlobalInvocationID.x == 0u) {\n        }\n        walk();\n"), 1),
		_serial_part_fault(walking.replace("            walk();\n        }\n", "            walk();\n        }\n        again();\n"), 1),
		_serial_part_fault(walking.replace("        if (gl_GlobalInvocationID.x == 0u) {\n            walk();\n        }\n",
			"        if (gl_GlobalInvocationID.x == 0u) {\n        } else {\n            walk();\n        }\n"), 1),
		_serial_part_fault(walking.replace("            walk();\n        }\n", "            walk();\n        } else {\n            again();\n        }\n"), 1),
	]
	var serial_expected: Array[String] = [
		"",
		"its part 1 is a serial walk over one group and does not open with `if (gl_GlobalInvocationID.x == 0u) {`: `walk();` stands there",
		"its part 1 is a serial walk over one group and does not open with `if (gl_GlobalInvocationID.x == 0u) {`: `sc.listed = sc.live;` stands there",
		"its part 2 is a serial walk over one group and has no branch `k.part == 2` to open with the first-invocation test",
		"",
		"its part 1 holds code after the block of its first-invocation test: `walk();` stands there",
		"its part 1 holds code after the block of its first-invocation test: `again();` stands there",
		"its part 1's first-invocation test is not closed by a brace alone at its own indentation: `} else {` stands there",
		"its part 1's first-invocation test is not closed by a brace alone at its own indentation: `} else {` stands there",
	]
	var packing := ("#include \"liquid_math.glslinc\"\n#include \"liquid_grid.glslinc\"\n#include \"liquid_readback.glslinc\"\n"
		+ "// a boundary stage does not ask idle()\nvoid main() {\n    readback[RB_LIVE] = sc.live;\n}\n")
	var boundary_proven: Array[String] = [
		_boundary_fault(packing, READBACK_NAME),
		_boundary_fault(packing.replace("void main() {\n", "void main() {\n    if (idle()) {\n        return;\n    }\n"), READBACK_NAME),
		_boundary_fault(packing.replace("    readback[RB_LIVE] = sc.live;\n", "    readback[RB_LIVE] = sleeps() ? 0 : sc.live;\n"), READBACK_NAME),
		_boundary_fault(packing.replace("#include \"liquid_readback.glslinc\"\n", ""), READBACK_NAME),
		_boundary_fault(packing.replace("#include \"liquid_grid.glslinc\"\n#include \"liquid_readback.glslinc\"\n",
			"#include \"liquid_readback.glslinc\"\n#include \"liquid_grid.glslinc\"\n"), READBACK_NAME),
		_boundary_fault(packing, APPLY_NAME),
	]
	var boundary_expected: Array[String] = [
		"",
		"a boundary stage asks the substep driver: `if (idle()) {`",
		"a boundary stage asks the substep driver: `readback[RB_LIVE] = sleeps() ? 0 : sc.live;`",
		"it does not include liquid_readback.glslinc below liquid_grid.glslinc",
		"it does not include liquid_readback.glslinc below liquid_grid.glslinc",
		"it does not include liquid_apply.glslinc below liquid_grid.glslinc",
	]
	var halting := "void work() {\n}\nvoid main() {\n    if (halted()) {\n        return;\n    }\n    work();\n}\n"
	var halt_proven: Array[String] = [
		_halt_fault(halting),
		_halt_fault(halting.replace("    if (halted()) {\n        return;\n    }\n", "")),
		_halt_fault(halting.replace("void main() {\n", "void main() {\n    splits[0] = 1;\n")),
		_halt_fault(halting.replace("    if (halted()) {\n        return;\n    }\n", "    if (halted()) {\n    }\n")),
		_halt_fault(halting.replace("halted()", "idle()")),
	]
	var halt_expected: Array[String] = [
		"",
		"its main does not ask the fault first: it holds 0 tests `if (halted()) {`, not one",
		"its test `if (halted()) {` is not the first statement of main: `splits[0] = 1;` stands before it",
		"its test `if (halted()) {` does not return at once: its block holds `}` and then `work();`, not `return;` and the closing brace",
		"its main does not ask the fault first: it holds 0 tests `if (halted()) {`, not one",
	]
	var stamping := "// the stamp asks nothing: neither idle() nor halted()\nvoid main() {\n    driver[k.live] = k.substep;\n}\n"
	var stamp_proven: Array[String] = [
		_stamp_fault(stamping),
		_stamp_fault(stamping.replace("void main() {\n", "void main() {\n    if (idle()) {\n        return;\n    }\n")),
		_stamp_fault(stamping.replace("void main() {\n", "void main() {\n    if (halted()) {\n        return;\n    }\n")),
		_stamp_fault(stamping.replace("    driver[k.live] = k.substep;\n", "    driver[k.live] = k.substep;\n    driver[0] = 1;\n")),
		_stamp_fault(stamping.replace("k.substep;", "k.tick_lo;")),
		_stamp_fault(stamping.replace("    driver[k.live] = k.substep;\n", "    int held = driver[0];\n    driver[k.live] = held;\n")),
	]
	var stamp_expected: Array[String] = [
		"",
		"the stamp asks the driver: `if (idle()) {`",
		"the stamp asks the driver: `if (halted()) {`",
		"the stamp's main is not the one store `driver[k.live] = k.substep;`: it holds `driver[k.live] = k.substep;` and then `driver[0] = 1;`",
		"the stamp's main is not the one store `driver[k.live] = k.substep;`: it holds `driver[k.live] = k.tick_lo;` and then `}`",
		"the stamp's main is not the one store `driver[k.live] = k.substep;`: it holds `int held = driver[0];` and then `driver[k.live] = held;`",
	]
	var boundary_files := PackedStringArray()
	for file_name in LiquidDispatchPlan.STAGE_FILES:
		if LiquidDispatchPlan.BOUNDARY_FILES.has(file_name):
			boundary_files.append(file_name)
	serial_files.sort()
	var list_parts: Array = serial_parts.get("liq_cell_lists", [])
	var apply_parts: Array = [serial_parts.get("liq_compact_scan", []), serial_parts.get("liq_spawn", []), serial_parts.get("liq_merge_split", [])]
	var part_word := LiquidGpuFrame.PUSH_FIELDS.find("part")
	var ok := (grid_proven == grid_expected and proven == expected and early_proven == early_expected and serial_proven == serial_expected
		and boundary_proven == boundary_expected and halt_proven == halt_expected
		and stamp_proven == stamp_expected
		and boundary_files == PackedStringArray(["liq_merge_scatter", "liq_merge_compact", "liq_velocity_field", "liq_merge_escaped",
			"liq_apply", "liq_compact_scan", "liq_compact_scatter", "liq_spawn", "liq_merge_split"])
		and serial_files == PackedStringArray(["liq_seal", "liq_spigot", "liq_turn"]) and list_parts == [2] and apply_parts == [[2], [0], [1]]
		and wrong.is_empty() and constants_read > 0 and known.size() > 0
		and not grid_text.is_empty() and not math_text.is_empty() and not readback_text.is_empty() and not apply_text.is_empty()
		and not settle_text.is_empty() and int(parts.get(SETTLE_STAGE, 0)) == LiqSettle.PHASES
		and int(parts.get(LiquidDispatchPlan.SETTLE_PLAN_FILE, 0)) == LiqSettle.PHASES
		and int(parts.get(LiquidDispatchPlan.SETTLE_APPLY_FILE, 0)) == LiqSettle.PHASES
		and LiquidGpuFrame.PUSH_FIELDS.size() == LiquidGpuFrame.push_words(3, 2, 9, 96, 1).size()
		and part_word == LiquidGpuFrame.PUSH_PART_WORD and LiquidGpuFrame.push_words(3, 2, 9, 96, 1)[part_word] == 0)
	var msg := "expected the include checker's faults %s on a right text and four wrong ones, the stage checker's %s on a right text and seven wrong ones, the early-out checker's %s on ten texts, the serial part's %s on nine, the boundary checker's %s on six, the halt checker's %s on five and the stamp checker's %s on six, the files of one group alone [liq_seal, liq_spigot, liq_turn] (local size 1, 1), the serial part [2] of liq_cell_lists and [2], [0] and [1] of liq_compact_scan, liq_spawn and liq_merge_split, the boundary's nine files [liq_merge_scatter, liq_merge_compact, liq_velocity_field, liq_merge_escaped, liq_apply, liq_compact_scan, liq_compact_scatter, liq_spawn, liq_merge_split], as many push fields as push words, the field `part` at the word a dispatch sets (%d) and 0 there in push_words, and no fault in the grid's include, the shared routines, the readback buffer's include, the apply's include, the settle stage's include (the stage's four parts its four phases, and the flat law's liq_settle_plan and liq_settle_apply four parts each) or the %d stage files of the plan (%d constants read against %d of the twin's); got %s, %s, %s, %s, %s, %s and %s, serial files %s and parts %s and %s, boundary files %s, %d fields for %d words, `part` at %d, wrong %s" % [
		JSON.stringify(grid_expected), JSON.stringify(expected), JSON.stringify(early_expected), JSON.stringify(serial_expected),
		JSON.stringify(boundary_expected), JSON.stringify(halt_expected), JSON.stringify(stamp_expected),
		LiquidGpuFrame.PUSH_PART_WORD,
		LiquidDispatchPlan.STAGE_FILES.size(), constants_read, known.size(), JSON.stringify(grid_proven), JSON.stringify(proven),
		JSON.stringify(early_proven), JSON.stringify(serial_proven), JSON.stringify(boundary_proven), JSON.stringify(halt_proven),
		JSON.stringify(stamp_proven),
		str(serial_files), str(list_parts), str(apply_parts),
		str(boundary_files), LiquidGpuFrame.PUSH_FIELDS.size(), LiquidGpuFrame.push_words(3, 2, 9, 96, 1).size(), part_word, str(wrong)]
	return H.result("shaders_stage_texts_agree", ok, msg)


static func _test_shaders_names_clear_of_metal_functors() -> Dictionary:
	## No function defined in a stage or an include of the solver's shader
	## directory (src/shaders/liquids/, the .glsl and the .glslinc files)
	## carries the name of one of Metal's function objects (ruling R301 of
	## the settling plan's Task 17). The engine's Metal driver translates a
	## stage to Metal's language, whose source opens the namespace of
	## Metal's library, and that library holds the family of function
	## objects plus, minus, multiplies, divides, modulus, negate, equal_to,
	## not_equal_to, greater, less, greater_equal, less_equal, logical_and,
	## logical_or, logical_not, bit_and, bit_or, bit_xor and bit_not
	## (metal_functional). A stage function of one of those names makes a
	## call to it ambiguous, and the driver refuses to compile the stage.
	## `divides` is the one measured: liq_merge_split's function of that
	## name, the transcription of LiquidApplyPack.divides, was refused on
	## Metal with "error: reference to 'divides' is ambiguous ... candidate
	## found by name lookup is 'metal::divides'"
	## (tests/perf/liquids/settling/logs/device/
	## windowed_metal_task17_refused.log) and passed on Vulkan; the rest
	## of the family is refused without measuring. The settle stage's two files (the
	## settling plan's Task 19: liq_settle.glsl and liquid_settle.glslinc,
	## the transcription of LiquidSettlePack, whose names it keeps) must be
	## among the files read. The definitions are read
	## as the static guards read them (TestStaticGuards.glsl_functions),
	## which recognises a definition whose line begins, unindented, with a
	## return type of one word (void, bool, int, uint or an integer or bool
	## vector), a name and an opening parenthesis, and would miss one whose
	## return type is two words (a qualifier before it) or another type,
	## or whose name stands on another line than its return type. The
	## reading proves itself on the merge and split's stage, in which it
	## must find join, mend_run and merge_run (a reading that found no
	## function would find no offender either), and the guard holds that
	## it read every file the directory lists of those two extensions (the
	## count read, of files whose text is not empty, equals the count
	## listed, and the count listed is above the number of stages
	## LiquidDispatchPlan.STAGE_FILES names, the includes beside them), so
	## that a new stage or include is read without an edit here. Expected:
	## no offender. Break: rename a stage's or an include's function to one
	## of those names.
	var functors: PackedStringArray = ["plus", "minus", "multiplies", "divides", "modulus", "negate", "equal_to", "not_equal_to", "greater",
		"less", "greater_equal", "less_equal", "logical_and", "logical_or", "logical_not", "bit_and", "bit_or", "bit_xor", "bit_not"]
	var offenders := PackedStringArray()
	var listed := 0
	var read := 0
	var settle_read := [false, false]
	var dir := DirAccess.open(SHADER_DIR)
	if dir != null:
		for file_name in dir.get_files():
			if not (file_name.ends_with(LiquidShaders.STAGE_EXTENSION) or file_name.ends_with(".glslinc")):
				continue
			listed += 1
			var text := FileAccess.get_file_as_string(SHADER_DIR + file_name)
			if text.is_empty():
				continue
			read += 1
			if file_name == SETTLE_STAGE + LiquidShaders.STAGE_EXTENSION:
				settle_read[0] = true
			elif file_name == SETTLE_NAME:
				settle_read[1] = true
			for function_name in TestStaticGuards.glsl_functions(text):
				if functors.has(function_name):
					offenders.append("%s: %s" % [file_name, function_name])
	var merge_split := TestStaticGuards.glsl_functions(FileAccess.get_file_as_string(SHADER_DIR + "liq_merge_split" + LiquidShaders.STAGE_EXTENSION))
	var reads := merge_split.has("join") and merge_split.has("mend_run") and merge_split.has("merge_run")
	var stages := LiquidDispatchPlan.STAGE_FILES.size()
	var ok := offenders.is_empty() and reads and read == listed and listed > stages and settle_read == [true, true]
	var msg := "expected no function of the stage and include files of %s named as one of Metal's function objects %s, every file listed read and more listed than the %d stages LiquidDispatchPlan.STAGE_FILES names, the settle stage's two files (liq_settle.glsl and liquid_settle.glslinc, the settling plan's Task 19) among those read, and the reading to find join, mend_run and merge_run in liq_merge_split; got %d listed, %d read, the settle stage's two read %s, offenders %s, the reading found them %s" % [
		SHADER_DIR, str(functors), stages, listed, read, str(settle_read), str(offenders), str(reads)]
	return H.result("shaders_names_clear_of_metal_functors", ok, msg)


static func settle_pack_constants() -> Dictionary:
	## The constants of the settle stage's device form by name, as
	## LiquidSettlePack held them (SETTLE_DEVICE_CONSTANTS: the pack left
	## with the stage's first law in amendment 3's Task F6, and the
	## shader, which is that law's until the amendment's device tasks,
	## stands).
	return SETTLE_DEVICE_CONSTANTS


static func settle_constant_faults(texts: Dictionary, pack: Dictionary) -> PackedStringArray:
	## What the settle stage's includes hold that is not the device form's
	## constants (the settling plan's Task 19): `texts` the stage's
	## includes by name, the settle stage's own (SETTLE_NAME) among them,
	## and `pack` LiquidSettlePack's constant map. Every int constant of
	## the pack is declared once among the includes, `const int NAME =
	## <integer>;`, with the pack's value, but two: WORK_STALE, the figure
	## the pack fills a fresh scratch with (run_phase's, of no device word:
	## the device's scratch is never filled) and WORDS, which the grid's
	## include names PARTICLE_WORDS (declared once with WORDS' value). And
	## the settle include declares no constant that is not the pack's.
	var faults := PackedStringArray()
	var literal := RegEx.create_from_string("^const int (\\w+) = (-?\\d+);$")
	var declared := {}
	var own := PackedStringArray()
	for include_name: String in texts:
		var text: String = texts[include_name]
		for line in text.split("\n"):
			var stripped := line.strip_edges()
			if not stripped.begins_with("const "):
				continue
			var found := literal.search(stripped)
			if found == null:
				faults.append("%s: `%s` is not `const int NAME = <integer>;`" % [include_name, stripped])
				continue
			var held: Array = declared.get(found.get_string(1), [])
			held.append(int(found.get_string(2)))
			declared[found.get_string(1)] = held
			if include_name == SETTLE_NAME:
				own.append(found.get_string(1))
	for constant_name: String in pack:
		if not (pack[constant_name] is int) or constant_name == "WORK_STALE":
			continue
		var as_named := "PARTICLE_WORDS" if constant_name == "WORDS" else constant_name
		var values: Array = declared.get(as_named, [])
		if values.size() != 1:
			faults.append("%s is declared %d times among the stage's includes, not once" % [as_named, values.size()])
		elif int(values[0]) != int(pack[constant_name]):
			faults.append("%s is %d, the pack's %s is %d" % [as_named, int(values[0]), constant_name, int(pack[constant_name])])
	for constant_name in own:
		if not pack.has(constant_name) or constant_name == "WORK_STALE":
			faults.append("%s: %s is no constant of the pack's" % [SETTLE_NAME, constant_name])
	return faults


static func _test_shaders_settle_constants_agree() -> Dictionary:
	## The settle stage reads the device form's constants (the settling
	## plan's Task 19; Task 18's report, section 11 item 8): every int
	## constant LiquidSettlePack reads (its scratch's fill WORK_STALE
	## aside, which only the pack's run_phase forms) is declared once
	## among the includes liq_settle.glsl names (the shared routines', the
	## grid's, the readback buffer's, the apply's and its own,
	## liquid_settle.glslinc), with the pack's value (WORDS under the
	## grid's name PARTICLE_WORDS), and liquid_settle.glslinc declares
	## nothing else (settle_constant_faults). The pack's own figures are
	## held to the twin's where the twin has them: GUARD_SHIFT is
	## LiqSettlePotential.GUARD_SHIFT and GUARD_LIMIT_HI << 32 is
	## LiqSettlePotential.GUARD_LIMIT (the limit 2^40 as the high word of
	## a two-word value whose low word is 0), RHO_END is
	## LiqSettlePotential.RHO_END, PHASES and VERTICAL_FROM are
	## LiqSettle's; CAP_SHIFT is FRAC_SHIFT - POS_SHIFT. The eight kinds
	## NONE to CHANGE were LiqSettleChoice's, which left with the stage's
	## first law (amendment 3's Task F6): the twin has no figure to hold
	## them to, and they are held to the figures they had
	## (SETTLE_DEVICE_CONSTANTS, the pack's map as it stood, the pack
	## having left with the same law; the shader is that law's until the
	## amendment's device tasks). That is more than shaders_stage_texts_agree
	## holds, which takes each line to some source of its name. The
	## checker proves itself on the real includes with one fault at a
	## time: PACED_KEYS written 63, WORK_OUT's line taken out, FRAC_ONE
	## declared a second time in the settle include, a constant the pack
	## does not have, and one written as an expression. Break: give
	## GUARD_LIMIT_HI the limit's low word, drop the line of
	## KIND_SEDIMENT, or declare SINK_Q in two includes.
	var pack := settle_pack_constants()
	var stage_text := FileAccess.get_file_as_string(SHADER_DIR + SETTLE_STAGE + LiquidShaders.STAGE_EXTENSION)
	var includes := LiquidShaders.includes_of(stage_text)
	var texts := {}
	for include_name in includes:
		texts[include_name] = FileAccess.get_file_as_string(LiquidShaders.include_path(include_name))
	var settle_text: String = texts.get(SETTLE_NAME, "")
	var faults := settle_constant_faults(texts, pack)
	var mutations: Array[String] = [
		settle_text.replace("const int PACED_KEYS = 64;", "const int PACED_KEYS = 63;"),
		settle_text.replace("const int WORK_OUT = 65536;\n", ""),
		settle_text + "const int FRAC_ONE = 1048576;\n",
		settle_text + "const int WORK_SPARE = 1;\n",
		settle_text.replace("const int WORK_OUT = 65536;", "const int WORK_OUT = 1 << 16;"),
	]
	var expected: Array[String] = [
		"PACED_KEYS is 63, the pack's PACED_KEYS is 64",
		"WORK_OUT is declared 0 times among the stage's includes, not once",
		"FRAC_ONE is declared 2 times among the stage's includes, not once",
		"liquid_settle.glslinc: WORK_SPARE is no constant of the pack's",
		"liquid_settle.glslinc: `const int WORK_OUT = 1 << 16;` is not `const int NAME = <integer>;`; WORK_OUT is declared 0 times among the stage's includes, not once",
	]
	var proven: Array[String] = []
	for text in mutations:
		var mutated := texts.duplicate()
		mutated[SETTLE_NAME] = text
		proven.append("; ".join(settle_constant_faults(mutated, pack)))
	var twin := [int(pack.get("GUARD_SHIFT", -1)) == LiqSettlePotential.GUARD_SHIFT,
		(int(pack.get("GUARD_LIMIT_HI", -1)) << 32) == LiqSettlePotential.GUARD_LIMIT,
		int(pack.get("RHO_END", -1)) == LiqSettlePotential.RHO_END,
		int(pack.get("PHASES", -1)) == LiqSettle.PHASES and int(pack.get("VERTICAL_FROM", -1)) == LiqSettle.VERTICAL_FROM,
		int(pack.get("CAP_SHIFT", -1)) == FixedMath.FRAC_SHIFT - FixedMath.POS_SHIFT,
		int(pack.get("OP_FLAGS", 0)) < (1 << int(pack.get("OP_CLASS_SHIFT", 0))) and int(pack.get("OP_CLASS_MASK", 0)) + 1 >= LiquidConstants.SETTLE_CLASSES
			and ((int(pack.get("OP_CLASS_MASK", 0)) << int(pack.get("OP_CLASS_SHIFT", 0))) & int(pack.get("OP_OUT", 0))) == 0 and int(pack.get("OP_OUT", 0)) > 0]
	var expected_includes := PackedStringArray([MATH_NAME, GRID_NAME, READBACK_NAME, APPLY_NAME, SETTLE_NAME])
	var ok := (faults.is_empty() and proven == expected and twin == [true, true, true, true, true, true] and includes == expected_includes
		and not settle_text.is_empty() and pack.size() > 0)
	var msg := "expected liq_settle.glsl to include %s, every int constant of LiquidSettlePack but WORK_STALE declared once among them with the pack's value and nothing else in %s, the checker's faults %s on five wrong texts, [GUARD_SHIFT, GUARD_LIMIT_HI << 32, RHO_END, PHASES and VERTICAL_FROM, CAP_SHIFT] the twin's and the flat law's marks clear of each other (OP_FLAGS under the class index's bits, the index's room at least SETTLE_CLASSES, OP_OUT above it) = [true x 6]; got the includes %s, faults %s, proven %s, the twin's %s" % [
		str(expected_includes), SETTLE_NAME, JSON.stringify(expected), str(includes), str(faults), JSON.stringify(proven), str(twin)]
	return H.result("shaders_settle_constants_agree", ok, msg)
