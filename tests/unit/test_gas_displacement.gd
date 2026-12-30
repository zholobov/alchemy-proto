class_name TestGasDisplacement
extends RefCounted
## Unit tests for GasDisplacement, the paint's displacement law (core design
## 6.1, 6.4; ruling R23) moved out of CellTick so that the liquid bridge's
## build can run it too (liquids design 7.4, builder check 3): the paint's
## law unchanged through the delegate, the pore rule's keep against a keep
## of 0, the remainder of a share that does not divide (it goes with the
## first share where the cell gives all, and stays where the cell keeps its
## pore gas), and the target predicate that decides which open cells
## outside the blob are exits. Every expected value is an integer derived in the test's
## comment from the chains of the law and the world; every assertion is an
## exact equality.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const D := preload("res://tests/unit/displacement_walks.gd")
const ONE := FixedMath.FRAC_ONE
## The witnesses of displacement_run_is_the_reference_run, in the order its
## list is asserted.
const WITNESSES: PackedStringArray = ["line distance 0", "line distance 1", "line distance 2", "line distance 3",
	"line distance 4", "block several at a distance", "block remainder with the first target",
	"block remainder with the giver", "walled unreached", "wall up", "wall down", "wall left", "wall right",
	"twice taken twice", "edge top row", "edge second row", "edge bottom row", "edge row above the bottom",
	"edge first column", "edge second column", "edge last column", "edge column before the last", "empty blob",
	"refused exit", "full keeps all", "fickle no target", "oblong", "block hot cell", "block six slots", "sky neighbour",
	"refused move", "quantum kept", "meet slot order", "detour refused neighbour", "stale deep cell", "oblong second row"]


static func run_tests() -> Array:
	return [
		_test_paint_law_unchanged(),
		_test_keep_zero_gives_all(),
		_test_keep_zero_leaves_no_remainder(),
		_test_target_predicate(),
		_test_run_is_the_reference_run(),
	]


static func _vessel_tick() -> CellTick:
	## The fixture of tick_powder_input_law: a 16x16 iron vessel full of air
	## at ambient, the burner off.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	return CellTick.new(w, p, v)


static func _row(width: int, p: CellProps, walled: bool) -> CellWorld:
	## A width x 1 open world of air ONE at ambient in every cell, (0, 0) an
	## iron wall when walled.
	var w := CellWorld.new(width, 1)
	if walled:
		w.mask[0] = CellWorld.MASK_WALL
		w.wall_substance[0] = H.IRON
	H.fill_air(w, p)
	return w


static func _grid(width: int, height: int, p: CellProps) -> CellWorld:
	## A width x height open world without a wall, air ONE at ambient (1378)
	## in every cell.
	var w := CellWorld.new(width, height)
	H.fill_air(w, p)
	return w


static func _air(w: CellWorld, p: CellProps, cell: int, amount: int) -> void:
	## Sets the cell's one portion, its air, to the amount, at ambient.
	w.amount[cell * CellWorld.SLOTS] = amount
	w.set_ambient(cell, p)


static func _cells(w: CellWorld, cells: Array[int]) -> Array[int]:
	## [gas quantity, energy, portion count] of each cell in turn.
	var out: Array[int] = []
	for c in cells:
		out.append_array([w.gas_quantity(c), w.energy[c], w.count[c]])
	return out


