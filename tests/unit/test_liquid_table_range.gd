class_name TestLiquidTableRange
extends RefCounted
## Unit tests for the range check of a substance table (LiquidTableRange;
## exact arithmetic design 2026-10-20, 4.3 and 4.5; liquids design
## 2026-11-02, section 4; rulings R65, R109 and R135 of the plan's ledger):
## what a liquid solver's arithmetic cannot carry at the portion's bound,
## and what one substance alone would take past a word of a stage (a
## density under the edge the pressure solve's weights set, a liquid of
## negative viscosity or of one past the explicit scheme's stability
## edge, a figure of any row past the word it is stored in: rulings R148
## and R152), is refused where the solver takes its table, by name and
## by figure. What two substances make together no term states and no
## test here pins (table_range_density_at_the_stages_edge says what it
## cannot see). The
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
		_test_table_range_density_at_the_stages_edge(),
		_test_table_range_words(),
		_test_table_range_every_stored_word(),
		_test_table_range_viscosity(),
		_test_table_range_viscosity_at_the_stability_edge(),
		_test_table_range_names_the_first_fault(),
		_test_table_range_mass_at_the_bound(),
		_test_table_range_product(),
		_test_table_range_lists_every_fault(),
		_test_table_range_classes_over_cap_refused(),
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


static func _with_all(phase: int, density_q: int, viscosity_q: int, capacity_q: int) -> CellProps:
	## _with, the ninth substance's three quanta a solver stores written
	## as given.
	var p := _with_quanta(phase, density_q, capacity_q)
	p.viscosity_q[9] = viscosity_q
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
	## carried, the largest viscosity_q among its liquids (734_003 as it
	## stands, under a quarter of the stability edge's 3_145_728), and
	## what one portion at the bound of every carried substance would
	## weigh together in one cell. Break: a term of the check that
	## refuses a substance of the tree.
	var fixture := L.props()
	var registry := _registry_props()
	var together := 0
	var densest := 0
	var product := 0
	var viscous := 0
	for id in range(1, registry.size()):
		if registry.phase[id] == LIQUID:
			viscous = maxi(viscous, registry.viscosity_q[id])
		if LiquidTableRange.carried(registry.phase[id]):
			together += (CellWorld.PORTION_MAX_Q * registry.density_q[id]) >> FixedMath.FRAC_SHIFT
			densest = maxi(densest, registry.density_q[id])
			product = maxi(product, registry.density_q[id] * registry.heat_capacity_q[id])
	var counts := _carried(registry)
	var faults := [LiquidTableRange.faults(fixture), LiquidTableRange.faults(registry)]
	var ok := (_carried(fixture) == [2, 3, 2, 1] and counts[0] > 0 and counts[1] > 0 and counts[2] > 0
		and faults == [PackedStringArray(), PackedStringArray()]
		and LiquidTableRange.fault(fixture) == "" and LiquidTableRange.fault(registry) == "")
	var msg := "expected [liquids, powders, gases, solids] [2, 3, 2, 1] in the fixture, a substance of each carried phase in the registry and no fault in either; got %s, faults %s, fault texts `%s` and `%s`; the registry (information): by phase %s, the largest carried density_q %d and product %d, the largest viscosity_q of a liquid %d of the edge's %d, every carried substance at the bound together %d of a word's %d" % [
		str(_carried(fixture)), str(faults), LiquidTableRange.fault(fixture), LiquidTableRange.fault(registry), str(counts), densest, product,
		viscous, LiquidTableRange.VISCOSITY_MAX_Q, together, LiquidMath.I32_MAX]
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
	## which truncates to -1); the smallest density a table can author
	## above 0, 1 ppm, floor(1.048576) = 1, is not this term's (it is above
	## 0) and is refused by the next, the stages' edge
	## (table_range_density_at_the_stages_edge; until ruling R148 of
	## 2026-11-12 it was taken); and a solid, which is never a
	## particle (LiquidBridge.kind_agrees gives it no kind), is not read:
	## the empty rows a registry with a hole would hold are solids at 0.
	## Break: accept 0 (>= 0), read the liquids alone (the powder and the
	## gas pass), or read the solids too.
	var zero := "Odd (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var rows: Array[Array] = [
		[LIQUID, 1, "Odd (id 9): density_q 1 is under 131 (a cell's inverse density and the pressure solve's weights)"],
		[LIQUID, 0, zero], [POWDER, 0, zero], [GAS, 0, zero], [SOLID, 0, ""],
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


static func _least_rho(density_q: int, first: int, last: int) -> Array[int]:
	## The smallest density stage 3c reads above 0 for a cell of one
	## substance of density_q over every fill from `first` to `last`
	## quanta, as [rho, the first fill that gives it]: the stage's two
	## lines, the mass word (fill * density_q) >> 20 and rho = (mass *
	## 2^20) / fill, restated here (LiqDensity.run).
	var least := -1
	var at := 0
	for fill in range(first, last + 1):
		var mass := (fill * density_q) >> FixedMath.FRAC_SHIFT
		if mass == 0:
			continue
		var rho := (mass << FixedMath.FRAC_SHIFT) / fill
		if least < 0 or rho < least:
			least = rho
			at = fill
	return [least, at]


