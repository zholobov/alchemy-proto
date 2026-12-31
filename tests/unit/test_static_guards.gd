class_name TestStaticGuards
extends RefCounted
## Static guards of the exact arithmetic design: T5 and P8 for the update
## path (the sources under src/cells outside the display allowlist and
## every source of the liquid solver, under src/liquids and
## src/liquids/twin, are float-free and random-free, and the solver's
## shaders under src/shaders/liquids are integer GLSL), T1 for the suites
## (no approximate comparison in a cell-world test) and D5 for the project
## (the integer-division warning off and no @warning_ignore in any script
## under src, tests or tools). Each guard reads the
## files as text and scans every line with its comment text removed (in
## GDScript from the first # outside a string literal, in GLSL a //
## comment and a /* */ comment) and its string literals (messages, an
## #include's file name) blanked, so a pattern counts only in code; and
## each proves itself on a fixture string the scanner must reject. The
## shaders have a second, exact guard beside the text walk (ruling R90 of
## the liquids plan's ledger, 2026-11-11): the SPIR-V module the import
## compiled from each stage declares no float type, read without a device
## from the imported shader file and proven on the fixture shaders of
## tests/unit/shader_fixtures. Whether an import is the compiled form of
## its stage is told by content alone, never by a file's time (ruling R92,
## 2026-11-11): the import recorded the md5 of the text it compiled, and a
## stage names, in one line, the hash of the text of each file it
## includes.
##
## What no guard here, nor any text check of
## tests/unit/test_liquid_shaders.gd, holds: the stages' rule of a value
## formed from a buffer read (rulings R126 and R131 of 2026-11-11 as R165
## of 2026-11-16 words it, after R161 and R162 of 2026-11-15; the header
## of src/shaders/liquids/liq_merge_split.glsl has it whole, and the
## forms named here are those of tests/perf/exact_arith/REPORT.md, probe
## 5). A value formed from a buffer read, directly, by an expression or
## through a function that stores nothing, that the source assigns once
## is not used behind a store to its word. Outside the rule: a local
## assigned more than once (F16), a parameter passed by value (F07), the
## result of a function that itself stores (F15). The one exception, only
## where no order of statements removes the use: one of the value's uses
## stands, in the text, behind a plain store of the function's own text
## to that buffer (the path then keeps the value for every use, a loop's
## next turn among them: F04, F19, F20, F26), named in the stage's header
## with the parity row that holds it (liq_cell_sort's two values stand
## so). Never an exception: a value none of whose uses stands behind such
## a store in the text (F05), a store through a call (F01, F02, F02b,
## F08, F10, F12), a store by an atomic (F06). It is a rule of data flow,
## by word and across calls, and a text walk that named a few locals
## would read as if it held it: the one that did (two names of
## liq_merge_split's join and of its scan; plan Task 21b's fix round 1)
## passed the same order under other names, a store of another spelling
## and any other value, refused a right text, and was removed (the safety
## item's part 3, 2026-11-15). No headless test can see a wrong form: it
## is right GLSL and right on Metal. What holds the rule:
##   - the windowed tests (tests/integration/liquids), run on both
##     drivers at every change of a stage's text, Vulkan first (ruling
##     R126). The Vulkan run alone fails on a wrong form: the Metal run
##     and the two-command gate pass it. And it is never run with
##     --generate-spirv-debug-info, which hides every such form. Each of
##     the twelve places the reading of 2026-11-15 found has a row there
##     on which the value before the store differs from the word behind
##     it: eleven a parity's, and count_one's the driver test's
##     (liquid_gpu_driver, "the counts pass a word");
##   - the forms probe, tests/perf/exact_arith/gpu_reread_forms.gd, run
##     by hand on a new machine or engine version: what a path makes of
##     each form of such a use, with a gate over the forms the stages
##     lean on (this machine's rows: tests/perf/exact_arith/REPORT.md,
##     probe 5);
##   - the reading of every function of every stage and include against
##     the rule, a record dated by the commit it was read at:
##     tests/perf/exact_arith/STAGES_REREAD.md;
##   - the headers of the stages that hold a value across a store (ten of
##     the 28 speak of the rule), which say which values and why each is
##     right.

const H := preload("res://tests/unit/cell_test_helpers.gd")

const SOURCE_DIR := "res://src/cells/"
## The liquid solver's sources (liquids design 2026-11-02, section 2's
## anti-goals and P8; plan Task 17): the state, the constants, the shared
## routines, the solvers and the twin's stages, update path every one,
## walked with no allowlist.
const LIQUID_DIRS: PackedStringArray = ["res://src/liquids/", "res://src/liquids/twin/"]
## The legacy scene's frame loop (liquids design 3: "The legacy scene's
## accumulator and MAX_SUBSTEPS do not exist here"; plan Task 24, fix round
## 2): the names src/simulation's solvers use for it, a cap on the substeps
## a frame (MAX_SUBSTEPS, GRID_MAX_SUBSTEPS), a frame-time accumulator
## (_grid_accumulator) and the frame time added into one (`+= ... delta`).
## No code line of src/cells (the sandbox included) or of the liquid
## solver names them: the tick runs every TICK_FRAMES physics frames and a
## frame its SUBSTEPS_PER_FRAME substeps, whatever the frame's time.
const FRAME_LOOP_PATTERNS: PackedStringArray = ["\\b\\w*MAX_SUBSTEPS\\b", "\\b\\w*[Aa]ccumulator\\w*", "\\+=.*\\b_?delta\\b"]
## The liquid solver's shaders (liquids design P8, exact T5): integer GLSL,
## walked with no allowlist. The float shaders beside the directory, in
## src/shaders, are the legacy float solver's and are not walked. A stage
## is a .glsl file, which Godot imports as a shader file and LiquidShaders
## loads by name; an include is a .glslinc file, an extension no importer
## claims, whose text reaches the compiler only through the stages that
## include it. The text walk reads both; the SPIR-V guard reads the module
## of every stage, the includes' code within it.
const SHADER_DIR := "res://src/shaders/liquids/"
const STAGE_EXTENSION := ".glsl"
const INCLUDE_EXTENSION := ".glslinc"
## The fixture shaders of the SPIR-V guard: imported like any .glsl of the
## project, outside the walked directory. routines_only.glsl compiles the
## stages' shared code, every include of the solver's shader directory,
## through the importer's #include and calls every function of each;
## integer_only.glsl is integer GLSL the guard must pass; the four float_*
## files hold float arithmetic that names none of GLSL_PATTERNS;
## wrong_include_hash.glsl is an integer stage whose line for the file it
## includes, the shared routines (MATH_INCLUDE), names another text than
## the file holds.
const FIXTURE_DIR := "res://tests/unit/shader_fixtures/"
const ROUTINES_FIXTURE := "routines_only.glsl"
const MATH_INCLUDE := "res://src/shaders/liquids/liquid_math.glslinc"
const GRID_INCLUDE := "res://src/shaders/liquids/liquid_grid.glslinc"
const FLOAT_FIXTURES: PackedStringArray = ["float_by_mix.glsl", "float_by_dot.glsl", "float_sized_type.glsl", "float_image.glsl"]
const INTEGER_FIXTURES: PackedStringArray = ["routines_only.glsl", "integer_only.glsl"]
const WRONG_HASH_FIXTURE := "wrong_include_hash.glsl"
## The line a stage carries for each file it includes (ruling R92 of the
## liquids plan's ledger, 2026-11-11; include_stamp): this prefix, the
## file's name as the #include has it, a blank and the md5 of the file's
## text. Godot does not import a stage again when only a file it includes
## changed (measured, 4.6.2), and it does when the stage's own text
## changed: with the line, a changed include is a changed line in every
## stage that includes it, so the next import compiles those stages again
## by itself, and the guard tells a stage that was not brought up to date
## by comparing texts, with no file time read anywhere (a touch of the
## include, or a branch switched away and back, changes no text).
const STAMP_PREFIX := "// include-hash "
## SPIR-V (the Khronos specification, 2.3 and 3.32.6): a module is 32-bit
## words, five of header, the first the magic number, then instructions,
## each led by a word that holds its length in words in its high half and
## its opcode in its low half; OpTypeFloat, opcode 22, declares a float
## type, and no float value, vector, matrix, image or constant exists in
## a module without one. A module holds what its stage can execute: the
## compiler leaves out a function nothing calls (measured: a float
## function planted in the include and called by no one adds no float
## type), which is why the routines' fixture calls every routine. The
## scan and its constants are the loader's (LiquidShaders.
## spirv_float_types, plan Task 18): the guard reads the modules the
## import compiled and the loader the module it compiles at run time,
## with the one function.
const SPIRV_MAGIC := LiquidShaders.SPIRV_MAGIC
const SPIRV_OP_TYPE_FLOAT := LiquidShaders.SPIRV_OP_TYPE_FLOAT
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
## vector; 10 and 11 some of GLSL's float helpers, built-ins that have no
## integer form and turn an integer argument into a float without a float
## being named (int(sqrt(n)) converts on the way in and on the way out),
## and the bit casts between a word and a float. The integer vectors
## (ivec2, uvec3) and the integer built-ins (min, max, abs, clamp,
## umulExtended and the rest) pass: no boundary stands before the vec of
## ivec2, and none of them is listed. The list is the early failure that
## names a line, not the closure: float arithmetic that names nothing
## here (mix or dot on integer operands, a sized float type, a float
## image) passes it and is caught by the SPIR-V guard, which needs no
## list.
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
#include "v1.5/liquid_math.glslinc"  // float 1.5 vec2 in a comment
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
## The seam of the GPU solver (liquids plan Task 21a's fix round 1, the
## review of the split's S2; the closing minors' B2): the device is the
## frame's (liquid_gpu_frame.gd) and the shader loader's
## (liquid_shaders.gd, which compiles on a device it is handed), and
## nothing of the frame's own state is reached from outside it. SEAM_DIR
## is the directory walked, with every directory under it. SEAM_DEVICE_FILES
## are the two files whose code may name the device: its class, or the
## call that makes one (a device held under an inferred type names no
## class). No file's code reaches a private member of another object at
## all (SEAM_PRIVATE_PATTERNS: a name, a dot and an underscore, but for
## `self`), which holds the frame under whatever name a class keeps it;
## and none reaches one by its name as a text (SEAM_NAMED_PATTERNS: get,
## set or call with a text that begins with an underscore, written as a
## String or, with an ampersand before the quote, as a StringName
## literal), read on the line with its string literals kept.
const SEAM_DIR := "res://src/liquids/"
const SEAM_DEVICE_FILES: PackedStringArray = ["liquid_gpu_frame.gd", "liquid_shaders.gd"]
const SEAM_DEVICE_PATTERNS: PackedStringArray = ["\\bRenderingDevice\\b", "\\bcreate_local_rendering_device\\b"]
const SEAM_PRIVATE_PATTERNS: PackedStringArray = ["\\w(?<!\\bself)\\._[a-z]"]
const SEAM_NAMED_PATTERNS: PackedStringArray = ["\\.(get|set|call|callv|get_indexed|set_indexed|call_deferred|set_deferred)\\(\\s*&?[\"']_"]
## The frame's seam for a test (LiquidGpuFrame's header: the reads to come
## that are spared, failed or stale, and the waits to come that are taken
## for waits that gave up), by its members' names as whole words: they
## stand in no line of src but in the frame's own file, read on the line
## with its string literals kept (the tests review's Minor 10 of the
## safety item's part 2). SEAM_SRC is the directory walked, with every
## directory under it; SEAM_FRAME_FILE the one file of SEAM_DIR that may
## hold them.
const SEAM_SRC := "res://src/"
const SEAM_FRAME_FILE := "liquid_gpu_frame.gd"
const SEAM_TEST_NAMES_PATTERNS: PackedStringArray = ["\\b_(spared|failing|stale|giving_up)\\b"]
## The bridge's seam for a test (LiquidBridge._never_rests: the build
## made at every tick, the reference of the differential tests of the
## bridge at rest; plan Task 22b of 2026-11-15), by its name as a whole
## word: it stands in no line of src but in the bridge's own file, read
## on the line with its string literals kept, and there in two lines
## alone, its declaration, false, and the build's one read of it.
## BRIDGE_FILE is that file, under SOURCE_DIR.
const BRIDGE_FILE := "liquid_bridge.gd"
const BRIDGE_SEAM_PATTERNS: PackedStringArray = ["\\b_never_rests\\b"]
const BRIDGE_SEAM_LINES: PackedStringArray = ["var _never_rests := false", "rested = identity and not _never_rests"]
## The writes of the liquid owner (the same task: the bridge knows the
## cells that hold liquid because nothing but its build enters a
## liquid-owned portion): an assignment of OWNER_LIQUID to a slot's
## owner, the array named as the world names it (owner) or as the
## build's loop names its local for it (own_a), and a call of one of the
## world's writers that names it. LIQUID_WRITE_LINES are the three lines
## of src that may, in the file's order (the first and the second direct
## entry of the build's step 3, and _add_liquid's add), and
## LIQUID_WRITE_HEADS the functions of the bridge that hold them, line
## for line.
const LIQUID_WRITE_PATTERNS: PackedStringArray = [
	"\\b(owner|own_a)\\[[^\\]]*\\]\\s*=\\s*(CellWorld\\.)?OWNER_LIQUID\\b",
	"\\b(add_portion|add_with_energy|move_owner)\\(.*\\bOWNER_LIQUID\\b",
]
const LIQUID_WRITE_LINES: PackedStringArray = [
	"own_a[base + n] = CellWorld.OWNER_LIQUID",
	"own_a[base + held] = CellWorld.OWNER_LIQUID",
	"var slot := world.add_with_energy(cell, sub, amount, CellWorld.OWNER_LIQUID, energy)",
]
const LIQUID_WRITE_HEADS: PackedStringArray = ["func build(", "func build(", "func _add_liquid("]
## The approximate comparison, the float helpers' tolerance test and the
## absolute difference that a tolerance test is built on.
const TOLERANCE_PATTERNS: PackedStringArray = ["\\bis_equal_approx\\b", "\\bnear\\(", "\\babsf\\("]
## The warning suppression CLAUDE.md forbids and design D5 keeps forbidden.
const IGNORE_PATTERNS: PackedStringArray = ["@warning_ignore\\b"]
## Where it is forbidden: every script of the project (the owner's word of
## 2026-12-28, when the six suppressions of the legacy scene's src/main.gd
## were removed), walked with every directory under each root; and scripts
## the walk must be seen to reach, one of each root and of each part the
## guard named before it walked the whole.
const IGNORE_ROOTS: PackedStringArray = ["res://src/", "res://tests/", "res://tools/"]
const IGNORE_MUST_SCAN: PackedStringArray = [
	"src/main.gd", "src/cells/cell_tick.gd", "src/liquids/liquid_state.gd", "src/liquids/twin/stage_jacobi.gd",
	"src/simulation/mediator.gd", "tests/unit/test_static_guards.gd", "tests/integration/run_integration_tests.gd",
	"tools/convert_substance_data.gd",
]
## The stateless guard (settling plan Task 1): a stage is a function of the
## state, so no source of the liquid solver keeps a static variable but the
## frame's nonce (STATIC_VAR_ALLOWED, a finding's label and code), and no
## source of the solver or of the cell world reads the
## process environment. STATELESS_DIRS are walked with every directory
## under them.
const STATIC_VAR_PATTERNS: PackedStringArray = ["\\bstatic\\s+var\\b"]
const ENVIRONMENT_PATTERNS: PackedStringArray = ["\\bOS\\s*\\.\\s*(get|has)_environment\\b"]
const STATIC_VAR_ALLOWED: PackedStringArray = ["liquids/liquid_gpu_frame.gd", "static var _nonce := 0"]
const STATELESS_DIRS: PackedStringArray = ["res://src/liquids/", "res://src/cells/"]
## The project setting of D5: 0 is Ignore for a GDScript warning.
const INTEGER_DIVISION_SETTING := "debug/gdscript/warnings/integer_division"
## The props guard (pass-speed design 2026-12-28, 5.4; ledger ruling
## PS-R17): the file that declares the columns of CellProps and is the one
## allowed to write them, the roots walked, the three columns the heat pass
## reads (which the columns read off PROPS_FILE must include), the methods
## that change an array, and scripts the walk must be seen to reach.
const PROPS_FILE := "res://src/cells/cell_props.gd"
const PROPS_ROOTS: PackedStringArray = ["res://src/", "res://tools/"]
const PROPS_HEAT_COLUMNS: PackedStringArray = ["conductivity_q", "heat_capacity_q", "density_q"]
const PROPS_MUTATORS: PackedStringArray = [
	"fill", "set", "resize", "append", "append_array", "push_back", "insert", "remove_at", "clear", "sort", "reverse",
	"erase", "push_front", "pop_back", "pop_front", "pop_at", "shuffle", "assign",
]
const PROPS_MUST_SCAN: PackedStringArray = [
	"src/cells/heat_pass.gd", "src/cells/gas_field.gd", "src/cells/cell_tick.gd", "tools/convert_substance_data.gd",
]