static func _test_paint_law_unchanged() -> Dictionary:
	## The move out of CellTick preserves the paint's law: the paint of
	## tick_powder_input_law (sand ONE on the open cell (8, 8) of the 16x16
	## vessel full of air at ambient) run through the tick's _apply_due, and
	## the same steps run by hand (GasDisplacement.run over the one-cell blob
	## with the pore rule's keep and every cell an exit, then the sand added
	## at ambient_energy_of(ONE, sand) = 2_400_251), leave equal state
	## hashes; and the hand run gives the figures that test pins: keep =
	## mul_div(R_MIN_Q, tau, C) = mul_div(52_428, ONE, ONE) = 52_428 of air
	## stays, leaves = 996_148, share = ((ONE * 996_148) >> 20) / 4 =
	## 249_037 to each 4-neighbour, air ONE + 249_037 = 1_297_613 each, the
	## five cells' energy 5 * 1378 + 2_400_251 = 2_407_141, the chunks of the
	## cell and its neighbours marked (1, 2 and 3 of the 2x2 grid, the
	## tracker's flags cleared first so the marks are the law's) and chunk 0
	## not. The tick suite's golden hashes stand behind this test. Break:
	## take keep as 0 for the paint (air 0 kept), or apply the predicate to
	## the blob cells.
	var a := _vessel_tick()
	var c := a.world.idx(8, 8)
	a.apply_inputs([{"tick": 0, "type": "paint", "cell": c, "substance": H.SAND, "amount": ONE,
		"owner": CellWorld.OWNER_POWDER}])
	a._apply_due()
	var b := _vessel_tick()
	var w := b.world
	var p := b.props
	b.sleep.begin_tick()
	GasDisplacement.run(w, p, b.sleep, PackedInt32Array([c]), true, func(_cell: int) -> bool: return true)
	var air_kept := H.gas_of(w, 8, 8, H.AIR)
	w.add_with_energy(c, H.SAND, ONE, CellWorld.OWNER_POWDER, w.ambient_energy_of(ONE, H.SAND, p))
	b.sleep.mark_cell(c)
	var around: Array[int] = [w.idx(8, 7), w.idx(8, 9), w.idx(7, 8), w.idx(9, 8)]
	var got_air := PackedInt64Array()
	var neighbours_ok := true
	var energy_sum := w.energy[c]
	for nb in around:
		var q := H.gas_of(w, w.cell_x(nb), w.cell_y(nb), H.AIR)
		got_air.append(q)
		neighbours_ok = neighbours_ok and q == 1_297_613
		energy_sum += w.energy[nb]
	var ha := a.world.state_hash()
	var hb := w.state_hash()
	var ok := (ha == hb and air_kept == 52_428 and neighbours_ok and energy_sum == 2_407_141
		and b.sleep.changed == PackedInt32Array([0, 1, 1, 1]))
	var msg := ("expected equal hashes, air 52_428 kept, each neighbour air 1_297_613, the five cells' energy "
		+ "2_407_141, changed [0, 1, 1, 1]; got hashes %d and %d, air %d, neighbours %s, energy %d, changed %s") % [
			ha, hb, air_kept, str(got_air), energy_sum, str(b.sleep.changed)]
	return H.result("displacement_paint_law_unchanged", ok, msg)


