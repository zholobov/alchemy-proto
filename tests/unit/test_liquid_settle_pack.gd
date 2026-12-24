class_name TestLiquidSettlePack
extends RefCounted
## The settle stage in the device's form, held to the twin (liquid
## settling design 2026-11-23, sections 6.1 to 6.9, 7.3 and 9.1; the
## settling plan's decision 7 and Task 18). LiquidSettlePack is the
## stage liq_settle as it will be written, in GDScript: an invocation a
## cell, every value past a signed word held as two words through
## LiquidMath, the device's stores. These tests hold it to the twin's
## stage (LiqSettle) headless, before the shader exists: on the states
## laid for each law and each edge of the arithmetic (LiquidSettleStates,
## which the windowed parity of Tasks 19 and 20 runs the device on), on
## 1024 drawn pairs, under both orders of the invocations, and on the
## scene of every candidate kind over twelve substeps. The laws
## themselves are derived by hand in the law tests of Tasks 3 to 9; what
## is derived by hand here is, in each test's comment, the outcome of the
## states that carry a "leaves" and every row of the pack's own
## routines. "The pack equals the twin" stands beside those figures and
## not in their place.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const FRAC_ONE := FixedMath.FRAC_ONE
const WORD_MAX := LiquidMath.I32_MAX
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const PACK_PATH := "res://tests/integration/liquids/liquid_settle_pack.gd"
const DRAWN := 1024

## The stage's functions, which the text guard must find in the pack: a
## reading that found no function would find no offender either.
const STAGE_FUNCTIONS: PackedStringArray = [
	"invocation", "settle_pair", "walk_start", "walk_more", "walk_in_a", "walk_head", "walk_next", "word_of", "set_particle", "amount_of",
	"class_of", "viscosity_of", "side_of", "member_of", "takes_part", "same_key", "toward_b", "speeds", "holds_live", "in_flight", "begin_pair",
	"begin_pass", "guard_open", "comp_change", "compression", "slope_of", "slopes_walk", "slopes", "cell_change", "transfer_change",
	"pair_change", "value_under", "offer", "moves_from", "waits", "swaps", "next_class_walk", "next_class", "exchanges_from", "exchange_with",
	"try_exchange", "try_change", "change_receiver", "first_of_key", "is_paced", "mark_paced", "read_key", "share_limit", "held_to", "optimum",
	"paces", "paced_amount", "shares", "xshare_g", "xshare_amount", "exchange_shares", "gain", "gain_of", "share_cap", "due", "pay",
	"finish_pair", "seat", "cross_over", "cross_group", "exchange_words", "swap_places", "pass_word", "pass_amount", "take_share",
	"take_exchange_share", "apply_best",
]

## Names a GLSL stage cannot give a function, a parameter or a local:
## the language's keywords and reserved words, its built-in functions
## and types, the one-word functions of Metal's library, and Metal's
## function objects (ruling R301 of Task 17). GLSL's are those of the
## 4.50 specification (its sections 3.6 and 8) and of the Vulkan
## dialect's types (GL_KHR_vulkan_glsl): the first rows are the names
## the list began with, and the rows from atomic_uint to subpassLoad
## are the rest of the specification's, added whole on the review of
## Task 18 (a name of mixed case is no name GDScript's style would
## give, and is listed all the same).
const GLSL_TAKEN: PackedStringArray = [
	"attribute", "const", "uniform", "varying", "buffer", "shared", "coherent", "volatile", "restrict", "readonly", "writeonly", "layout",
	"centroid", "flat", "smooth", "noperspective", "patch", "sample", "break", "continue", "do", "for", "while", "switch", "case", "default",
	"if", "else", "subroutine", "in", "out", "inout", "float", "double", "int", "void", "bool", "true", "false", "invariant", "precise",
	"discard", "return", "struct", "uint", "lowp", "mediump", "highp", "precision", "common", "partition", "active", "asm", "class", "union",
	"enum", "typedef", "template", "this", "resource", "goto", "inline", "noinline", "public", "static", "extern", "external", "interface",
	"long", "short", "half", "fixed", "unsigned", "superp", "input", "output", "filter", "sizeof", "cast", "namespace", "using", "main",
	"abs", "sign", "floor", "trunc", "round", "ceil", "fract", "mod", "min", "max", "clamp", "mix", "step", "smoothstep", "length",
	"distance", "dot", "cross", "normalize", "reflect", "refract", "any", "all", "not", "equal", "pow", "exp", "log", "sqrt", "transpose",
	"determinant", "inverse", "texture", "image", "sampler", "radians", "degrees", "sin", "cos", "tan", "asin", "acos", "atan", "sinh",
	"cosh", "tanh", "exp2", "log2", "inversesqrt", "fma", "frexp", "ldexp", "modf", "isnan", "isinf", "faceforward", "barrier",
	"vec2", "vec3", "vec4", "ivec2", "ivec3", "ivec4", "uvec2", "uvec3", "uvec4", "bvec2", "bvec3", "bvec4", "mat2", "mat3", "mat4",
	"select", "saturate", "popcount", "clz", "ctz", "rotate", "mulhi", "absdiff", "addsat", "subsat", "hadd", "rhadd", "rsqrt", "powr",
	"fmin", "fmax", "fabs", "fmod", "rint", "fdim", "copysign", "signbit", "isfinite", "isnormal", "swap",
	"atomic_uint", "dmat2", "dmat3", "dmat4", "mat2x2", "mat2x3", "mat2x4", "dmat2x2", "dmat2x3", "dmat2x4", "mat3x2", "mat3x3", "mat3x4", "dmat3x2",
	"dmat3x3", "dmat3x4", "mat4x2", "mat4x3", "mat4x4", "dmat4x2", "dmat4x3", "dmat4x4", "dvec2", "dvec3", "dvec4", "sampler1D", "sampler2D",
	"sampler3D", "samplerCube", "sampler1DShadow", "sampler2DShadow", "samplerCubeShadow", "sampler1DArray", "sampler2DArray", "sampler1DArrayShadow",
	"sampler2DArrayShadow", "isampler1D", "isampler2D", "isampler3D", "isamplerCube", "isampler1DArray", "isampler2DArray", "usampler1D",
	"usampler2D", "usampler3D", "usamplerCube", "usampler1DArray", "usampler2DArray", "sampler2DRect", "sampler2DRectShadow", "isampler2DRect",
	"usampler2DRect", "samplerBuffer", "isamplerBuffer", "usamplerBuffer", "sampler2DMS", "isampler2DMS", "usampler2DMS", "sampler2DMSArray",
	"isampler2DMSArray", "usampler2DMSArray", "samplerCubeArray", "samplerCubeArrayShadow", "isamplerCubeArray", "usamplerCubeArray", "image1D",
	"iimage1D", "uimage1D", "image2D", "iimage2D", "uimage2D", "image3D", "iimage3D", "uimage3D", "image2DRect", "iimage2DRect", "uimage2DRect",
	"imageCube", "iimageCube", "uimageCube", "imageBuffer", "iimageBuffer", "uimageBuffer", "image1DArray", "iimage1DArray", "uimage1DArray",
	"image2DArray", "iimage2DArray", "uimage2DArray", "imageCubeArray", "iimageCubeArray", "uimageCubeArray", "image2DMS", "iimage2DMS", "uimage2DMS",
	"image2DMSArray", "iimage2DMSArray", "uimage2DMSArray", "hvec2", "hvec3", "hvec4", "fvec2", "fvec3", "fvec4", "sampler3DRect", "asinh", "acosh",
	"atanh", "roundEven", "floatBitsToInt", "floatBitsToUint", "intBitsToFloat", "uintBitsToFloat", "packUnorm2x16", "packSnorm2x16", "packUnorm4x8",
	"packSnorm4x8", "unpackUnorm2x16", "unpackSnorm2x16", "unpackUnorm4x8", "unpackSnorm4x8", "packDouble2x32", "unpackDouble2x32", "packHalf2x16",
	"unpackHalf2x16", "ftransform", "matrixCompMult", "outerProduct", "lessThan", "lessThanEqual", "greaterThan", "greaterThanEqual", "notEqual",
	"uaddCarry", "usubBorrow", "umulExtended", "imulExtended", "bitfieldExtract", "bitfieldInsert", "bitfieldReverse", "bitCount", "findLSB",
	"findMSB", "textureSize", "textureQueryLod", "textureQueryLevels", "textureSamples", "textureProj", "textureLod", "textureOffset", "texelFetch",
	"texelFetchOffset", "textureProjOffset", "textureLodOffset", "textureProjLod", "textureProjLodOffset", "textureGrad", "textureGradOffset",
	"textureProjGrad", "textureProjGradOffset", "textureGather", "textureGatherOffset", "textureGatherOffsets", "texture1D", "texture1DProj",
	"texture1DLod", "texture1DProjLod", "texture2D", "texture2DProj", "texture2DLod", "texture2DProjLod", "texture3D", "texture3DProj",
	"texture3DLod", "texture3DProjLod", "textureCube", "textureCubeLod", "shadow1D", "shadow2D", "shadow1DProj", "shadow2DProj", "shadow1DLod",
	"shadow2DLod", "shadow1DProjLod", "shadow2DProjLod", "atomicCounterIncrement", "atomicCounterDecrement", "atomicCounter", "atomicAdd",
	"atomicMin", "atomicMax", "atomicAnd", "atomicOr", "atomicXor", "atomicExchange", "atomicCompSwap", "imageSize", "imageSamples", "imageLoad",
	"imageStore", "imageAtomicAdd", "imageAtomicMin", "imageAtomicMax", "imageAtomicAnd", "imageAtomicOr", "imageAtomicXor", "imageAtomicExchange",
	"imageAtomicCompSwap", "dFdx", "dFdy", "dFdxFine", "dFdyFine", "dFdxCoarse", "dFdyCoarse", "fwidth", "fwidthFine", "fwidthCoarse",
	"interpolateAtCentroid", "interpolateAtSample", "interpolateAtOffset", "noise1", "noise2", "noise3", "noise4", "EmitStreamVertex",
	"EndStreamPrimitive", "EmitVertex", "EndPrimitive", "memoryBarrier", "memoryBarrierAtomicCounter", "memoryBarrierBuffer", "memoryBarrierShared",
	"memoryBarrierImage", "groupMemoryBarrier", "samplerShadow", "texture1DArray", "texture2DArray", "textureBuffer", "texture2DMS",
	"texture2DMSArray", "textureCubeArray", "texture2DRect", "itexture1D", "itexture2D", "itexture3D", "itextureCube", "itexture1DArray",
	"itexture2DArray", "itextureBuffer", "itexture2DMS", "itexture2DMSArray", "itextureCubeArray", "itexture2DRect", "utexture1D", "utexture2D",
	"utexture3D", "utextureCube", "utexture1DArray", "utexture2DArray", "utextureBuffer", "utexture2DMS", "utexture2DMSArray", "utextureCubeArray",
	"utexture2DRect", "subpassInput", "isubpassInput", "usubpassInput", "subpassInputMS", "isubpassInputMS", "usubpassInputMS", "subpassLoad",
	"plus", "minus", "multiplies", "divides", "modulus", "negate", "equal_to", "not_equal_to", "greater", "less", "greater_equal",
	"less_equal", "logical_and", "logical_or", "logical_not", "bit_and", "bit_or", "bit_xor", "bit_not",
]


