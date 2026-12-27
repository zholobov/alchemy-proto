class_name TestLiquidSettleShare
extends RefCounted
## Unit tests for the share's pace, S12 (settling design 2026-11-23,
## 6.6; LiqSettleShare.paces and paced_amount), which the flat law's
## shares read (LiqSettlePlan): the fractions by viscosity, every figure
## derived by hand in the test's comment (exact T1).
##
## The stage's first law (S7's pass loop over valued candidates: the
## whole moves, swaps, exchanges, shares, exchange shares and exchanges
## with change) left with settling amendment 3 (2026-12-26, Task F6), and
## its tests left this suite with it; the flat law that stands in its
## place is held in test_liquid_settle_plan.gd, _deliver, _exchange,
## _apply, _phase, _pace and _loud.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_pace_fractions(),
	]


static func _registry_props() -> CellProps:
	## The registry's substances as the autoload builds them (the list of
	## SUBSTANCE_PATHS loaded in order behind the empty id).
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func _test_pace_fractions() -> Dictionary:
	## S12 (design 6.6; the call C2): with v = max(1, viscosity_q), the
	## share is the whole of t when v <= SHARE_PACE_Q = 157_286, else max(1,
	## |t| * SHARE_PACE_Q / v) with the sign of t, floored. On the
	## registry's liquids, paced_amount(100_000, v):
	##   mercury, v = 157_286: the whole, 100_000;
	##   water, v = 314_572 = 2 * 157_286: 50_000;
	##   acid, v = floor(400_000 * 2^20 / 10^6) = 419_430: 15_728_600_000 /
	##     419_430 = 37_499.9, floored 37_499 (the design's three eighths,
	##     37_500, less the floors);
	##   oil, v = 734_003: 15_728_600_000 / 734_003 = 21_428.5, floored
	##     21_428 (three fourteenths).
	## The sign is t's and the floor is of the magnitude (B5): -100_000
	## gives -37_499 and -21_428 (a floor of the signed quotient would give
	## -37_500 and -21_429). The edge: v = 157_287 is paced, 15_728_600_000
	## / 157_287 = 99_999.4, 99_999, and paces(157_286) is false, paces
	## (157_287) true. The floor of 1: paced_amount(1024, 200_000_000) =
	## max(1, 161_060_864 / 200_000_000 = 0) = 1, and -1 for -1024. A
	## viscosity of 0 (the table's default for a substance that names
	## none) is shielded to 1 and shares the whole (N8). Break: pace at >=
	## (mercury would lose a quantum to nothing, and be marked paced), drop
	## the floor of 1 (a thick liquid would never level), divide the signed
	## product by a floor, or divide by an unshielded 0.
	var p := _registry_props()
	var liquids: Array[String] = ["Mercury", "Water", "Acid", "Oil"]
	var viscosities: Array = []
	var forward: Array = []
	var backward: Array = []
	var marked: Array = []
	for liquid in liquids:
		var v := p.viscosity_q[p.id_of(liquid)]
		viscosities.append(v)
		forward.append(LiqSettleShare.paced_amount(100_000, v))
		backward.append(LiqSettleShare.paced_amount(-100_000, v))
		marked.append(LiqSettleShare.paces(v))
	var edges: Array = [
		LiqSettleShare.paced_amount(100_000, 157_287), LiqSettleShare.paces(157_286), LiqSettleShare.paces(157_287),
		LiqSettleShare.paced_amount(1024, 200_000_000), LiqSettleShare.paced_amount(-1024, 200_000_000), LiqSettleShare.paced_amount(100_000, 0),
		LiqSettleShare.paced_amount(-100_000, 0), LiqSettleShare.paces(0), LiquidConstants.SHARE_PACE_Q,
	]
	var got: Array = [viscosities, forward, backward, marked, edges]
	var expected: Array = [
		[157_286, 314_572, 419_430, 734_003], [100_000, 50_000, 37_499, 21_428], [-100_000, -50_000, -37_499, -21_428], [false, true, true, true],
		[99_999, false, true, 1, -1, 100_000, -100_000, false, 157_286],
	]
	var ok := got == expected
	var msg := "expected, for the registry's mercury, water, acid and oil, [their viscosity_q, paced_amount(100_000, v), paced_amount(-100_000, v), paces(v)] and [paced_amount(100_000, 157_287), paces(157_286), paces(157_287), paced_amount(1024, 200_000_000), paced_amount(-1024, 200_000_000), paced_amount(100_000, 0), paced_amount(-100_000, 0), paces(0), SHARE_PACE_Q] %s; got %s" % [
		str(expected), str(got)]
	return H.result("share_pace_fractions", ok, msg)