static func _test_keep_zero_gives_all() -> Dictionary:
	## The build's keep (liquids design 7.4: a cell the merge closes gives
	## all of its gas, liquid having no pores). A 3x1 row of air ONE at
	## ambient (energy 1378 a cell) with (0, 0) an iron wall and the blob the
	## middle cell, whose one exit is (2, 0): with keep_pore_gas false,
	## leaves = ONE and share = ((ONE * ONE) >> 20) / 1 = ONE, so the whole
	## portion moves with all of its energy (s_moved is the cell's whole fine
	## mass): (2, 0) holds air 2 * ONE at 2756, the blob cell is compacted to
	## no slot at energy 0, and the chunk is marked. With keep_pore_gas true
	## on the same row the pore rule holds keep = mul_div(52_428, ONE, ONE) =
	## 52_428 back and 996_148 leave, carrying energy_share of their fine
	## mass (996_148 * 1258 * 251_658) >> 30 = 293_707 of the cell's 309_165,
	## mul_div(1378, 293_707, 309_165) = 1309: (2, 0) holds 2_044_724 at 2687
	## and the blob cell 52_428 at 69. Break: keep the pore rule when asked
	## for 0 (52_428 stays), or skip the compaction (count 1 at amount 0).
	var p := H.make_props()
	var blob := PackedInt32Array([1])
	var every := func(_cell: int) -> bool: return true
	var all := _row(3, p, true)
	var sleep_all := H.awake(all)
	GasDisplacement.run(all, p, sleep_all, blob, false, every)
	var pore := _row(3, p, true)
	GasDisplacement.run(pore, p, H.awake(pore), blob, true, every)
	var ok := (all.count[1] == 0 and all.energy[1] == 0 and H.gas_of(all, 2, 0, H.AIR) == 2 * ONE
		and all.energy[2] == 2756 and sleep_all.changed[0] == 1
		and H.gas_of(pore, 1, 0, H.AIR) == 52_428 and pore.energy[1] == 69
		and H.gas_of(pore, 2, 0, H.AIR) == 2_044_724 and pore.energy[2] == 2687)
	var msg := ("expected with keep 0 the blob cell empty (count 0, energy 0) and (2, 0) air %d at 2756, marked; "
		+ "with the pore rule 52_428 at 69 kept and (2, 0) 2_044_724 at 2687; got count %d, energy %d, "
		+ "(2, 0) %d at %d, changed %d; pore %d at %d, (2, 0) %d at %d") % [
			2 * ONE, all.count[1], all.energy[1], H.gas_of(all, 2, 0, H.AIR), all.energy[2], sleep_all.changed[0],
			H.gas_of(pore, 1, 0, H.AIR), pore.energy[1], H.gas_of(pore, 2, 0, H.AIR), pore.energy[2]]
	return H.result("displacement_keep_zero_gives_all", ok, msg)