static func run_tests() -> Array:
	return [
		_test_range_rows(),
		_test_memo_equals_the_walk(),
		_test_memo_is_a_passs(),
		_test_equals_twin_on_states(),
		_test_equals_twin_drawn(),
		_test_order_free(),
		_test_every_kind_scene(),
		_test_text_guards(),
	]


static func _copy(s: LiquidState) -> LiquidState:
	return LiquidParity.copy_of(s)


static func _wide(v: int) -> PackedInt32Array:
	return LiquidMath.from_i64(v)


static func _joined(words: PackedInt32Array) -> int:
	return LiquidMath.to_i64(words[0], words[1])


static func _refusal(s: LiquidState, props: CellProps) -> String:
	## "" when the state is one the device's solver takes on the table:
	## its buffers of the solver's sizes, its words in the ranges a stage
	## indexes by, the table's quanta in the liquids' ranges.
	var frame := LiquidGpuFrame.new()
	frame.setup(s.width, s.height, s.sub_cap, 1)
	var refusal := frame.upload_refusal(s)
	if refusal == "" and props.size() != s.sub_cap:
		refusal = "its table holds %d ids and its state %d" % [props.size(), s.sub_cap]
	if refusal == "":
		refusal = LiquidTableRange.fault(props)
	if refusal == "":
		refusal = LiquidStateRange.fault(s)
	return refusal


static func _left(s: LiquidState) -> Dictionary:
	## The cell, the amount and the sink credit of every particle.
	var cells: Array = []
	var amounts: Array = []
	var credits: Array = []
	for i in range(s.live):
		cells.append(s.cell_of_particle(i))
		amounts.append(s.particle(i, W_AMOUNT))
		credits.append(s.particle(i, W_SINK_CREDIT))
	return {"cells": cells, "amounts": amounts, "credits": credits}


