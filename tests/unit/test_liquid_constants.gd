class_name TestLiquidConstants
extends RefCounted
## Unit tests for LiquidConstants, the integer liquid solver's constants
## (liquids design 2026-11-02, sections 4 to 7 and 13): every value held by
## equality, and the pressure bound of design B4 as a range test (exact T3).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_pinned(),
		_test_range_pressure_bound(),
	]


static func _test_pinned() -> Dictionary:
	## Every constant at its pinned value, by equality, in the order of
	## liquid_constants.gd: the substep count, the particle layout, the caps
	## and quanta, the cell types, the kinds (which must also be CellWorld's,
	## so the solver and the cell world name one set) and the builder's
	## starting values, which their probes (plan Tasks 9, 8 and 14) re-pin
	## here when they change. Break: change any value, or re-export a kind
	## from a different set.
	var names: PackedStringArray = [
		"SUBSTEPS_PER_TICK", "PARTICLE_WORDS",
		"W_POS_X", "W_POS_Y", "W_VEL_X", "W_VEL_Y", "W_SUBSTANCE", "W_KIND", "W_AMOUNT", "W_ENERGY",
		"W_SOLUTE_A", "W_SOLUTE_AMT_A", "W_SOLUTE_B", "W_SOLUTE_AMT_B", "W_CARRY_X", "W_CARRY_Y",
		"W_RESERVED_0", "W_RESERVED_1",
		"VEL_CAP_Q", "GRAVITY_SUBSTEP_Q", "WEIGHT_SHIFT", "WEIGHT_ONE", "INV_RHO_SHIFT", "FLUID_FILL_Q",
		"VISC_RATE_DEN", "FLIP_NUM", "FLIP_DEN", "P_SETTLE_Q", "MERGE_SLOTS", "MERGE_ABOVE", "SPLIT_BELOW", "SPLIT_OFFSET_Q",
		"SPAWN_AMOUNT_Q", "TYPE_AIR", "TYPE_FLUID", "TYPE_WALL", "KIND_LIQUID", "KIND_GAS", "KIND_SEDIMENT",
		"JACOBI_ITERATIONS", "REST_SPEED_Q", "DENSITY_STIFFNESS_Q", "SPIGOT_SPREAD_Q", "EROSION_K_Q",
		"EROSION_RATE_TICK_Q",
	]
	var expected: Array[int] = [
		12, 16,
		0, 1, 2, 3, 4, 5, 6, 7,
		8, 9, 10, 11, 12, 13,
		14, 15,
		655_360, 3276, 16, 65_536, 16, 524_288,
		12, 19, 20, 1, 4, 16, 4, 8192,
		131_072, 0, 1, 2, 0, 1, 2,
		40, 655, 32_768, 104_858, 52_428,
		52_428,
	]
	var got: Array[int] = [
		LiquidConstants.SUBSTEPS_PER_TICK, LiquidConstants.PARTICLE_WORDS,
		LiquidConstants.W_POS_X, LiquidConstants.W_POS_Y, LiquidConstants.W_VEL_X, LiquidConstants.W_VEL_Y,
		LiquidConstants.W_SUBSTANCE, LiquidConstants.W_KIND, LiquidConstants.W_AMOUNT, LiquidConstants.W_ENERGY,
		LiquidConstants.W_SOLUTE_A, LiquidConstants.W_SOLUTE_AMT_A, LiquidConstants.W_SOLUTE_B,
		LiquidConstants.W_SOLUTE_AMT_B, LiquidConstants.W_CARRY_X, LiquidConstants.W_CARRY_Y,
		LiquidConstants.W_RESERVED_0, LiquidConstants.W_RESERVED_1,
		LiquidConstants.VEL_CAP_Q, LiquidConstants.GRAVITY_SUBSTEP_Q, LiquidConstants.WEIGHT_SHIFT,
		LiquidConstants.WEIGHT_ONE, LiquidConstants.INV_RHO_SHIFT, LiquidConstants.FLUID_FILL_Q,
		LiquidConstants.VISC_RATE_DEN, LiquidConstants.FLIP_NUM, LiquidConstants.FLIP_DEN, LiquidConstants.P_SETTLE_Q, LiquidConstants.MERGE_SLOTS,
		LiquidConstants.MERGE_ABOVE, LiquidConstants.SPLIT_BELOW, LiquidConstants.SPLIT_OFFSET_Q,
		LiquidConstants.SPAWN_AMOUNT_Q, LiquidConstants.TYPE_AIR, LiquidConstants.TYPE_FLUID,
		LiquidConstants.TYPE_WALL, LiquidConstants.KIND_LIQUID, LiquidConstants.KIND_GAS,
		LiquidConstants.KIND_SEDIMENT,
		LiquidConstants.JACOBI_ITERATIONS, LiquidConstants.REST_SPEED_Q, LiquidConstants.DENSITY_STIFFNESS_Q,
		LiquidConstants.SPIGOT_SPREAD_Q, LiquidConstants.EROSION_K_Q,
		LiquidConstants.EROSION_RATE_TICK_Q,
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
	var ok := aligned and wrong.is_empty() and kinds_shared
	var msg := ("expected the %d constants at their pinned values and the kinds CellWorld's; got %d names, "
		+ "%d expected, %d read, mismatches [%s], kinds shared %s") % [
			names.size(), names.size(), expected.size(), got.size(), ", ".join(wrong), str(kinds_shared)]
	return H.result("liquid_constants_pinned", ok, msg)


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