static func _edge_after_a_substep(scene: Dictionary, counter: ErrorCounter) -> Array[int]:
	## The twin on one of the three states at the density's lower edge
	## (LiquidParityScenes.edge_scenes, the one laying of them: the tick
	## parity runs the same scenes on a device; LiquidTestHelpers.
	## thin_props' table, whose ninth substance, Thin, is a liquid at 125
	## ppm of density, density_q 131; 4x4 with no obstacle; the cell
	## LiquidParityScenes.EDGE_CELL). On a copy of the scene's twin, twelve
	## substeps run: [the table's fault as 0 or 1; after the first substep
	## the cell's rho, its inv_rho, the Jacobi's weight sum for it (0 for a
	## cell that is not FLUID and has no equation), its pressure, the face
	## of u on its left and the one on its right as stage 5 saved them,
	## its divergence; the errors `counter` took over the twelve, the live
	## count at the end].
	var start: LiquidTwinSolver = scene["start"]
	var cell := LiquidParityScenes.EDGE_CELL
	var before := counter.count()
	var twin := LiquidParity.twin_copy(start)
	twin.run_substeps(0, 1)
	var s := twin.state
	var x := cell % s.width
	var y := cell / s.width
	var weights := LiqJacobi.terms(s, s.p, x, y)[1] if s.type[cell] == LiquidConstants.TYPE_FLUID else 0
	var out: Array[int] = [0 if twin.table_fault() == "" else 1, s.rho[cell], s.inv_rho[cell], weights, s.p[cell],
		s.u_old[s.u_index(x, y)], s.u_old[s.u_index(x + 1, y)], s.div[cell]]
	twin.run_substeps(1, 11)
	out.append_array([counter.count() - before, twin.live_count()])
	return out