static func _test_range_rows() -> Dictionary:
	## The pack's own routines on the arithmetic's edges, each row by
	## hand and beside the twin's routine on one 64-bit int (design 7.3;
	## the carried notes of Tasks 3, 4, 7 and 8's reviews).
	## The constants: the guard's shift and limit are
	## LiqSettlePotential's (2^40 is the high word 256 over a low word of
	## 0), the candidates' kinds LiqSettleChoice's, the phases
	## LiqSettle's, and the paced keys' array holds two keys a pass of
	## SETTLE_PASS_CAP passes, 64.
	## guard_open(x_hi, rho_hi, f_hi) is ((rho_hi * x_hi >> 20) + 1) *
	## (FRAC_ONE + f_hi + x_hi) < 2^40 (N5). A whole-cell particle of
	## mercury (class 221_184): the product is 221_184 * 2^20, shifted
	## 221_184, plus one 221_185; at a fill of 2_873_852 m is 1_048_576 +
	## 2_873_852 + 1_048_576 = 4_971_004 and 221_185 * 4_971_004 =
	## 1_099_511_519_740, under 2^40 = 1_099_511_627_776: open; at
	## 2_873_853 m is 4_971_005 and the product 1_099_511_740_925: closed.
	## A whole-cell particle of the top class, 1_048_575, at a word fill:
	## the shifted product is 1_048_575, plus one 2^20; m is 2^20 + (2^31
	## - 1) + 2^20 = 2_149_580_799, past a signed word, and the product
	## 2_253_998_835_892_224: closed. One quantum of class 2 in a cell of
	## one quantum: the product 2 shifts to 0, plus one 1; m is 1_048_578:
	## open.
	## comp_change(fill, x, w) is (e' - e) * (e' + e + w) with e the
	## excess of the fill over FRAC_ONE and e' the excess after x enters
	## (N2). A cell of 2^31 - 1 q that a whole particle leaves, w 0: e =
	## 2_146_435_071, e' = 2_145_386_495, e' + e = 4_291_821_566, past a
	## signed word; times -2^20: -4_500_301_090_390_016. The same under a
	## pressure of 2^31 - 1, w = 256 * (2^31 - 1) = 549_755_813_632: the
	## span 554_047_635_198, the change -580_961_053_125_378_048. A cell
	## a particle short of the word's end that takes one: the mirror,
	## 4_500_301_090_390_016. A cell at the word's end that would take a
	## whole particle (a candidate that is valued and never taken): the
	## fill after is past a signed word and is not formed; e' = e + 2^20
	## = 2_147_483_647, the span 4_293_918_718, the change
	## 4_502_500_113_645_568. A cell five quanta over that ten leave: e 5,
	## e' 0, -5 * 5 = -25. A cell five under that takes ten at a weight of
	## 300: e 0, e' 5, 5 * 305 = 1525. An empty cell that takes a whole
	## cell: 0. Three cells that lose one: e 2^21, e' 2^20, -2^20 * 3 *
	## 2^20 = -3_298_534_883_328.
	## xshare_amount(g, h, t_max) is 0 for g >= 0 and else -g / (2 * h)
	## held to t_max, the comparison before the quotient (N7). Mercury
	## and water, h = 2 * 204_800 = 409_600, t_max = 502_048: at g = -2 *
	## h * t_max = -411_277_721_600 the amount is t_max; one quantum
	## short of it, 411_277_721_599 / 819_200 = 502_047 (a quantum under
	## t_max); at g = 1 - 2^55 with h = 1 and t_max = FRAC_ONE, -g is far
	## past 2 * t_max and the amount is t_max, where the quotient (2^55 -
	## 1) / 2 would fit no word; g = 0 and g = 1 give 0; g = -1 with h =
	## 1 gives 1 / 2 = 0 and g = -2 gives 1 (t_max 5); the worked scene's
	## g = -838_860_800 gives 838_860_800 / 819_200 = 1024.
	## gain(rho_h, rho_l, viscosity) is SINK_Q * (rho_h - rho_l) / rho_h,
	## paced by a medium more viscous than SHARE_PACE_Q, at least 1 (N9).
	## Mercury in water (water's viscosity 314_572): 10_922 * 204_800 /
	## 221_184 = 10_112, times 157_286 / 314_572 = 5056; in mercury
	## (157_286, which does not pace: the gate is strict): 10_112. Sand
	## in water: 10_922 * 24_576 / 40_960 = 6553, paced 3276. Classes 3
	## and 2 in a medium of no viscosity: 10_922 / 3 = 3640. The two top
	## classes: 10_922 / 1_048_575 = 0, so 1.
	## paced_amount(t, viscosity) is t for a viscosity at or under
	## SHARE_PACE_Q and else t * SHARE_PACE_Q / viscosity toward zero, at
	## least a quantum: 100_000 in water 50_000 and -100_000 -50_000;
	## 1024 at 157_286 unpaced, 1024; one quantum at three times a cell,
	## 157_286 / 3_145_728 = 0, so 1, and -1 for -1; a whole cell at
	## 157_287, 1_048_576 * 157_286 / 157_287 = 1_048_569; 1024 in the
	## registry's oil (734_003): 219.
	## Break: form m or e' + e in one signed word, form the fill after,
	## divide before comparing, pace at an equal viscosity, or shift the
	## guard's product by another count.
	var start := Time.get_ticks_msec()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var pack := LiquidSettlePack.new(L.state(3, 3), PackedInt32Array())
	var constants: Array = [
		LiquidSettlePack.GUARD_SHIFT == LiqSettlePotential.GUARD_SHIFT, (LiquidSettlePack.GUARD_LIMIT_HI << 32) == LiqSettlePotential.GUARD_LIMIT,
		[LiquidSettlePack.NONE, LiquidSettlePack.MOVE_AB, LiquidSettlePack.MOVE_BA, LiquidSettlePack.SWAP, LiquidSettlePack.EXCHANGE,
			LiquidSettlePack.SHARE, LiquidSettlePack.XSHARE, LiquidSettlePack.CHANGE] == [LiqSettleChoice.NONE, LiqSettleChoice.MOVE_AB,
			LiqSettleChoice.MOVE_BA, LiqSettleChoice.SWAP, LiqSettleChoice.EXCHANGE, LiqSettleChoice.SHARE, LiqSettleChoice.XSHARE,
			LiqSettleChoice.CHANGE],
		LiquidSettlePack.PHASES == LiqSettle.PHASES, LiquidSettlePack.PACED_KEYS == 2 * LiquidConstants.SETTLE_PASS_CAP,
		LiquidSettlePack.PACED_KEYS,
	]
	var constants_expected: Array = [true, true, true, true, true, 64]
	var guard_rows: Array = [[FRAC_ONE, 221_184, 2_873_852], [FRAC_ONE, 221_184, 2_873_853], [FRAC_ONE, 1_048_575, WORD_MAX], [1, 2, 1]]
	var guard_expected: Array = [true, false, false, true]
	var guard_got: Array = []
	var beside := 0
	for row: Array in guard_rows:
		var open := pack.guard_open(row[0], row[1], row[2])
		guard_got.append(open)
		if open != LiqSettlePotential.guard_open(row[0], row[1], row[2]):
			beside += 1
	var comp_rows: Array = [
		[WORD_MAX, -FRAC_ONE, 0], [WORD_MAX, -FRAC_ONE, 549_755_813_632], [WORD_MAX - FRAC_ONE, FRAC_ONE, 0], [WORD_MAX, FRAC_ONE, 0],
		[FRAC_ONE + 5, -10, 0], [FRAC_ONE - 5, 10, 300], [0, FRAC_ONE, 0], [3 * FRAC_ONE, -FRAC_ONE, 0],
	]
	var comp_expected: Array = [
		-4_500_301_090_390_016, -580_961_053_125_378_048, 4_500_301_090_390_016, 4_502_500_113_645_568, -25, 1525, 0, -3_298_534_883_328,
	]
	var comp_got: Array = []
	for row: Array in comp_rows:
		var fill: int = row[0]
		var x: int = row[1]
		var w: int = row[2]
		var weight := _wide(w)
		var change := _joined(pack.comp_change(fill, x, weight[0], weight[1]))
		comp_got.append(change)
		if change != LiqSettlePotential.comp_change(fill, fill + x, w):
			beside += 1
	var amount_rows: Array = [
		[-411_277_721_600, 409_600, 502_048], [-411_277_721_599, 409_600, 502_048], [1 - (1 << 55), 1, FRAC_ONE], [0, 409_600, 502_048],
		[1, 409_600, 502_048], [-1, 1, 5], [-2, 1, 5], [-838_860_800, 409_600, 502_048],
	]
	var amount_expected: Array = [502_048, 502_047, FRAC_ONE, 0, 0, 0, 1, 1024]
	var amount_got: Array = []
	for row: Array in amount_rows:
		var g: int = row[0]
		var g_words := _wide(g)
		var amount := pack.xshare_amount(g_words[0], g_words[1], row[1], row[2])
		amount_got.append(amount)
		if amount != LiqSettlePotential.xshare_amount(g, row[1], row[2]):
			beside += 1
	var gain_rows: Array = [[221_184, 16_384, 314_572], [221_184, 16_384, 157_286], [40_960, 16_384, 314_572], [3, 2, 0], [1_048_575, 1_048_574, 0]]
	var gain_expected: Array = [5056, 10_112, 3276, 3640, 1]
	var gain_got: Array = []
	for row: Array in gain_rows:
		var gained := pack.gain(row[0], row[1], row[2])
		gain_got.append(gained)
		if gained != LiqSettleSink.gain(row[0], row[1], row[2]):
			beside += 1
	var paced_rows: Array = [
		[100_000, 314_572], [-100_000, 314_572], [1024, 157_286], [1, 3_145_728], [-1, 3_145_728], [FRAC_ONE, 157_287], [1024, 734_003],
	]
	var paced_expected: Array = [50_000, -50_000, 1024, 1, -1, 1_048_569, 219]
	var paced_got: Array = []
	for row: Array in paced_rows:
		var paced := pack.paced_amount(row[0], row[1])
		paced_got.append(paced)
		if paced != LiqSettleShare.paced_amount(row[0], row[1]):
			beside += 1
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := (constants == constants_expected and guard_got == guard_expected and comp_got == comp_expected and amount_got == amount_expected
		and gain_got == gain_expected and paced_got == paced_expected and beside == 0 and logged.is_empty())
	var msg := "expected the constants %s, the guard %s, the compression changes %s, the exchange share's amounts %s, the gains %s and the paced amounts %s, every row the twin's routine's too, nothing logged; got %s, %s, %s, %s, %s, %s, %d row(s) beside the twin, logged %s (%d ms)" % [
		str(constants_expected), str(guard_expected), str(comp_expected), str(amount_expected), str(gain_expected), str(paced_expected),
		str(constants), str(guard_got), str(comp_got), str(amount_got), str(gain_got), str(paced_got), beside, str(logged.slice(0, 3)),
		Time.get_ticks_msec() - start]
	return H.result("settle_pack_range_rows", ok, msg)


static func _memo_pack(sort: String) -> LiquidSettlePack:
	## A pack object on LiquidSettleStates.memo_state(sort), its pair set
	## as invocation sets it, the pair read and a pass begun.
	var s := LiquidSettleStates.memo_state(sort)
	var pack := LiquidSettlePack.new(s, LiquidSettlePack.fresh_work(s))
	pack.horizontal = sort == "h"
	pack.cell_a = LiquidSettleStates.cell_a(sort)
	pack.cell_b = LiquidSettleStates.cell_b(sort)
	pack.begin_pair()
	pack.begin_pass()
	return pack