## The markers' guard (pass-speed design 2026-12-28, section 15; round 2's
## R2-L14): the directory whose scripts it reads, the start of a marker
## line behind its indentation, and the marker lines of src/cells,
## `file: text`, each file's lines under the forms or the places outside
## them whose copies they mark (_test_in_place_copies_listed names those
## places).
const IN_PLACE_DIR := "res://src/cells/"
const IN_PLACE_PREFIX := "# In place:"
const IN_PLACE_COPIES: PackedStringArray = [
	# gas_advection.gd: form F2, advection's listing and rise
	"gas_advection.gd: # In place: the chunk test (active or marked)",
	"gas_advection.gd: # In place: the origin test (free or pile)",
	"gas_advection.gd: # In place: GasAdvection._feeding_slot",
	"gas_advection.gd: # In place: GasAdvection._lift",
	"gas_advection.gd: # In place: GasAdvection._feeding_slot",
	"gas_advection.gd: # In place: GasAdvection._lift",
	"gas_advection.gd: # In place: GasAdvection._set_carry",
	"gas_advection.gd: # In place: the chunk test (active or marked)",
	"gas_advection.gd: # In place: the origin test (free or pile)",
	# gas_advection.gd: form F11, the rise's feeding test in its walk
	"gas_advection.gd: # In place: GasAdvection._feeding_slot",
	"gas_advection.gd: # In place: GasAdvection._lift",
	"gas_advection.gd: # In place: GasAdvection._feeding_slot",
	"gas_advection.gd: # In place: GasAdvection._lift",
	# gas_advection.gd: form F2, advection's listing and rise
	"gas_advection.gd: # In place: GasAdvection._set_carry",
	"gas_advection.gd: # In place: GasAdvection._lift",
	# gas_displacement.gd: form F1, the displacement by arrays
	"gas_displacement.gd: # In place: the exit's test",
	"gas_displacement.gd: # In place: the exit's test",
	# gas_field.gd: rule W5, the refresh walks (refresh_cell, then refresh_list), and form F6, the bodies' flood fill
	"gas_field.gd: # In place: CellWorld.gas_quantity",
	"gas_field.gd: # In place: GasField.density_index_of",
	"gas_field.gd: # In place: GasPass._sole_gas",
	"gas_field.gd: # In place: CellWorld.body_coverage",
	"gas_field.gd: # In place: CellWorld.room",
	"gas_field.gd: # In place: CellWorld.is_room_taking",
	"gas_field.gd: # In place: CellWorld.powder_amount",
	"gas_field.gd: # In place: CellWorld.owner_amount",
	"gas_field.gd: # In place: GasField.perm_of",
	"gas_field.gd: # In place: CellWorld.liquid_amount",
	"gas_field.gd: # In place: GasPass._sole_gas",
	"gas_field.gd: # In place: CellWorld.room",
	"gas_field.gd: # In place: GasField.kind_of",
	"gas_field.gd: # In place: GasField.capacity_of",
	"gas_field.gd: # In place: GasField.density_index_of",
	"gas_field.gd: # In place: GasField.perm_of",
	"gas_field.gd: # In place: CellWorld.mass_of",
	"gas_field.gd: # In place: CellWorld.thermal_mass",
	"gas_field.gd: # In place: CellWorld.thermal_mass_of",
	"gas_field.gd: # In place: CellWorld.gas_quantity",
	"gas_field.gd: # In place: GasField.density_index_of",
	"gas_field.gd: # In place: GasPass._sole_gas",
	"gas_field.gd: # In place: CellWorld.body_coverage",
	"gas_field.gd: # In place: CellWorld.room",
	"gas_field.gd: # In place: CellWorld.is_room_taking",
	"gas_field.gd: # In place: CellWorld.powder_amount",
	"gas_field.gd: # In place: CellWorld.owner_amount",
	"gas_field.gd: # In place: GasField.perm_of",
	"gas_field.gd: # In place: CellWorld.liquid_amount",
	"gas_field.gd: # In place: GasPass._sole_gas",
	"gas_field.gd: # In place: CellWorld.room",
	"gas_field.gd: # In place: CellWorld.thermal_mass",
	"gas_field.gd: # In place: GasField.kind_of",
	"gas_field.gd: # In place: GasField._kind_from",
	"gas_field.gd: # In place: GasField.tau_of",
	"gas_field.gd: # In place: CellWorld.e_ambient",
	"gas_field.gd: # In place: GasField.capacity_of",
	"gas_field.gd: # In place: GasField.density_index_of",
	"gas_field.gd: # In place: GasField._density_from",
	"gas_field.gd: # In place: GasField.perm_of",
	"gas_field.gd: # In place: GasField._perm_from",
	"gas_field.gd: # In place: the neighbour's scan (right)",
	"gas_field.gd: # In place: the neighbour's scan (down)",
	"gas_field.gd: # In place: the neighbour's scan (left)",
	"gas_field.gd: # In place: the neighbour's scan (up)",
	# gas_pass.gd: form F4's links and form F8, diffusion's walk
	"gas_pass.gd: # In place: GasPass._list_link",
	"gas_pass.gd: # In place: GasPass._list_link",
	"gas_pass.gd: # In place: GasPass._list_link",
	"gas_pass.gd: # In place: GasPass._list_link",
	"gas_pass.gd: # In place: GasPass._diffuses",
	"gas_pass.gd: # In place: GasPass._list_diffusion",
	"gas_pass.gd: # In place: GasPass._diffuses",
	"gas_pass.gd: # In place: GasPass._list_diffusion",
	"gas_pass.gd: # In place: GasPass._diffuses",
	"gas_pass.gd: # In place: ChunkSleep.is_active",
	"gas_pass.gd: # In place: GasPass._list_diffusion",
	"gas_pass.gd: # In place: GasPass._diffuses",
	"gas_pass.gd: # In place: ChunkSleep.is_active",
	"gas_pass.gd: # In place: GasPass._list_diffusion",
	"gas_pass.gd: # In place: GasPass._diffuses",
	# gas_pooling.gd: form F4's pooling, the surplus and the delivery
	"gas_pooling.gd: # In place: CellWorld.thermal_mass_fine_of",
	"gas_pooling.gd: # In place: CellWorld.energy_share",
	"gas_pooling.gd: # In place: CellWorld.thermal_mass_fine",
	"gas_pooling.gd: # In place: CellWorld.thermal_mass_fine_of",
	"gas_pooling.gd: # In place: GasPooling._pool_index",
	"gas_pooling.gd: # In place: CellWorld.compact",
	"gas_pooling.gd: # In place: GasPooling._note_change",
	"gas_pooling.gd: # In place: GasPooling._pool_total",
	"gas_pooling.gd: # In place: GasPooling._note_change",
	"gas_pooling.gd: # In place: GasPooling._deliver",
	"gas_pooling.gd: # In place: GasPooling._pool_thermal_mass",
	"gas_pooling.gd: # In place: CellWorld.thermal_mass_fine_of",
	"gas_pooling.gd: # In place: CellWorld.add_portion",
	"gas_pooling.gd: # In place: CellWorld.find_portion",
	"gas_pooling.gd: # In place: CellWorld.thermal_mass_fine_of",
	# heat_pass.gd: form F3, heat's pairs' walk
	"heat_pass.gd: # In place: CellWorld.thermal_mass",
	"heat_pass.gd: # In place: CellWorld.thermal_mass_of",
	"heat_pass.gd: # In place: CellWorld.mass_of",
	"heat_pass.gd: # In place: CellWorld.thermal_mass",
	"heat_pass.gd: # In place: CellWorld.thermal_mass_of",
	"heat_pass.gd: # In place: CellWorld.mass_of",
	# heat_pass.gd: form F10, a pair's clamp before its conductivities
	"heat_pass.gd: # In place: the pair's flux (the clamp in the rate's place)",
	# heat_pass.gd: form F3, heat's pairs' walk (its conductivity)
	"heat_pass.gd: # In place: CellWorld.conductivity_of",
	# liquid_bridge.gd: forms F1 (the build's entries, its drop, the blob's test) and F5 (the apply), the
	# condition at the head of the build's two direct entries and _drop_liquid's whole-cell drop
	"liquid_bridge.gd: # In place: LiquidBridge._take",
	"liquid_bridge.gd: # In place: LiquidBridge._enter_escaped",
	"liquid_bridge.gd: # In place: LiquidBridge._enter_overflow",
	"liquid_bridge.gd: # In place: the entry into an empty cell",
	"liquid_bridge.gd: # In place: LiquidBridge._enter_slots",
	"liquid_bridge.gd: # In place: LiquidBridge._take",
	"liquid_bridge.gd: # In place: LiquidBridge._add_liquid",
	"liquid_bridge.gd: # In place: CellWorld.add_with_energy",
	"liquid_bridge.gd: # In place: CellWorld.add_portion",
	"liquid_bridge.gd: # In place: CellWorld.find_portion",
	"liquid_bridge.gd: # In place: LiquidBridge._changed",
	"liquid_bridge.gd: # In place: LiquidBridge._enter_slots",
	"liquid_bridge.gd: # In place: LiquidBridge._take",
	"liquid_bridge.gd: # In place: LiquidBridge._add_liquid",
	"liquid_bridge.gd: # In place: CellWorld.add_with_energy",
	"liquid_bridge.gd: # In place: CellWorld.add_portion",
	"liquid_bridge.gd: # In place: CellWorld.find_portion",
	"liquid_bridge.gd: # In place: LiquidBridge._note_fill",
	"liquid_bridge.gd: # In place: LiquidBridge._note_portion",
	"liquid_bridge.gd: # In place: CellWorld.compact",
	"liquid_bridge.gd: # In place: LiquidBridge._changed",
	"liquid_bridge.gd: # In place: LiquidBridge._holds_liquid",
	"liquid_bridge.gd: # In place: CellWorld.thermal_mass_fine_of",
	"liquid_bridge.gd: # In place: CellWorld.thermal_mass_fine",
	"liquid_bridge.gd: # In place: CellWorld.liquid_fine_mass",
	"liquid_bridge.gd: # In place: CellWorld.liquid_energy_share",
	"liquid_bridge.gd: # In place: CellWorld.energy_share",
	"liquid_bridge.gd: # In place: CellWorld.liquid_energy_share",
	"liquid_bridge.gd: # In place: CellWorld.energy_share",
	"liquid_bridge.gd: # In place: LiquidBridge.is_obstacle",
	"liquid_bridge.gd: # In place: CellWorld.powder_amount",
	"liquid_bridge.gd: # In place: CellWorld.owner_amount",
	"liquid_bridge.gd: # In place: LiquidBridge._drop_liquid",
	"liquid_bridge.gd: # In place: CellWorld.thermal_mass_fine_of",
	"liquid_bridge.gd: # In place: CellWorld.thermal_mass_fine",
	"liquid_bridge.gd: # In place: CellWorld.liquid_fine_mass",
	"liquid_bridge.gd: # In place: CellWorld.compact",
	"liquid_bridge.gd: # In place: CellWorld.liquid_energy_share",
	"liquid_bridge.gd: # In place: CellWorld.energy_share",
	"liquid_bridge.gd: # In place: CellWorld.liquid_energy_share",
	"liquid_bridge.gd: # In place: CellWorld.energy_share",
	"liquid_bridge.gd: # In place: CellWorld.compact",
	"liquid_bridge.gd: # In place: CellWorld.liquid_fine_mass",
	"liquid_bridge.gd: # In place: CellWorld.compact",
	"liquid_bridge.gd: # In place: CellWorld.liquid_energy_share",
	"liquid_bridge.gd: # In place: CellWorld.energy_share",
	"liquid_bridge.gd: # In place: CellWorld.gas_quantity",
	"liquid_bridge.gd: # In place: CellWorld.room",
	"liquid_bridge.gd: # In place: CellWorld.is_room_taking",
	"liquid_bridge.gd: # In place: LiquidBridge._closes",
	"liquid_bridge.gd: # In place: CellWorld.room",
	"liquid_bridge.gd: # In place: LiquidBridge._merge_room_taking",
	"liquid_bridge.gd: # In place: LiquidBridge._merge_liquid",
	"liquid_bridge.gd: # In place: BridgeReadback.cell_fill_liquid",
	"liquid_bridge.gd: # In place: CellWorld.thermal_mass_fine_of",
	# powder_pass.gd: form F9, the fall and the roll
	"powder_pass.gd: # In place: CellWorld.is_powder",
	"powder_pass.gd: # In place: CellWorld.is_powder",
	# powder_pass.gd: form F12, the speed factor in one walk of the target
	"powder_pass.gd: # In place: PowderPass._speed_factor",
	"powder_pass.gd: # In place: CellWorld.body_coverage",
	"powder_pass.gd: # In place: CellWorld.room",
	"powder_pass.gd: # In place: CellWorld.room_taking_density",
	"powder_pass.gd: # In place: CellWorld.is_room_taking",
	"powder_pass.gd: # In place: CellWorld.mass_of",
	"powder_pass.gd: # In place: CellWorld.carrier_amount",
	"powder_pass.gd: # In place: CellWorld.carrier_mass",
	"powder_pass.gd: # In place: PowderPass._lightest_powder_slot",
	"powder_pass.gd: # In place: CellWorld.is_powder",
	"powder_pass.gd: # In place: PowderPass._speed_factor",
	"powder_pass.gd: # In place: PowderPass._sinks",
	"powder_pass.gd: # In place: CellWorld.liquid_density",
	"powder_pass.gd: # In place: CellWorld.room",
	"powder_pass.gd: # In place: PowderPass._speed_factor",
]