static func _test_table_range_density_at_the_stages_edge() -> Dictionary:
	## A carried substance's density has a lower bound, the edge of the
	## words one substance alone can pass (rulings R148 and R152 of
	## 2026-11-12): LiquidTableRange.DENSITY_MIN_Q = 131, the largest of
	## three edges.
	## Stage 13b divides by a density: above 0. Stage 3c stores inv_rho =
	## 2^36 / rho in a signed word, which wants rho at least 33 (2^36 / 32
	## is 2^31), and a cell's rho is floor(m * 2^20 / fill) with m = (fill
	## * d) >> 20 for a cell of one substance of density d: where m is 1
	## it is as low as about d / 2. By exhaustion of the fills (_least_rho,
	## 1 to 2^21 quanta; past them m is at least 2 and rho above 2 * d /
	## 3): d = 65 reads 32 (first at 31_776 quanta: 31_776 * 65 =
	## 2_065_440, m = 1, 2^20 / 31_776 = 32.99), which does not fit; d =
	## 66 reads 33 (at 30_841: 2^20 / 30_841 = 33.99), which does: that
	## edge is 66. Stage 8 divides by the sum of four weights, each an
	## inv_rho of a FLUID cell (fill at least 2^19) or the mean of two,
	## and the divisor of a division by orientation is a positive signed
	## word (LiquidMath.div_oriented_i64 asserts it, the GLSL takes it as
	## one): four weights at most 2^31 - 1, so an inv_rho at most
	## 536_870_911, so rho at least 129 in a FLUID cell (2^36 / 129 =
	## 532_709_121, four of them 2_130_836_484; at rho 128 inv_rho is 2^29
	## and four are 2^31). A FLUID cell's least rho is d - 2: d = 130
	## reads 128 (first at 528_353 quanta: 528_353 * 130 = 68_685_890, m =
	## 65, 65 * 2^20 / 528_353 = 128.9999) and d = 131 reads 129 (at
	## 524_289: m = 65, 65 * 2^20 / 524_289 = 129.9998); over every fill d
	## = 131 reads 65 at the least (at 15_888). So 131 is the edge: a
	## liquid, a powder and a gas at density_q 131 are taken (125 ppm is
	## the quantum 131) and at 130 refused by name and figure (124 ppm is
	## 130); a solid is not read. And at the edge the twin runs, on the
	## three states the tick parity puts on a device
	## (LiquidParityScenes.edge_scenes, the one laying of them): a
	## particle of 15_888 quanta of Thin gives its cell rho 65 and inv_rho
	## floor(2^36 / 65) = 1_057_222_719 (the cell is not FLUID and has no
	## equation); one of 524_289 (which the apply's split halves: two
	## particles in the cell, the fill the same) a FLUID cell of rho 129,
	## inv_rho 532_709_121 and, among four AIR neighbours, a weight sum of
	## 2_130_836_484, at rest: its faces, its divergence and its pressure
	## are 0, whatever the divisor. The third state is that fill laid as
	## two particles, of 262_145 and 262_144 quanta, a quarter cell left
	## and right of the cell's centre, moving apart at 400_000, and its
	## pressure is the quotient by that weight sum. Stage 2's weights are
	## positional and carry no amount, so the two halves weigh alike
	## though they differ by a quantum: a particle a quarter cell from the
	## centre gives the near face 49_152 of 65_536 and the far one 16_384,
	## the left face reads (-400_000 * 49_152 + 400_000 * 16_384) / 65_536
	## = -200_000 and the right one 200_000. Gravity adds its quantum to
	## the face above and to the face below alike, and the cell, under an
	## open and empty one, is at a free surface and takes no correction,
	## so its divergence is 200_000 - -200_000 = 400_000. Its four
	## neighbours are AIR, p = 0, so the solve's numerator is the right
	## side alone, -(400_000 * 65_536) = -26_214_400_000, and by
	## orientation -26_214_400_000 / 2_130_836_484 = -12 (12 *
	## 2_130_836_484 = 25_570_037_808, the remainder 644_362_192). The
	## sweep writes it because P_SETTLE_Q is 1 (a settle band of 12 would
	## keep the 0 it found), and every later sweep finds it again. Twelve
	## substeps of each state log nothing.
	## What this test cannot see (ruling R152; the source review of the
	## fix round): its states, one cell among air, are the right ones
	## for the two words one substance alone can pass, and 131 is the
	## edge of those two and of no more. Stage 9's face change and stage
	## 11's Laplacian lean on the lightest carried weight times the
	## pool's pressure, a condition on the lightest gas and the densest
	## liquid together, the pool's depth and the cells' fill: a pocket of
	## a gas at 131 made in a resting pool of the fixture's mercury stops
	## the twin in 6 of the review's 16 runs and steam's 629 in none, and
	## from pools laid cold steam itself stops 1 of 24. No term of one
	## substance states that condition, no test pins it (it would pin a
	## stop), and it is B4's, which the settling design of 2026-11-23 keeps
	## open (7.4). Break: any other edge (at 130 the weight sum reaches 2^31
	## and the solve's division stops the twin; at 65 the store of inv_rho
	## does), hold the liquids alone, give a FLUID cell no equation where its
	## weight sum is large or widen the settle band (the third state's
	## pressure reads 0).
	var under := "Odd (id 9): density_q 130 is under 131 (a cell's inverse density and the pressure solve's weights)"
	var rows: Array[Array] = [
		[LIQUID, 131, ""], [LIQUID, 130, under], [POWDER, 131, ""], [POWDER, 130, under], [GAS, 131, ""], [GAS, 130, under], [SOLID, 130, ""],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var phase: int = row[0]
		var density_q: int = row[1]
		var want: String = row[2]
		var got := LiquidTableRange.fault(_with_quanta(phase, density_q, 1_048_576))
		if got != want:
			wrong.append("phase %d at density_q %d: expected `%s`, got `%s`" % [phase, density_q, want, got])
	var authored: Array[int] = [_with(LIQUID, 125, 1_000_000).density_q[9], _with(LIQUID, 124, 1_000_000).density_q[9]]
	var by_ppm := [LiquidTableRange.fault(_with(LIQUID, 125, 1_000_000)), LiquidTableRange.fault(_with(LIQUID, 124, 1_000_000))]
	var least := [_least_rho(65, 1, 1 << 21), _least_rho(66, 1, 1 << 21), _least_rho(131, 1, 1 << 21),
		_least_rho(130, 1 << 19, 1 << 21), _least_rho(131, 1 << 19, 1 << 21)]
	var want_least := [[32, 31_776], [33, 30_841], [65, 15_888], [128, 528_353], [129, 524_289]]
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var scenes := LiquidParityScenes.edge_scenes()
	var laid := counter.count()
	var names := PackedStringArray()
	var ran := []
	for scene in scenes:
		var scene_name: String = scene["name"]
		names.append(scene_name)
		ran.append(_edge_after_a_substep(scene, counter))
	OS.remove_logger(counter)
	var want_names := PackedStringArray(["thin_light", "thin_fluid", "thin_pressed"])
	var want_ran := [
		[0, 65, 1_057_222_719, 0, 0, 0, 0, 0, 0, 1],
		[0, 129, 532_709_121, 2_130_836_484, 0, 0, 0, 0, 0, 2],
		[0, 129, 532_709_121, 2_130_836_484, -12, -200_000, 200_000, 400_000, 0, 2],
	]
	var by_hand := ((-400_000 * 49_152 + 400_000 * 16_384) / 65_536 == -200_000 and 12 * 2_130_836_484 + 644_362_192 == 400_000 * 65_536
		and 644_362_192 < 2_130_836_484 and LiquidConstants.P_SETTLE_Q == 1)
	var ok := (LiquidTableRange.DENSITY_MIN_Q == 131 and wrong.is_empty() and authored == [131, 130] and by_ppm == ["", under]
		and least == want_least and names == want_names and laid == 0 and ran == want_ran and by_hand
		and 4 * 532_709_121 == 2_130_836_484 and 4 * 536_870_912 == 1 << 31)
	var msg := "expected DENSITY_MIN_Q 131, the %d rows [phase, density_q, fault] as written, 125 and 124 ppm as the quanta [131, 130] taken and refused, the least rho [rho, at the fill] of densities 65, 66 and 131 over every fill and of 130 and 131 over the FLUID fills = %s, and the twin on the edge scenes %s, laid with nothing logged, [fault, rho, inv_rho, the weight sum, the pressure, the left face, the right face, the divergence, errors over twelve substeps, live] = %s, the third's figures as derived by hand with P_SETTLE_Q 1; got %d, %d wrong: %s; quanta %s, by ppm %s; least %s; scenes %s, %d logged while they were laid; ran %s; by hand %s" % [
		rows.size(), str(want_least), str(want_names), str(want_ran), LiquidTableRange.DENSITY_MIN_Q, wrong.size(), "; ".join(wrong), str(authored),
		str(by_ppm), str(least), str(names), laid, str(ran), str(by_hand)]
	return H.result("table_range_density_at_the_stages_edge", ok, msg)


static func _test_table_range_words() -> Dictionary:
	## The two quanta the check multiplies are held to non-negative signed
	## words first, so that its own products cannot wrap and a heat
	## capacity below 0 cannot pass as a small product: a density_q of 2^31
	## (2_048_000_000 ppm, exactly) does not fit, nor does one of 2^62,
	## whose weight at the bound, formed first, would wrap to 0 and pass; a
	## heat_capacity_q of -1 is negative, 2^31 does not fit, and 0 fits (a
	## substance without heat capacity carries no energy and divides
	## nothing: CellWorld.ambient_energy_of gives it 0), as does the
	## largest word, 2^31 - 1, beside a density_q of 131, the least a
	## carried substance may have (the product 281_320_357_757 and the
	## weight 4192 are far inside their bounds; the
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
		[131, (1 << 31) - 1, ""],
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


static func _test_table_range_every_stored_word() -> Dictionary:
	## Every figure a solver stores is checked to fit its word before the
	## store, for every row of the table, a solid's among them (ruling
	## R148 of 2026-11-12): LiquidState.set_substance_table stores the
	## density, the viscosity and the heat capacity of every id in signed
	## words and asserts each, so a quantum outside [-2^31, 2^31 - 1] in
	## any row stopped the setup after the check had passed. A solid,
	## which is never a particle and is held to nothing else: each of its
	## three quanta at 2^31 or at -2^31 - 1 is refused by name and figure,
	## and at 2^31 - 1 and at -2^31, the two ends of the word, taken (a
	## negative figure of a solid is stored and never read). A liquid's
	## viscosity at 2^31 is refused the same way. And with the check
	## passed the store runs: set_substance_table on the table of a solid
	## at the word's two ends logs nothing and holds the six figures.
	## Break: check the carried rows alone (a solid's 2^31 reaches the
	## store's assert), or leave a column out.
	var top := (1 << 31) - 1
	var bottom := -(1 << 31)
	var rows: Array[Array] = [
		[SOLID, 1 << 31, 0, 0, "Odd (id 9): density_q 2147483648 does not fit a signed word"],
		[SOLID, bottom - 1, 0, 0, "Odd (id 9): density_q -2147483649 does not fit a signed word"],
		[SOLID, 0, 1 << 31, 0, "Odd (id 9): viscosity_q 2147483648 does not fit a signed word"],
		[SOLID, 0, bottom - 1, 0, "Odd (id 9): viscosity_q -2147483649 does not fit a signed word"],
		[SOLID, 0, 0, 1 << 31, "Odd (id 9): heat_capacity_q 2147483648 does not fit a signed word"],
		[SOLID, 0, 0, bottom - 1, "Odd (id 9): heat_capacity_q -2147483649 does not fit a signed word"],
		[SOLID, top, top, top, ""], [SOLID, bottom, bottom, bottom, ""],
		[LIQUID, 1_048_576, 1 << 31, 1_048_576, "Odd (id 9): viscosity_q 2147483648 does not fit a signed word"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var got := LiquidTableRange.fault(_with_all(int(row[0]), int(row[1]), int(row[2]), int(row[3])))
		if got != String(row[4]):
			wrong.append("phase %d at [%d, %d, %d]: expected `%s`, got `%s`" % [int(row[0]), int(row[1]), int(row[2]), int(row[3]), String(row[4]), got])
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var stored: Array[int] = []
	for word: int in [top, bottom]:
		var p := _with_all(SOLID, word, word, word)
		var s := LiquidState.new(4, 4, p.size())
		s.set_substance_table(p)
		stored.append_array([s.substance_density[9], s.substance_viscosity[9], s.substance_capacity[9]])
	OS.remove_logger(counter)
	var ok := wrong.is_empty() and stored == [top, top, top, bottom, bottom, bottom] and counter.count() == 0
	var msg := "expected the %d rows [phase, density_q, viscosity_q, heat_capacity_q, fault] as written and the store of a solid at the word's two ends to hold [2147483647 x3, -2147483648 x3] silently; got %d wrong: %s; stored %s, %d error(s)" % [
		rows.size(), wrong.size(), "; ".join(wrong), str(stored), counter.count()]
	return H.result("table_range_every_stored_word", ok, msg)


static func _test_table_range_viscosity() -> Dictionary:
	## A liquid's viscosity is not negative (ruling R148 of 2026-11-12):
	## stage 2 sums amount * viscosity_q over a cell's KIND_LIQUID
	## particles and stage 11 asserts the sum is not negative
	## (LiqViscosity.face_viscosity), where the twin stopped four times in
	## the first substep on a liquid authored below 0. A liquid at
	## viscosity_q -1 is refused by name and figure; at 0 and at 3 *
	## FRAC_ONE = 3_145_728 it is taken (what stands above that is the
	## next term's, the scheme's stability edge:
	## table_range_viscosity_at_the_stability_edge); a powder and a gas at
	## -1 and at the word's 2^31 - 1 are taken, since no stage reads a
	## non-liquid's viscosity (ruling R6), and so is a solid. And -1 ppm
	## authors the quantum -1 (it truncates toward zero from -1.048576).
	## Break: admit a negative viscosity, or hold every phase to it.
	var negative := "Odd (id 9): viscosity_q -1 is negative (a liquid's viscosity sum)"
	var top := (1 << 31) - 1
	var rows: Array[Array] = [
		[LIQUID, -1, negative], [LIQUID, 0, ""], [LIQUID, 3 * FixedMath.FRAC_ONE, ""],
		[POWDER, -1, ""], [GAS, -1, ""], [SOLID, -1, ""], [POWDER, top, ""], [GAS, top, ""], [SOLID, top, ""],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var got := LiquidTableRange.fault(_with_all(int(row[0]), 1_048_576, int(row[1]), 1_048_576))
		if got != String(row[2]):
			wrong.append("phase %d at viscosity_q %d: expected `%s`, got `%s`" % [int(row[0]), int(row[1]), String(row[2]), got])
	var p := L.props()
	p.add_ppm("Odd", LIQUID, 1_000_000, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, -1)
	var authored := [p.viscosity_q[9], LiquidTableRange.fault(p)]
	var ok := wrong.is_empty() and authored == [-1, negative]
	var msg := "expected the %d rows [phase, viscosity_q, fault] as written and a liquid authored at -1 ppm of viscosity to hold the quantum -1 and be refused; got %d wrong: %s; authored %s" % [
		rows.size(), wrong.size(), "; ".join(wrong), str(authored)]
	return H.result("table_range_viscosity", ok, msg)


static func _thick_pool(viscosity_q: int, height: int, pockets: Array[int], laying: int) -> Array[int]:
	## The pool of the source review's probe of stage 11 (the safety
	## item's fix round 1, f14): Thick (id 9), a liquid of water's density
	## and heat capacity and of the given viscosity_q, six wide in a walled
	## box 8 by `height`, the rows 3 to height - 2, eight particles of
	## FRAC_ONE / 8 a cell at the positions the laying gives, the cells of
	## `pockets` holding packed steam as bubbles in its place; the twin set
	## up on that table by setup, 120 substeps. [the table's fault as 0 or
	## 1, the particles laid, the live count at the end, the errors logged,
	## the largest face a substep left]; a twin that refused the table
	## runs nothing and reads [1, 0, 0, the errors logged, 0].
	var p := L.props()
	var thick := p.add_ppm("Thick", LIQUID, 1_000_000, 1_000_000, 600_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	p.viscosity_q[thick] = viscosity_q
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var twin := LiquidTwinSolver.new()
	twin.setup(8, height, p, 7)
	if twin.state == null:
		OS.remove_logger(counter)
		return [1, 0, 0, counter.count(), 0]
	var s := twin.state
	var mask := PackedInt32Array()
	mask.resize(8 * height)
	for c in range(8 * height):
		var x := c % 8
		var y := c / 8
		mask[c] = 1 if x == 0 or x == 7 or y == 0 or y == height - 1 else 0
	twin.set_obstacles(mask)
	var n := 0
	for y in range(3, height - 1):
		for x in range(1, 7):
			var steam := pockets.has(y * 8 + x)
			for _k in range(8):
				var px := x * FixedMath.POS_ONE + 4000 + ((n + laying * 31) * 7919) % 57_000
				var py := y * FixedMath.POS_ONE + 4000 + ((n + laying * 17) * 104_729) % 57_000
				L.add(s, px, py, 0, 0, H.STEAM if steam else thick, LiquidConstants.KIND_GAS if steam else LiquidConstants.KIND_LIQUID,
					FixedMath.FRAC_ONE / 8, 0)
				n += 1
	var largest := 0
	for k in range(120):
		twin.run_substeps(k, 1)
		for f in s.u:
			largest = maxi(largest, absi(f))
		for f in s.v:
			largest = maxi(largest, absi(f))
	OS.remove_logger(counter)
	return [0 if twin.table_fault() == "" else 1, n, s.live, counter.count(), largest]


static func _contrary_face(viscosity_q: int) -> int:
	## Stage 11 on its scheme's most contrary mode: a 4x3 typed state,
	## the two interior cells 5 and 6 FLUID and full of a liquid of the
	## given viscosity_q (stage 2's sums as it writes them: cell_visc the
	## two words of 2^20 * viscosity_q and cell_visc_w 2^20, so the
	## face's viscosity is viscosity_q itself), the one kept face u(2, 1)
	## = 7 at 100_000_000 and its four neighbours u 6, u 8, u 2 and u 12
	## at -100_000_000 (wall-sided faces, read as words whatever their
	## keeping); the face after LiqViscosity.run.
	var s := L.typed_state(4, 3)
	for cell: int in [5, 6]:
		s.type[cell] = LiquidConstants.TYPE_FLUID
		var words := LiquidMath.from_i64(FixedMath.FRAC_ONE * viscosity_q)
		s.cell_visc_hi[cell] = words[0]
		s.cell_visc_lo[cell] = words[1]
		s.cell_visc_w[cell] = FixedMath.FRAC_ONE
	s.u[7] = 100_000_000
	for face: int in [6, 8, 2, 12]:
		s.u[face] = -100_000_000
	LiqViscosity.run(s)
	return s.u[7]


static func _test_table_range_viscosity_at_the_stability_edge() -> Dictionary:
	## A liquid's viscosity is at most the explicit scheme's stability
	## edge (ruling R152 of 2026-11-12): LiquidTableRange.VISCOSITY_MAX_Q
	## = 3 * FRAC_ONE = 3_145_728. Stage 11 adds div_oriented(visc_face *
	## laplacian, 12 * 2^20) to a face, so the coefficient a substep is
	## visc_face / 12_582_912 and the edge is a quarter of the stage's
	## divisor (LiqViscosity.RATE_DEN), where the five-point scheme stops
	## being a mean. The edge itself is carried, read on the stage
	## (_contrary_face: the one kept face of a 4x3 state at 100_000_000
	## among four neighbours at -100_000_000, the scheme's most contrary
	## mode, the Laplacian -800_000_000): at 3_145_728 the quotient is
	## -200_000_000 exactly and the face turns over to -100_000_000, its
	## own size; a quantum under the edge it shrinks (3_145_727 *
	## 800_000_000 / 12_582_912 = 199_999_936.4, the face -99_999_936)
	## and a quantum past it it grows (3_145_729 * 800_000_000 /
	## 12_582_912 = 200_000_063.6, the face -100_000_063). So a liquid at
	## 3_145_728 is taken (3_000_000 ppm is that quantum) and at
	## 3_145_729 refused by name and figure (3_000_001 ppm), as it is at
	## the word's 2^31 - 1; a powder, a gas and a solid past the edge are
	## not held (no stage reads their viscosity). And at the edge the
	## twin runs: the source review's pools with a steam pocket
	## (_thick_pool: six wide and six rows deep in a box 8 by 10 with one
	## pocket, 288 particles; ten rows deep in a box 8 by 14 with two,
	## 480), 120 substeps of each, log nothing and keep every particle,
	## where the same two pools stop in their fifth substep at 700 *
	## FRAC_ONE (seen by hand; a stop is not pinned). What the term keeps
	## out is the stage's own quotient past its word, and the
	## arithmetic's own figure for that is 12 * FRAC_ONE, not this edge:
	## at 12 * FRAC_ONE the quotient is the Laplacian, a word at the
	## Laplacian's largest (12_582_912 * (2^31 - 1) / 12_582_912), and a
	## quantum past it is not (2^31 - 1 + 170 = 2_147_483_817); at 700 *
	## FRAC_ONE it holds to a Laplacian of 36_814_005 (2_147_483_625) and
	## is passed from 36_814_006 (2_147_483_683). Between 3 and 12 the
	## quotient's word holds and the scheme does not, and the store of
	## the new face can pass a word (ruling R155 of 2026-11-15: a kept
	## face at -1_500_000_000 among four at -1_750_000_000, a Laplacian
	## of -1_000_000_000, has at 9 * FRAC_ONE the quotient -750_000_000
	## and would store -2_250_000_000; seen by the re-review's probe, not
	## pinned: nothing runs past the edge). Break: any other edge, refuse
	## the edge itself (>=), hold another phase to it, or ask the term
	## before the heat capacity's or behind the mass's
	## (table_range_names_the_first_fault holds its place).
	var one := FixedMath.FRAC_ONE
	var edge := 3 * one
	var den := LiqViscosity.RATE_DEN
	var top := (1 << 31) - 1
	var past := "Odd (id 9): viscosity_q 3145729 is past 3145728 (the stability edge of the explicit viscosity, 3 * FRAC_ONE)"
	var rows: Array[Array] = [
		[LIQUID, edge, ""], [LIQUID, edge + 1, past],
		[LIQUID, top, "Odd (id 9): viscosity_q 2147483647 is past 3145728 (the stability edge of the explicit viscosity, 3 * FRAC_ONE)"],
		[POWDER, edge + 1, ""], [GAS, edge + 1, ""], [SOLID, edge + 1, ""],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var got := LiquidTableRange.fault(_with_all(int(row[0]), 1_048_576, int(row[1]), 1_048_576))
		if got != String(row[2]):
			wrong.append("phase %d at viscosity_q %d: expected `%s`, got `%s`" % [int(row[0]), int(row[1]), String(row[2]), got])
	var by_ppm := []
	for ppm: int in [3_000_000, 3_000_001]:
		var p := L.props()
		p.add_ppm("Odd", LIQUID, 1_000_000, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, ppm)
		by_ppm.append([p.viscosity_q[9], LiquidTableRange.fault(p)])
	var mode: Array[int] = [_contrary_face(edge - 1), _contrary_face(edge), _contrary_face(edge + 1)]
	var quotients: Array[int] = [(12 * one * top) / den, ((12 * one + 1) * top) / den, (700 * one * 36_814_005) / den,
		(700 * one * 36_814_006) / den]
	var ran := [_thick_pool(edge, 10, [59], 0), _thick_pool(edge, 14, [91, 85], 3)]
	var kept: Array = []
	for row: Array in ran:
		kept.append([row[0], row[1], row[2], row[3], 1 if int(row[4]) > 0 else 0])
	var ok := (LiquidTableRange.VISCOSITY_MAX_Q == 3_145_728 and den == 12_582_912 and 4 * LiquidTableRange.VISCOSITY_MAX_Q == den
		and wrong.is_empty() and by_ppm == [[3_145_728, ""], [3_145_729, past]] and mode == [-99_999_936, -100_000_000, -100_000_063]
		and quotients == [top, 2_147_483_817, 2_147_483_625, 2_147_483_683] and kept == [[0, 288, 288, 0, 1], [0, 480, 480, 0, 1]])
	var msg := "expected VISCOSITY_MAX_Q 3145728, a quarter of the stage's divisor 12582912, the %d rows [phase, viscosity_q, fault] as written, 3000000 and 3000001 ppm as the quanta 3145728 taken and 3145729 refused, the contrary face after the stage [-99999936, -100000000, -100000063] a quantum under the edge, at it and a quantum past it, the stage's quotient [2147483647, 2147483817, 2147483625, 2147483683] at 12 FRAC_ONE, a quantum past it and at 700 FRAC_ONE on each side of a word, and the twin at the edge [fault, laid, live, errors, a face moved] = [[0, 288, 288, 0, 1], [0, 480, 480, 0, 1]]; got %d and %d, %d wrong: %s; by ppm %s; mode %s; quotients %s; ran %s (the last figure the largest face)" % [
		rows.size(), LiquidTableRange.VISCOSITY_MAX_Q, den, wrong.size(), "; ".join(wrong), str(by_ppm), str(mode), str(quotients), str(ran)]
	return H.result("table_range_viscosity_at_the_stability_edge", ok, msg)


static func _test_table_range_names_the_first_fault() -> Dictionary:
	## The terms are asked in the header's order and the first fault of a
	## substance is the one named (the tests' review of the safety item,
	## Minor 5): a row with two faults for each pair of neighbouring
	## terms. The order: the three stored words (density, viscosity, heat
	## capacity), then for a carried substance the density above 0, the
	## density at its edge, the heat capacity not negative, a
	## liquid's viscosity not negative, a liquid's viscosity at most the
	## stability edge (ruling R152; the two viscosity terms cannot fail
	## together, so the edge's place is held against the term before the
	## pair and the term behind it), the mass at the bound, the product.
	##   density and viscosity past a word           the density's word
	##   viscosity and heat capacity past a word     the viscosity's word
	##   heat capacity past a word, density 0        the heat capacity's word
	##   density 0 (not above 0, and under 131)      not above 0
	##   density 130, heat capacity -1               the density's edge
	##   heat capacity -1, viscosity -1              the heat capacity
	##   viscosity -1, density 67_108_864            the viscosity
	##   heat capacity -1, viscosity 3_145_729       the heat capacity
	##   viscosity 3_145_729, density 67_108_864     the viscosity's edge
	##   density 67_108_864, heat capacity 65_536    the mass (the product
	##                                               is 2^42, refused too)
	## Break: ask any two neighbouring terms the other way round.
	var two31 := 1 << 31
	var rows: Array[Array] = [
		[two31, two31, 1_048_576, "Odd (id 9): density_q 2147483648 does not fit a signed word"],
		[1_048_576, two31, two31, "Odd (id 9): viscosity_q 2147483648 does not fit a signed word"],
		[0, 314_572, two31, "Odd (id 9): heat_capacity_q 2147483648 does not fit a signed word"],
		[0, 314_572, 1_048_576, "Odd (id 9): density_q 0 is not above 0 (a particle's buoyancy divides by it)"],
		[130, 314_572, -1, "Odd (id 9): density_q 130 is under 131 (a cell's inverse density and the pressure solve's weights)"],
		[1_048_576, -1, -1, "Odd (id 9): heat_capacity_q -1 is negative"],
		[67_108_864, -1, 62_914, "Odd (id 9): viscosity_q -1 is negative (a liquid's viscosity sum)"],
		[1_048_576, 3_145_729, -1, "Odd (id 9): heat_capacity_q -1 is negative"],
		[67_108_864, 3_145_729, 62_914, "Odd (id 9): viscosity_q 3145729 is past 3145728 (the stability edge of the explicit viscosity, 3 * FRAC_ONE)"],
		[67_108_864, 314_572, 65_536, "Odd (id 9): a portion at the bound, 33554432 quanta, weighs 2147483648 at density_q 67108864, past a signed word (a cell's mass)"],
	]
	var wrong := PackedStringArray()
	for row in rows:
		var got := LiquidTableRange.fault(_with_all(LIQUID, int(row[0]), int(row[1]), int(row[2])))
		if got != String(row[3]):
			wrong.append("[%d, %d, %d]: expected `%s`, got `%s`" % [int(row[0]), int(row[1]), int(row[2]), String(row[3]), got])
	var ok := wrong.is_empty() and 67_108_864 * 65_536 == LiquidTableRange.PRODUCT_LIMIT
	var msg := "expected the %d rows of a liquid [density_q, viscosity_q, heat_capacity_q, the fault named] as written, each with two faults, the last one's product at the limit; got %d wrong: %s" % [
		rows.size(), wrong.size(), "; ".join(wrong)]
	return H.result("table_range_names_the_first_fault", ok, msg)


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


static func _test_table_range_classes_over_cap_refused() -> Dictionary:
	## The table's own term (settling amendment 3 of 2026-12-26, 6.2's
	## N17): a pair's thread of the settle stage holds SETTLE_CLASSES =
	## 24 classes, a particle's class being its substance's density_q >>
	## SETTLE_RHO_SHIFT (6), so a table whose carried substances
	## (liquid, powder, gas) are of more distinct classes is refused,
	## with one line after its rows'.
	##   - The fixture's seven carried substances are of seven classes,
	##     in id order: air 1258 >> 6 = 19, sand 2_621_440 >> 6 =
	##     40_960, ash 524_288 >> 6 = 8192, water 16_384, steam 629 >> 6
	##     = 9, gravel 2_306_867 >> 6 = 36_044, mercury 14_155_776 >> 6
	##     = 221_184; iron, a solid, is no particle's substance.
	##   - Seventeen more (ids 9 to 25: a powder, a gas and fifteen
	##     liquids) at the classes 100_000 to 100_016, density_q (100_000
	##     + k) << 6, each in range by every row term (heat capacity
	##     34_603: a product about 2^37.7): 24 classes, the cap itself:
	##     no fault.
	##   - Two more that add no class: Twin (id 26), a liquid at
	##     (100_000 << 6) + 63, the first one's class by another
	##     density, and Block (id 27), a solid at the class 200_000: 24
	##     still, no fault.
	##   - Last (id 28), a liquid at the class 100_017: 25: the one
	##     line, which fault returns alone.
	##   - Void (id 29), a liquid of density 0 (its class 0 is a 26th):
	##     its row's fault first, then the table's line.
	## Break: count the substances and not their classes (27 carried
	## substances of 24 classes would be refused), count a solid, test
	## at 24 and not past it, or leave the term out of faults (a device
	## thread would write past its 24 slots).
	var p := L.props()
	var fixture: Array = Array(LiquidTableRange.classes(p))
	for k in range(17):
		var phase: int = POWDER if k == 0 else (GAS if k == 1 else LIQUID)
		var id := p.add_ppm("Extra%d" % k, phase, 6_000_000, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000 if phase == LIQUID else 0)
		p.density_q[id] = (100_000 + k) << 6
	var at_cap: Array = [LiquidTableRange.classes(p).size(), LiquidTableRange.faults(p)]
	var twin := p.add_ppm("Twin", LIQUID, 6_000_000, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	p.density_q[twin] = (100_000 << 6) + 63
	var block := p.add_ppm("Block", SOLID, 6_000_000, 33_000, 300_000, 10_000_000, Color.WHITE, 1_000_000)
	p.density_q[block] = 200_000 << 6
	var no_more: Array = [p.size(), LiquidTableRange.classes(p).size(), LiquidTableRange.class_fault(p), LiquidTableRange.faults(p)]
	var last := p.add_ppm("Last", LIQUID, 6_000_000, 33_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	p.density_q[last] = 100_017 << 6
	var over: Array = [LiquidTableRange.classes(p).size(), LiquidTableRange.faults(p), LiquidTableRange.fault(p)]
	p.add_ppm("Void", LIQUID, 0, 1_000_000, 300_000, 1_000_000, Color.WHITE, 1_000_000, 300_000)
	var both: Array = [LiquidTableRange.faults(p)]
	var line := "the table: 25 distinct settle classes (density_q >> 6) among the substances a solver carries, past SETTLE_CLASSES = 24 (a pair's thread of the settle stage holds no more, N17)"
	var line_26 := "the table: 26 distinct settle classes (density_q >> 6) among the substances a solver carries, past SETTLE_CLASSES = 24 (a pair's thread of the settle stage holds no more, N17)"
	var void_fault := "Void (id 29): density_q 0 is not above 0 (a particle's buoyancy divides by it)"
	var got := [fixture, at_cap, no_more, over, both]
	var want := [
		[19, 40_960, 8192, 16_384, 9, 36_044, 221_184],
		[24, PackedStringArray()],
		[28, 24, "", PackedStringArray()],
		[25, PackedStringArray([line]), line],
		[PackedStringArray([void_fault, line_26])],
	]
	var msg := "expected [the fixture's classes, [classes, faults] with seventeen more, [the table's size, classes, class_fault, faults] with a second density of one class and a solid, [classes, faults, fault] with a twenty-fifth class, [faults] with a massless liquid besides] = %s; got %s" % [str(want), str(got)]
	return H.result("table_range_classes_over_cap_refused", got == want, msg)