static func _test_memo_equals_the_walk() -> Dictionary:
	## The pass's memo of the device form (the settling plan's Task 20b)
	## gives what the walks give. On LiquidSettleStates.memo_state, a pair
	## of CLASS_MEMO + 2 = 10 classes, side by side and one over the
	## other, a pass begun: slopes(c) for the ten classes densest first
	## equals slopes_walk(c), four words for four; slope_count after the
	## nth class is min(n, CLASS_MEMO) = 1, 2, ..., 8, 8, 8, and the kept
	## classes are the first eight asked; each class asked again gives the
	## same words and moves no count, the ninth and tenth too, which are
	## not kept and are walked at every asking. Then the chain of the next
	## classes: next_class(RHO_END), then next_class of each answer, down
	## to 0, eleven askings (the ten classes, then 0), each equal to
	## next_class_walk of the same key; under_count 1, 2, ..., 9, 9, 9
	## (UNDER_MEMO = 9: RHO_END and eight classes); each asked again the
	## same answer and the same count. Break: keep a class past the room,
	## return another entry's words for a class not kept, or leave a count
	## unraised.
	var start := Time.get_ticks_msec()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var classes := LiquidSettleStates.memo_classes(LiquidSettleStates.memo_props())
	var chain_expected: Array[int] = classes.duplicate()
	chain_expected.append(0)
	var slope_counts_expected: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 8, 8]
	var under_counts_expected: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 9]
	var wrong := PackedStringArray()
	var got_counts: Array = []
	for sort: String in ["h", "v"]:
		var pack := _memo_pack(sort)
		var slope_counts: Array[int] = []
		for c in classes:
			var kept := pack.slopes(c)
			var walked := pack.slopes_walk(c)
			if kept != walked:
				wrong.append("%s: slopes(%d) %s, the walk %s" % [sort, c, str(kept), str(walked)])
			slope_counts.append(pack.slope_count)
			var again := pack.slopes(c)
			if again != kept or pack.slope_count != slope_counts[-1]:
				wrong.append("%s: slopes(%d) asked again %s at the count %d, first %s at %d" % [sort, c, str(again), pack.slope_count, str(kept),
					slope_counts[-1]])
		var kept_classes: Array[int] = []
		for n in range(pack.slope_count):
			kept_classes.append(pack.slope_rho[n])
		if kept_classes != classes.slice(0, LiquidSettlePack.CLASS_MEMO):
			wrong.append("%s: the classes kept %s, not the first eight asked" % [sort, str(kept_classes)])
		var chain: Array[int] = []
		var under_counts: Array[int] = []
		var key := LiquidSettlePack.RHO_END
		for _asking in range(classes.size() + 2):
			var found := pack.next_class(key)
			var walked := pack.next_class_walk(key)
			if found != walked:
				wrong.append("%s: next_class(%d) %d, the walk %d" % [sort, key, found, walked])
			chain.append(found)
			under_counts.append(pack.under_count)
			var again := pack.next_class(key)
			if again != found or pack.under_count != under_counts[-1]:
				wrong.append("%s: next_class(%d) asked again %d at the count %d, first %d at %d" % [sort, key, again, pack.under_count, found,
					under_counts[-1]])
			if found == 0:
				break
			key = found
		got_counts.append([sort, slope_counts, chain, under_counts])
		if slope_counts != slope_counts_expected or chain != chain_expected or under_counts != under_counts_expected:
			wrong.append("%s: slope counts %s, the chain %s, under counts %s" % [sort, str(slope_counts), str(chain), str(under_counts)])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := (wrong.is_empty() and classes.size() == LiquidSettlePack.CLASS_MEMO + 2 and LiquidSettlePack.UNDER_MEMO == LiquidSettlePack.CLASS_MEMO + 1
		and logged.is_empty())
	var msg := "expected on both pairs of %d classes the slopes of each class the walk's, asked again the same, slope_count %s, the first eight kept, the chain of next classes %s, each the walk's and the same asked again, under_count %s, nothing logged; got %s, %d wrong%s%s, logged %s (%d ms)" % [
		classes.size(), str(slope_counts_expected), str(chain_expected), str(under_counts_expected), str(got_counts), wrong.size(),
		"" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 4)), str(logged.slice(0, 3)), Time.get_ticks_msec() - start]
	return H.result("settle_pack_memo_equals_the_walk", ok, msg)


static func _test_memo_is_a_passs() -> Dictionary:
	## The memo is a pass's: begin_pass empties it, and that reset is owed.
	## On LiquidSettleStates.memo_state("v") with a pass begun, the slopes
	## of the densest class c (particle 0's, in a) kept, v1 = slopes(c),
	## and the chain begun, next_class(RHO_END). Particle 0 crosses to b by
	## the pack's own cross_over, which moves a quarter of a cell of class
	## c from the upper cell to the lower: c's own amount in a falls by
	## 2^18 and in b rises by as much, and a's slope loses the height a
	## over b with it. (a) Without a new begin_pass, slopes(c) still gives
	## v1, the kept words, while slopes_walk(c) gives the slopes as they
	## stand, not v1. (b) After begin_pass, slope_count and under_count
	## are 0, and slopes(c) is slopes_walk(c), not v1. Break: leave either
	## count unreset in begin_pass.
	var start := Time.get_ticks_msec()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var pack := _memo_pack("v")
	var c := pack.class_of(0)
	var v1 := pack.slopes(c)
	pack.next_class(LiquidSettlePack.RHO_END)
	var before := [pack.slope_count, pack.under_count]
	pack.cross_over(0)
	var kept := pack.slopes(c)
	var walked := pack.slopes_walk(c)
	var crossed := pack.side_of(0)
	pack.begin_pass()
	var counts := [pack.slope_count, pack.under_count]
	var formed := pack.slopes(c)
	var walked_again := pack.slopes_walk(c)
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := (before == [1, 1] and crossed == 1 and kept == v1 and walked != v1 and counts == [0, 0] and formed == walked_again
		and formed != v1 and formed == walked and logged.is_empty())
	var msg := "expected the counts [1, 1] after the first asking of each, particle 0 in b after its crossing, the kept slopes %s read before a new pass where the walk gives others, the counts [0, 0] after begin_pass and then the walk's slopes, not the kept ones, nothing logged; got the counts %s, the side %d, the kept %s and the walk %s, then the counts %s, slopes %s and the walk %s, logged %s (%d ms)" % [
		str(v1), str(before), crossed, str(kept), str(walked), str(counts), str(formed), str(walked_again), str(logged.slice(0, 3)),
		Time.get_ticks_msec() - start]
	return H.result("settle_pack_memo_is_a_passs", ok, msg)