static func run_tests() -> Array:
	return [
		_test_no_floats_in_update_path(),
		_test_no_frame_loop_accumulator(),
		_test_liquids_shaders_integer_only(),
		_test_liquids_spirv_no_float_type(),
		_test_liquids_shared_functions_one_text(),
		_test_liquids_device_seam(),
		_test_liquids_seam_names_in_the_frame_alone(),
		_test_bridge_seam_in_the_bridge_alone(),
		_test_liquid_portions_entered_by_the_build_alone(),
		_test_no_tolerances_in_cell_tests(),
		_test_integer_division_off_no_warning_ignore(),
		_test_spawn_no_limit_named_by_no_source(),
		_test_liquids_hold_no_static_state(),
		_test_props_columns_written_by_cell_props_alone(),
		_test_in_place_copies_listed(),
		_test_in_place_no_near_miss(),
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


static func text_of(line: String) -> String:
	## The line with its comment dropped and its string literals kept:
	## everything up to the first # outside a literal ("..." or '...', a
	## backslash escaping the next character). For the one rule that reads
	## a literal's text (the seam's SEAM_NAMED_PATTERNS).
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
	return line.substr(0, i)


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


static func text_findings(text: String, patterns: PackedStringArray, label: String) -> PackedStringArray:
	## The same on a GDScript line with its string literals kept (text_of).
	var kept := PackedStringArray()
	for line in text.split("\n"):
		kept.append(text_of(line))
	return _findings_in(kept, patterns, label)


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


static func scan_dir(dir_path: String, prefix: String, skip: PackedStringArray, patterns: PackedStringArray, label_prefix: String = "",
		keep_strings: bool = false) -> Dictionary:
	## Scans every .gd file of the directory whose name starts with prefix
	## and is not in skip; returns the findings, each labelled label_prefix
	## and the file's name, and the names scanned. The patterns are read
	## on each line's code (findings), or, with keep_strings, on the line
	## with its string literals kept (text_findings).
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for file_name in _files(dir_path, ".gd"):
		if not file_name.begins_with(prefix) or skip.has(file_name):
			continue
		var text := FileAccess.get_file_as_string(dir_path + file_name)
		scanned.append(file_name)
		var label := label_prefix + file_name
		found.append_array(text_findings(text, patterns, label) if keep_strings else findings(text, patterns, label))
	return {"found": found, "scanned": scanned}


static func dirs_under(dir_path: String) -> PackedStringArray:
	## The directory and every directory under it, each with its closing
	## slash, the directory first and the others in the order a walk by
	## sorted names finds them; none when the directory cannot be opened.
	var dirs := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return dirs
	dirs.append(dir_path)
	var names := dir.get_directories()
	names.sort()
	for sub in names:
		dirs.append_array(dirs_under(dir_path + sub + "/"))
	return dirs


static func scan_shaders(dir_path: String, patterns: PackedStringArray) -> Dictionary:
	## Scans every stage (.glsl) and every include (.glslinc) of the
	## directory as GLSL, none skipped; returns the findings and the names
	## scanned, the stages first.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for extension: String in [STAGE_EXTENSION, INCLUDE_EXTENSION]:
		for file_name in _files(dir_path, extension):
			var text := FileAccess.get_file_as_string(dir_path + file_name)
			scanned.append(file_name)
			found.append_array(glsl_findings(text, patterns, file_name))
	return {"found": found, "scanned": scanned}


static func _error_line(text: String) -> String:
	## The line of an error text that says what is wrong: the first that
	## holds ERROR (the compiler's own lines), else the first that is not
	## empty.
	var first := ""
	for line in text.split("\n"):
		var stripped := line.strip_edges()
		if stripped.contains("ERROR"):
			return stripped
		if first.is_empty():
			first = stripped
	return first


static func module_findings(file: RDShaderFile, label: String) -> PackedStringArray:
	## What keeps an imported shader file from being an integer compute
	## stage, "label: reason" each: no file, an import error, no compiled
	## version, and for each version a compile error, no compute module, a
	## module that is not SPIR-V, or a module that declares a float type. A
	## file that did not compile is a finding, never a pass.
	var found := PackedStringArray()
	if file == null:
		found.append("%s: no imported shader file" % label)
		return found
	if not file.base_error.is_empty():
		found.append("%s: did not import: %s" % [label, _error_line(file.base_error)])
		return found
	var versions := file.get_version_list()
	if versions.is_empty():
		found.append("%s: holds no compiled version" % label)
	for version in versions:
		var named := label if String(version).is_empty() else "%s[%s]" % [label, version]
		var spirv := file.get_spirv(version)
		if not spirv.compile_error_compute.is_empty():
			found.append("%s: does not compile: %s" % [named, _error_line(spirv.compile_error_compute)])
		elif spirv.bytecode_compute.is_empty():
			found.append("%s: holds no compute module" % named)
		else:
			var floats := LiquidShaders.spirv_float_types(spirv.bytecode_compute)
			if floats < 0:
				found.append("%s: its compute module is not SPIR-V" % named)
			elif floats > 0:
				found.append("%s: declares %d float type(s) (OpTypeFloat) in its SPIR-V" % [named, floats])
	return found


static func glsl_functions(text: String) -> PackedStringArray:
	## The names of the functions a GLSL text defines at its top level: a
	## line of code that begins, unindented, with a return type (void, bool,
	## int, uint or an integer or bool vector), a name and an opening
	## parenthesis. main is one of them where it is defined.
	var names := PackedStringArray()
	var definition := RegEx.create_from_string("^(?:void|bool|int|uint|[iub]vec[234])\\s+(\\w+)\\s*\\(")
	for code in glsl_code_lines(text):
		var found := definition.search(code)
		if found != null:
			names.append(found.get_string(1))
	return names


static func glsl_function_texts(text: String) -> Dictionary:
	## The top-level functions a GLSL text defines, name -> the
	## definition's text: from the line that opens it (glsl_functions'
	## shape) to the first line after it that is a closing brace alone, or
	## that opening line alone when it ends on a closing brace (a function
	## of one line); the lines as they are, comments included, without
	## their trailing blanks.
	var texts := {}
	var definition := RegEx.create_from_string("^(?:void|bool|int|uint|[iub]vec[234])\\s+(\\w+)\\s*\\(")
	var lines := text.split("\n")
	var codes := glsl_code_lines(text)
	var n := 0
	while n < lines.size():
		var found := definition.search(codes[n])
		if found == null:
			n += 1
			continue
		var held := PackedStringArray([lines[n].strip_edges(false, true)])
		var last := n
		if not codes[n].strip_edges().ends_with("}"):
			last = n + 1
			while last < lines.size():
				held.append(lines[last].strip_edges(false, true))
				if codes[last].strip_edges(false, true) == "}":
					break
				last += 1
		texts[found.get_string(1)] = "\n".join(held)
		n = last + 1
	return texts


static func shared_function_faults(texts_by_file: Dictionary) -> PackedStringArray:
	## "name is defined in a and b with two texts" for every function,
	## main aside, that two of the given GLSL texts (file name -> text)
	## define differently, each pair of files once, the files in the
	## dictionary's order.
	var faults := PackedStringArray()
	var first_file := {}
	var first_text := {}
	for file_name: String in texts_by_file:
		var functions := glsl_function_texts(texts_by_file[file_name])
		for function_name: String in functions:
			if function_name == "main":
				continue
			if not first_file.has(function_name):
				first_file[function_name] = file_name
				first_text[function_name] = functions[function_name]
			elif functions[function_name] != first_text[function_name]:
				faults.append("%s is defined in %s and %s with two texts" % [function_name, first_file[function_name], file_name])
	return faults


static func shared_function_names(texts_by_file: Dictionary) -> PackedStringArray:
	## The functions, main aside, that more than one of the given GLSL
	## texts define, sorted.
	var seen := {}
	for file_name: String in texts_by_file:
		for function_name: String in glsl_function_texts(texts_by_file[file_name]):
			if function_name != "main":
				seen[function_name] = int(seen.get(function_name, 0)) + 1
	var names := PackedStringArray()
	for function_name: String in seen:
		if int(seen[function_name]) > 1:
			names.append(function_name)
	names.sort()
	return names


static func uncalled(routines_text: String, caller_text: String) -> PackedStringArray:
	## The functions routines_text defines that caller_text's code never
	## calls (no `name(` in it): what the caller's module would not hold.
	var missing := PackedStringArray()
	var code := "\n".join(glsl_code_lines(caller_text))
	for function_name in glsl_functions(routines_text):
		if RegEx.create_from_string("\\b%s\\s*\\(" % function_name).search(code) == null:
			missing.append(function_name)
	return missing


static func text_md5(text: String) -> String:
	## The md5 of a text, in hex, with its line ends read as "\n" (every
	## carriage return is dropped first, so a checkout that rewrites the
	## line ends hashes alike): the hash a stage's line holds for a file it
	## includes.
	return text.replace("\r", "").md5_text()


static func include_stamp(include_name: String, include_text: String) -> String:
	## The line a stage carries for a file it includes (STAMP_PREFIX): the
	## prefix, the file's name as the #include has it, a blank and
	## text_md5 of the file's text.
	return "%s%s %s" % [STAMP_PREFIX, include_name, text_md5(include_text)]


static func stamp_fault(stage_text: String, include_name: String, include_text: String) -> String:
	## "" when the stage's text holds one line for include_name (a line
	## that, blanks aside, begins with the prefix, the name and a blank)
	## and that line is include_stamp of the include's text as given; else
	## what is wrong and what to write, worded to follow the stage's name:
	## no such line, more than one, or a line that names another text.
	var wanted := include_stamp(include_name, include_text)
	var lead := "%s%s " % [STAMP_PREFIX, include_name]
	var held := PackedStringArray()
	for line in stage_text.split("\n"):
		var stripped := line.strip_edges()
		if stripped.begins_with(lead):
			held.append(stripped)
	if held.is_empty():
		return "includes %s and holds no line `%s`: add it under the #include (a stage names the text of each file it includes, so that a changed include changes the stage's text and the import compiles the stage again)" % [include_name, wanted]
	if held.size() > 1:
		return "holds %d lines that begin `%s`: keep one, `%s`" % [held.size(), lead.strip_edges(), wanted]
	if held[0] != wanted:
		return "its line `%s` does not name the text of %s as it is: change the line to `%s` and import the project again (the stage's text changes with the line, so the import compiles the stage again)" % [held[0], include_name, wanted]
	return ""


static func staleness(recorded_md5: String, source_md5: String, stage_text: String, includes: Dictionary) -> PackedStringArray:
	## Why an import cannot be taken for the compiled form of its stage,
	## by content alone (ruling R92): nothing when it can. `includes` maps
	## the name of each file the stage includes (LiquidShaders.includes_of)
	## to that file's text, or to null when the file cannot be read. For
	## each, in the stage's order: it cannot be read, or it holds an
	## #include of its own (refused: Godot's importer and the loader
	## resolve a stage's own include lines alone, so the file named there
	## would reach no compile and no content line would cover it; Task
	## 18's fix round 1), or the stage's line for it is missing, doubled or
	## names another text (stamp_fault); then, when the md5 the import
	## recorded is not the stage's md5 now, that the stage changed after it
	## was imported. Godot does not import a stage again
	## when only a file it includes changed (measured, 4.6.2) and does when
	## the stage's text changed: a stage whose every line names its
	## include's text and whose text is the one the import compiled was
	## compiled with that include, provided the line was not written
	## before the include was (the one order this cannot tell: a line
	## given a hash, an import, and only then the include given the text of
	## that hash). No file time is an input: a touch of the include, or a
	## branch switched away and back, changes none of these texts.
	var faults := PackedStringArray()
	for include_name: String in includes:
		var held: Variant = includes[include_name]
		if not held is String:
			faults.append("includes %s, which cannot be read" % include_name)
			continue
		var include_text: String = held
		var nested := LiquidShaders.includes_of(include_text)
		if not nested.is_empty():
			faults.append("includes %s, which includes %s: an include holds no #include of its own" % [include_name, ", ".join(nested)])
			continue
		var fault := stamp_fault(stage_text, include_name, include_text)
		if not fault.is_empty():
			faults.append(fault)
	if recorded_md5 != source_md5:
		faults.append("changed after it was imported: import the project again")
	return faults


static func stage_findings(path: String) -> PackedStringArray:
	## What keeps the .glsl file at path from being vouched for as an
	## integer compute stage, "file name: reason" each: it is not imported,
	## its import is not the compiled form of its text and of its
	## includes' texts (staleness, by content), or its imported shader
	## file has a finding (module_findings). Read without a device: the
	## import compiles every .glsl of the project, with its includes
	## resolved.
	var label := path.get_file()
	var not_imported := PackedStringArray(["%s: is not imported: import the project (godot --headless --import --path .)" % label])
	var record := ConfigFile.new()
	if not FileAccess.file_exists(path + ".import") or record.load(path + ".import") != OK:
		return not_imported
	var dest := String(record.get_value("remap", "path", ""))
	var sums := ConfigFile.new()
	if dest.is_empty() or not FileAccess.file_exists(dest) or sums.load(dest.get_basename() + ".md5") != OK:
		return not_imported
	var stage_text := FileAccess.get_file_as_string(path)
	var includes := {}
	for include_name in LiquidShaders.includes_of(stage_text):
		var include_path := include_name if include_name.begins_with("res://") else path.get_base_dir().path_join(include_name).simplify_path()
		includes[include_name] = null
		if FileAccess.file_exists(include_path):
			includes[include_name] = FileAccess.get_file_as_string(include_path)
	var stale := staleness(String(sums.get_value("", "source_md5", "")), FileAccess.get_md5(path), stage_text, includes)
	if not stale.is_empty():
		var found := PackedStringArray()
		for fault in stale:
			found.append("%s: %s" % [label, fault])
		return found
	return module_findings(load(path) as RDShaderFile, label)


static func scan_stages(dir_path: String) -> Dictionary:
	## The stage_findings of every stage (.glsl) of the directory, none
	## skipped; returns the findings and the names checked.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for file_name in _files(dir_path, STAGE_EXTENSION):
		scanned.append(file_name)
		found.append_array(stage_findings(dir_path + file_name))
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


static func scan_tree(root: String, patterns: PackedStringArray) -> Dictionary:
	## Scans every .gd file of the directory and of every directory under
	## it, none skipped; returns the findings and the files scanned, each
	## labelled with its path under res://.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for dir_path in dirs_under(root):
		var label := dir_path.trim_prefix("res://")
		var scan := scan_dir(dir_path, "", PackedStringArray(), patterns, label)
		var dir_found: PackedStringArray = scan["found"]
		var dir_scanned: PackedStringArray = scan["scanned"]
		found.append_array(dir_found)
		for file_name in dir_scanned:
			scanned.append(label + file_name)
	return {"found": found, "scanned": scanned}


static func _test_no_frame_loop_accumulator() -> Dictionary:
	## Liquids design 3: the legacy scene's accumulator and MAX_SUBSTEPS
	## do not exist in the cell world or the liquid solver (FRAME_LOOP_
	## PATTERNS, read on each code line, comments and strings left out).
	## Every file of src/cells, the sandbox and the cadence among them
	## (no allowlist: the sandbox is where a frame loop would stand), and
	## of src/liquids and src/liquids/twin: no finding. The fixtures, one
	## finding each: "const MAX_SUBSTEPS := 3", "const GRID_MAX_SUBSTEPS :=
	## 3", "var _grid_accumulator := 0" and "_t += delta"; and none for
	## "var delta := p_new - cur" (the Jacobi's difference), "const
	## SUBSTEPS_PER_TICK := 12" and the comment "## the face accumulator
	## of B3". Break: a cap or an accumulator of the frame's time written
	## into the sandbox, the cadence or the tick.
	var scan := scan_dir(SOURCE_DIR, "", PackedStringArray(), FRAME_LOOP_PATTERNS)
	var found: PackedStringArray = scan["found"]
	var scanned: PackedStringArray = scan["scanned"]
	var liquids := scan_liquids(FRAME_LOOP_PATTERNS)
	var liquid_found: PackedStringArray = liquids["found"]
	var liquid_scanned: PackedStringArray = liquids["scanned"]
	found.append_array(liquid_found)
	var rejects: Array[int] = [
		findings("const MAX_SUBSTEPS := 3\n", FRAME_LOOP_PATTERNS, "fixture").size(),
		findings("const GRID_MAX_SUBSTEPS := 3\n", FRAME_LOOP_PATTERNS, "fixture").size(),
		findings("var _grid_accumulator := 0\n", FRAME_LOOP_PATTERNS, "fixture").size(),
		findings("\t_t += delta\n", FRAME_LOOP_PATTERNS, "fixture").size(),
	]
	var passes := findings("\tvar delta := p_new - cur\nconst SUBSTEPS_PER_TICK := 12\n## the face accumulator of B3\n",
		FRAME_LOOP_PATTERNS, "fixture").size()
	var witnesses := (scanned.has("cells_sandbox.gd") and scanned.has("sandbox_cadence.gd") and scanned.has("cell_tick.gd")
		and liquid_scanned.has("liquid_substep_driver.gd") and liquid_scanned.has("liquid_twin_solver.gd"))
	var ok := found.is_empty() and rejects == [1, 1, 1, 1] and passes == 0 and witnesses
	var msg := ("expected no finding in the %d files of src/cells and the %d of src/liquids and src/liquids/twin (the sandbox, "
		+ "the cadence, the tick, the substep driver and the twin solver among them: %s), the fixtures [1, 1, 1, 1] and the "
		+ "clean fixture 0; got %d finding(s): %s; fixtures %s, clean %d") % [
			scanned.size(), liquid_scanned.size(), str(witnesses), found.size(), "; ".join(found), str(rejects), passes]
	return H.result("guard_no_frame_loop_accumulator", ok, msg)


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
	## liquid_twin_solver.gd, stage_jacobi.gd and the settle stage's
	## stage_settle.gd and settle_potential.gd (settling design 2026-11-23,
	## 10.4's last line) are among the liquid files scanned. The scanner
	## proves itself: `var x := a * 0.5` is rejected,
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
		and liquid_scanned.has("liquid_shaders.gd") and liquid_scanned.has("liquid_twin_solver.gd") and liquid_scanned.has("stage_jacobi.gd")
		and liquid_scanned.has("stage_settle.gd") and liquid_scanned.has("settle_potential.gd"))
	var ok := found.is_empty() and rejects and passes and witnesses and scanned.size() > 0
	var msg := "expected no finding in %d scanned files of src/cells (cell_props.gd among them) and %d of src/liquids and src/liquids/twin (liquid_state.gd, liquid_gpu_solver.gd, liquid_shaders.gd, liquid_twin_solver.gd, stage_jacobi.gd, stage_settle.gd and settle_potential.gd among them: %s), the fixtures rejected (%s) and the clean fixture passed (%s); got %d finding(s): %s" % [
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
	## or from a float; no stage (.glsl) and no include (.glslinc) is
	## skipped (no allowlist) and liquid_math.glslinc is among those
	## scanned, as are the settle stage's plan and include (the flat law's
	## liq_settle_plan.glsl, amendment 3's Task F8, and liquid_settle.glslinc;
	## the first law's liq_settle.glsl from the settling plan's Task 19 until
	## Task F9). The patterns are the early failure that names a line; the
	## exact check is guard_liquids_spirv_no_float_type. The scanner proves
	## itself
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
		and scanned.has("liquid_math.glslinc") and scanned.has("liq_settle_plan.glsl") and scanned.has("liquid_settle.glslinc")
		and GLSL_HELPER_NAMES.size() == 26)
	var msg := "expected no finding in the %d stage and include file(s) of %s (liquid_math.glslinc among them, and the settle stage's liq_settle_plan.glsl and liquid_settle.glslinc), every rejected line found by its own pattern (%d lines and 26 helpers) with no pattern left unproven, the clean fixture passed and the finding of the numbered fixture on line 3; got %d finding(s): %s; missed %s; unproven patterns %s; clean fixture findings %s; numbered %s" % [
		scanned.size(), SHADER_DIR, GLSL_REJECTED.size(), found.size(), "; ".join(found), str(missed), str(unproven), str(clean), str(numbered)]
	return H.result("guard_liquids_shaders_integer_only", ok, msg)


