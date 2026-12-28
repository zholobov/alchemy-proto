class_name TestLiquidConstants
extends RefCounted
## Unit tests for LiquidConstants, the integer liquid solver's constants
## (liquids design 2026-11-02, sections 4 to 7 and 13): every value held by
## equality, and the pressure bound of design B4 as a range test (exact T3).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_pinned(),
		_test_settle_constants_derived(),
		_test_range_pressure_bound(),
		_test_frame_cadence(),
	]


static func _test_frame_cadence() -> Dictionary:
	## The timing of liquids design 3: "the cell tick every sixth physics
	## frame (CellsSandbox.TICK_FRAMES 6). Each physics frame dispatches
	## two solver substeps; a tick holds SUBSTEPS_PER_TICK = 12 substeps",
	## and "the number of physics frames per tick is fixed". The sandbox
	## is read as text (CellsSandbox reads the SubstanceRegistry autoload,
	## which a script run does not load, so the class is not loaded here):
	## its four lines of the cadence, "const TICK_FRAMES := 6", "const
	## SUBSTEPS_PER_FRAME := LiquidConstants.SUBSTEPS_PER_TICK /
	## TICK_FRAMES", "var phase := _frame % TICK_FRAMES" with the boundary
	## "if phase == 0", and "tick.run_substeps(phase * SUBSTEPS_PER_FRAME,
	## SUBSTEPS_PER_FRAME)". By hand: 12 / 6 = 2 substeps a frame, and the
	## six frames of a tick run the substeps [0, 1], [2, 3], [4, 5], [6,
	## 7], [8, 9] and [10, 11]: each of the tick's twelve once, in order,
	## and none of the next tick's (6 * 2 = 12). Break: a cadence of four
	## frames a tick (three substeps a frame: the tick at every fourth
	## frame), of five (two a frame, 5 * 2 = 10: substeps 10 and 11 never
	## run), or a frame that runs its substeps from 0.
	var text := FileAccess.get_file_as_string("res://src/cells/cells_sandbox.gd")
	var lines := text.split("\n")
	var frames := -1
	var rx := RegEx.new()
	rx.compile("^const TICK_FRAMES := (\\d+)$")
	for line in lines:
		var m := rx.search(line)
		if m != null:
			frames = int(m.get_string(1))
	var stated: Array[bool] = [
		lines.has("const SUBSTEPS_PER_FRAME := LiquidConstants.SUBSTEPS_PER_TICK / TICK_FRAMES"),
		lines.has("\tvar phase := _frame % TICK_FRAMES"),
		lines.has("\tvar boundary := _run_tick if phase == 0 else Callable()"),
		lines.has("\ttick.run_substeps(phase * SUBSTEPS_PER_FRAME, SUBSTEPS_PER_FRAME)"),
	]
	var per_frame := LiquidConstants.SUBSTEPS_PER_TICK / frames if frames > 0 else 0
	var run: Array[int] = []
	for phase in range(maxi(frames, 0)):
		for k in range(per_frame):
			run.append(phase * per_frame + k)
	var all_twelve: Array[int] = []
	for k in range(12):
		all_twelve.append(k)
	var ok := (frames == 6 and stated == [true, true, true, true] and per_frame == 2
		and LiquidConstants.SUBSTEPS_PER_TICK == 12 and run == all_twelve)
	var msg := ("expected TICK_FRAMES 6, the sandbox's four lines of the cadence stated [true, true, true, true], "
		+ "SUBSTEPS_PER_FRAME 12 / 6 = 2 and the frames of a tick running the substeps 0 to 11 once in order; got %d, %s, "
		+ "%d and %s") % [frames, str(stated), per_frame, str(run)]
	return H.result("liquid_frame_cadence", ok, msg)