static func _test_keep_zero_leaves_no_remainder() -> Dictionary:
	## The build's keep where the share does not divide (liquids design 7.4:
	## a cell the merge closes gives all of its gas; Task 14b, ruling R66).
	## With keep_pore_gas false what leaves is the whole portion, so the
	## floor of amount / targets leaves nothing behind: the first downhill
	## target, in the order up, down, left, right, takes its share and the
	## remainder, the others their share. Worlds of air ONE at ambient (1378
	## a cell, fine mass 309_165), no wall, every cell outside the blob an
	## exit unless said; each row reads [gas, energy, portion count] a cell.
	## (a) Two exits. A 3x1 row, the blob (1, 0) with air 50_047 (mass_of 60,
	## thermal mass 14, energy 64, fine mass 14_756): share 25_023, remainder
	## 1. (0, 0) takes 25_024 with mul_div(64, 7_378, 14_756) = 32 and (2, 0)
	## 25_023 with the 32 left, the cell's whole fine mass by then: 1_073_600
	## at 1410 and 1_073_599 at 1410, the blob cell empty at 0.
	## (b) Three exits. A 3x2 world, the blob (1, 0) with air 655_361
	## (mass_of 786, thermal mass 188, energy 860, fine mass 193_228): share
	## 218_453, remainder 2. (1, 1) below takes 218_455 with mul_div(860,
	## 64_410, 193_228) = 286, (0, 0) 218_453 with mul_div(574, 64_409,
	## 128_818) = 287 and (2, 0) the last 218_453 with the 287 left:
	## 1_267_031 at 1664, 1_267_029 at 1665 and 1_267_029 at 1665.
	## (c) Four exits. A 3x3 world, the blob its centre (1, 1) with air
	## 131_075 (mass_of 157, thermal mass 37, energy 169, fine mass 38_646):
	## share 32_768, remainder 3. (1, 0) above takes 32_771 with mul_div(169,
	## 9_662, 38_646) = 42, (1, 2) 32_768 with mul_div(127, 9_661, 28_984) =
	## 42, (0, 1) 32_768 with mul_div(85, 9_661, 19_322) = 42 and (2, 1) the
	## last with the 43 left: 1_081_347 at 1420, 1_081_344 at 1420, 1_081_344
	## at 1420 and 1_081_344 at 1421.
	## (d) Less than a quantum a target. The 3x2 world, the blob (1, 0) with
	## one quantum of air (no thermal mass, energy 0): share 0, remainder 1,
	## and (1, 1) takes it: 1_048_577 at 1378.
	## (e) Through the blob. A 3x3 world, the blob its middle row, (0, 1),
	## (1, 1) and (2, 1), the predicate accepting (0, 0) and (2, 0) alone:
	## the row's ends are at distance 0, each through the cell above it, and
	## the centre at distance 1 with two downhill targets, left then right.
	## The centre's air ONE - 1 (energy 1378, fine mass 309_165): share
	## 524_287, remainder 1: (0, 1) takes 524_288 with mul_div(1378, 154_582,
	## 309_165) = 688 and (2, 1) 524_287 with the 690 left. Each end then
	## gives all it holds through its one exit: (0, 0) reads 2_621_440 at
	## 3444 and (2, 0) 2_621_439 at 3446; the three blob cells are empty at
	## 0, and (1, 0), refused, keeps ONE at 1378.
	## (f) The paint keeps exact R1, the giver keeping the remainder with its
	## pore gas. The 3x1 row, the blob (1, 0) with air ONE - 1 at 1378,
	## keep_pore_gas true: keep = mul_div(52_428, ONE, ONE) = 52_428, leaves
	## 996_148, what leaves (1_048_575 * 996_148) >> 20 = 996_147, share
	## 498_073 a side and the remainder 1 stays: the cell keeps 52_429 at 69;
	## (0, 0) reads 1_546_649 at 2032 (mul_div(1378, 146_853, 309_165) = 654)
	## and (2, 0) 1_546_649 at 2033 (mul_div(724, 146_853, 162_311) = 655).
	## Break: leave the remainder with the giver where it gives all ((a) to
	## (e): the blob cell, in (e) the centre, keeps 1, 2, 3, 1 and 1 quanta),
	## hand it out a quantum a target ((b): (1, 1) and (0, 0) read 1_267_030
	## each), give it to the last target ((a): (2, 0) reads 1_073_600), or
	## send the paint's remainder too ((f): the cell keeps 52_428).
	var p := H.make_props()
	var every := func(_cell: int) -> bool: return true
	var a := _grid(3, 1, p)
	_air(a, p, 1, 50_047)
	GasDisplacement.run(a, p, H.awake(a), PackedInt32Array([1]), false, every)
	var b := _grid(3, 2, p)
	_air(b, p, 1, 655_361)
	GasDisplacement.run(b, p, H.awake(b), PackedInt32Array([1]), false, every)
	var c := _grid(3, 3, p)
	_air(c, p, 4, 131_075)
	GasDisplacement.run(c, p, H.awake(c), PackedInt32Array([4]), false, every)
	var d := _grid(3, 2, p)
	_air(d, p, 1, 1)
	GasDisplacement.run(d, p, H.awake(d), PackedInt32Array([1]), false, every)
	var e := _grid(3, 3, p)
	_air(e, p, 4, ONE - 1)
	GasDisplacement.run(e, p, H.awake(e), PackedInt32Array([3, 4, 5]), false,
		func(cell: int) -> bool: return cell == 0 or cell == 2)
	var f := _grid(3, 1, p)
	_air(f, p, 1, ONE - 1)
	GasDisplacement.run(f, p, H.awake(f), PackedInt32Array([1]), true, every)
	var got := [_cells(a, [0, 1, 2]), _cells(b, [4, 0, 2, 1]), _cells(c, [1, 7, 3, 5, 4]), _cells(d, [4, 0, 2, 1]),
		_cells(e, [0, 2, 3, 4, 5, 1]), _cells(f, [0, 1, 2])]
	var want := [
		[1_073_600, 1410, 1, 0, 0, 0, 1_073_599, 1410, 1],
		[1_267_031, 1664, 1, 1_267_029, 1665, 1, 1_267_029, 1665, 1, 0, 0, 0],
		[1_081_347, 1420, 1, 1_081_344, 1420, 1, 1_081_344, 1420, 1, 1_081_344, 1421, 1, 0, 0, 0],
		[1_048_577, 1378, 1, ONE, 1378, 1, ONE, 1378, 1, 0, 0, 0],
		[2_621_440, 3444, 1, 2_621_439, 3446, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, ONE, 1378, 1],
		[1_546_649, 2032, 1, 52_429, 69, 1, 1_546_649, 2033, 1],
	]
	var wrong := PackedStringArray()
	var names := ["(a)", "(b)", "(c)", "(d)", "(e)", "(f)"]
	for k in range(got.size()):
		if got[k] != want[k]:
			wrong.append("%s expected %s, got %s" % [names[k], str(want[k]), str(got[k])])
	var msg := ("expected a cell that gives all of its gas to keep none of it, the remainder of amount / targets "
		+ "going with the first share, through two, three and four exits, for one quantum and through the blob, "
		+ "and the paint's cell to keep the remainder with its pore gas; got the wrong rows [gas, energy, count "
		+ "a cell]: %s") % "; ".join(wrong)
	return H.result("displacement_keep_zero_leaves_no_remainder", wrong.is_empty(), msg)