static func _spirv(instructions: Array[int]) -> PackedByteArray:
	## A SPIR-V module by hand: the header (the magic number, version 1.0,
	## generator 0, bound 10, schema 0) and the given instruction words.
	var words := PackedInt32Array([SPIRV_MAGIC, 0x00010000, 0, 10, 0])
	for word in instructions:
		words.append(word)
	return words.to_byte_array()


static func _shader_file(bytecode: PackedByteArray, compile_error: String, version: StringName = &"") -> RDShaderFile:
	## A shader file as the import would leave it, built by hand: one
	## version holding a compute module and a compile error text.
	var spirv := RDShaderSPIRV.new()
	spirv.bytecode_compute = bytecode
	spirv.compile_error_compute = compile_error
	var file := RDShaderFile.new()
	file.set_bytecode(spirv, version)
	return file


static func _test_liquids_spirv_no_float_type() -> Dictionary:
	## The exact shader guard (liquids design 2026-11-02, section 2's
	## anti-goal; ruling R90 of the plan's ledger, Task 17's fix round 1):
	## no stage of src/shaders/liquids compiles to a SPIR-V module that
	## declares a float type. The text patterns name a line and cannot be
	## complete (mix or dot on integer operands, a sized float type and a
	## float image name none of them); a module with no OpTypeFloat holds
	## no float value of any kind, whatever the source called it. The
	## module is the one Godot's import compiled, read from the imported
	## shader file with no device, so the check runs in the headless suite
	## after an import.
	##
	## spirv_float_types, on modules written by hand (the header's five
	## words, then instructions led by length << 16 | opcode): OpTypeInt is
	## 4 << 16 | 21 = 262_165 with its id, width and signedness; OpTypeFloat
	## 3 << 16 | 22 = 196_630 with its id and width; OpConstant 4 << 16 | 43
	## = 262_187 with a type, an id and a literal. The header alone and an
	## integer type alone count 0; an int and a float 1; a 32-bit and a
	## 64-bit float 2; an integer constant whose literal is 196_630, the
	## very word that leads a float type, counts 0, since the walk steps by
	## lengths and never reads an operand as an instruction, and 1 with a
	## float type after it. No module, -1: no bytes, four words, the
	## header and one byte more, a first word that is not the magic number,
	## an instruction of length 0, one whose length of five runs past its
	## two operands.
	##
	## module_findings, on shader files built by hand: none at all, one
	## whose import failed, one with no version, a compile error (the
	## compiler's ERROR line is quoted), no compute module, bytes that are
	## no SPIR-V, a float module, an integer module (no finding), and a
	## file of two versions of which the one named lit holds the float. A
	## stage that did not compile is a finding, never a pass.
	##
	## LiquidShaders.includes_of (the loader's reading of a stage's include
	## lines, the one the guard uses too), include_stamp, stamp_fault and
	## staleness, the two facts an import is trusted on, both read from
	## texts and neither from a file's time (ruling R92): the import
	## compiled this stage's text (the md5 it recorded is the file's md5
	## now), and that text names, in one line per file it includes, the
	## hash of the file's text as it is (Godot does not import a stage
	## again when only its include changed, and does when the stage's own
	## text changed, which the line makes it do). A comment that ends on a
	## quoted include names none, an indented directive names its file. The line for a file m.glslinc whose text
	## is "abc" is "// include-hash m.glslinc
	## 900150983cd24fb0d6963f7d28e17f72" (the md5 of "abc", RFC 1321's test
	## suite); carriage returns do not change it ("a\rbc\r" hashes alike),
	## and "abc" with a line break is another text
	## (0bee89b07a248e27c83fc3d5951213c1). A stage with that line and the
	## recorded md5 of its text has no fault; another recorded md5 reads
	## "changed after it was imported"; the include's text changed to
	## "abc\n" reads that the line does not name the text and gives the
	## line to write; a stage with no line, with the line twice, with the
	## line of another file only (n.glslinc) or of a longer name
	## (m.glslinc2) is told what to add or keep; an indented line counts;
	## of two includes the one whose text changed is named; an include
	## that cannot be read is named; a stage that includes nothing needs
	## no line; and a stage that changed after its import and whose
	## include changed too is told both, the line first. An include that
	## includes another file is refused (Task 18's fix round 1): Godot's
	## importer and the loader resolve a stage's own include lines alone,
	## so the file named inside an include would reach no compile and no
	## content line would cover it; a stage whose include m.glslinc holds
	## `#include "n.glslinc"` reads "includes m.glslinc, which includes
	## n.glslinc: an include holds no #include of its own", whatever its
	## line for m.glslinc says. No time is an
	## argument of staleness, and the guard's own code names
	## get_modified_time nowhere: a touched include is a text unchanged.
	##
	## glsl_functions and uncalled, which keep the routines' fixture whole:
	## the compiler leaves a function nothing calls out of the module, so
	## the fixture's main must call every function the includes define. Of
	## a text that defines `uint twice(uint x)`, `void pair(...)` and an
	## indented local `uint q = f(x);`, the functions are twice and pair; a
	## caller that calls twice, names a variable pair and calls pair only
	## in a comment leaves pair uncalled. The real directory holds three
	## includes today, the shared routines (liquid_math.glslinc: seventeen
	## functions since plan Task 20, udivmod64_32, udiv64_32, mul64, shr64
	## and mul_shr among them, with carry_of, the hash's three and the
	## ambient energy's two), the grid as every stage reads it
	## (liquid_grid.glslinc:
	## kept, stencil, side_type, cell_of_particle and rests_in_medium among
	## its ten) and the readback buffer as the boundary's stages write it
	## (liquid_readback.glslinc, plan Task 21a: merge_index, the buffer's
	## places, the solute claims' helpers); no count is pinned, so a function added with its call in
	## the fixture passes, and neither is the number of includes: the
	## fixture must name every .glslinc of the directory and call every
	## function of each.
	##
	## stage_findings, on files: the two integer fixtures (the stages'
	## shared code compiled on its own through the importer's #include,
	## and integer_only.glsl with its integer mix and integer sampler)
	## have no finding, the routines' fixture carrying the line for each
	## of its includes; wrong_include_hash.glsl, an integer stage that
	## compiles, whose line for the include holds thirty-two zeros, is
	## rejected with the line it holds and the line to write, the hash of
	## the include as it is; each of the four float fixtures
	## passes every text pattern and is rejected for the one float type its
	## module declares; the include itself, which no importer claims, is
	## not a stage. And the real directory: every .glsl of
	## src/shaders/liquids is checked and none has a finding. Break: count
	## integer types (every module has one), scan every word, take a
	## module that did not compile or was not imported for a pass, trust an
	## import whose stage changed since or whose stage names another text
	## than its include holds, read a file's time (a touch then fails a
	## stage that is up to date), or skip a stage.
	var op_int := (4 << 16) | 21
	var op_float := (3 << 16) | SPIRV_OP_TYPE_FLOAT
	var op_constant := (4 << 16) | 43
	var int_type: Array[int] = [op_int, 1, 32, 1]
	var float_type: Array[int] = [op_float, 2, 32]
	var double_type: Array[int] = [op_float, 3, 64]
	var constant: Array[int] = [op_constant, 1, 4, op_float]
	var header_and_a_byte := _spirv([])
	header_and_a_byte.append(0)
	var counts: Array[int] = [
		LiquidShaders.spirv_float_types(_spirv([])), LiquidShaders.spirv_float_types(_spirv(int_type)), LiquidShaders.spirv_float_types(_spirv(int_type + float_type)),
		LiquidShaders.spirv_float_types(_spirv(float_type + double_type)), LiquidShaders.spirv_float_types(_spirv(int_type + constant)),
		LiquidShaders.spirv_float_types(_spirv(int_type + constant + float_type)),
		LiquidShaders.spirv_float_types(PackedByteArray()), LiquidShaders.spirv_float_types(PackedInt32Array([SPIRV_MAGIC, 0x00010000, 0, 10]).to_byte_array()),
		LiquidShaders.spirv_float_types(header_and_a_byte), LiquidShaders.spirv_float_types(PackedInt32Array([0x03022307, 0x00010000, 0, 10, 0]).to_byte_array()),
		LiquidShaders.spirv_float_types(_spirv([SPIRV_OP_TYPE_FLOAT, 2, 32])), LiquidShaders.spirv_float_types(_spirv([(5 << 16) | SPIRV_OP_TYPE_FLOAT, 2, 32])),
	]
	var expected_counts: Array[int] = [0, 0, 1, 2, 0, 1, -1, -1, -1, -1, -1, -1]

	var cases: Array[Array] = []
	var failed_import := RDShaderFile.new()
	failed_import.base_error = "Text was found that does not belong to a valid section: void f() {"
	var two_versions := _shader_file(_spirv(int_type), "")
	var lit := RDShaderSPIRV.new()
	lit.bytecode_compute = _spirv(int_type + float_type)
	two_versions.set_bytecode(lit, &"lit")
	var zeros := PackedByteArray()
	zeros.resize(24)
	cases.append(["no file", ["x.glsl: no imported shader file"], module_findings(null, "x.glsl")])
	cases.append(["a failed import", ["x.glsl: did not import: Text was found that does not belong to a valid section: void f() {"],
		module_findings(failed_import, "x.glsl")])
	cases.append(["no version", ["x.glsl: holds no compiled version"], module_findings(RDShaderFile.new(), "x.glsl")])
	cases.append(["a compile error", ["x.glsl: does not compile: ERROR: 0:9: 'y' : undeclared identifier"], module_findings(
		_shader_file(PackedByteArray(), "Failed parse:\nERROR: 0:9: 'y' : undeclared identifier \nERROR: 1 compilation errors.  No code generated.\n"), "x.glsl")])
	cases.append(["no compute module", ["x.glsl: holds no compute module"], module_findings(_shader_file(PackedByteArray(), ""), "x.glsl")])
	cases.append(["bytes that are no module", ["x.glsl: its compute module is not SPIR-V"], module_findings(_shader_file(zeros, ""), "x.glsl")])
	cases.append(["a float module", ["x.glsl: declares 1 float type(s) (OpTypeFloat) in its SPIR-V"],
		module_findings(_shader_file(_spirv(int_type + float_type), ""), "x.glsl")])
	cases.append(["two float types", ["x.glsl: declares 2 float type(s) (OpTypeFloat) in its SPIR-V"],
		module_findings(_shader_file(_spirv(float_type + double_type), ""), "x.glsl")])
	cases.append(["an integer module", [], module_findings(_shader_file(_spirv(int_type + constant), ""), "x.glsl")])
	cases.append(["two versions", ["x.glsl[lit]: declares 1 float type(s) (OpTypeFloat) in its SPIR-V"], module_findings(two_versions, "x.glsl")])

	cases.append(["includes", ["liquid_math.glslinc", "res://src/shaders/liquids/other.glslinc"], LiquidShaders.includes_of(
		"#[compute]\n#version 450\n// a comment that quotes one: #include \"quoted.glslinc\"\n#include \"liquid_math.glslinc\"\n    #include \"res://src/shaders/liquids/other.glslinc\"  \nvoid main() {}\n")])
	cases.append(["no include", [], LiquidShaders.includes_of("#[compute]\n#version 450\nvoid main() {}\n")])
	var abc := "// include-hash m.glslinc 900150983cd24fb0d6963f7d28e17f72"
	var abc_broken := "// include-hash m.glslinc 0bee89b07a248e27c83fc3d5951213c1"
	var head := "#[compute]\n#version 450\n#include \"m.glslinc\"\n"
	var body := "void main() {}\n"
	var stamped := head + abc + "\n" + body
	var changed := "changed after it was imported: import the project again"
	var no_line := "includes m.glslinc and holds no line `%s`: add it under the #include (a stage names the text of each file it includes, so that a changed include changes the stage's text and the import compiles the stage again)"
	var other_text := "its line `%s` does not name the text of %s as it is: change the line to `%s` and import the project again (the stage's text changes with the line, so the import compiles the stage again)"
	cases.append(["the line for a text", [abc], [include_stamp("m.glslinc", "abc")]])
	cases.append(["carriage returns do not change the line", [abc], [include_stamp("m.glslinc", "a\rbc\r")]])
	cases.append(["another text, another line", [abc_broken], [include_stamp("m.glslinc", "abc\n")]])
	cases.append(["a fresh import", [], staleness("aa", "aa", stamped, {"m.glslinc": "abc"})])
	cases.append(["a changed stage", [changed], staleness("aa", "ab", stamped, {"m.glslinc": "abc"})])
	cases.append(["a changed include", [other_text % [abc, "m.glslinc", abc_broken]], staleness("aa", "aa", stamped, {"m.glslinc": "abc\n"})])
	cases.append(["no line", [no_line % abc], staleness("aa", "aa", head + body, {"m.glslinc": "abc"})])
	cases.append(["the line twice", ["holds 2 lines that begin `// include-hash m.glslinc`: keep one, `%s`" % abc],
		staleness("aa", "aa", head + abc + "\n" + abc_broken + "\n" + body, {"m.glslinc": "abc"})])
	cases.append(["the line of another file", [no_line % abc],
		staleness("aa", "aa", head + "// include-hash n.glslinc 900150983cd24fb0d6963f7d28e17f72\n" + body, {"m.glslinc": "abc"})])
	cases.append(["the line of a longer name", [no_line % abc],
		staleness("aa", "aa", head + "// include-hash m.glslinc2 900150983cd24fb0d6963f7d28e17f72\n" + body, {"m.glslinc": "abc"})])
	cases.append(["an indented line", [], staleness("aa", "aa", head + "    " + abc + "  \n" + body, {"m.glslinc": "abc"})])
	cases.append(["the second include changed", [other_text % ["// include-hash b.glslinc 900150983cd24fb0d6963f7d28e17f72", "b.glslinc",
		"// include-hash b.glslinc 0bee89b07a248e27c83fc3d5951213c1"]], staleness("aa", "aa",
		"#include \"a.glslinc\"\n// include-hash a.glslinc 900150983cd24fb0d6963f7d28e17f72\n#include \"b.glslinc\"\n// include-hash b.glslinc 900150983cd24fb0d6963f7d28e17f72\n",
		{"a.glslinc": "abc", "b.glslinc": "abc\n"})])
	cases.append(["an include that cannot be read", ["includes m.glslinc, which cannot be read"], staleness("aa", "aa", stamped, {"m.glslinc": null})])
	cases.append(["no include, no line", [], staleness("aa", "aa", "#[compute]\n#version 450\n" + body, {})])
	cases.append(["a changed stage whose include changed too", [other_text % [abc, "m.glslinc", abc_broken], changed],
		staleness("aa", "ab", stamped, {"m.glslinc": "abc\n"})])
	var nested := "int twice(int x) {\n    return 2 * x;\n}\n#include \"n.glslinc\"\n"
	cases.append(["an include that includes", ["includes m.glslinc, which includes n.glslinc: an include holds no #include of its own"],
		staleness("aa", "aa", head + include_stamp("m.glslinc", nested) + "\n" + body, {"m.glslinc": nested})])
	cases.append(["an include that quotes the directive in a comment", [],
		staleness("aa", "aa", head + include_stamp("m.glslinc", "// see #include \"n.glslinc\"\n") + "\n" + body,
			{"m.glslinc": "// see #include \"n.glslinc\"\n"})])
	var own_code := FileAccess.get_file_as_string(TEST_DIR + "test_static_guards.gd")
	cases.append(["no file time is read", [], findings(own_code, PackedStringArray(["\\bget_modified_time\\b"]), "test_static_guards.gd")])

	for fixture in INTEGER_FIXTURES:
		cases.append([fixture, [], stage_findings(FIXTURE_DIR + fixture)])
	var include_text := FileAccess.get_file_as_string(MATH_INCLUDE)
	cases.append([WRONG_HASH_FIXTURE, ["%s: %s" % [WRONG_HASH_FIXTURE, other_text % [
		"// include-hash %s 00000000000000000000000000000000" % MATH_INCLUDE, MATH_INCLUDE, include_stamp(MATH_INCLUDE, include_text)]]],
		stage_findings(FIXTURE_DIR + WRONG_HASH_FIXTURE)])
	var text_passes := PackedStringArray()
	for fixture in FLOAT_FIXTURES:
		cases.append([fixture, ["%s: declares 1 float type(s) (OpTypeFloat) in its SPIR-V" % fixture], stage_findings(FIXTURE_DIR + fixture)])
		var text := FileAccess.get_file_as_string(FIXTURE_DIR + fixture)
		if not text.is_empty() and glsl_findings(text, GLSL_PATTERNS, fixture).is_empty():
			text_passes.append(fixture)
	var defines := "// a comment: uint hidden(uint x) {\nuint twice(uint x) {\n    uint q = f(x);\n    return q * 2u;\n}\nvoid pair(uint a, out uint b) {\n    b = a;\n}\n"
	cases.append(["the functions of a text", ["twice", "pair"], glsl_functions(defines)])
	cases.append(["a function the caller leaves out", ["pair"], uncalled(defines, "void main() {\n    // pair(1u, x) in a comment\n    uint pair = twice (3u);\n}\n")])
	var fixture_text := FileAccess.get_file_as_string(FIXTURE_DIR + ROUTINES_FIXTURE)
	var directory_includes := PackedStringArray()
	var routines := PackedStringArray()
	for include_file in _files(SHADER_DIR, INCLUDE_EXTENSION):
		directory_includes.append(SHADER_DIR + include_file)
		var routines_text := FileAccess.get_file_as_string(SHADER_DIR + include_file)
		routines.append_array(glsl_functions(routines_text))
		cases.append(["functions of %s the fixture does not call" % include_file, [], uncalled(routines_text, fixture_text)])
	var math_routines := glsl_functions(FileAccess.get_file_as_string(MATH_INCLUDE))
	var grid_routines := glsl_functions(FileAccess.get_file_as_string(GRID_INCLUDE))
	var routines_read := (math_routines.size() >= 11 and math_routines.has("udivmod64_32") and math_routines.has("udiv64_32")
		and math_routines.has("mul64") and math_routines.has("shr64") and math_routines.has("mul_shr")
		and grid_routines.size() >= 10 and grid_routines.has("kept") and grid_routines.has("stencil") and grid_routines.has("side_type")
		and grid_routines.has("cell_of_particle") and grid_routines.has("rests_in_medium"))
	var fixture_includes := LiquidShaders.includes_of(fixture_text)
	fixture_includes.sort()
	cases.append(["the routines fixture's includes, every include of the directory", directory_includes, fixture_includes])
	cases.append(["the include is no stage", ["liquid_math.glslinc: is not imported: import the project (godot --headless --import --path .)"],
		stage_findings(SHADER_DIR + "liquid_math.glslinc")])

	var wrong := PackedStringArray()
	for row in cases:
		var expected := PackedStringArray(row[1])
		var got := PackedStringArray(row[2])
		if got != expected:
			wrong.append("%s: expected %s, got %s" % [row[0], str(expected), str(got)])
	var scan := scan_stages(SHADER_DIR)
	var found: PackedStringArray = scan["found"]
	var checked: PackedStringArray = scan["scanned"]
	var ok := (counts == expected_counts and wrong.is_empty() and text_passes == FLOAT_FIXTURES and FLOAT_FIXTURES.size() == 4
		and routines_read and found.is_empty() and checked == _files(SHADER_DIR, STAGE_EXTENSION) and checked.has("liq_settle_plan.glsl")
		and directory_includes.has(SHADER_DIR + "liquid_settle.glslinc"))
	var msg := "expected the float type counts %s of the twelve modules by hand, the %d cases of module_findings, includes_of, include_stamp, staleness, glsl_functions, uncalled and stage_findings as written (the two integer fixtures with no finding, the fixture whose line names another text than its include holds told the line to write, the four float fixtures each rejected for one float type and passed by every text pattern, every function of every include of the directory called by the routines' fixture, which names each of them, an include that includes refused, no file time read by the guard), at least eleven routines read from the shared routines and ten from the grid's include, and no finding in the %d stage(s) of %s, every .glsl of it checked (liq_settle_plan.glsl among them, and liquid_settle.glslinc among the includes the fixture names: the settling plan's Task 19, amendment 3's Task F9); got counts %s, %d wrong: %s; fixtures the text patterns pass %s; routines %s; %d finding(s): %s; checked %s" % [
		str(expected_counts), cases.size(), checked.size(), SHADER_DIR, str(counts), wrong.size(), "; ".join(wrong), str(text_passes),
		str(routines), found.size(), "; ".join(found), str(checked)]
	return H.result("guard_liquids_spirv_no_float_type", ok, msg)