static func _test_pinned() -> Dictionary:
	## Every constant at its pinned value, by equality, in the order of
	## liquid_constants.gd: the substep count, the particle layout (word 14
	## the sink credit, W_SINK_CREDIT, since the settling design 6.9 and
	## 7.1; word 15 still reserved), the caps and quanta, the cell types,
	## the kinds (which must also be CellWorld's, so the solver and the cell
	## world name one set), the builder's starting values, which their
	## probes (plan Tasks 9, 8 and 14) re-pin here when they change, and the
	## settle stage's nine constants of the settling design 7.1 (ten
	## until its pass cap, SETTLE_PASS_CAP, left with the stage's first
	## law in amendment 3's Task F6, 2026-12-26), whose derivations
	## settle_constants_derived holds. And the density
	## correction's stiffness is gone (settling design 6.1 and 7.1): the
	## class holds no constant DENSITY_STIFFNESS_Q since the settling plan's
	## Task 16 took the correction out of the device's stage 7, its last
	## reader (the twin's left it at Task 14), and word 12 of the push block
	## that carried it is reserved, 0 (gpu_push_words_layout). And one
	## static fact of the boundary's walk (ruling R191; the settling plan's
	## Task 17): MERGE_ABOVE >= SPLIT_BELOW, 16 >= 4. The merge joins only
	## while a cell holds more than MERGE_ABOVE, so it leaves MERGE_ABOVE
	## or more, and while the fact holds such a cell is not under
	## SPLIT_BELOW: the clause in force reads the same whether it counts
	## the cell behind the merge or before it. The twin and the device
	## count it again behind the merge all the same; should the fact
	## break, that count is a result and wants a parity state of its own.
	## Break: change any value, re-export a kind from a different set,
	## keep the stiffness, or set MERGE_ABOVE under SPLIT_BELOW.
	var names: PackedStringArray = [
		"SUBSTEPS_PER_TICK", "PARTICLE_WORDS",
		"W_POS_X", "W_POS_Y", "W_VEL_X", "W_VEL_Y", "W_SUBSTANCE", "W_KIND", "W_AMOUNT", "W_ENERGY",
		"W_SOLUTE_A", "W_SOLUTE_AMT_A", "W_SOLUTE_B", "W_SOLUTE_AMT_B", "W_CARRY_X", "W_CARRY_Y",
		"W_SINK_CREDIT", "W_RESERVED_1",
		"VEL_CAP_Q", "GRAVITY_SUBSTEP_Q", "WEIGHT_SHIFT", "WEIGHT_ONE", "INV_RHO_SHIFT", "FLUID_FILL_Q",
		"VISC_RATE_DEN", "FLIP_NUM", "FLIP_DEN", "P_SETTLE_Q", "MERGE_SLOTS", "MERGE_ABOVE", "SPLIT_BELOW", "SPLIT_OFFSET_Q",
		"SPAWN_AMOUNT_Q", "TYPE_AIR", "TYPE_FLUID", "TYPE_WALL", "KIND_LIQUID", "KIND_GAS", "KIND_SEDIMENT",
		"JACOBI_ITERATIONS", "REST_SPEED_Q", "SPIGOT_SPREAD_Q", "EROSION_K_Q",
		"EROSION_RATE_TICK_Q",
		"SETTLE_RHO_SHIFT", "SETTLE_PV_W", "QUIET_SPEED_Q", "SHARE_CEIL_Q", "SHARE_MIN_Q",
		"SHARE_PACE_Q", "SINK_Q", "SIZE_MAX_Q", "SIZE_MIN_Q",
	]
	var expected: Array[int] = [
		12, 16,
		0, 1, 2, 3, 4, 5, 6, 7,
		8, 9, 10, 11, 12, 13,
		14, 15,
		655_360, 3276, 16, 65_536, 16, 524_288,
		12, 19, 20, 1, 4, 16, 4, 8192,
		131_072, 0, 1, 2, 0, 1, 2,
		40, 655, 104_858, 52_428,
		52_428,
		6, 256, 16_384, 1_048_576, 1024,
		157_286, 10_922, 262_144, 16_384,
	]
	var got: Array[int] = [
		LiquidConstants.SUBSTEPS_PER_TICK, LiquidConstants.PARTICLE_WORDS,
		LiquidConstants.W_POS_X, LiquidConstants.W_POS_Y, LiquidConstants.W_VEL_X, LiquidConstants.W_VEL_Y,
		LiquidConstants.W_SUBSTANCE, LiquidConstants.W_KIND, LiquidConstants.W_AMOUNT, LiquidConstants.W_ENERGY,
		LiquidConstants.W_SOLUTE_A, LiquidConstants.W_SOLUTE_AMT_A, LiquidConstants.W_SOLUTE_B,
		LiquidConstants.W_SOLUTE_AMT_B, LiquidConstants.W_CARRY_X, LiquidConstants.W_CARRY_Y,
		LiquidConstants.W_SINK_CREDIT, LiquidConstants.W_RESERVED_1,
		LiquidConstants.VEL_CAP_Q, LiquidConstants.GRAVITY_SUBSTEP_Q, LiquidConstants.WEIGHT_SHIFT,
		LiquidConstants.WEIGHT_ONE, LiquidConstants.INV_RHO_SHIFT, LiquidConstants.FLUID_FILL_Q,
		LiquidConstants.VISC_RATE_DEN, LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.P_SETTLE_Q, LiquidConstants.MERGE_SLOTS,
		LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, LiquidConstants.SPLIT_OFFSET_Q,
		LiquidConstants.SPAWN_AMOUNT_Q, LiquidConstants.TYPE_AIR, LiquidConstants.TYPE_FLUID,
		LiquidConstants.TYPE_WALL, LiquidConstants.KIND_LIQUID, LiquidConstants.KIND_GAS,
		LiquidConstants.KIND_SEDIMENT,
		LiquidConstants.JACOBI_ITERATIONS, LiquidConstants.REST_SPEED_Q,
		LiquidConstants.SPIGOT_SPREAD_Q, LiquidConstants.EROSION_K_Q,
		LiquidConstants.EROSION_RATE_TICK_Q,
		LiquidConstants.SETTLE_RHO_SHIFT, LiquidConstants.SETTLE_PV_W,
		LiquidConstants.QUIET_SPEED_Q, LiquidConstants.SHARE_CEIL_Q, LiquidConstants.SHARE_MIN_Q,
		LiquidConstants.SHARE_PACE_Q, LiquidConstants.SINK_Q, LiquidConstants.SIZE_MAX_Q, LiquidConstants.SIZE_MIN_Q,
	]
	var kinds_shared := (LiquidConstants.KIND_LIQUID == CellWorld.KIND_LIQUID
		and LiquidConstants.KIND_GAS == CellWorld.KIND_GAS
		and LiquidConstants.KIND_SEDIMENT == CellWorld.KIND_SEDIMENT)
	var aligned := names.size() == expected.size() and names.size() == got.size()
	var wrong := PackedStringArray()
	if aligned:
		for i in range(names.size()):
			if got[i] != expected[i]:
				wrong.append("%s %d (expected %d)" % [names[i], got[i], expected[i]])
	var source: Script = LiquidConstants
	var stiffness := source.get_script_constant_map().has("DENSITY_STIFFNESS_Q")
	var merge_leaves_no_clause := LiquidConstants.MERGE_ABOVE >= LiquidConstants.SPLIT_BELOW
	var ok := aligned and wrong.is_empty() and kinds_shared and not stiffness and merge_leaves_no_clause
	var msg := ("expected the %d constants at their pinned values, the kinds CellWorld's, no constant DENSITY_STIFFNESS_Q and MERGE_ABOVE "
		+ ">= SPLIT_BELOW (while it holds a merge leaves a cell the clause in force cannot open; when it breaks, the count behind the "
		+ "merge is a result and wants a parity state); got %d names, %d expected, %d read, mismatches [%s], kinds shared %s, the "
		+ "stiffness held %s, MERGE_ABOVE %d >= SPLIT_BELOW %d %s") % [
			names.size(), names.size(), expected.size(), got.size(), ", ".join(wrong), str(kinds_shared), str(stiffness),
			LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, str(merge_leaves_no_clause)]
	return H.result("liquid_constants_pinned", ok, msg)