static func _test_target_predicate() -> Dictionary:
	## is_target decides which in-bounds, non-wall cells outside the blob are
	## exits, at the distance seeding and at the flow (the build passes "not
	## closed": a cell under liquid takes no gas, a pile takes it into its
	## pores). Keep 0 throughout, rows of air ONE at ambient (1378 a cell).
	## A 4x1 row, the blob (1, 0) and (2, 0), the predicate accepting (0, 0)
	## alone: (1, 0) is at distance 0 through (0, 0) and (2, 0) at distance
	## 1 by the walk, its neighbour (3, 0) refused, so the flow runs
	## farthest first, (2, 0)'s ONE into (1, 0) and then (1, 0)'s 2 * ONE
	## into (0, 0), each move carrying all of the giver's energy: (0, 0)
	## holds 3 * ONE at 3 * 1378 = 4134, the blob cells are compacted empty
	## at energy 0, and (3, 0) keeps ONE at 1378. A 3x1 row, the blob (1, 0),
	## the predicate accepting (2, 0) alone: (2, 0) holds 2 * ONE at 2756 and
	## the refused (0, 0) keeps ONE at 1378. A 3x1 row whose blob (1, 0) has
	## both neighbours refused: nothing moves, the state hash is unchanged
	## and no chunk is marked. Break: seed the distances from every open
	## neighbour (the refused (3, 0) makes (2, 0) a distance-0 cell without a
	## target, its gas staying and (0, 0) reading 2 * ONE), or let the flow
	## take every open neighbour ((0, 0) of the second row reading ONE +
	## ONE / 2).
	var p := H.make_props()
	var walk := _row(4, p, false)
	GasDisplacement.run(walk, p, H.awake(walk), PackedInt32Array([1, 2]), false,
		func(cell: int) -> bool: return cell == 0)
	var walk_ok := (H.gas_of(walk, 0, 0, H.AIR) == 3 * ONE and walk.energy[0] == 4134
		and walk.count[1] == 0 and walk.count[2] == 0 and walk.energy[1] == 0 and walk.energy[2] == 0
		and H.gas_of(walk, 3, 0, H.AIR) == ONE and walk.energy[3] == 1378)
	var flow := _row(3, p, false)
	GasDisplacement.run(flow, p, H.awake(flow), PackedInt32Array([1]), false,
		func(cell: int) -> bool: return cell == 2)
	var flow_ok := (H.gas_of(flow, 2, 0, H.AIR) == 2 * ONE and flow.energy[2] == 2756
		and H.gas_of(flow, 0, 0, H.AIR) == ONE and flow.energy[0] == 1378 and flow.count[1] == 0)
	var shut := _row(3, p, false)
	var before := shut.state_hash()
	var sleep_shut := H.awake(shut)
	GasDisplacement.run(shut, p, sleep_shut, PackedInt32Array([1]), false,
		func(_cell: int) -> bool: return false)
	var shut_ok := (shut.state_hash() == before and sleep_shut.changed[0] == 0
		and H.gas_of(shut, 1, 0, H.AIR) == ONE and shut.energy[1] == 1378)
	var ok := walk_ok and flow_ok and shut_ok
	var msg := ("expected the walk's (0, 0) at %d / 4134 with (1, 0) and (2, 0) empty and (3, 0) at %d / 1378; "
		+ "the flow's (2, 0) at %d / 2756 with (0, 0) at %d / 1378; the shut row unchanged and unmarked; "
		+ "got walk (0, 0) %d / %d, counts %d and %d, energies %d and %d, (3, 0) %d / %d; flow (2, 0) %d / %d, "
		+ "(0, 0) %d / %d, count %d; shut hash %s, changed %d, (1, 0) %d / %d") % [
			3 * ONE, ONE, 2 * ONE, ONE,
			H.gas_of(walk, 0, 0, H.AIR), walk.energy[0], walk.count[1], walk.count[2], walk.energy[1],
			walk.energy[2], H.gas_of(walk, 3, 0, H.AIR), walk.energy[3],
			H.gas_of(flow, 2, 0, H.AIR), flow.energy[2], H.gas_of(flow, 0, 0, H.AIR), flow.energy[0], flow.count[1],
			"unchanged" if shut.state_hash() == before else "changed", sleep_shut.changed[0],
			H.gas_of(shut, 1, 0, H.AIR), shut.energy[1]]
	return H.result("displacement_target_predicate", ok, msg)