static func _test_liquids_shared_functions_one_text() -> Dictionary:
	## One rule, one text, one place (liquids plan Task 18 and its fix
	## round 1). A stage is one file and GLSL has no call across files, so
	## what two stages need is written in a file both include: the shared
	## integer routines, which read no buffer, in liquid_math.glslinc
	## (shr64 and mul_shr among them, which three stages and two once held
	## a copy of each), and the grid as every stage reads it in
	## liquid_grid.glslinc: the push block, the scales, and the twin's
	## shared predicates, LiqWallZero's kept, side_type, u_kept and v_kept
	## ("the faces are exactly the v faces stage 4 kept, read by stage 4's
	## own predicate"), LiquidState's cell_of_particle, LiqP2g's stencil
	## and LiqBuoyancy's support predicate. Until the fix round each such
	## function was written once per stage and this guard held the copies
	## to one text; it now holds that there is no copy: no function, main
	## aside, is defined by two files of src/shaders/liquids, stages and
	## includes alike, so a stage that needs a function of another stage
	## takes it from an include or moves it there. The readers prove
	## themselves on texts written here: glsl_function_texts reads a
	## function of several lines to its closing brace, a function of one
	## line, and not a definition inside a comment; of two files that
	## define `kept` alike the shared names are [kept] and there is no
	## fault of text; with `||` turned into `&&` in the second the fault
	## names the function and both files; a third file that differs is
	## named against the first; main may differ; a function only one file
	## defines is shared by none. And the real directory: no function is
	## defined by two of its files, the includes are among the files read,
	## and kept and shr64 are where the stages get them, in the grid's
	## include and in the shared routines. Break: give liq_divergence a
	## shr64 of its own again, or define kept in a new stage instead of
	## turning the include's section on.
	var kept := "bool kept(int a, int b) {\n    return (a == 1 || b == 1) && a != 2 && b != 2;\n}\n"
	var one_line := "uint one() { return 1u; }\n"
	var a := "// bool hidden(int a) {\n" + kept + one_line + "void main() {\n    int n = 1;\n}\n"
	var b := kept + "void main() {\n    int n = 2;\n}\nint alone(int x) {\n    return x;\n}\n"
	var b_other := b.replace("||", "&&")
	var cases: Array[Array] = []
	var read := glsl_function_texts(a)
	var read_names := PackedStringArray()
	for function_name: String in read:
		read_names.append(function_name)
	cases.append(["the functions of a text", ["kept", "one", "main"], read_names])
	cases.append(["a function of several lines", [kept.strip_edges()], [read.get("kept", "")]])
	cases.append(["a function of one line", [one_line.strip_edges()], [read.get("one", "")]])
	cases.append(["two files alike", [], shared_function_faults({"a.glsl": a, "b.glsl": b})])
	cases.append(["the second file differs", ["kept is defined in a.glsl and b.glsl with two texts"], shared_function_faults({"a.glsl": a, "b.glsl": b_other})])
	cases.append(["a third file differs", ["kept is defined in a.glsl and c.glsl with two texts"],
		shared_function_faults({"a.glsl": a, "b.glsl": b, "c.glsl": b_other})])
	cases.append(["the functions two files share", ["kept"], shared_function_names({"a.glsl": a, "b.glsl": b})])
	cases.append(["a function one file defines is shared by none", [], shared_function_names({"a.glsl": a, "c.glsl": "int alone(int x) {\n    return x;\n}\n"})])
	var files := {}
	for extension: String in [STAGE_EXTENSION, INCLUDE_EXTENSION]:
		for file_name in _files(SHADER_DIR, extension):
			files[file_name] = FileAccess.get_file_as_string(SHADER_DIR + file_name)
	var shared := shared_function_names(files)
	var found := shared_function_faults(files)
	var in_grid := glsl_functions(files.get(GRID_INCLUDE.get_file(), ""))
	var in_math := glsl_functions(files.get(MATH_INCLUDE.get_file(), ""))
	var wrong := PackedStringArray()
	for row in cases:
		var expected := PackedStringArray(row[1])
		var got := PackedStringArray(row[2])
		if got != expected:
			wrong.append("%s: expected %s, got %s" % [row[0], str(expected), str(got)])
	var ok := (wrong.is_empty() and found.is_empty() and shared.is_empty() and in_grid.has("kept") and in_math.has("shr64")
		and files.size() > _files(SHADER_DIR, INCLUDE_EXTENSION).size() and _files(SHADER_DIR, INCLUDE_EXTENSION).size() > 0)
	var msg := "expected the %d cases of glsl_function_texts, shared_function_faults and shared_function_names as written, and no function that two of the %d stage and include files of %s define, kept defined in the grid's include and shr64 in the shared routines; got %d wrong: %s; %d finding(s): %s; defined by more than one file %s; kept in the grid's include %s, shr64 in the shared routines %s" % [
		cases.size(), files.size(), SHADER_DIR, wrong.size(), "; ".join(wrong), found.size(), "; ".join(found), str(shared),
		str(in_grid.has("kept")), str(in_math.has("shr64"))]
	return H.result("guard_liquids_shared_functions_one_text", ok, msg)


static func _test_liquids_device_seam() -> Dictionary:
	## The seam between the device and what is run on it is a law, not an
	## underscore (liquids plan Task 21a: the solver in two files, ruling
	## R106; its fix round 1, the review's S2; the closing minors' B2:
	## the rule, not one spelling of it). Until the split every method of
	## the solver could reach the device; since it, the frame
	## (LiquidGpuFrame) holds the device and its three doors take the wait
	## for it, and a class beside it reaches the device through a door or
	## not at all. Three things are held on every .gd file of src/liquids
	## and of every directory under it (dirs_under: the walk is recursive,
	## so a new directory there is walked as the twin's is; src/cells is
	## not walked, and neither is it by the float guard: the bridge names
	## no device today and nothing here would say so if it did):
	##   - no file but the frame and the shader loader names the device,
	##     its class RenderingDevice or the call that makes one,
	##     create_local_rendering_device (a class that held a device of
	##     its own, or took one as a parameter, would pass the gate by; a
	##     device held as `var _own := RenderingServer.
	##     create_local_rendering_device()` names no class);
	##   - no file's code reaches a private member of another object: a
	##     name, a dot and an underscore, `self` excepted (the buffers,
	##     the device and the flag of a submit that is out are the
	##     frame's; `_frame._rd` and the frame under another name, `gate
	##     := _frame` and then `gate._rd`, are one rule; the frame's own
	##     file is held to it too, for it reaches no other object's);
	##   - no file reaches a member by its name as a text that begins with
	##     an underscore: `_frame.get("_submitted")`, and the same name as
	##     a StringName literal, `_frame.get(&"_submitted")` (the review of
	##     Task 22a on the closing minors: one character from the first),
	##     read on the line with its string literals kept, since the
	##     scanner of code drops them.
	## The scanner proves itself on fixture lines: a member typed as the
	## device, a device taken as a parameter and a device made under an
	## inferred type are rejected, the class named in a comment or in a
	## message passes; `_frame._rd.sync()`, `_frame._buf[name]` and the two
	## lines that reach the frame's members under another name are rejected,
	## `_frame.settle()`, a member of one's own through `self` and a comment
	## that quotes `_frame._rd` pass; `get("_submitted")`, `set('_rd', null)`
	## and `get(&"_submitted")` are rejected, a dictionary's `get("carry")`
	## and its `get(&"rate_q")` pass; and the frame's members that put a
	## failed read at a read of the solver, a test's alone (ruling R140 of
	## 2026-11-12: _spared, _failing and _stale; and _giving_up, ruling
	## R154: the test below holds the four names in all of src), are
	## rejected like any other, by a dot (`_frame._failing = 1`,
	## `frame._stale = 2`) and by name (`set("_failing", 1)`,
	## `set(&"_stale", 2)`, `set("_spared", 3)`). The two files that may
	## name the device
	## are among those scanned for the other rules, the frame among them, and
	## every rule reads the solver, the substep driver and the readback's two
	## classes; src/liquids and its twin are both among the directories
	## walked. Break: give the solver a device of its own, read the frame's
	## buffers from the solver, or keep the frame under another name and reach
	## its members by that.
	var device_found := PackedStringArray()
	var private_found := PackedStringArray()
	var named_found := PackedStringArray()
	var scanned := PackedStringArray()
	var dirs := dirs_under(SEAM_DIR)
	for dir_path in dirs:
		var label := dir_path.trim_prefix("res://src/")
		var device_scan := scan_dir(dir_path, "", SEAM_DEVICE_FILES, SEAM_DEVICE_PATTERNS, label)
		var private_scan := scan_dir(dir_path, "", PackedStringArray(), SEAM_PRIVATE_PATTERNS, label)
		var named_scan := scan_dir(dir_path, "", PackedStringArray(), SEAM_NAMED_PATTERNS, label, true)
		var device_dir: PackedStringArray = device_scan["found"]
		var private_dir: PackedStringArray = private_scan["found"]
		var named_dir: PackedStringArray = named_scan["found"]
		var private_scanned: PackedStringArray = private_scan["scanned"]
		device_found.append_array(device_dir)
		private_found.append_array(private_dir)
		named_found.append_array(named_dir)
		scanned.append_array(private_scanned)
	var rejects: Array[int] = [
		findings("var _rd: RenderingDevice = null\n", SEAM_DEVICE_PATTERNS, "fixture").size(),
		findings("func run(rd: RenderingDevice) -> void:\n", SEAM_DEVICE_PATTERNS, "fixture").size(),
		findings("var _own := RenderingServer.create_local_rendering_device()\n", SEAM_DEVICE_PATTERNS, "fixture").size(),
		findings("\t_frame._rd.sync()\n", SEAM_PRIVATE_PATTERNS, "fixture").size(),
		findings("\tvar held: RID = _frame._buf[buffer_name]\n", SEAM_PRIVATE_PATTERNS, "fixture").size(),
		findings("\tvar gate := _frame\n\tgate._submitted = false\n\tgate._rd.sync()\n", SEAM_PRIVATE_PATTERNS, "fixture").size(),
		text_findings("\tvar out: bool = _frame.get(\"_submitted\")\n\t_frame.set('_rd', null)\n", SEAM_NAMED_PATTERNS, "fixture").size(),
		text_findings("\tvar out: bool = _frame.get(&\"_submitted\")\n", SEAM_NAMED_PATTERNS, "fixture").size(),
		findings("\t_frame._failing = 1\n\tframe._stale = 2\n", SEAM_PRIVATE_PATTERNS, "fixture").size(),
		text_findings("\t_frame.set(\"_failing\", 1)\n\t_frame.set(&\"_stale\", 2)\n\t_frame.set(\"_spared\", 3)\n", SEAM_NAMED_PATTERNS, "fixture").size(),
	]
	var passes: Array[int] = [
		findings("## LiquidSolver over a local RenderingDevice.\npush_error(\"no RenderingDevice\")\n", SEAM_DEVICE_PATTERNS, "fixture").size(),
		findings("\t_frame.settle()\n\t## not _frame._rd\n\tself._tick = other.tick_index\n", SEAM_PRIVATE_PATTERNS, "fixture").size(),
		text_findings("\tvar carry: int = spigot.get(\"carry\")\n\tvar rate: int = spigot.get(&\"rate_q\")\n\t## not _frame.get(\"_rd\")\n", SEAM_NAMED_PATTERNS,
			"fixture").size(),
	]
	var witnesses := (scanned.has("liquid_gpu_solver.gd") and scanned.has("liquid_substep_driver.gd") and scanned.has("liquid_readback_hold.gd")
		and scanned.has("liquid_readback_layout.gd") and scanned.has("liquid_shaders.gd") and scanned.has("liquid_gpu_frame.gd")
		and scanned.has("liquid_gpu_apply.gd") and scanned.has("stage_merge.gd") and dirs.has("res://src/liquids/")
		and dirs.has("res://src/liquids/twin/"))
	var ok := (device_found.is_empty() and private_found.is_empty() and named_found.is_empty() and rejects == [1, 1, 1, 1, 1, 2, 2, 1, 2, 3]
		and passes == [0, 0, 0] and witnesses)
	var msg := "expected no code line that names RenderingDevice or create_local_rendering_device outside %s, none that reaches a private member of another object and none that reaches a member by a text that begins with an underscore, in the %d files scanned of the %d directories %s (the solver, the frame, the apply, the substep driver, the readback's two classes and a twin stage among them: %s), the ten fixtures rejected (the three that hold two lines twice, the one that holds three thrice) and the three fixtures of comments, messages, doors, `self` and a dictionary's keys passed; got %d, %d and %d finding(s): %s %s %s; rejects %s, passes %s" % [
		str(SEAM_DEVICE_FILES), scanned.size(), dirs.size(), str(dirs), str(witnesses), device_found.size(), private_found.size(), named_found.size(),
		"; ".join(device_found), "; ".join(private_found), "; ".join(named_found), str(rejects), str(passes)]
	return H.result("guard_liquids_device_seam", ok, msg)