static func _test_settle_constants_derived() -> Dictionary:
	## The settle stage's constants against their derivations (settling
	## design 2026-11-23, 6.9 and 7.1; plan Task 1), each formed here from
	## the scales and the fixture rather than read back as a literal.
	## SHARE_PACE_Q is mercury's viscosity_q (the controller's call C2):
	## 150_000 ppm, floor(150_000 * 2^20 / 10^6) = floor(157_286.4) =
	## 157_286, the fixture's viscosity_q[MERCURY]. SINK_Q (C9, ruling R171)
	## is two cells a tick in POS_ONE quanta a substep, floor(2 * 65_536 /
	## 12) = floor(10_922.67) = 10_922. Its aim at stage 13b's terminal
	## figure for mercury in water, 20 * 3033 = 60_660 a tick: the class
	## densities are density_q >> SETTLE_RHO_SHIFT, mercury 14_155_776 >> 6
	## = 221_184 and water 1_048_576 >> 6 = 16_384, a contrast of 204_800;
	## g = 10_922 * 204_800 / 221_184 = 2_236_825_600 / 221_184 =
	## 10_112.96, floor 10_112; through water, viscosity_q 314_572 (above
	## SHARE_PACE_Q), g = 10_112 * 157_286 / 314_572 = 1_590_476_032 /
	## 314_572 = 5056 exactly (157_286 * 2 = 314_572); over
	## SUBSTEPS_PER_TICK, 5056 * 12 = 60_672 a tick, 12 over the aim.
	## SIZE_MAX_Q is a quarter of a cell, 2^20 / 4 = 262_144, two spawned
	## particles (2 * 131_072); SIZE_MIN_Q a 64th, 2^20 / 64 = 16_384; and
	## QUIET_SPEED_Q a quarter of a cell a tick, 65_536 / 4 = 16_384.
	## Break: set SINK_Q to a cell a tick (5461; the aim reads 30_336), or
	## SHARE_PACE_Q to water's viscosity_q (the pace reads 10_112).
	var p := H.make_props()
	var rho_hg: int = p.density_q[H.MERCURY] >> LiquidConstants.SETTLE_RHO_SHIFT
	var rho_water: int = p.density_q[H.WATER] >> LiquidConstants.SETTLE_RHO_SHIFT
	var visc_water: int = p.viscosity_q[H.WATER]
	var g_contrast := LiquidConstants.SINK_Q * (rho_hg - rho_water) / rho_hg
	var g_paced := g_contrast * LiquidConstants.SHARE_PACE_Q / visc_water
	var per_tick := g_paced * LiquidConstants.SUBSTEPS_PER_TICK
	var checks: Array[bool] = [
		LiquidConstants.SHARE_PACE_Q == p.viscosity_q[H.MERCURY],
		LiquidConstants.SINK_Q == (2 * 65_536) / 12,
		LiquidConstants.SINK_Q == (2 * FixedMath.POS_ONE) / LiquidConstants.SUBSTEPS_PER_TICK,
		rho_hg == 221_184 and rho_water == 16_384 and rho_hg - rho_water == 204_800 and visc_water == 314_572,
		LiquidConstants.SINK_Q * 204_800 / 221_184 == 10_112 and g_contrast == 10_112,
		10_112 * 157_286 / 314_572 == 5056 and g_paced == 5056,
		5056 * 12 == 60_672 and per_tick == 60_672,
		LiquidConstants.SIZE_MAX_Q == FixedMath.FRAC_ONE / 4 and FixedMath.FRAC_ONE / 4 == 2 * LiquidConstants.SPAWN_AMOUNT_Q,
		LiquidConstants.SIZE_MIN_Q == FixedMath.FRAC_ONE / 64,
		LiquidConstants.QUIET_SPEED_Q == FixedMath.POS_ONE / 4,
	]
	var failed: Array[int] = []
	for k in range(checks.size()):
		if not checks[k]:
			failed.append(k)
	var ok := failed.is_empty()
	var msg := ("expected SHARE_PACE_Q the fixture's mercury viscosity_q, SINK_Q floor(2 * 65_536 / 12), the classes "
		+ "221_184 and 16_384 (contrast 204_800, water's viscosity_q 314_572), g 10_112 then 5056 a substep and "
		+ "60_672 a tick, SIZE_MAX_Q a quarter cell and two spawns, SIZE_MIN_Q a 64th, QUIET_SPEED_Q a quarter of "
		+ "POS_ONE; got failed checks %s with SHARE_PACE_Q %d, SINK_Q %d, classes %d and %d, g %d then %d, a tick %d, "
		+ "SIZE_MAX_Q %d, SIZE_MIN_Q %d, QUIET_SPEED_Q %d") % [
			str(failed), LiquidConstants.SHARE_PACE_Q, LiquidConstants.SINK_Q, rho_hg, rho_water, g_contrast, g_paced,
			per_tick, LiquidConstants.SIZE_MAX_Q, LiquidConstants.SIZE_MIN_Q, LiquidConstants.QUIET_SPEED_Q]
	return H.result("settle_constants_derived", ok, msg)