static func _test_equals_twin_on_states() -> Dictionary:
	## On every state laid for the stage (LiquidSettleStates.cases) the
	## pack leaves the words the twin leaves, and the states meet together
	## everything they were laid for.
	## Each state is one the device's solver takes: its buffers are of the
	## solver's sizes, its table and its words in the liquids' ranges
	## (_refusal). For each of the four phases, from the state as laid:
	## LiqSettle.run_phase (the twin's deduplicated walk), the same under
	## PLAIN (every candidate valued, the device's walk, equal by the
	## twin's own law), LiquidSettleStates.tally's run by the twin's
	## public parts (the tally is of the twin's run when the two are
	## equal), and LiquidSettlePack.run_phase all leave one state, array
	## for array (LiquidParity.compare). And the whole stage, four phases
	## with the cell lists rebuilt before each: LiquidSettlePack.run
	## leaves what LiqSettle.run leaves. Every name a state declares in
	## "meets" is found in it by the tally, every name of MUST_MEET is
	## found in some state, and no state meets a name of NEVER_MET (an
	## exchange of one for one, which the swap of the same two particles
	## always stands before, and a share that leaves its giver dead,
	## which that particle's move stands before).
	## The outcomes derived by hand ("leaves": after the whole stage, the
	## cell, the amount or the sink credit of every particle in index
	## order), with rho_w = 16_384 for water, rho_m = 221_184 for mercury,
	## rho_s = 40_960 for sand, E = 131_072 an eighth of a cell, F =
	## FRAC_ONE, water's viscosity 314_572 (paced by 157_286 / 314_572, a
	## half) and mercury's 157_286 (unpaced). In a pair of one class with
	## both cells at or under F, a transfer of t from a to b changes the
	## gravity by t * (D_b - D_a) + 2 * rho * t^2 (S6), with D = rho * 2 *
	## (hh + the cell's fill), hh = F for the upper cell of a vertical
	## pair and 0 otherwise.
	##   - level_three_one, 3 E beside 1 E of water: a move of E from a
	##     changes the gravity by rho * (E * (2 E - 6 E) + 2 E^2) = -2 *
	##     rho * E^2, under 0; the share's optimum is (6 E - 2 E) / 4 = E,
	##     a whole particle of a, which the remainder rule leaves to the
	##     move; the three moves tie and the first in a's order, particle
	##     0, crosses: cells [6, 5, 5, 6]. Then 2 E beside 2 E: a move
	##     changes the gravity by 2 * rho * E^2, above 0, and the optimum
	##     is 0: nothing more.
	##   - level_one_three, its mirror: the first of b's order, particle
	##     1, crosses to a: cells [5, 5, 6, 6].
	##   - level_two_one, 2 E beside 1 E: a move changes the gravity by
	##     rho * (E * (2 E - 4 E) + 2 E^2) = 0, not under 0; the optimum
	##     is (4 E - 2 E) / 4 = 65_536, under a particle and over the dead
	##     band, paced to 32_768; it lowers the gravity (32_768 * (-2 E)
	##     + 2 * 32_768^2 is under 0) and passes from particle 0 (a's
	##     largest, the first among equals) to particle 2: amounts
	##     [98_304, E, 163_840]. Water's key has then shared at its pace,
	##     and no move lowers the gravity (of 98_304: 98_304 * (-E + 2 *
	##     98_304) is above 0).
	##   - ties_to_first_around, particles 0, 2 and 3 in a and 1 in b: 3 E
	##     beside 1 E again, and a's order is by index, so particle 0
	##     crosses: cells [6, 6, 5, 5].
	##   - guard_closed_three, three whole cells of mercury beside an
	##     empty cell: the guard at x = F, rho_m and a fill of 3 F =
	##     3_145_728 is closed (it closes at 2_873_853: the range rows),
	##     so only relief counts: a move of F takes a's excess from 2 F
	##     to F, (F - 2 F) * (F + 2 F) = -3 * 2^40 = -3_298_534_883_328,
	##     and b's from 0 to 0; particle 0 crosses. Then 2 F beside F,
	##     the guard open: a move would take a's excess to 0 (-2^40) and
	##     b's to F (+2^40), 0 in all, and changes the gravity by F * (2 F
	##     - 4 F) * rho + 2 * rho * F^2 = 0; no particle is under the
	##     ceiling to receive a share: cells [6, 5, 5].
	##   - guard_closed_by_an_out_particle (N5), twenty eighths of
	##     water (particles 0 to 19), a whole cell of steam (20), out
	##     beside the liquids, and forty eighths of mercury (21 to 60)
	##     beside an empty cell: the guard reads the steam's whole cell
	##     among the live amounts and is closed at every pass (the
	##     state's comment in LiquidSettleStates has the figures: the
	##     larger fill is never under 4_849_664, and the guard closes at
	##     2_873_853), so only relief counts; every eighth of a relieves
	##     alike and the first in a's order crosses at each of the 32
	##     passes the cap allows: the twenty waters, then the mercuries
	##     21 to 32: cells [6 x 20, 5, 6 x 12, 5 x 28].
	##   - share_worked_water (design 6.10), 600_000 beside 400_000 in
	##     particles of 200_000: the optimum is (1_200_000 - 800_000) / 4
	##     = 100_000, under a particle; paced, 50_000 passes from
	##     particle 0 to particle 3 (b's smallest, the first among
	##     equals): amounts [150_000, 200_000, 200_000, 250_000, 200_000].
	##     The key is then paced; a move of 150_000 would change the
	##     gravity by 150_000 * (900_000 - 1_100_000) + 2 * 150_000^2,
	##     above 0, and one of 200_000 by more.
	##   - share_worked_mercury, the same amounts unpaced: 100_000
	##     passes, [100_000, 200_000, 200_000, 300_000, 200_000], and the
	##     two cells are level: the optimum is then 0.
	##   - share_film (design 6.10), 80_000 of mercury over 968_726 (seven
	##     eighths and 51_222): the gravity optimum is (2 F + 160_000 -
	##     1_937_452) / 4 = 79_925, held to the lower cell's room, F -
	##     968_726 = 79_850, which is under the film's amount (so the
	##     remainder rule lets it be) and unpaced; it passes from particle
	##     0 to particle 8, the only one under the ceiling's reach as the
	##     smallest (51_222 + 79_850 = E): amounts [150, E, E, E, E, E, E,
	##     E, E]. The whole move would put the lower cell 150 over. Then
	##     the lower cell is full: the range is the point 0.
	##   - tracer_first_swap (design 6.10), an eighth of mercury (particle
	##     0) and seven of water over eight of water, every upper particle
	##     with a credit of POS_ONE, the upper row odd: the swap of
	##     particle 0 with particle 8, b's first, changes no fill and
	##     lowers the gravity; its holder, particle 0, gains
	##     LiquidSettlePack.gain(rho_m, rho_w, water's viscosity) = 5056
	##     (the range rows; the medium is water, 15 E against E), is due
	##     at POS_ONE + 5056, and pays POS_ONE: 5056. The exchange of one
	##     for one has the swap's value and comes later. Then the mercury
	##     is below and nothing lowers the gravity. The other seven upper
	##     particles held no candidate and are stored 0; particle 8 came
	##     up and keeps its 0: cells [7, 4 x 8, 7 x 7], credits [5056, 0
	##     x 15].
	##   - sink_tracer_waits, the tracer with no credit: the holder
	##     accrues 5056, under POS_ONE, and waits; nothing is taken and
	##     its credit is stored: credits [5056, 0 x 15], no cell changed.
	##   - sink_tracer_even_row, the tracer in the fixture whose upper row
	##     is even, with the credits: the holder pays POS_ONE and its gain
	##     beside, POS_ONE + 5056 - POS_ONE - 5056 = 0: every credit 0,
	##     cells [10, 7 x 8, 10 x 7].
	##   - sink_stored_range (N9; test_liquid_settle_sink.gd's fixture),
	##     two eighths of mercury (particles 0 and 1, laid with credits
	##     of POS_ONE and 60_000) and six of water (POS_ONE each) over
	##     seven of mercury and an eighth of water (particle 15), both
	##     cells full: mercury holds nine eighths of the pair to water's
	##     seven and is the medium, unpaced: the gain is 10_112. Each
	##     mercury of a against particle 15 is a swap that leaves the
	##     fills and descends alike; the first accrues 65_536 + 10_112 =
	##     75_648 and the second 60_000 + 10_112 = 70_112, both are due,
	##     and the first stands. Particle 0 swaps with 15 and pays
	##     POS_ONE (the upper row is odd): 10_112. Then b is all mercury:
	##     nothing. Particle 1 was due and did not pass: its 70_112 is
	##     stored held to POS_ONE; the six waters of a are stored 0 and
	##     particle 15, which came up, keeps its 0: cells [7, 4 x 7, 7 x
	##     7, 4], credits [10_112, 65_536, 0 x 14].
	##   - sink_medium_at_equal_amounts (S18), eight eighths of water
	##     over eight of ash (class 8192, a sediment with no viscosity
	##     in the fixture's table), no credit laid: a move would put a
	##     full cell an eighth over; each water against each ash is a
	##     swap that leaves the fills and descends, so each water is
	##     asked once. Water and ash hold equal amounts over the pair, so
	##     the medium is the more viscous of the two, water, which paces:
	##     the gain is 10_922 * (16_384 - 8192) / 16_384 = 5461, times
	##     157_286 / 314_572 = 2730 (from ash's viscosity it would be
	##     5461). 2730 is under POS_ONE: every water waits; the exchanges
	##     of one for one have the swaps' holders, who wait; no key is in
	##     both cells, so nothing is shared. Nothing is taken and each
	##     holder's credit is stored: credits [2730 x 8, 0 x 8], no cell
	##     changed.
	##   - sink_medium_of_two_substances (S18; the table of
	##     LiquidSettleStates.light_props, whose Light is a liquid of
	##     steam's class, 9, with water's viscosity), an eighth of steam
	##     (particle 0) and seven of mercury (1 to 7) over six eighths of
	##     Light (8 to 13) and a quarter of steam (14): the steams are
	##     out beside the liquids and stand in the fills, so both cells
	##     are full and no move relieves. Each mercury against each Light
	##     is a swap that leaves the fills and descends. Class 9 holds
	##     nine eighths of the pair, the steams' three among them, to
	##     mercury's seven and is the medium (from the particles that
	##     take part it would be mercury, seven to six); its viscosity is
	##     the largest among its live particles' substances, Light's
	##     314_572 (the steams, its first and its last particle, have
	##     none), which paces: the gain is 10_922 * (221_184 - 9) /
	##     221_184 = 2_415_673_350 / 221_184 = 10_921, times 157_286 /
	##     314_572 = 5460 (through mercury or through steam it would be
	##     10_921). Under POS_ONE: every mercury waits, and nothing is
	##     taken (mercury's key is in a alone, so nothing is shared). The
	##     steam of a was live in the upper cell and held no candidate:
	##     0. Credits [0, 5460 x 7, 0 x 7], no cell changed.
	##   - exchange_one_for_two, a quarter of mercury (particle 0) and
	##     six eighths of water over eight of water, credits POS_ONE: a
	##     swap with one eighth would put b an eighth over; the exchange
	##     for b's first two eighths (particles 7 and 8) changes no fill
	##     and lowers the gravity; particle 0 is due and pays: cells [7,
	##     4 x 8, 7 x 6], credits [5056, 0 x 14].
	##   - change_grain (design 6.10), a grain of sand of 16_573 q
	##     (particle 0) with 114_499 and seven eighths of water over eight
	##     eighths, both cells full: the swap and the exchange for b's
	##     first eighth would put a 114_499 over; the exchange with
	##     change crosses the grain and passes 16_573 of particle 9, b's
	##     first, to the receiver of its key in a with room under the
	##     ceiling, the smallest: particle 1, 114_499 + 16_573 = E. Its
	##     gravity change is g * t + h * t^2 with h = 2 * (rho_s - rho_w)
	##     = 49_152 and g = (2 * rho_w * 16_573 - rho_s * 2_130_298) + 2 *
	##     rho_w * F = -52_354_203_648: -854_165_915_959_296 at t =
	##     16_573, under 0. The holder, the grain, gains
	##     LiquidSettlePack.gain(rho_s, rho_w, water's viscosity) = 3276
	##     (the range rows), is due at POS_ONE + 3276 and pays POS_ONE:
	##     cells [7, 4 x 8, 7 x 8], amounts [16_573, E x 8, 114_499, E x
	##     7], credits [3276, 0 x 16].
	##   - xshare_amount_and_bands, 502_048 of mercury and 546_528 of
	##     water beside 500_000 and 548_576, side by side, both cells
	##     full: every whole candidate would put a cell over; g =
	##     -4096 * (rho_m - rho_w) = -838_860_800 and h = 409_600, so the
	##     amount is 1024 (the range rows), paced by water to 512: mercury
	##     passes from a to b and water from b to a: amounts [501_536,
	##     547_040, 500_512, 548_064]; both keys are then paced.
	##   - exchange_tries_tie (S8, S7; u = 65_536, a sixteenth of a
	##     cell), 4 u and 4 u of mercury (particles 0 and 1) and 5 u of
	##     water (2) beside water of 1 u, 2 u, 2 u and 8 u (3 to 6), the
	##     waters 2, 3, 4 and 6 of one key and 5 of its own. The state's
	##     comment in LiquidSettleStates derives the first pass: the two
	##     tries of particle 0, for b's first two waters and for its
	##     first three, are both valued -28_006_760_182_710_272, under
	##     every other candidate, and the first, the count one short, is
	##     taken: particle 0 crosses to b and particles 3 and 4 to a.
	##     Then 4 u of mercury under 8 u of water stand beside 4 u under
	##     10 u; a cell of M under W holds rho_m * M^2 + rho_w * W * (2 *
	##     M + W), and both cells are under a cell, so nothing relieves.
	##     No whole candidate lowers the gravity: a mercury crossing
	##     whole leaves 8 u beside none, 32 * rho_m * u^2 more, where
	##     the water can give back 34 * rho_w * u^2 at the most (beside
	##     such mercury its least is 274 * rho_w * u^2, 5 u over the
	##     mercury and 13 u, against 308 now); a water crossing for a
	##     change of mercury of its own amount t, like an exchange share
	##     of t, costs 2 * t^2 * (rho_m - rho_w); of the moves that keep
	##     both cells within a cell, a's waters go to the fuller side
	##     and particle 5, 2 u toward a, changes the gravity by 2 *
	##     rho_w * (s^2 - s * (F_b - F_a)) = 2 * rho_w * (4 - 4) u^2 =
	##     0, not under 0. The shares: water's slope is 2 * rho_w * (M
	##     + W), so the ash key's optimum is (24 u - 28 u) / 4 = -u,
	##     65_536 from b to a, under b's least particle of the key (8
	##     u), paced by water to 32_768 and valued 2 * rho_w * (t^2 - 2
	##     u * t) = -1.5 * rho_w * u^2 = -105_553_116_266_496; mercury's
	##     slope is 2 * (rho_m * M + rho_w * W), its optimum 2 * rho_w *
	##     (8 u - 10 u) / (4 * rho_m) = -4854 and that share's value 2 *
	##     rho_m * 4854^2 - 4 * rho_w * u * 4854 = -10_424_999_018_496,
	##     above the water's. So 32_768 passes from particle 6 (b's
	##     only particle of the key) to particle 3 (a's smallest):
	##     491_520 and 98_304, and the key has shared at its pace. Third
	##     pass, 8.5 u of water beside 9.5 u: mercury's optimum is -2 *
	##     rho_w * u / (4 * rho_m) = -2_147_483_648 / 884_736 = -2427
	##     (toward zero), unpaced: 2427 passes from particle 0 to
	##     particle 1, 259_717 and 264_571; particle 5's move is now 2 *
	##     rho_w * (4 - 2) u^2, above 0. Fourth pass: mercury's optimum
	##     is 2 * (rho_m * 4854 - rho_w * u) / (4 * rho_m) = -229_376 /
	##     884_736 = 0; the ash key is marked; the exchange share that
	##     would take the mercury back needs a water key unmarked and in
	##     both cells, and particle 5's is in b alone; nothing is taken.
	##     Cells [6, 5, 5, 5, 5, 6, 6], amounts [259_717, 264_571,
	##     327_680, 98_304, 131_072, 131_072, 491_520]. (With the
	##     reaching count tried first the third water crosses too, 14 u
	##     stand beside 12 u, and the next pass moves particle 3 back:
	##     cells [6, 5, 5, 6, 5, 5, 6] and the amounts as laid.) The
	##     whole candidates of the second to fourth passes are surveyed
	##     here by their reasons, not valued one by one.
	## Break: the pack's walk in another order than the cell's, a class
	## sum read from the pair's start, a credit kept across pairs, a value
	## compared in one word, or a state laid that the twin stops on.
	var start := Time.get_ticks_msec()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var rows := LiquidSettleStates.cases()
	var names := {}
	var faults := PackedStringArray()
	var wrong := PackedStringArray()
	var undeclared := PackedStringArray()
	var by_hand := PackedStringArray()
	var seen := {}
	var compared := 0
	var derived := 0
	for row in rows:
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		var props: CellProps = row["props"]
		var meets: PackedStringArray = row["meets"]
		var leaves: Dictionary = row["leaves"]
		names[case_name] = true
		var refusal := _refusal(s, props)
		if refusal != "":
			faults.append("%s: %s" % [case_name, refusal])
		var met := {}
		for phase in range(LiqSettle.PHASES):
			var twin := _copy(s)
			LiqSettle.run_phase(twin, phase)
			var plain := _copy(s)
			LiqSettle.run_phase(plain, phase, LiqSettle.PLAIN)
			var replay := LiquidSettleStates.tally(s, phase, met)
			var packed := _copy(s)
			LiquidSettlePack.run_phase(packed, phase, true)
			compared += 3
			var differences: Array[String] = [LiquidParity.compare(twin, plain), LiquidParity.compare(twin, replay), LiquidParity.compare(twin, packed)]
			if differences != ["equal", "equal", "equal"]:
				wrong.append("%s, phase %d: PLAIN %s, the tally's run %s, the pack %s" % [case_name, phase, differences[0], differences[1],
					differences[2]])
		var whole_twin := _copy(s)
		LiqSettle.run(whole_twin)
		var whole_pack := _copy(s)
		LiquidSettlePack.run(whole_pack, true)
		compared += 1
		var whole := LiquidParity.compare(whole_twin, whole_pack)
		if whole != "equal":
			wrong.append("%s, the stage: %s" % [case_name, whole])
		for what in meets:
			if not LiquidSettleStates.MUST_MEET.has(what):
				undeclared.append("%s: \"%s\" is no name of MUST_MEET" % [case_name, what])
			elif int(met.get(what, 0)) == 0:
				undeclared.append("%s: \"%s\" not met (met: %s)" % [case_name, what, str(met.keys())])
		for what: String in met:
			seen[what] = int(seen.get(what, 0)) + int(met[what])
		if not leaves.is_empty():
			derived += 1
			var left := _left(whole_pack)
			for key: String in leaves:
				if left[key] != leaves[key]:
					by_hand.append("%s: %s %s for %s" % [case_name, key, str(left[key]), str(leaves[key])])
	var unmet := PackedStringArray()
	for what in LiquidSettleStates.MUST_MEET:
		if int(seen.get(what, 0)) == 0:
			unmet.append(what)
	for what in LiquidSettleStates.NEVER_MET:
		if int(seen.get(what, 0)) != 0:
			unmet.append("met against its reason: " + what)
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := (rows.size() > 0 and names.size() == rows.size() and faults.is_empty() and wrong.is_empty() and undeclared.is_empty() and by_hand.is_empty()
		and unmet.is_empty() and derived == 19 and compared == rows.size() * 13 and logged.is_empty())
	var msg := "expected every state with a name of its own, none refused, the twin's PLAIN walk, the tally's run and the pack equal to the twin in each of four phases and the pack's stage equal to the twin's, every declared name met, all %d names of MUST_MEET met and none of NEVER_MET, the 19 outcomes derived by hand left, nothing logged; got %d state(s) (%d names), refused %s, %d compared, %d wrong%s%s, declared and not met %s, unmet %s, %d derived with %s off, logged %s (%d ms)" % [
		LiquidSettleStates.MUST_MEET.size(), rows.size(), names.size(), str(faults), compared, wrong.size(), "" if wrong.is_empty() else ": ",
		"; ".join(wrong.slice(0, 4)), str(undeclared.slice(0, 40)), str(unmet), derived, str(by_hand.slice(0, 4)), str(logged.slice(0, 3)),
		Time.get_ticks_msec() - start]
	return H.result("settle_pack_equals_twin_on_states", ok, msg)