static func _test_run_is_the_reference_run() -> Dictionary:
	## Form F1's first half against its reference: GasDisplacement.run (the
	## blob's membership and the exit distances in arrays a cell, a cell's
	## open neighbours by _neighbours_into, the cells of each distance from a
	## stable bucketing of the blob) held to ReferenceGasDisplacement.run, the
	## round's-start text. Each case of DisplacementWalks (its header lays
	## them) is run twice for keep_pore_gas false and twice for true, once
	## by each run, on worlds built alike with the same arguments, each run
	## with its own sleeper and an is_target that writes every cell it is
	## asked, with its answer, into its own list; the two runs of a case
	## leave the same worlds and the same marks
	## (PassSpeedHelpers.worlds_differ) and ask the same cells in the same
	## order with the same answers (DisplacementWalks.differs).
	## Witnesses, read off the reference's runs (DisplacementWalks.note: the
	## world before a run is the case's world, built again), as an exact list
	## (WITNESSES). "line distance 0" to "4": a blob cell of the line at each
	## exit distance (DisplacementWalks.distances: the law's breadth-first
	## walk written again by name, up, down, left, right) that held gas and
	## holds none behind the run with keep_pore_gas false (each gives all it
	## holds downhill, the farthest first, and the exit (8, 5) takes it).
	## "block several at a distance": a distance of the block held by two
	## cells or more (0: five cells; 1: three). "block remainder with the
	## first target": with keep_pore_gas false the corner (6, 4) gives its
	## air ONE + 21, odd, to its two exits: share (ONE + 21) / 2 = 524_298
	## each and the remainder 1 to the first, (6, 3) above, and its steam
	## 1 (share 0) whole to (6, 3) as well, so (6, 3) gains 524_300 and
	## (7, 4) 524_298, two more, and the corner holds no gas. "block
	## remainder with the giver": with keep_pore_gas true the corner's air
	## gives out = 996_167 (the header's chain), share 498_083 a side and the
	## remainder 1 stays: its air is (ONE + 21) - 996_167 + 1, the two exits
	## gain alike (the steam's out, (1 * 996_148) >> 20, is 0). "walled
	## unreached": a blob cell no path reaches whose gas, above 0, is where
	## it was. "wall up", "down", "left", "right": a blob cell of the walled
	## case with a wall neighbour on that side ((8, 9): up, down, left;
	## (9, 9): right). "twice taken twice": with keep_pore_gas true the twice
	## listed (4, 2), at distance 1, holds less gas behind the run than
	## behind the reference's run of the blob that lists it once (each take
	## gives what leaves of what it holds then). "edge ...": the edge case's
	## blob holds a cell in row 0, in row 1, in the last row, in the row above
	## it, in column 0, in column 1, in the last column and in the one before
	## it. "empty blob": the empty case asks nothing and leaves the world's
	## hash. "refused exit": the refuse case's is_target answered 0 and 1.
	## "full keeps all": with keep_pore_gas true (9, 3), its room R_MIN_Q,
	## holds the gas it held. "fickle no target": (9, 2) at distance 0 holds
	## the gas it held, its exit (9, 3) asked twice (accepted, then
	## refused). "oblong": the oblong world, width under height, asked
	## (4, 11), the cell below (4, 10). "oblong second row": the oblong case
	## asked (1, 0), above (1, 1). "block hot cell": with keep_pore_gas
	## true (5, 4), at twice its ambient energy (tau not ONE), holds less gas
	## behind the run. "block six slots": (4, 6), six portions with gas in
	## its last slot, holds less gas behind the run. "sky neighbour": the
	## refuse case asked its four sky cells, one on each side of the blob
	## (a sky cell is an open neighbour). "refused
	## move": the refused move case asked (8, 9), six portions, and (7, 9)
	## holds the gas it held. "quantum kept": with keep_pore_gas true the
	## quantum case's (7, 2) holds its air 1 and chunk 1 is not marked.
	## "meet slot order": with keep_pore_gas true the meet case's (8, 10),
	## distance 0 below its two givers at distance 1, holds three portions,
	## the air in its slot 1 and the steam in its slot 2. "detour refused
	## neighbour": the detour case's (5, 5) at distance 2 gave gas, and
	## (5, 4), asked and refused, holds the gas it held. "stale deep cell":
	## with keep_pore_gas false the stale case's (4, 10), at distance 2,
	## held gas and holds none.
	## Two cases are outside the design (DisplacementWalks' header):
	## "fickle", a predicate whose answer for a cell changes within a run,
	## and "twice", a blob that lists a cell twice.
	## Asserts: no difference in any case, and WITNESSES seen, each once at
	## the least, as an exact list.
	## Break: GasDisplacement.run taking the cells of one distance in reverse
	## blob order: eleven differences, the cells asked in another order in
	## block, edge, refuse, oblong and stale for keep_pore_gas false and
	## true, and meet's world for keep_pore_gas true (by state_hash: (8, 10)
	## holds the steam in its slot 1).
	var differ := PackedStringArray()
	var where := PackedStringArray()
	var seen := {}
	for case_name in D.CASES:
		for keep: bool in [false, true]:
			var a := D.run_case(case_name, keep, false)
			var b := D.run_case(case_name, keep, true)
			var what := D.differs(a, b)
			if what != "":
				differ.append("%s keep %s: %s" % [case_name, str(keep), what])
				where.append("%s keep %s (%s)" % [case_name, str(keep), what.get_slice(" ", 0)])
			D.note(case_name, keep, b, seen)
	var got: Array[int] = []
	var missing := PackedStringArray()
	for name in WITNESSES:
		got.append(1 if seen.has(name) else 0)
		if not seen.has(name):
			missing.append(name)
	var ones: Array[int] = []
	ones.resize(WITNESSES.size())
	ones.fill(1)
	var ok := differ.is_empty() and got == ones
	var msg := "expected no difference in any case and every witness seen (%d); got %d difference(s) [%s]: %s; witnesses %s, missing %s" % [
		WITNESSES.size(), differ.size(), ", ".join(where), "; ".join(differ.slice(0, 4)), str(got), str(missing)]
	return H.result("displacement_run_is_the_reference_run", ok, msg)
