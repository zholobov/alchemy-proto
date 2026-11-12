class_name TestLiquidTableRange
extends RefCounted
## Unit tests for the range check of a substance table (LiquidTableRange;
## exact arithmetic design 2026-10-20, 4.3 and 4.5; liquids design
## 2026-11-02, section 4; rulings R65, R109 and R135 of the plan's ledger):
## what a liquid solver's arithmetic cannot carry at the portion's bound is
## refused where the solver takes its table, by name and by figure. The
## check is a pure question over CellProps, so every term is held here by
## a pair on its edge, silently; that a solver asks it at setup and takes
## no table it refuses is held where loud paths are, in the integration
## runner (test_liquid_table_refused.gd, which needs no device). Every
## expected figure is derived in its test's comment and every assertion is
## an equality.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const SOLID := SubstanceDef.Phase.SOLID
const POWDER := SubstanceDef.Phase.POWDER
const LIQUID := SubstanceDef.Phase.LIQUID
const GAS := SubstanceDef.Phase.GAS


static func run_tests() -> Array:
	return [
		_test_table_range_fixture_and_registry_fit(),
		_test_table_range_density_above_zero(),
		_test_table_range_words(),
		_test_table_range_mass_at_the_bound(),
		_test_table_range_product(),
		_test_table_range_lists_every_fault(),
	]