static func _test_equals_twin_drawn() -> Dictionary:
	## On 1024 drawn pairs (LiquidSettleStates.drawn, by FixedMath.hash32
	## on the registry's table: amounts 1 to FRAC_ONE, the registry's
	## carried substances with their kinds, speeds on both sides of the
	## quiet gate, pressures to 2^31 - 1, credits in range, dead
	## particles, solutes, cells part full, full, over and crowded) the
	## pack's stage leaves the words the twin's stage leaves, array for
	## array, the invocations ascending for the even pairs and descending
	## for the odd, and the twin's PLAIN walk leaves them too. Every
	## drawn state is one the device's solver takes. The draws are held
	## not to be idle or of one sort, by the twin's tally over them: every
	## kind of candidate is taken, pairs wait for the pace, passes close
	## the guard, some pair meets the pass cap, and pairs of each fixture
	## are drawn. The counts are the replay's and are not pinned. No
	## figure is derived by hand here: the states of
	## settle_pack_equals_twin_on_states carry those. Break: as there.
	var start := Time.get_ticks_msec()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var props := LiquidSettleStates.registry_props()
	var tally := LiqSettleTally.new()
	var wrong := PackedStringArray()
	var faults := PackedStringArray()
	var shapes := {}
	for n in range(DRAWN):
		var s := LiquidSettleStates.drawn(n, props)
		shapes[[s.width, s.obstacle[4]]] = true
		var refusal := _refusal(s, props)
		if refusal != "":
			faults.append("pair %d: %s" % [n, refusal])
		var twin := _copy(s)
		LiqSettle.run(twin, 0, tally)
		var plain := _copy(s)
		LiqSettle.run(plain, LiqSettle.PLAIN)
		var packed := _copy(s)
		LiquidSettlePack.run(packed, n % 2 == 0)
		var differences: Array[String] = [LiquidParity.compare(twin, plain), LiquidParity.compare(twin, packed)]
		if differences != ["equal", "equal"]:
			wrong.append("pair %d: PLAIN %s, the pack %s" % [n, differences[0], differences[1]])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var idle := PackedStringArray()
	for kind in range(LiqSettleChoice.MOVE_AB, LiqSettleChoice.KINDS):
		if tally.taken[kind] == 0:
			idle.append("no candidate of kind %d taken" % kind)
	if tally.waits == 0:
		idle.append("no pair waited")
	if tally.passes_closed == 0:
		idle.append("no pass closed")
	if tally.pairs_capped == 0:
		idle.append("no pair capped")
	if tally.books_bad != 0:
		idle.append("%d stage(s) broke the books" % tally.books_bad)
	if shapes.size() != 3:
		idle.append("%d fixture(s) drawn, not 3" % shapes.size())
	var ok := wrong.is_empty() and faults.is_empty() and idle.is_empty() and logged.is_empty()
	var msg := "expected the pack's stage and the twin's PLAIN walk equal to the twin's stage on %d drawn pairs, none refused, every kind taken and waits, closed passes, a capped pair and the three fixtures among them, nothing logged; got %d wrong%s%s, refused %s, %s, taken by kind %s, %d waits, %d closed passes, %d capped, logged %s (%d ms)" % [
		DRAWN, wrong.size(), "" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 4)), str(faults.slice(0, 3)),
		"the draws not idle" if idle.is_empty() else str(idle), str(tally.taken), tally.waits, tally.passes_closed, tally.pairs_capped,
		str(logged.slice(0, 3)), Time.get_ticks_msec() - start]
	return H.result("settle_pack_equals_twin_drawn", ok, msg)