static func _test_liquids_seam_names_in_the_frame_alone() -> Dictionary:
	## The frame's seam for a test is the frame's alone, in all of src (the
	## tests review's Minor 10 of the safety item's part 2). The seam guard
	## above walks src/liquids and holds two spellings, a dot and a name
	## given to get, set or call as a literal; a line elsewhere under src
	## passed it (the sandbox will hold a solver outside src/liquids), and
	## so did a subscript, `_frame["_failing"] = 1`, and a name kept in a
	## variable. One rule closes all of them, as R152 (d) did for the
	## spawn's NO_LIMIT: the four names, _spared, _failing, _stale and
	## _giving_up, stand as whole words in no line of any .gd file under
	## res://src/, comments dropped and string literals kept, but in
	## liquid_gpu_frame.gd of src/liquids. The scanner proves itself on
	## fixture lines: the subscript, the name kept in a variable, the name
	## given to a call on another object and the dot are rejected, a line
	## each; a comment that names them, a local of another name
	## (`failing`, `stale_fill`, `my_failing`) and a longer name
	## (`_stale_count`) pass. Witnesses: the walk reads src/cells'
	## cell_tick.gd and src/liquids' solver, and the frame's own file does
	## hold the four names. Break: set the seam from the tick, or from the
	## solver by a subscript (a read of the device fails where no test
	## asked for it).
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	var dirs := dirs_under(SEAM_SRC)
	for dir_path in dirs:
		var skip := PackedStringArray([SEAM_FRAME_FILE]) if dir_path == SEAM_DIR else PackedStringArray()
		var scan := scan_dir(dir_path, "", skip, SEAM_TEST_NAMES_PATTERNS, dir_path.trim_prefix(SEAM_SRC), true)
		var found_dir: PackedStringArray = scan["found"]
		var scanned_dir: PackedStringArray = scan["scanned"]
		found.append_array(found_dir)
		for file_name in scanned_dir:
			scanned.append(dir_path.trim_prefix(SEAM_SRC) + file_name)
	var rejects: Array[int] = [
		text_findings("\t_frame[\"_failing\"] = 1\n", SEAM_TEST_NAMES_PATTERNS, "fixture").size(),
		text_findings("\tvar seam := \"_stale\"\n\tframe.set(seam, 2)\n", SEAM_TEST_NAMES_PATTERNS, "fixture").size(),
		text_findings("\tsolver.get(frame_member).set(&\"_giving_up\", 1)\n", SEAM_TEST_NAMES_PATTERNS, "fixture").size(),
		text_findings("\tframe._spared = 3\n", SEAM_TEST_NAMES_PATTERNS, "fixture").size(),
	]
	var passes := text_findings("\tvar failing := 3\n\t## _failing is the frame's\n\tvar stale_fill := my_failing + _stale_count\n", SEAM_TEST_NAMES_PATTERNS,
		"fixture").size()
	var frame_text := FileAccess.get_file_as_string(SEAM_DIR + SEAM_FRAME_FILE)
	var in_frame: Array[int] = []
	for seam_name: String in ["_spared", "_failing", "_stale", "_giving_up"]:
		var pattern := PackedStringArray(["\\b%s\\b" % seam_name])
		in_frame.append(1 if text_findings(frame_text, pattern, "frame").size() > 0 else 0)
	var witnesses := (scanned.has("cells/cell_tick.gd") and scanned.has("cells/liquid_bridge.gd") and scanned.has("liquids/liquid_gpu_solver.gd")
		and scanned.has("liquids/liquid_gpu_apply.gd") and scanned.has("liquids/twin/liquid_twin_solver.gd") and not scanned.has("liquids/" + SEAM_FRAME_FILE))
	var ok := found.is_empty() and rejects == [1, 1, 1, 1] and passes == 0 and in_frame == [1, 1, 1, 1] and witnesses
	var msg := "expected no line under %s but in %s%s that names _spared, _failing, _stale or _giving_up, in the %d files scanned of %d directories (the tick, the bridge, the solver, the apply and the twin among them: %s), the four fixtures rejected, the fixture of a comment and other names passed and the frame to hold the four names %s; got %d finding(s): %s; rejects %s, passes %d, the frame %s" % [
		SEAM_SRC, SEAM_DIR, SEAM_FRAME_FILE, scanned.size(), dirs.size(), str(witnesses), str([1, 1, 1, 1]), found.size(), "; ".join(found), str(rejects), passes,
		str(in_frame)]
	return H.result("guard_liquids_seam_names_in_the_frame_alone", ok, msg)


static func code_in(finding: String) -> String:
	## The code a finding quotes between its backticks ("label:line:
	## pattern in `code`").
	return finding.substr(finding.find("`") + 1).trim_suffix("`")


static func _test_bridge_seam_in_the_bridge_alone() -> Dictionary:
	## Plan Task 22b (ruling R132): LiquidBridge._never_rests, the seam by
	## which a test makes the bridge build at every tick, is set by no
	## source. The name stands as a whole word in no line of any .gd file
	## under res://src/, comments dropped and string literals kept, but
	## in liquid_bridge.gd of src/cells; and in that file in two lines
	## alone (BRIDGE_SEAM_LINES): its declaration, false, and the build's
	## one read of it, so the bridge itself does not assign it. The
	## scanner proves itself on fixture lines: an assignment through
	## another object, a set by the name as a text and as a StringName,
	## and the name kept in a variable are rejected, a line each; a
	## comment that names it, a local of another name and a longer name
	## pass. Witnesses: the walk reads the tick, the handoff pass and the
	## sandbox, and not the bridge's file. Break: set the seam from the
	## tick or from the sandbox (a pool at rest is then built at every
	## tick, the cost the task removed), or assign it in the bridge.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	var dirs := dirs_under(SEAM_SRC)
	for dir_path in dirs:
		var skip := PackedStringArray([BRIDGE_FILE]) if dir_path == SOURCE_DIR else PackedStringArray()
		var scan := scan_dir(dir_path, "", skip, BRIDGE_SEAM_PATTERNS, dir_path.trim_prefix(SEAM_SRC), true)
		var found_dir: PackedStringArray = scan["found"]
		var scanned_dir: PackedStringArray = scan["scanned"]
		found.append_array(found_dir)
		for file_name in scanned_dir:
			scanned.append(dir_path.trim_prefix(SEAM_SRC) + file_name)
	var in_bridge := PackedStringArray()
	for finding in text_findings(FileAccess.get_file_as_string(SOURCE_DIR + BRIDGE_FILE), BRIDGE_SEAM_PATTERNS, BRIDGE_FILE):
		in_bridge.append(code_in(finding))
	var rejects: Array[int] = [
		text_findings("\tt.bridge._never_rests = true\n", BRIDGE_SEAM_PATTERNS, "fixture").size(),
		text_findings("\tbridge.set(\"_never_rests\", true)\n", BRIDGE_SEAM_PATTERNS, "fixture").size(),
		text_findings("\tbridge.set(&\"_never_rests\", true)\n", BRIDGE_SEAM_PATTERNS, "fixture").size(),
		text_findings("\tvar seam := \"_never_rests\"\n", BRIDGE_SEAM_PATTERNS, "fixture").size(),
	]
	var passes := text_findings("\t## _never_rests is a test's\n\tvar never_rests := _never_rests_count\n", BRIDGE_SEAM_PATTERNS, "fixture").size()
	var witnesses := (scanned.has("cells/cell_tick.gd") and scanned.has("cells/handoff_pass.gd") and scanned.has("cells/cells_sandbox.gd")
		and scanned.has("liquids/liquid_gpu_solver.gd") and not scanned.has("cells/" + BRIDGE_FILE))
	var ok := found.is_empty() and in_bridge == BRIDGE_SEAM_LINES and rejects == [1, 1, 1, 1] and passes == 0 and witnesses
	var msg := "expected no line under %s but in cells/%s that names _never_rests, in the %d files scanned of %d directories (the tick, the handoff pass, the sandbox and the GPU solver among them: %s), the bridge to name it in the two lines %s alone, the four fixtures rejected and the fixture of a comment and other names passed; got %d finding(s): %s; the bridge's lines %s; rejects %s, passes %d" % [
		SEAM_SRC, BRIDGE_FILE, scanned.size(), dirs.size(), str(witnesses), str(BRIDGE_SEAM_LINES), found.size(), "; ".join(found), str(in_bridge),
		str(rejects), passes]
	return H.result("guard_bridge_seam_in_the_bridge_alone", ok, msg)


static func _test_liquid_portions_entered_by_the_build_alone() -> Dictionary:
	## Plan Task 22b: the bridge's build walks the cells its last build
	## left liquid in (LiquidBridge._liquid_cells) where it walked every
	## cell, which is complete only while nothing but the build enters a
	## liquid-owned portion. Every .gd file of res://src and of every
	## directory under it is read, a line's code alone: an assignment of
	## OWNER_LIQUID to a slot's owner (the array named owner, or own_a,
	## the name the build's loop gives its local for the world's owner
	## array) and a call of add_portion, add_with_energy or move_owner
	## that names OWNER_LIQUID stand in three lines of src
	## (LIQUID_WRITE_LINES), all in liquid_bridge.gd: two in the body of
	## build, the new portion of each of the two direct entries of its
	## step 3, and the third in the body of _add_liquid. The scanner
	## proves itself: an assignment, with and without the class's name
	## and through the build's local, and a call of each of the three
	## writers, one of them with a call among its arguments, are found; a
	## comparison of an owner with OWNER_LIQUID, a find_portion that
	## names it and a comment are not. What a guard of a name cannot see:
	## an assignment through a local of another name, one whose value
	## stands on another line than its array or comes in a variable, a
	## writer handed the owner in a variable (the paint's
	## add_with_energy, which CellTick reaches for the powder and the gas
	## owners alone: a liquid paint is a spawn request) and move_amount,
	## which keeps the owner of what it moves (each pass asks the owner
	## of a portion before it moves it); the differential tests of the
	## bridge at rest (test_liquid_bridge_rest.gd) hold the whole against
	## the bridge that walks every cell. Break: enter a liquid-owned
	## portion from a pass (the next build leaves it in the world, where
	## the bridge as it was dropped it).
	var found := PackedStringArray()
	var scanned := 0
	for dir in dirs_under(SEAM_SRC):
		var here := scan_dir(dir, "", PackedStringArray(), LIQUID_WRITE_PATTERNS, dir.trim_prefix(SEAM_SRC))
		var here_found: PackedStringArray = here["found"]
		var here_scanned: PackedStringArray = here["scanned"]
		found.append_array(here_found)
		scanned += here_scanned.size()
	var lines := PackedStringArray()
	var in_bridge := true
	for finding in found:
		lines.append(code_in(finding))
		in_bridge = in_bridge and finding.begins_with("cells/" + BRIDGE_FILE + ":")
	var bridge_text := FileAccess.get_file_as_string(SOURCE_DIR + BRIDGE_FILE)
	var in_bodies: Array[int] = []
	for k in range(LIQUID_WRITE_HEADS.size()):
		in_bodies.append(1 if LiquidTestHelpers.body_of(bridge_text, LIQUID_WRITE_HEADS[k]).contains(LIQUID_WRITE_LINES[k]) else 0)
	var rejects := findings("\tworld.owner[i] = CellWorld.OWNER_LIQUID\n\towner[base + s] = OWNER_LIQUID\n\tw.add_portion(w.idx(x, y), sub, q, CellWorld.OWNER_LIQUID)\n"
		+ "\tvar s := world.add_with_energy(dst, sub, m, OWNER_LIQUID, e)\n\tworld.move_owner(cell, s, CellWorld.OWNER_LIQUID)\n"
		+ "\town_a[base + n] = CellWorld.OWNER_LIQUID\n", LIQUID_WRITE_PATTERNS, "fixture").size()
	var passes := findings("\tif world.owner[i] == CellWorld.OWNER_LIQUID or owner[i] != OWNER_LIQUID:\n\tvar s := world.find_portion(cell, sub, CellWorld.OWNER_LIQUID)\n"
		+ "\t## add_portion(cell, sub, q, OWNER_LIQUID) is the build's\n", LIQUID_WRITE_PATTERNS, "fixture").size()
	var ok := lines == LIQUID_WRITE_LINES and in_bridge and in_bodies == [1, 1, 1] and rejects == 6 and passes == 0 and scanned > 20
	var msg := "expected the liquid owner written in three code lines of the %d sources under %s, %s, all in cells/%s, in the bodies of build, build and _add_liquid ([1, 1, 1]), the six fixture lines that write it found and the three that read or name it passed; got %d finding(s): %s; in the bodies %s; fixture %d and %d" % [
		scanned, SEAM_SRC, str(LIQUID_WRITE_LINES), BRIDGE_FILE, found.size(), "; ".join(found), str(in_bodies), rejects, passes]
	return H.result("guard_liquid_portions_entered_by_the_build_alone", ok, msg)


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


static func _test_spawn_no_limit_named_by_no_source() -> Dictionary:
	## LiqSpawn.NO_LIMIT, the limit that is none, stands in no code line
	## under src but its own definition (rulings R137, R149 and R152 of the
	## liquids plan's ledger; the tests' re-review of the safety item's
	## fix round, Minor 1): the whole expansion of a request list is asked
	## for by that name by the tests that hold the law, and a source that
	## named it would form a request of very many cells whole. The limit
	## is a required parameter, so no call can leave it out; this line
	## holds that none passes the one value that undoes it
	## (stage_spawn.gd's header says no source does). Every .gd file of
	## res://src and of every directory under it is read, a line's code
	## alone (comments and string literals removed): the one finding is
	## `const NO_LIMIT := -1` in stage_spawn.gd. The scanner proves itself:
	## a call that names it through the class and a bare use are found, a
	## comment that names it is not. What a guard of a name cannot see: a
	## negative literal passed in its place (expand takes any limit below
	## 0 as none); the name is what a caller that means it writes. Break:
	## ask for the whole expansion in a source.
	var patterns: PackedStringArray = ["\\bNO_LIMIT\\b"]
	var found := PackedStringArray()
	var scanned := 0
	for dir in dirs_under("res://src/"):
		var here := scan_dir(dir, "", PackedStringArray(), patterns, dir)
		var here_found: PackedStringArray = here["found"]
		var here_scanned: PackedStringArray = here["scanned"]
		found.append_array(here_found)
		scanned += here_scanned.size()
	var defined := (found.size() == 1 and found[0].begins_with("res://src/liquids/twin/stage_spawn.gd:")
		and found[0].ends_with("`const NO_LIMIT := -1`"))
	var rejects := findings("\tvar all := LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT)\n\tvar limit := NO_LIMIT\n", patterns, "fixture").size()
	var passes := findings("## the whole expansion, NO_LIMIT, is the tests'\n\tvar limit := s.free_slots()\n", patterns, "fixture").size()
	var ok := defined and rejects == 2 and passes == 0 and scanned > 20
	var msg := "expected NO_LIMIT in one code line of the %d sources under res://src, its definition in stage_spawn.gd, the two fixture lines that name it found and the comment passed; got %d finding(s): %s; fixture %d and %d" % [
		scanned, found.size(), "; ".join(found), rejects, passes]
	return H.result("guard_spawn_no_limit_named_by_no_source", ok, msg)