static func _with(phase: int, density_ppm: int, capacity_ppm: int, substance_name: String = "Odd") -> CellProps:
	## The fixture's eight substances and a ninth of the given phase,
	## density and heat capacity (parts per million), id 9.
	var p := L.props()
	p.add_ppm(substance_name, phase, density_ppm, capacity_ppm, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	return p


static func _with_quanta(phase: int, density_q: int, capacity_q: int) -> CellProps:
	## _with, the ninth substance's two quanta written as given: an edge no
	## whole count of parts per million lands on.
	var p := _with(phase, 1_000_000, 1_000_000)
	p.density_q[9] = density_q
	p.heat_capacity_q[9] = capacity_q
	return p


static func _registry_props() -> CellProps:
	## The registry's substances as the autoload builds them (the list of
	## SUBSTANCE_PATHS loaded in order behind the empty id).
	var registry := load("res://src/substance/substance_registry.gd")
	var defs: Array = [null]
	for path: String in registry.SUBSTANCE_PATHS:
		defs.append(load(path) as SubstanceDef)
	return CellProps.from_substances(defs)


static func _carried(p: CellProps) -> Array[int]:
	## How many substances of the table a solver may hold as particles, by
	## phase: [liquids, powders, gases], and the solids, which it never
	## holds.
	var counts: Array[int] = [0, 0, 0, 0]
	for id in range(1, p.size()):
		match p.phase[id]:
			LIQUID:
				counts[0] += 1
			POWDER:
				counts[1] += 1
			GAS:
				counts[2] += 1
			_:
				counts[3] += 1
	return counts


static func _test_table_range_fixture_and_registry_fit() -> Dictionary:
	## The tables in use are in range: the unit fixture's (two liquids,
	## three powders, two gases and a solid) and the registry's, as the
	## autoload builds it from data/substances, have no fault, and fault()
	## reads "" for both. Each holds a substance of every phase a solver
	## carries, so the check read something (the vacuity guard). The
	## densest carried substance of the fixture is mercury, density_q
	## 14_155_776: a portion at the bound weighs 32 * 14_155_776 =
	## 452_984_832, a fifth of a signed word. Printed as information, not
	## pinned, so that a new substance in range cannot fail this test (the
	## rule substance_energy_ceiling follows): the registry's counts by
	## phase, its largest density_q and density-capacity product among the
	## carried, and what one portion at the bound of every carried
	## substance would weigh together in one cell. Break: a term of the
	## check that refuses a substance of the tree.
	var fixture := L.props()
	var registry := _registry_props()
	var together := 0
	var densest := 0
	var product := 0
	for id in range(1, registry.size()):
		if LiquidTableRange.carried(registry.phase[id]):
			together += (CellWorld.PORTION_MAX_Q * registry.density_q[id]) >> FixedMath.FRAC_SHIFT
			densest = maxi(densest, registry.density_q[id])
			product = maxi(product, registry.density_q[id] * registry.heat_capacity_q[id])
	var counts := _carried(registry)
	var faults := [LiquidTableRange.faults(fixture), LiquidTableRange.faults(registry)]
	var ok := (_carried(fixture) == [2, 3, 2, 1] and counts[0] > 0 and counts[1] > 0 and counts[2] > 0
		and faults == [PackedStringArray(), PackedStringArray()]
		and LiquidTableRange.fault(fixture) == "" and LiquidTableRange.fault(registry) == "")
	var msg := "expected [liquids, powders, gases, solids] [2, 3, 2, 1] in the fixture, a substance of each carried phase in the registry and no fault in either; got %s, faults %s, fault texts `%s` and `%s`; the registry (information): by phase %s, the largest carried density_q %d and product %d, every carried substance at the bound together %d of a word's %d" % [
		str(_carried(fixture)), str(faults), LiquidTableRange.fault(fixture), LiquidTableRange.fault(registry), str(counts), densest, product,
		together, LiquidMath.I32_MAX]
	return H.result("table_range_fixture_and_registry_fit", ok, msg)


static func _test_table_range_density_above_zero() -> Dictionary:
	## A substance a solver may hold as a particle has a density above 0
	## (ruling R109 of 2026-11-11): stage 13b divides the buoyant force by
	## the larger of the particle's density and its medium's
	## (LiqBuoyancy._quantum), for a particle of any kind, where the twin
	## stopped on an assert in the middle of a run and the device stored a
	## quotient of its own. So a liquid, a powder (sediment) and a gas
	## (a bubble) at density_q 0 are each refused, by name, id and figure,
	## and so is a liquid authored below 0 (-1 ppm is -1_048_576 / 10^6,
	## which truncates to -1); the smallest density a table can author, 1
	## ppm, floor(1.048576) = 1, fits; and a solid, which is never a
	## particle (LiquidBridge.kind_agrees gives it no kind), is not read:
	## the empty rows a registry with a hole would hold are solids at 0.
	## Break: accept 0 (>= 0), read the liquids alone (the powder and the
	## gas pass), or read the solids too.
	var zero := "Odd (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var rows: Array[Array] = [
		[LIQUID, 1, ""], [LIQUID, 0, zero], [POWDER, 0, zero], [GAS, 0, zero], [SOLID, 0, ""],
		[LIQUID, -1, "Odd (id 9): density_q -1 is not above 0 (a particle's buoyancy divides by it)"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var phase: int = row[0]
		var density_ppm: int = row[1]
		var want: String = row[2]
		var got := LiquidTableRange.fault(_with(phase, density_ppm, 1_000_000))
		if got != want:
			wrong.append("phase %d at %d ppm: expected `%s`, got `%s`" % [phase, density_ppm, want, got])
	var densities: Array[int] = [_with(LIQUID, 1, 1_000_000).density_q[9], _with(LIQUID, -1, 1_000_000).density_q[9]]
	var ok := wrong.is_empty() and densities == [1, -1]
	var msg := "expected the %d rows [phase, density ppm, fault] as written over the quanta 1 and -1 for 1 and -1 ppm; got quanta %s and %d wrong: %s" % [
		rows.size(), str(densities), wrong.size(), "; ".join(wrong)]
	return H.result("table_range_density_above_zero", ok, msg)


static func _test_table_range_words() -> Dictionary:
	## The two quanta the check multiplies are held to non-negative signed
	## words first, so that its own products cannot wrap and a heat
	## capacity below 0 cannot pass as a small product: a density_q of 2^31
	## (2_048_000_000 ppm, exactly) does not fit, nor does one of 2^62,
	## whose weight at the bound, formed first, would wrap to 0 and pass; a
	## heat_capacity_q of -1 is negative, 2^31 does not fit, and 0 fits (a
	## substance without heat capacity carries no energy and divides
	## nothing: CellWorld.ambient_energy_of gives it 0), as does the
	## largest word, 2^31 - 1, beside a density_q of 1 (the product
	## 2_147_483_647 and the weight 32 are far inside their bounds; the
	## largest word of density is the mass test's row, since it is the
	## weight that refuses it). Break: let a negative heat capacity
	## through (its product is under any bound), form 32 * density_q
	## before the word is held (2^62 passes), or refuse a word at its
	## largest.
	var rows: Array[Array] = [
		[1 << 31, 1_048_576, "Odd (id 9): density_q 2147483648 does not fit a signed word"],
		[1_048_576, -1, "Odd (id 9): heat_capacity_q -1 is negative"],
		[1_048_576, 1 << 31, "Odd (id 9): heat_capacity_q 2147483648 does not fit a signed word"],
		[1_048_576, 0, ""],
		[1, (1 << 31) - 1, ""],
		[1 << 62, 4, "Odd (id 9): density_q 4611686018427387904 does not fit a signed word"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var density_q: int = row[0]
		var capacity_q: int = row[1]
		var want: String = row[2]
		var got := LiquidTableRange.fault(_with_quanta(LIQUID, density_q, capacity_q))
		if got != want:
			wrong.append("density_q %d, heat_capacity_q %d: expected `%s`, got `%s`" % [density_q, capacity_q, want, got])
	var authored := _with(LIQUID, 2_048_000_000, 1_000_000).density_q[9]
	var ok := wrong.is_empty() and authored == 1 << 31
	var msg := "expected the %d rows [density_q, heat_capacity_q, fault] as written and 2048000000 ppm to be the quantum 2^31; got %d and %d wrong: %s" % [
		rows.size(), authored, wrong.size(), "; ".join(wrong)]
	return H.result("table_range_words", ok, msg)


static func _test_table_range_mass_at_the_bound() -> Dictionary:
	## A portion at the bound must weigh inside a signed word (rulings R65
	## and R135 of 2026-11-12): stage 3c stores a cell's mass, the sum of
	## amount * density >> 20 over its particles, as one word (LiqDensity,
	## where the twin's store asserts and the device's shift keeps the low
	## word), and the cell world's mass_of is the same chain. At
	## CellWorld.PORTION_MAX_Q = 2^25 quanta the mass is 32 * density_q, so
	## the largest density_q is floor((2^31 - 1) / 32) = 67_108_863 (64
	## waters less a quantum): it weighs 2_147_483_616, inside; 67_108_864,
	## which is 64_000_000 ppm exactly, weighs 2^31 and is refused, with
	## its name, the bound, the weight and the density; the last density a
	## whole count of ppm reaches under it, 63_999_999 ppm, is floor(
	## 67_108_862.95) = 67_108_862 and fits. The heat capacity of the rows
	## is 60_000 ppm, 62_914, so that the product term stays quiet
	## (67_108_864 * 62_914 = 4_222_087_069_696, under 2^42): the mass is
	## the term that speaks. A powder and a gas are held alike and a solid
	## is not read. Break: compare against an unsigned word (2^31 passes),
	## take another bound for the portion, or weigh a single cell.
	var heavy := "Odd (id 9): a portion at the bound, 33554432 quanta, weighs 2147483648 at density_q 67108864, past a signed word (a cell's mass)"
	var rows: Array[Array] = [
		[LIQUID, 67_108_863, ""], [LIQUID, 67_108_864, heavy], [POWDER, 67_108_864, heavy], [GAS, 67_108_864, heavy],
		[SOLID, 67_108_864, ""],
		[LIQUID, (1 << 31) - 1, "Odd (id 9): a portion at the bound, 33554432 quanta, weighs 68719476704 at density_q 2147483647, past a signed word (a cell's mass)"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var phase: int = row[0]
		var density_q: int = row[1]
		var want: String = row[2]
		var capacity_q := 0 if density_q > 67_108_864 else 62_914
		var got := LiquidTableRange.fault(_with_quanta(phase, density_q, capacity_q))
		if got != want:
			wrong.append("phase %d at density_q %d: expected `%s`, got `%s`" % [phase, density_q, want, got])
	var authored: Array[int] = [_with(LIQUID, 63_999_999, 60_000).density_q[9], _with(LIQUID, 64_000_000, 60_000).density_q[9],
		_with(LIQUID, 64_000_000, 60_000).heat_capacity_q[9]]
	var by_ppm := [LiquidTableRange.fault(_with(LIQUID, 63_999_999, 60_000)), LiquidTableRange.fault(_with(LIQUID, 64_000_000, 60_000))]
	var ok := wrong.is_empty() and authored == [67_108_862, 67_108_864, 62_914] and by_ppm == ["", heavy]
	var msg := "expected the %d rows [phase, density_q, fault] as written, 63999999 and 64000000 ppm at 60000 ppm of heat capacity to be the quanta [67108862, 67108864, 62914], the first in range and the second refused for its weight; got %s, `%s` and `%s`, and %d wrong: %s" % [
		rows.size(), str(authored), by_ppm[0], by_ppm[1], wrong.size(), "; ".join(wrong)]
	return H.result("table_range_mass_at_the_bound", ok, msg)


static func _test_table_range_product() -> Dictionary:
	## The density-capacity product stays under 2^42 (exact design 4.3;
	## ruling R109 of 2026-11-11): a particle of one cell forms amount *
	## density_q * heat_capacity_q in words (LiquidMath.thermal_mass_fine:
	## the product under 2^62, so that the fine thermal mass fits a word),
	## and the spigot's energy and SET_ENERGY's partition stand on it. At
	## exactly 2^42 the twin's stage read 2_400_256 for an eighth of a cell
	## where the device's routine wrapped to 0 (Task 20's source review).
	## On the edge: 2^42 - 1 = (2^21 - 1) * (2^21 + 1) = 2_097_151 *
	## 2_097_153 = 4_398_046_511_103 fits, and 2^21 * 2^21 = 2^42 =
	## 4_398_046_511_104, which is 2_000_000 by 2_000_000 ppm, the pair the
	## registry's own test rejects, is refused with both quanta and the
	## product; the registry's fitting pair, 1_999_999 by 2_000_000 ppm
	## (2_097_150 * 2^21 = 4_398_042_316_800), fits. A powder and a gas are
	## held alike (the registry's own rule for a gas, a product under 2^32,
	## is its test's, not a solver's), and a solid is not read. Break: let
	## 2^42 itself through (>), or hold the bound a bit too high or too
	## low.
	var over := "Odd (id 9): density_q 2097152 by heat_capacity_q 2097152 is 4398046511104, not under 2^42 = 4398046511104 (a particle's fine thermal mass in words)"
	var rows: Array[Array] = [
		[LIQUID, 2_097_151, 2_097_153, ""], [LIQUID, 2_097_152, 2_097_152, over], [POWDER, 2_097_152, 2_097_152, over],
		[GAS, 2_097_152, 2_097_152, over], [GAS, 2_097_151, 2_097_153, ""], [SOLID, 2_097_152, 2_097_152, ""],
		[LIQUID, 4_194_304, 1_048_576, "Odd (id 9): density_q 4194304 by heat_capacity_q 1048576 is 4398046511104, not under 2^42 = 4398046511104 (a particle's fine thermal mass in words)"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var phase: int = row[0]
		var density_q: int = row[1]
		var capacity_q: int = row[2]
		var want: String = row[3]
		var got := LiquidTableRange.fault(_with_quanta(phase, density_q, capacity_q))
		if got != want:
			wrong.append("phase %d at %d by %d: expected `%s`, got `%s`" % [phase, density_q, capacity_q, want, got])
	var by_ppm := [LiquidTableRange.fault(_with(LIQUID, 1_999_999, 2_000_000)), LiquidTableRange.fault(_with(LIQUID, 2_000_000, 2_000_000))]
	var ok := wrong.is_empty() and by_ppm == ["", over] and LiquidTableRange.PRODUCT_LIMIT == 4_398_046_511_104 and 2_097_151 * 2_097_153 == 4_398_046_511_103
	var msg := "expected the %d rows [phase, density_q, heat_capacity_q, fault] as written, the registry's pair 1999999 by 2000000 ppm in range and 2000000 by 2000000 refused, and the bound 4398046511104; got `%s` and `%s`, the bound %d and %d wrong: %s" % [
		rows.size(), by_ppm[0], by_ppm[1], LiquidTableRange.PRODUCT_LIMIT, wrong.size(), "; ".join(wrong)]
	return H.result("table_range_product", ok, msg)


static func _test_table_range_lists_every_fault() -> Dictionary:
	## faults lists the first fault of every substance out of range, in id
	## order, and fault joins them with "; ": the fixture and two more, a
	## massless liquid Void (id 9) and a powder Lump (id 10) at 2_000_000 by
	## 2_000_000 ppm, give two lines; fault_of reads one id, "" for a
	## substance in range (water, id 4) and for the empty id's row, which
	## from_substances gives a hole in a registry (name "", phase 0, every
	## quantum 0); and the first id is read: a table whose one substance,
	## id 1, is a massless gas Nil gives that one line. Break: stop at the
	## first substance out of range, begin the walk behind id 1, or leave
	## the name or the id out of a fault.
	var p := L.props()
	p.add_ppm("Void", LIQUID, 0, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	p.add_ppm("Lump", POWDER, 2_000_000, 2_000_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	var void_fault := "Void (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var lump_fault := "Lump (id 10): density_q 2097152 by heat_capacity_q 2097152 is 4398046511104, not under 2^42 = 4398046511104 (a particle's fine thermal mass in words)"
	var holed := CellProps.from_substances([null, null])
	var lone := CellProps.new()
	lone.add_ppm("Nil", GAS, 0, 1_000_000, 300_000, 0, Color.WHITE, 1_000_000)
	var nil_fault := "Nil (id 1): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var got := [LiquidTableRange.faults(p), LiquidTableRange.fault(p), LiquidTableRange.fault_of(p, H.WATER), LiquidTableRange.fault_of(p, 9),
		LiquidTableRange.fault_of(p, 10), LiquidTableRange.faults(holed), holed.size(), LiquidTableRange.faults(lone), lone.size()]
	var want := [PackedStringArray([void_fault, lump_fault]), void_fault + "; " + lump_fault, "", void_fault, lump_fault, PackedStringArray(), 2,
		PackedStringArray([nil_fault]), 2]
	var msg := "expected [faults, fault, fault_of water, of Void, of Lump, the faults of a table with a hole, its size, the faults of the table of Nil alone, its size] = %s; got %s" % [str(want), str(got)]
	return H.result("table_range_lists_every_fault", got == want, msg)