static func _test_order_free() -> Dictionary:
	## The order of a phase's invocations changes nothing (S1), and
	## neither does what the scratch held. A dispatch runs its
	## invocations in no order a stage may lean on; the pack runs them
	## one after another on the one state, so an invocation that read a
	## word another had stored, or stored to another pair's particle,
	## would leave another state under the other order. By the law: an
	## invocation reads and stores the particles of its pair's two cells
	## alone (and the fields no invocation of the stage stores), the
	## pairs of a phase share no cell, and the changed flag is a 1 from
	## any of them. On every state of LiquidSettleStates.cases, in each
	## phase of more than one pair, the cells taken ascending and
	## descending leave one state, and so does the whole stage in both
	## orders; the scenes of many pairs a phase (scene_rooms,
	## scene_every_kind, scene_open_edges, scene_open_unformed,
	## sink_column_of_three) are where the two orders differ in what
	## runs first. A phase of one pair or none is not run descending:
	## one invocation acts at the most, and the two orders are one run
	## (the review of Task 18). And the scratch: run_phase hands
	## a scratch of WORK_STALE in every word (every flag set and a gain),
	## the stage hands each phase what the phase before left, and here a
	## phase handed a scratch of zeros and one of -1 leaves the same
	## state again: an invocation writes a particle's two words before it
	## reads them. No figure to derive: equalities of the pack with
	## itself, beside its equality with the twin in the tests above; and
	## not of a pack that does nothing: in at least 100 of the phases the
	## pack changes the state, and in at least 8 of the phases of more
	## than one pair, counted as one figure (a phase of several pairs in
	## which nothing acts would show nothing of the order).
	## Break: read a scratch word before begin_pair wrote it, keep a
	## paced key or a credit from one invocation to the next, or pair a
	## cell that is another pair's.
	var start := Time.get_ticks_msec()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var wrong := PackedStringArray()
	var compared := 0
	var many := 0
	var acted := 0
	var acted_many := 0
	for row in LiquidSettleStates.cases():
		var case_name: String = row["name"]
		var s: LiquidState = row["state"]
		for phase in range(LiquidSettlePack.PHASES):
			var pairs := LiqSettle.pairs_of(s, phase, false).size() / 2
			if pairs > 1:
				many += 1
			var up := _copy(s)
			LiquidSettlePack.run_phase(up, phase, true)
			if LiquidParity.compare(s, up) != "equal":
				acted += 1
				if pairs > 1:
					acted_many += 1
			var results: Array[String] = []
			if pairs > 1:
				var down := _copy(s)
				LiquidSettlePack.run_phase(down, phase, false)
				results.append("descending " + LiquidParity.compare(up, down))
			for stale: int in [0, -1]:
				var other := _copy(s)
				var scratch := LiquidSettlePack.fresh_work(other)
				scratch.fill(stale)
				LiquidSettlePack.run_phase_on(other, phase, pairs % 2 == 0, scratch)
				results.append("a scratch of %d %s" % [stale, LiquidParity.compare(up, other)])
			compared += results.size()
			for result in results:
				if not result.ends_with(" equal"):
					wrong.append("%s, phase %d: %s" % [case_name, phase, result])
		var stage_up := _copy(s)
		LiquidSettlePack.run(stage_up, true)
		var stage_down := _copy(s)
		LiquidSettlePack.run(stage_down, false)
		compared += 1
		var whole := LiquidParity.compare(stage_up, stage_down)
		if whole != "equal":
			wrong.append("%s, the stage: %s" % [case_name, whole])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var ok := wrong.is_empty() and compared > 0 and acted_many >= 8 and acted >= 100 and logged.is_empty()
	var msg := "expected ascending and descending invocations (in every phase of more than one pair) and any scratch to leave one state in every phase of every state and over the whole stage, the pack changing the state in at least 100 phases and in at least 8 phases of more than one pair, nothing logged; got %d compared, %d phase(s) in which the pack acts, %d of them of more than one pair (of %d such phases), %d wrong%s%s, logged %s (%d ms)" % [
		compared, acted, acted_many, many, wrong.size(), "" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 4)), str(logged.slice(0, 3)),
		Time.get_ticks_msec() - start]
	return H.result("settle_pack_order_free", ok, msg)