static func _test_integer_division_off_no_warning_ignore() -> Dictionary:
	## D5: the analyzer's INTEGER_DIVISION warning is off for the whole
	## project (project.godot holds debug/gdscript/warnings/integer_division
	## = 0, Ignore), and @warning_ignore appears in no script of the
	## project: none under src (the cell world, the liquid solver and its
	## twin, and since 2026-12-28 the legacy float game with src/main.gd),
	## none under tests and none under tools, every directory under each
	## walked and no file skipped: the warning is off by the setting, never
	## by a suppression. The walk is seen to reach the scripts of
	## IGNORE_MUST_SCAN. The scanner proves itself on
	## `@warning_ignore("integer_division")` while a comment naming it
	## passes. Break: set the warning back on, or suppress one in a pass,
	## in a twin stage or in src/main.gd.
	var setting: int = int(ProjectSettings.get_setting(INTEGER_DIVISION_SETTING, 1))
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for root in IGNORE_ROOTS:
		var scan := scan_tree(root, IGNORE_PATTERNS)
		var root_found: PackedStringArray = scan["found"]
		var root_scanned: PackedStringArray = scan["scanned"]
		found.append_array(root_found)
		scanned.append_array(root_scanned)
	var unreached := PackedStringArray()
	for path in IGNORE_MUST_SCAN:
		if not scanned.has(path):
			unreached.append(path)
	var rejects := findings("@warning_ignore(\"integer_division\")\nvar q := a / b\n", IGNORE_PATTERNS, "fixture").size() == 1
	var passes := findings("## never @warning_ignore here\n", IGNORE_PATTERNS, "fixture").is_empty()
	var ok := setting == 0 and found.is_empty() and rejects and passes and unreached.is_empty()
	var msg := "expected the setting at 0, no @warning_ignore in %d scanned scripts under src, tests and tools (each of %d named scripts among them), the fixture rejected (%s) and the comment fixture passed (%s); got setting %d, not reached: [%s], %d finding(s): %s" % [
		scanned.size(), IGNORE_MUST_SCAN.size(), str(rejects), str(passes), setting, ", ".join(unreached), found.size(), "; ".join(found)]
	return H.result("guard_integer_division_off_no_warning_ignore", ok, msg)


static func _test_liquids_hold_no_static_state() -> Dictionary:
	## The stateless guard (settling plan Task 1; liquids design 6.4's
	## premise of exact P5, a substep a pure function of the state): no
	## source of the liquid solver holds state outside the state. Every .gd
	## file of src/liquids and of every directory under it (src/liquids/twin
	## among them) is read, a line's code alone (comments and string
	## literals removed): `static var` stands in one code line, `static var
	## _nonce := 0` in liquids/liquid_gpu_frame.gd (the word chosen last for
	## a read or a build by any frame of the process, so that the words of
	## a read another frame made are no answer; it feeds no stage); so none
	## stands in a file of src/liquids/twin. And no code line under src/liquids, src/liquids/twin
	## or src/cells reads the process environment (OS.get_environment or
	## OS.has_environment): a switch set from outside the state would make a
	## stage a function of something no hash or save covers. The scanner
	## proves itself on two fixture strings: one with a static var, a
	## spaced `static  var`, a get_environment and a has_environment call,
	## each found; one with the names in a comment and in a message, a
	## plain var and a static func, none found. This guard is also what
	## cannot pass while a temporary switch of the settling plan's Task 14
	## (a static var set by the probe) stands. Break: keep a static var in a
	## twin stage, or read an environment variable in a pass.
	var found_static := PackedStringArray()
	var found_env := PackedStringArray()
	var scanned_liquids := PackedStringArray()
	var scanned_cells := 0
	for root in STATELESS_DIRS:
		for dir in dirs_under(root):
			var label := dir.trim_prefix("res://src/")
			var env := scan_dir(dir, "", PackedStringArray(), ENVIRONMENT_PATTERNS, label)
			var env_found: PackedStringArray = env["found"]
			var env_scanned: PackedStringArray = env["scanned"]
			found_env.append_array(env_found)
			if root == STATELESS_DIRS[0]:
				var statics := scan_dir(dir, "", PackedStringArray(), STATIC_VAR_PATTERNS, label)
				var statics_found: PackedStringArray = statics["found"]
				found_static.append_array(statics_found)
				for file_name in env_scanned:
					scanned_liquids.append(label + file_name)
			else:
				scanned_cells += env_scanned.size()
	var allowed := (found_static.size() == 1 and found_static[0].begins_with(STATIC_VAR_ALLOWED[0] + ":")
		and found_static[0].ends_with("`" + STATIC_VAR_ALLOWED[1] + "`"))
	var in_twin := 0
	for finding in found_static:
		if finding.begins_with("liquids/twin/"):
			in_twin += 1
	var witnesses := (scanned_liquids.has("liquids/liquid_state.gd") and scanned_liquids.has("liquids/liquid_gpu_frame.gd")
		and scanned_liquids.has("liquids/twin/stage_jacobi.gd") and scanned_cells > 20)
	var fixture_rejected := "\tstatic var _switch := false\n\tstatic  var on := 1\n\tvar r := OS.get_environment(\"R24\")\n\tif OS.has_environment(\"SIZE\"):\n"
	var fixture_passed := "\t## a static var or OS.get_environment(\"X\") here is refused\n\tvar m := \"static var OS.has_environment\"\n\tvar staticky := 0\n\tstatic func run(s: LiquidState) -> void:\n"
	var rejects := (findings(fixture_rejected, STATIC_VAR_PATTERNS, "fixture").size()
		+ findings(fixture_rejected, ENVIRONMENT_PATTERNS, "fixture").size())
	var passes := (findings(fixture_passed, STATIC_VAR_PATTERNS, "fixture").size()
		+ findings(fixture_passed, ENVIRONMENT_PATTERNS, "fixture").size())
	var ok := allowed and in_twin == 0 and found_env.is_empty() and witnesses and rejects == 4 and passes == 0
	var msg := ("expected one static var in the %d sources of src/liquids and src/liquids/twin, `%s` in %s, none in the "
		+ "twin, no environment read there or in the %d sources of src/cells (liquid_state.gd, liquid_gpu_frame.gd and "
		+ "twin/stage_jacobi.gd among the scanned: %s), the four fixture lines found and the passing fixture clean; got "
		+ "%d static var finding(s): %s; %d in the twin; %d environment finding(s): %s; fixture %d and %d") % [
			scanned_liquids.size(), STATIC_VAR_ALLOWED[1], STATIC_VAR_ALLOWED[0], scanned_cells, str(witnesses),
			found_static.size(), "; ".join(found_static), in_twin, found_env.size(), "; ".join(found_env), rejects, passes]
	return H.result("guard_liquids_hold_no_static_state", ok, msg)


static func props_columns(text: String) -> PackedStringArray:
	## The columns of CellProps as its text declares them: the name of every
	## member `var` (at the line's head, the class's level) whose type or
	## initializer is an array (a Packed*Array, an Array, a typed Array or
	## an array literal), read off each line's code, in the file's order.
	var typed := RegEx.create_from_string("^var\\s+(\\w+)\\s*:\\s*(?:Packed\\w+Array|Array)\\b")
	var inferred := RegEx.create_from_string("^var\\s+(\\w+)\\s*:?=\\s*(?:Packed\\w+Array\\s*\\(|Array(?:\\[\\w+\\])?\\s*\\(|\\[)")
	var columns := PackedStringArray()
	for line in text.split("\n"):
		var code := code_of(line)
		var m := typed.search(code)
		if m == null:
			m = inferred.search(code)
		if m != null:
			columns.append(m.get_string(1))
	return columns


static func props_write_patterns(columns: PackedStringArray) -> PackedStringArray:
	## The two forms of a write into a column, through any receiver (a
	## member access `.column`): an assignment to the member or to an
	## element of it (one level of brackets inside the index allowed), by
	## `=` or a compound form (`+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`,
	## `^=`, `<<=`, `>>=`, `**=`), never `==`, `<=`, `>=` or `!=`; and a call
	## on the member of a method that changes an array (PROPS_MUTATORS).
	var names := "(?:" + "|".join(columns) + ")"
	var index := "(?:\\s*\\[(?:[^\\[\\]]|\\[[^\\[\\]]*\\])*\\])*"
	return PackedStringArray([
		"\\." + names + "\\b" + index + "\\s*(?:<<=|>>=|\\*\\*=|[-+*/%&|^]=|=(?!=))",
		"\\." + names + "\\s*\\.\\s*(?:" + "|".join(PROPS_MUTATORS) + ")\\s*\\(",
	])


static func _test_props_columns_written_by_cell_props_alone() -> Dictionary:
	## The props guard (the final review's Important 1): outside
	## src/cells/cell_props.gd no script under src or tools writes a column
	## of CellProps. Rule W4 of the heat pass (pass-speed design 2026-12-28,
	## 5.4) and the gas field's cache (GasField.sole and the field's other
	## figures) are exact only while the table does not change under a live
	## sleeper (ledger ruling PS-R17): nothing in the game assigns a column
	## after the build, and this guard is what fails the day something
	## does. Code that must change a row calls ChunkSleep.mark_all() after
	## the change. The columns are read off cell_props.gd at the test's time
	## (props_columns: every member var whose type or initializer is an
	## array), so a column added later is covered; conductivity_q,
	## heat_capacity_q and density_q, the three the heat pass reads, must be
	## among them. Every .gd file of res://src and res://tools and of every
	## directory under them is read, a line's code alone (comments and
	## string literals removed), cell_props.gd skipped, for the two forms of
	## props_write_patterns: an assignment to `.column` or to an element of
	## it, plain or compound, and a call on `.column` of a method that
	## changes an array. The scanner proves itself on a fixture whose
	## findings it must give exactly: an element assignment, a compound
	## assignment, a whole-member assignment through a two-step receiver, a
	## fill, a compound assignment whose index holds an index, an append,
	## a set, a shift-assign written without spaces and a resize through
	## self are found, lines 1 to 9; a read into a local, a comparison by
	## `==`, an element read as a call's argument, a comment that names a
	## column, comparisons by `<=` and `!=`, a column read inside another
	## array's index, size and find, a message string and the two lines
	## of an alias are not. What the scan does not see, and so what this
	## guard does not hold: a write through an alias (`var q :=
	## props.density_q` and then `q[i] = 0`, the fixture's last two lines),
	## a write by a bare name in a script that extends CellProps, a write
	## by name (`set("density_q", ...)`, `set_indexed`), a column handed to
	## a function that writes its parameter, and a CellProps built anew in
	## place of the old (`t.props = CellProps.new()`, which writes no
	## column). Three limits of the patterns themselves (ruling PS-R24's
	## Minors; the guard is not widened: seeing these needs a parser, not a
	## pattern, and the differential tests hold the result): the index of
	## the assignment form sees one level of brackets inside an index and
	## one line, so a write whose index nests two deep
	## (`props.density_q[a[b[i]]] = 0`) or whose statement is split over
	## lines is not seen; props_columns reads a `var` at the line's head
	## alone, so a column declared otherwise (an annotation before its
	## `var`) is not read and its writes are not looked for; and the
	## patterns match a column's name through any receiver, so they would
	## find a write to a member of that name on any object (`phase`,
	## `names` and `colors` among the columns, names another class may
	## hold), which is more than the props table. Break: assign
	## props.density_q[i] in a pass, or make the
	## scan blind to the compound forms (the fixture's lines 2, 5 and 8
	## then pass).
	var columns := props_columns(FileAccess.get_file_as_string(PROPS_FILE))
	var heat_named := true
	for column in PROPS_HEAT_COLUMNS:
		heat_named = heat_named and columns.has(column)
	var patterns := props_write_patterns(columns)
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	for root in PROPS_ROOTS:
		var scan := scan_tree(root, patterns)
		var root_found: PackedStringArray = scan["found"]
		var root_scanned: PackedStringArray = scan["scanned"]
		for finding in root_found:
			if not finding.begins_with(PROPS_FILE.trim_prefix("res://") + ":"):
				found.append(finding)
		scanned.append_array(root_scanned)
	var unreached := PackedStringArray()
	for path in PROPS_MUST_SCAN:
		if not scanned.has(path):
			unreached.append(path)
	var fixture_written := ("\tprops.density_q[i] = 0\n\tworld.props.conductivity_q[s] += k\n\tt.props.heat_capacity_q = PackedInt64Array()\n"
		+ "\tprops.density_q.fill(0)\n\tp.viscosity_q[w.sub[cell]] -= 1\n\tprops.names.append(\"Lead\")\n\tprops.colors.set(0, Color.RED)\n"
		+ "\tprops.permeability_q[a]<<=2\n\tself.props.phase.resize(3)\n")
	var fixture_read := ("\tvar d := props.density_q[i]\n\tif props.conductivity_q[a] == props.conductivity_q[b]:\n"
		+ "\tvar m := mini(props.heat_capacity_q[s], k)\n\t## props.density_q[i] = 0 is the build's alone\n"
		+ "\tif props.density_q[a] <= props.density_q[b] or props.phase[a] != 0:\n\tout[props.phase[s]] = 1\n"
		+ "\tvar n := props.names.size() + props.names.find(\"Air\")\n\tmsg = \"props.density_q.fill(0)\"\n"
		+ "\tvar q := props.density_q\n\tq[i] = 0\n")
	var written_lines: Array[int] = []
	for finding in findings(fixture_written, patterns, "fixture"):
		written_lines.append(int(finding.get_slice(":", 1)))
	var read_found := findings(fixture_read, patterns, "fixture")
	var ok := (heat_named and written_lines == [1, 2, 3, 4, 5, 6, 7, 8, 9] and read_found.is_empty() and found.is_empty()
		and unreached.is_empty() and scanned.size() > 20)
	var msg := ("expected conductivity_q, heat_capacity_q and density_q among the columns read off %s, the fixture's writes "
		+ "found at lines [1, 2, 3, 4, 5, 6, 7, 8, 9] and its reads passed, and no write of a column in the %d scripts "
		+ "scanned under src and tools but in cell_props.gd (each of %d named scripts among them); got columns %s, fixture "
		+ "lines %s, %d read finding(s): %s; not reached: [%s]; %d finding(s): %s") % [
			PROPS_FILE, scanned.size(), PROPS_MUST_SCAN.size(), str(columns), str(written_lines), read_found.size(),
			"; ".join(read_found), ", ".join(unreached), found.size(), "; ".join(found)]
	return H.result("guard_props_columns_written_by_cell_props_alone", ok, msg)


static func in_place_lines(text: String, label: String) -> PackedStringArray:
	## The marker lines of a script's text, as `label: text`, in the text's
	## order: every line whose first characters behind its indentation are
	## IN_PLACE_PREFIX, its text taken from there on. A comment that names
	## the words "In place" inside a sentence, a doc comment, a comment
	## behind code and a comment "# In place of ..." are not marker lines.
	## A doc line `## In place:` and a marker behind code, which it does not
	## take, are refused by guard_in_place_no_near_miss
	## (in_place_near_misses), with every other line that looks like a
	## marker and is not one (`#In place:`, `# in place:`, `# In-place:`).
	## A line's end is stripped as its head is (strip_edges on both sides):
	## the text is split at "\n" alone, so on a checkout whose lines end in
	## a carriage return every marker line would end in "\r", and a marker
	## with spaces behind it would keep them; either would differ from its
	## pinned entry though the marker is the same.
	var lines := PackedStringArray()
	for line in text.split("\n"):
		var marker := line.strip_edges(true, true)
		if marker.begins_with(IN_PLACE_PREFIX):
			lines.append(label + ": " + marker)
	return lines