static func _test_range_pressure_bound() -> Dictionary:
	## Design B4 as a range test (exact T3): the hydrostatic pressure at the
	## bottom of a cauldron full of mercury, with headroom for a splash of
	## four times it, fits int32, and the Jacobi's steam terms fit their
	## words. Pressure is in water-velocity quanta (INV_RHO_SHIFT): the step
	## per row that cancels gravity on a face is (GRAVITY_SUBSTEP_Q <<
	## INV_RHO_SHIFT) / inv_rho. Mercury's 13_500_000 ppm is 13.5 * 2^20 =
	## 14_155_776 quanta exactly (the fixture's density_q[MERCURY]);
	## inv_rho_hg = 2^36 / 14_155_776 = 4854 (4854 * 14_155_776 =
	## 68_712_136_704, 7_340_032 under 2^36); the row step (3276 << 16) /
	## 4854 = 214_695_936 / 4854 = 44_230 (4854 * 44_230 = 214_692_420,
	## remainder 3516); over the cauldron's 72 rows (CellWorld.H) 3_184_560;
	## times 4 for the splash 12_738_240, under 2^31 = 2_147_483_648.
	## Steam's 629 quanta (the fixture's density_q[STEAM]) give inv_rho
	## 2^36 / 629 = 109_251_950 (629 * 109_251_950 = 68_719_476_550,
	## remainder 186); four such weights in a Jacobi row, 437_007_800, under
	## 2^31; and the Jacobi product inv_rho_steam * p_max = 109_251_950 *
	## 12_738_240 = 1_391_677_559_568_000, under 2^63 (it divides back to
	## the splash, so the 64-bit product did not wrap). 2^36 is FRAC_ONE <<
	## INV_RHO_SHIFT and no 32-bit word holds it, so the twin forms these
	## quotients as LiquidMath.udiv64_32(16, 0, rho), the GPU's form.
	## Break: raise INV_RHO_SHIFT to 20 (steam's inv_rho 1_748_031_204, four
	## of which pass 2^31), or set GRAVITY_SUBSTEP_Q to a cell per substep.
	var p := H.make_props()
	var rho_hg := FixedMath.from_ppm(13_500_000)
	var rho_steam: int = p.density_q[H.STEAM]
	var scale := FixedMath.FRAC_ONE << LiquidConstants.INV_RHO_SHIFT
	var inv_rho_hg := scale / rho_hg
	var row_step := (LiquidConstants.GRAVITY_SUBSTEP_Q << LiquidConstants.INV_RHO_SHIFT) / inv_rho_hg
	var column := row_step * CellWorld.H
	var splash := column * 4
	var inv_rho_steam := scale / rho_steam
	var four_steam := inv_rho_steam * 4
	var jacobi_term := inv_rho_steam * splash
	var two_31 := 1 << 31
	var expected: Array[int] = [14_155_776, 14_155_776, 629, 4854, 44_230, 3_184_560, 12_738_240, 109_251_950,
		437_007_800, 1_391_677_559_568_000]
	var got: Array[int] = [rho_hg, p.density_q[H.MERCURY], rho_steam, inv_rho_hg, row_step, column, splash,
		inv_rho_steam, four_steam, jacobi_term]
	var splash_fits := splash < two_31
	var weights_fit := four_steam < two_31
	var product_fits := jacobi_term > 0 and jacobi_term / inv_rho_steam == splash
	var ok := got == expected and splash_fits and weights_fit and product_fits
	var msg := ("expected [rho_hg by from_ppm, the fixture's mercury density_q, the fixture's steam density_q, "
		+ "inv_rho_hg, the row step, the 72-row column, the splash, inv_rho_steam, four steam weights, the "
		+ "Jacobi product] %s with the splash and the four weights under 2^31 and the product dividing back "
		+ "to the splash; got %s, splash fits %s, weights fit %s, product fits %s") % [
			expected, got, str(splash_fits), str(weights_fit), str(product_fits)]
	return H.result("liquid_range_pressure_bound", ok, msg)