static func _test_every_kind_scene() -> Dictionary:
	## Task 9's scene of every kind (LiquidTestHelpers.every_kind_scene:
	## nine rooms, each laid for a kind of candidate or a gate) over
	## twelve substeps, each substep the fields formed again and then the
	## stage: four phases with the cell lists rebuilt before each, as the
	## stage rebuilds them. After every substep the pack's state is the
	## twin's, array for array, with the invocations ascending in one run
	## and descending in another; the twin under PLAIN is carried beside
	## them. The scene is not idle: the twin's tally over the twelve
	## substeps takes every kind of candidate and has pairs that wait
	## (settle_every_kind_scene_vacuity holds the same of the twin). An
	## equality with no pinned figure. Break: leave the lists of a phase
	## as the phase before left them, carry the scratch's gain from one
	## phase into the next pair, or lose a candidate kind.
	var start := Time.get_ticks_msec()
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var twin := L.every_kind_scene()
	var plain := L.every_kind_scene()
	var up := L.every_kind_scene()
	var down := L.every_kind_scene()
	var tally := LiqSettleTally.new()
	var wrong := PackedStringArray()
	var substeps := 0
	for substep in range(LiquidConstants.SUBSTEPS_PER_TICK):
		L.settle_fields(twin)
		LiqSettle.run(twin, 0, tally)
		L.settle_fields(plain)
		LiqSettle.run(plain, LiqSettle.PLAIN)
		L.settle_fields(up)
		LiquidSettlePack.run(up, true)
		L.settle_fields(down)
		LiquidSettlePack.run(down, false)
		substeps += 1
		var results: Array[String] = [LiquidParity.compare(twin, plain), LiquidParity.compare(twin, up), LiquidParity.compare(twin, down)]
		if results != ["equal", "equal", "equal"]:
			wrong.append("substep %d: PLAIN %s, the pack ascending %s, descending %s" % [substep, results[0], results[1], results[2]])
	var logged := counter.logged()
	OS.remove_logger(counter)
	var idle := PackedStringArray()
	for kind in range(LiqSettleChoice.MOVE_AB, LiqSettleChoice.KINDS):
		if tally.taken[kind] == 0:
			idle.append("no candidate of kind %d taken" % kind)
	if tally.waits == 0:
		idle.append("no pair waited")
	var ok := wrong.is_empty() and substeps == 12 and idle.is_empty() and logged.is_empty()
	var msg := "expected the pack's state the twin's after each of 12 substeps of the scene of every kind, ascending and descending, every kind taken and pairs waiting, nothing logged; got %d substep(s), %d wrong%s%s, %s, taken by kind %s, %d waits, logged %s (%d ms)" % [
		substeps, wrong.size(), "" if wrong.is_empty() else ": ", "; ".join(wrong.slice(0, 3)), "not idle" if idle.is_empty() else str(idle),
		str(tally.taken), tally.waits, str(logged.slice(0, 3)), Time.get_ticks_msec() - start]
	return H.result("settle_pack_every_kind_scene", ok, msg)


static func _code_lines(text: String) -> PackedStringArray:
	## The lines of a GDScript text with their comments cut and their
	## string literals emptied (no string of the pack holds a quote).
	var lines := PackedStringArray()
	var literal := RegEx.create_from_string("\"[^\"]*\"")
	for line in text.split("\n"):
		var code := literal.sub(line, "\"\"", true)
		var at := code.find("#")
		if at >= 0:
			code = code.substr(0, at)
		lines.append(code)
	return lines


static func _test_text_guards() -> Dictionary:
	## What the pack's text is held to, since Task 19 transcribes it
	## function for function under the same names and a rule of the text
	## cannot be seen by a run.
	##   - The stage's functions are all there (STAGE_FUNCTIONS, 72
	##     names), so the reading below reads a stage and not a stub.
	##   - Names. No function, parameter, member or local of the pack
	##     (every name behind func, var, const or for, and every name of
	##     a parameter list) is a keyword, a reserved word or a built-in
	##     function of GLSL or one of Metal's function objects (ruling
	##     R301: Metal refused a stage's function named `divides`).
	##   - Two words. A value past a signed word is two words through
	##     LiquidMath and no int holds one. What a text can hold of that:
	##     no product is formed outside LiquidMath but an index by a
	##     constant (every * of the code stands between a name and WORDS
	##     or WORK_WORDS); no two words are joined in one int or split
	##     out of one: not by LiquidMath's routines (to_i64, from_i64),
	##     and not by a shift, since every shift of the code is one of
	##     the forms the stage needs, none of which reaches a word's
	##     width (the three constants 1 << 16, 1 << 17 and 1 << 20; a
	##     doubling or a quadrupling, << 1 and << 2; << CAP_SHIFT, by 4,
	##     and << POS_SHIFT, by 16, each on a value of a few bits; >>
	##     SETTLE_RHO_SHIFT on a density), and no integer literal is
	##     past a word (a join by a product is no index by a constant);
	##     no PackedInt64Array; no float and no division
	##     of a value that could be a quotient past a word (the only /
	##     divides a cell index by the grid's width). The sums are held
	##     by the asserts of the pack and of LiquidMath under the states
	##     at the arithmetic's edges, which run with the asserts on.
	##   - The twin's settle code is not leaned on: no name beginning
	##     LiqSettle stands in the code (the constants it shares are held
	##     equal in settle_pack_range_rows); the stores are
	##     LiquidApplyPack.set_particle, in the pack's set_particle alone.
	##   - No @warning_ignore.
	## Break: name a function `cross`, `less` or `step`, write a * b for
	## two amounts, join two words to compare them ((hi << 32) | lo: the
	## pack so changed leaves every state as the twin does, and only
	## this test can refuse it), or store through LiquidState.set_particle.
	var start := Time.get_ticks_msec()
	var text := FileAccess.get_file_as_string(PACK_PATH)
	var lines := _code_lines(text)
	var functions := {}
	var declared := {}
	var definition := RegEx.create_from_string("^(?:static )?func (\\w+)\\(([^)]*)\\)")
	var local := RegEx.create_from_string("\\b(?:var|const|for) (\\w+)")
	var product := RegEx.create_from_string("\\*")
	var index_product := RegEx.create_from_string("\\w+ \\* (?:WORDS|WORK_WORDS)\\b")
	var shift := RegEx.create_from_string("<<|>>")
	var shift_form := RegEx.create_from_string("^const \\w+ := 1 << (?:16|17|20)$|<< (?:1|2|CAP_SHIFT|POS_SHIFT)\\b|>> SETTLE_RHO_SHIFT\\b")
	var literal := RegEx.create_from_string("\\b(?:0x[0-9A-Fa-f_]+|\\d[\\d_]*)\\b")
	var offenders := PackedStringArray()
	for n in range(lines.size()):
		var code := lines[n]
		var found := definition.search(code)
		if found != null:
			functions[found.get_string(1)] = true
			declared[found.get_string(1)] = n + 1
			for parameter in found.get_string(2).split(","):
				var parameter_name := parameter.split(":")[0].strip_edges()
				if parameter_name != "":
					declared[parameter_name] = n + 1
		for named in local.search_all(code):
			declared[named.get_string(1)] = n + 1
		if product.search_all(code).size() != index_product.search_all(code).size():
			offenders.append("line %d: a product that is not an index by WORDS or WORK_WORDS" % (n + 1))
		for banned: String in ["to_i64", "from_i64", "PackedInt64Array", "float(", "LiqSettle", "@warning_ignore", "s.set_particle(", "**"]:
			if code.contains(banned):
				offenders.append("line %d: %s" % [n + 1, banned])
		if shift.search_all(code).size() != shift_form.search_all(code).size():
			offenders.append("line %d: a shift that is none of the stage's forms (it could join or split two words)" % (n + 1))
		for number in literal.search_all(code):
			var digits := number.get_string().replace("_", "")
			var value := digits.hex_to_int() if digits.begins_with("0x") else digits.to_int()
			if value < 0 or value > 0xFFFFFFFF:
				offenders.append("line %d: the literal %s is past a word" % [n + 1, number.get_string()])
		if code.contains(" / ") and not code.contains(" / s.width"):
			offenders.append("line %d: a division that is not a cell index by the width" % (n + 1))
		if code.contains("LiquidApplyPack.") and not code.contains("LiquidApplyPack.set_particle(s, i, word, value)"):
			offenders.append("line %d: the apply pack used for more than its store" % (n + 1))
	var missing := PackedStringArray()
	for function_name in STAGE_FUNCTIONS:
		if not functions.has(function_name):
			missing.append(function_name)
	for taken in GLSL_TAKEN:
		if declared.has(taken):
			offenders.append("line %d: the name %s is GLSL's or Metal's" % [declared[taken], taken])
	var stores := 0
	for code in lines:
		if code.contains("LiquidApplyPack.set_particle("):
			stores += 1
	var shifts_small := LiquidSettlePack.CAP_SHIFT == 4 and LiquidSettlePack.POS_SHIFT == 16
	var ok := (missing.is_empty() and offenders.is_empty() and stores == 1 and STAGE_FUNCTIONS.size() == 72 and declared.size() > 100
		and shifts_small)
	var msg := "expected the pack's text to define the stage's %d functions and to hold no name of GLSL's or Metal's (%d names), no product but an index by a constant, no 64-bit join or split (by a routine, by a shift that is none of the stage's forms, or by a literal past a word; CAP_SHIFT 4 and POS_SHIFT 16), no division but a cell index by the width, no name of the twin's settle code and one store through the apply pack's set_particle; got missing %s, offenders %s, %d store line(s), %d names read, the two shifts %s (%d ms)" % [
		STAGE_FUNCTIONS.size(), GLSL_TAKEN.size(), str(missing.slice(0, 8)), str(offenders.slice(0, 6)), stores, declared.size(),
		"as stated" if shifts_small else "not as stated", Time.get_ticks_msec() - start]
	return H.result("settle_pack_text_guards", ok, msg)