static func in_place_near_misses(text: String, label: String) -> PackedStringArray:
	## The lines of a script's text that look like a marker line and are
	## not one, as `label: <line number>: <the line, its edges stripped>`,
	## in the text's order, the first line numbered 1. Such a line holds a
	## comment (the line from its first # on) whose text, behind its leading
	## # characters and blanks, begins, case not regarded, with "in", then
	## nothing or one blank, "_" or "-", then "place", then blanks or none,
	## then ":"; and it is not a line in_place_lines takes (the whole line,
	## its edges stripped, beginning with IN_PLACE_PREFIX). A doc line
	## `## In place:`, `#In place:`, `# in place:`, `# In-place:` and a
	## marker behind code are such lines; a comment "# In place of ..." and
	## a sentence that holds the words "in place:" further on are not.
	var head := RegEx.create_from_string("(?i)^#[#\\t ]*In[\\t _-]?place[\\t ]*:")
	var lines := PackedStringArray()
	var number := 0
	for line in text.split("\n"):
		number += 1
		var stripped := line.strip_edges(true, true)
		var comment_at := line.find("#")
		if comment_at < 0 or stripped.begins_with(IN_PLACE_PREFIX):
			continue
		if head.search(line.substr(comment_at)) != null:
			lines.append("%s: %d: %s" % [label, number, stripped])
	return lines


static func in_place_copies(texts: Dictionary) -> Dictionary:
	## The marker lines of the scripts of IN_PLACE_DIR among texts (a
	## script's text by its path under res://): the paths in sorted order,
	## each path that begins with IN_PLACE_DIR scanned and labelled by its
	## path under IN_PLACE_DIR, every other path passed by unread. Returns
	## the lines found and the labels of the scripts scanned.
	var found := PackedStringArray()
	var scanned := PackedStringArray()
	var paths: Array = texts.keys()
	paths.sort()
	for path: String in paths:
		if not path.begins_with(IN_PLACE_DIR):
			continue
		var label := path.trim_prefix(IN_PLACE_DIR)
		scanned.append(label)
		found.append_array(in_place_lines(texts[path], label))
	return {"found": found, "scanned": scanned}


static func first_difference(want: PackedStringArray, got: PackedStringArray) -> String:
	## "" when the two lists are equal, else the first place at which they
	## differ with the two entries there ("none" past a list's end).
	for i in range(maxi(want.size(), got.size())):
		var pinned: String = want[i] if i < want.size() else "none"
		var seen: String = got[i] if i < got.size() else "none"
		if pinned != seen:
			return "at %d the pinned \"%s\", the tree's \"%s\"" % [i, pinned, seen]
	return ""


static func _test_in_place_copies_listed() -> Dictionary:
	## The markers' guard (pass-speed design 2026-12-28, section 15; the
	## round 2 plan's R2-L14 and Task 11). Where src/cells repeats the
	## statements of a law function in a loop, a line `# In place: ...`
	## stands above the copy: a change to such a law function is made in the
	## function and in each copy (the copy's holder fails until both are
	## changed; for the condition of the build's direct entries, only for
	## the changes named below), and the list below is where the copies are
	## found. Each of
	## the forms F1 to F12 is written once in src/cells, held by its
	## differential test. Four places outside the forms are marked too,
	## each with its holder, and a marked place names every law function
	## written in there (a function it calls gets no line). FixedMath's
	## arithmetic written out carries no line either: mul_div(a, b, c)
	## written as the product and the quotient a * b / c in
	## GasField.refresh_list (the tau, the density and the permeability),
	## HeatPass._conduct_chunk (the conductivity and the pair's clamp),
	## GasPooling._remove_surplus (a slot's share of the surplus) and
	## GasPooling._deliver_fast (a portion's share of the give), so the list
	## does not tell of those places. The gas field's
	## two refresh walks (round 1's rule W5): GasField.refresh_cell writes in
	## place the sums of gas_quantity, density_index_of, _sole_gas,
	## body_coverage, room with is_room_taking, powder_amount with
	## owner_amount, perm_of and liquid_amount, and kind_of, capacity_of,
	## density_index_of and perm_of around the calls of _kind_from, tau_of,
	## _density_from and _perm_from; GasField.refresh_list writes the same
	## and, in place of those calls, mass_of, thermal_mass, thermal_mass_of,
	## _kind_from, tau_of, e_ambient, _density_from and _perm_from.
	## gas_field_refresh_list_is_refresh_cell (test_gas_field.gd) holds both,
	## comparing refresh_list with refresh_cell and with the static laws cell
	## for cell: a law the two walks both write in place (every one of
	## refresh_cell's) parts both from the laws, the two still equal; a law
	## refresh_cell calls parts refresh_list from refresh_cell.
	## LiquidBridge._drop_liquid drops a cell of liquid alone in the world's
	## own words (liquid_fine_mass's walk, compact, liquid_energy_share and
	## energy_share), as the
	## drop in the walk of LiquidBridge._drop_and_list (form F1) does at its
	## whole-cell branch; rest_direct_paths_write_the_worlds_own_words
	## (test_liquid_bridge_rest.gd) holds both, dropping seven cells by the
	## walk and by _drop_liquid and by CellWorld's own functions on a second
	## world and comparing every word. The condition at the head of the two direct
	## entries in LiquidBridge.build (an open cell, the escaped cursor's
	## entry not this cell's, no overflow entry for the cell) repeats, in
	## its three terms, _take's test of a sky cell and the tests by which
	## _enter_escaped and _enter_overflow find nothing for the cell. A
	## change of those tests parts from the condition only where it makes
	## the general functions act in a cell the condition hands to a direct
	## entry, and the rest suite's differentials against
	## ReferenceLiquidBridge (whose own copies of the general functions the
	## change is made in too) hold the condition for the changes tried:
	## rest_direct_entries_beside_a_sky_cell_three_ways for _take's test
	## widened to an open cell on any one of the four sides of a sky cell
	## (left of, right of, below or above it; each side's cells take both
	## direct entries there, and the side's two cells part in the was run:
	## logs/task-1/mutation-<side>.log of the plan
	## 2026-12-30-entry-condition-beside-sky, <side> left, right, below and
	## above), rest_direct_entries_beside_an_entered_cell_three_ways for
	## _enter_overflow's test changed to enter an overflow entry in the cell
	## on any one of the four sides of its own and for _enter_escaped's
	## changed to enter an escaped entry in the cell left of or above its
	## own, each when that cell's first merge slot names a key (each side's
	## cells take both direct entries there, and the side's two cells part
	## in the was run: logs/task-2/mutation-<change>.log of the plan
	## 2026-12-31-entry-terms-hygiene, <change> overflow-left,
	## overflow-right, overflow-above, overflow-below, escaped-left and
	## escaped-above), rest_crowd_of_laid_readbacks_three_ways for _take's
	## test widened below a sky cell too (an open cell under a sky cell
	## taken for a sky cell) and for _enter_overflow's (an overflow entry
	## entered in the cell before its own when that cell's merge names a
	## key), rest_gas_painted_into_a_resting_cell for _enter_escaped's (an
	## escaped entry entered in the cell before its own). An escaped entry
	## entered in the cell right of or below its own ends in the build's
	## closing assertion that the escaped list is cell-ascending, the run
	## invalid (right of it, when that cell's first merge slot names a key:
	## logs/task-2/mutation-escaped-right.log of the plan
	## 2026-12-31-entry-terms-hygiene; below it, on the same terms (when
	## that cell's first merge slot names a key), by the controller's run
	## on the branch's head after the final review,
	## logs/controller/head-test_liquid_bridge_rest-escaped-below.log of
	## that plan). A plain shift of either entry function (the entries of
	## the cell on one side of its own and nothing else; each shift's spec
	## and log are named after the cell whose entries the function reads)
	## ends in an invalid run, by that assertion or, for an overflow
	## entry, by the twin's "SET_ENERGY on a cell without a live particle"
	## (the controller's logs/controller/shift/ of that plan).
	## ReferenceBridgeWalks makes
	## the condition's tests in its own _enter_alone, so the differential
	## against it holds none of them. A change that acts only in a cell no
	## scene of the rest suite lays fails no test of that suite while the
	## condition is left (as _take's test widened to the cell left of a sky
	## cell did before the four sides had their scene: the hygiene plan's
	## logs/task-2/mutation-14-condition-take.log), so there the marker
	## alone tells of the copy. A marker has one of
	## two forms (the round's rulings PS2-R6 and PS2-R19): `# In place:
	## <Class>.<function>` for a function that is in src (one line for each
	## function written in at that place, a nested one included, the calling
	## function's line above the nested one's), and words for a helper that
	## left src and now stand in more than one place, the same words at each
	## of them (`# In place: the exit's test`), or the words the plan gave
	## (`# In place: the neighbour's scan (right)` and its siblings (down),
	## (left) and (up), each at its own place, and `# In place: the entry
	## into an empty cell` and `# In place: the pair's flux (the clamp in
	## the rate's place)`, each of which stands once). The guard reads every
	## .gd file of src/cells and of every directory under it (in_place_texts)
	## and asserts that its marker lines (in_place_copies: `file: text`, the
	## file's path under src/cells, the line from `# In place:` on with its
	## indentation taken off) equal IN_PLACE_COPIES entry for entry, in the
	## files' order by name and each file's lines in the file's order, a line
	## that stands several times listed that many times; and that every
	## script read was scanned. A copy added without its marker is not seen
	## here (only a test that holds that copy to its law function would see
	## it: a form's differential, or a holder named above); a marker added,
	## removed or reworded, or two exchanged, is, and the list changes with
	## it in the same commit.
	## The scanner proves itself on a fixture of its own: two marker lines in
	## a file of src/cells, one indented and one at the line's head, two more
	## there whose ends are a carriage return and three spaces, each found as
	## its text without them, and an indented one in a file of a directory
	## under it are found; a doc
	## comment that names the words "In place" in a sentence, a comment "# In
	## place of ...", a marker behind code and a `## In place:` doc line are
	## not; and a marker in a file outside src/cells (under tests/unit,
	## src/liquids or a directory whose name begins with "cells") is not this
	## guard's: its file is neither scanned nor listed. Break: a marker
	## removed from heat_pass.gd (its `# In place:
	## CellWorld.conductivity_of`: 171 marker lines against the 172 pinned,
	## the first difference at 99, the pinned "heat_pass.gd: # In place:
	## CellWorld.conductivity_of" against the tree's "liquid_bridge.gd: # In
	## place: LiquidBridge._take"); or a marker added (173 against
	## 172), one reworded or two exchanged (172 lines, the first difference
	## at the place); or the scanner's file loop one short (24 of the 25
	## scripts read scanned, the lines alike); or the scanner stripping a
	## line's head alone (strip_edges(true, false)): the fixture's two lines
	## found as "fixture_a.gd: # In place: CellWorld.thermal_mass\r" and
	## "fixture_a.gd: # In place: GasPass._list_link   ", the tree's lines
	## alike (the round 2 final fix wave's failing-first run).
	var texts := in_place_texts(IN_PLACE_DIR)
	var scan := in_place_copies(texts)
	var found: PackedStringArray = scan["found"]
	var scanned: PackedStringArray = scan["scanned"]
	var fixture := {
		"res://src/cells/fixture_a.gd": ("func f() -> void:\n\t\t# In place: CellWorld.mass_of\n\tvar m := 0\n"
			+ "## taken once, each place marked \"In place\": the surplus removal\n\t# In place of the call, the loop\n"
			+ "\tvar k := 1  # In place: CellWorld.idx\n## In place: the doc line\n# In place: the exit's test\n"
			+ "\t# In place: CellWorld.thermal_mass\r\n\t\t# In place: GasPass._list_link   \n"),
		"res://src/cells/sub/fixture_b.gd": "\t\t\t# In place: GasPass._diffuses\n",
		"res://tests/unit/fixture_c.gd": "\t# In place: CellWorld.room\n",
		"res://src/liquids/fixture_d.gd": "\t# In place: CellWorld.room\n",
		"res://src/cells_more/fixture_e.gd": "\t# In place: CellWorld.room\n",
	}
	var fixture_scan := in_place_copies(fixture)
	var fixture_found: PackedStringArray = fixture_scan["found"]
	var fixture_scanned: PackedStringArray = fixture_scan["scanned"]
	var fixture_want := PackedStringArray(["fixture_a.gd: # In place: CellWorld.mass_of",
		"fixture_a.gd: # In place: the exit's test", "fixture_a.gd: # In place: CellWorld.thermal_mass",
		"fixture_a.gd: # In place: GasPass._list_link", "sub/fixture_b.gd: # In place: GasPass._diffuses"])
	var fixture_files := PackedStringArray(["fixture_a.gd", "sub/fixture_b.gd"])
	var difference := first_difference(IN_PLACE_COPIES, found)
	var ok := (fixture_found == fixture_want and fixture_scanned == fixture_files and scanned.size() == texts.size()
		and texts.size() > 20 and difference == "")
	var msg := ("expected the fixture's lines %s found and its files %s scanned, every one of the %d scripts read under "
		+ "%s scanned, and their %d marker lines equal to the %d pinned; got the fixture's lines %s and files %s, %d "
		+ "scanned, %s") % [str(fixture_want), str(fixture_files), texts.size(), IN_PLACE_DIR, found.size(),
			IN_PLACE_COPIES.size(), str(fixture_found), str(fixture_scanned), scanned.size(),
			"no difference" if difference == "" else "the first difference " + difference]
	return H.result("guard_in_place_copies_listed", ok, msg)


static func _test_in_place_no_near_miss() -> Dictionary:
	## A line that looks like a marker and is not one (the hygiene plan's
	## Task 3). The markers' guard takes a line only when the whole line,
	## its edges stripped, begins with IN_PLACE_PREFIX, so a marker mistyped
	## would be passed by in silence and the copy it marks left unlisted;
	## in_place_near_misses finds each such line. On a fixture of ten lines
	## it finds lines 2 to 8, each as "fixture.gd: <n>: <the line
	## stripped>", exactly: a `## In place:` doc line, `#In place:` with no
	## blank, `# in place:` in lower case, `# In Place :` with a blank
	## before the colon, `# Inplace:`, `# In-place:` and a marker behind
	## code; it passes by line 1, a marker, line 9, a comment "# In place of
	## ...", and line 10, a doc line whose sentence holds the words "in
	## place:". Over every script of src/cells and of the directories under
	## it (in_place_texts(IN_PLACE_DIR), more than 20 read) it finds none,
	## the message listing each found as "<path under src/cells>: <n>:
	## <the line>". Break: the test of the case dropped (line 4 not found,
	## and line 5), or comments behind code not read (line 8 not found).
	var fixture := ("\t# In place: CellWorld.mass_of\n"            # a marker: not a near miss
		+ "\t## In place: CellWorld.room\n"                          # 2: a doc line
		+ "\t#In place: CellWorld.room\n"                            # 3: no blank
		+ "\t# in place: CellWorld.room\n"                           # 4: the case
		+ "\t# In Place : CellWorld.room\n"                          # 5: the case and a blank before the colon
		+ "\t# Inplace: CellWorld.room\n\t# In-place: CellWorld.room\n"  # 6, 7
		+ "\tvar k := 1  # In place: CellWorld.idx\n"                # 8: behind code
		+ "\t# In place of the call, the loop\n"                     # prose: not one
		+ "\t## holds across a merge. Otherwise the slot is re-owned in place: the\n")  # prose: not one
	var fixture_want := PackedStringArray(["fixture.gd: 2: ## In place: CellWorld.room",
		"fixture.gd: 3: #In place: CellWorld.room", "fixture.gd: 4: # in place: CellWorld.room",
		"fixture.gd: 5: # In Place : CellWorld.room", "fixture.gd: 6: # Inplace: CellWorld.room",
		"fixture.gd: 7: # In-place: CellWorld.room", "fixture.gd: 8: var k := 1  # In place: CellWorld.idx"])
	var fixture_found := in_place_near_misses(fixture, "fixture.gd")
	var texts := in_place_texts(IN_PLACE_DIR)
	var paths: Array = texts.keys()
	paths.sort()
	var found := PackedStringArray()
	for path: String in paths:
		found.append_array(in_place_near_misses(texts[path], path.trim_prefix(IN_PLACE_DIR)))
	var ok := fixture_found == fixture_want and found.is_empty() and texts.size() > 20
	var msg := ("expected the fixture's near misses %s and none in the %d scripts read under %s; got the fixture's %s "
		+ "and %d in the scripts: [%s]") % [str(fixture_want), texts.size(), IN_PLACE_DIR, str(fixture_found),
			found.size(), "; ".join(found)]
	return H.result("guard_in_place_no_near_miss", ok, msg)


static func in_place_texts(dir_path: String) -> Dictionary:
	## The text of every .gd file of the directory and of every directory
	## under it, by its path under res://.
	var texts := {}
	for sub_dir in dirs_under(dir_path):
		for file_name in _files(sub_dir, ".gd"):
			texts[sub_dir + file_name] = FileAccess.get_file_as_string(sub_dir + file_name)
	return texts
