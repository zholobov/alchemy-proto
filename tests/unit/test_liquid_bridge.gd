class_name TestLiquidBridge
extends RefCounted
## Unit tests for the liquid bridge's build step and the bridge ledger
## (liquids design 2026-11-02, sections 3 step 2, 7.2 and 7.4; builder check
## questions 1 and 3; plan Task 12): the share that leaves and the merge
## that enters, the mirror of the slots, the displacement of the atmosphere
## a closing cell holds, the trap of gas with no way out, the refused add
## that drops nothing, the escaped gas credited with the flows booked once,
## and the marks. Every expected quantum is derived by hand in its test's
## comment from the chains of CellWorld and GasDisplacement (exact T1) and
## every assertion is an integer equality. The fixtures: an 8x8 (or 16x8)
## world with an iron ring and air ONE at ambient in every open cell, and a
## LiquidTwinSolver over the same grid whose particles are placed by hand,
## at rest, so a readback is the merge of exactly those particles; the T2
## identity (LiquidTestHelpers.books_hold) then counts what the twin holds
## beyond the world's liquid-owned portions as the previous tick's
## requests, handed and not yet back (design 7.4's conservation).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const TEMP := FixedMath.TEMP_ONE
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const LIQUID := CellWorld.OWNER_LIQUID
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
const KIND_GAS := LiquidConstants.KIND_GAS
const NO_SKY: PackedInt32Array = []
## ambient_energy_of(ONE, air): a cell of air alone at ambient.
const E_AIR := 1378
## ambient_energy_of(ONE, water): a full cell of water at ambient.
const E_WATER := 4_800_512


static func run_tests() -> Array:
	return [
		_test_build_mirror(),
		_test_build_share_leaves(),
		_test_build_displaces_to_open_neighbour(),
		_test_build_no_way_out_traps(),
		_test_build_overflow_logged_nothing_dropped(),
		_test_build_escaped_credited(),
		_test_build_marks_changed_cells(),
	]


static func _world(width: int = 8, height: int = 8) -> CellWorld:
	## A width by height world with an iron wall on its outer ring and air
	## ONE at ambient (energy 1378) in every open cell.
	var w := CellWorld.new(width, height)
	var p := L.props()
	for cell in range(w.cell_count):
		var x := w.cell_x(cell)
		var y := w.cell_y(cell)
		if x == 0 or y == 0 or x == width - 1 or y == height - 1:
			w.mask[cell] = CellWorld.MASK_WALL
			w.wall_substance[cell] = H.IRON
	H.fill_air(w, p)
	return w


static func _wall(w: CellWorld, p: CellProps, cell: int) -> void:
	## Turns an open cell into an iron wall: its portions gone, its energy
	## the wall's ambient figure.
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	w.mask[cell] = CellWorld.MASK_WALL
	w.wall_substance[cell] = H.IRON
	w.set_ambient(cell, p)


static func _pool_cell(w: CellWorld, p: CellProps, cell: int) -> void:
	## Replaces the cell's air by water ONE as OWNER_LIQUID at ambient (a
	## cell of the pool: no atmosphere, energy ambient_energy_of(ONE,
	## water) = 4_800_512).
	for s in range(w.count[cell]):
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)
	w.add_portion(cell, H.WATER, ONE, LIQUID)
	w.set_ambient(cell, p)


static func _solver(w: CellWorld, p: CellProps) -> LiquidTwinSolver:
	## A twin solver over the world's grid and substances with the world's
	## walls as its obstacle mask (MASK_WALL is 1 and MASK_OPEN 0, no sky
	## cell here), run seed 42, no particle.
	var solver := LiquidTwinSolver.new()
	solver.setup(w.width, w.height, p, 42)
	solver.set_obstacles(w.mask)
	return solver


static func _particle(solver: LiquidTwinSolver, w: CellWorld, cell: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## One particle at rest at the centre of the cell.
	return L.add(solver.state, w.cell_x(cell) * POS_ONE + HALF, w.cell_y(cell) * POS_ONE + HALF, 0, 0, sub, kind, amount, energy)


static func _escape(solver: LiquidTwinSolver, cell: int, sub: int, amount: int, energy: int) -> void:
	## Sets the twin's escaped sums for (cell, sub) by hand, as the surface
	## stage leaves them (the energy in its low word).
	var at := cell * solver.state.sub_cap + sub
	solver.state.escaped_amount[at] = amount
	solver.state.escaped_energy_lo[at] = energy


static func _liquid_portions(w: CellWorld, cell: int) -> Array[int]:
	## The cell's room-taking OWNER_LIQUID portions as [substance, amount,
	## ...] in slot order.
	var a: Array[int] = []
	var base := cell * CellWorld.SLOTS
	for s in range(w.count[cell]):
		var i := base + s
		if w.owner[i] == LIQUID and w.solvent[i] == -1:
			a.append_array([w.substance[i], w.amount[i]])
	return a


static func _merge_slots(r: BridgeReadback, cell: int) -> Array[int]:
	## The cell's non-empty merge slots as [substance, amount, ...] in slot
	## order.
	var a: Array[int] = []
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := cell * LiquidConstants.MERGE_SLOTS + k
		if r.slot_substance[at] != 0:
			a.append_array([r.slot_substance[at], r.slot_amount[at]])
	return a


static func _slots_text(w: CellWorld, cell: int) -> String:
	## "sub:amount/owner ..." for the cell's slots, with its energy.
	var parts := PackedStringArray()
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		parts.append("%d:%d/%d" % [w.substance[i], w.amount[i], w.owner[i]])
	return "[" + " ".join(parts) + "] e %d" % w.energy[cell]


static func _start(w: CellWorld, p: CellProps, on_solver: Dictionary) -> Dictionary:
	## The identity's start per substance: the world's totals plus what the
	## twin holds beyond the world's liquid-owned portions (the previous
	## tick's requests, handed and not yet back), by substance id.
	var start := {}
	for sub in range(1, p.size()):
		start[sub] = H.total_amount(w, sub) + int(on_solver.get(sub, 0))
	return start


static func _test_build_mirror() -> Dictionary:
	## Design 7.4 steps 1 and 3 and the mirror: after the build the cell
	## world's OWNER_LIQUID portions equal the readback's slots cell for
	## cell, and each cell's energy changed by E_merge - E_share exactly,
	## the share being liquid_energy_share on the cell before its portions
	## were dropped. The 8x8 ring world (air ONE at 1378 in its 36 open
	## cells) with water painted as OWNER_LIQUID in three cells, each cell
	## then at ambient for what it holds, and the twin holding the same
	## amounts at energies of its own:
	##   A = (2, 2) = 18: water ONE / 2; coarse mass 301 + 524_288 = 524_589,
	##     energy e_ambient = (524_589 * 19_202_048) >> 22 = 2_401_634; fine
	##     masses water 2^29 = 536_870_912 and air 309_165, share =
	##     mul_div(2_401_634, 536_870_912, 537_180_077) = 2_400_251 (the air
	##     keeps 1383); the particle at 3_000_000: after 2_401_634 -
	##     2_400_251 + 3_000_000 = 3_001_383.
	##   B = (4, 3) = 28: water ONE / 4; mass 301 + 262_144 = 262_445, energy
	##     (262_445 * 19_202_048) >> 22 = 1_201_506; fine 2^28 = 268_435_456
	##     of 268_744_621, share 1_200_123 (1383 kept); the particle at
	##     1_000_000: after 1_001_383.
	##   C = (5, 5) = 45: water ONE / 8 and mercury ONE / 8, two slots in id
	##     order (4 then 8); mercury's mass_of (131_072 * 14_155_776) >> 20 =
	##     1_769_472, thermal_mass_of (1_769_472 * 34_603) >> 20 = 58_392,
	##     so the mass is 301 + 131_072 + 58_392 = 189_765 and the energy
	##     (189_765 * 19_202_048) >> 22 = 868_767; fine masses water 2^27 =
	##     134_217_728, mercury (131_072 * 14_155_776 * 34_603) >> 30 =
	##     59_793_984, air 309_165: share = mul_div(868_767, 194_011_712,
	##     194_320_877) = 867_384 (1383 kept); the particles at 500_000 and
	##     600_000: after 868_767 - 867_384 + 1_100_000 = 1_101_383.
	## Every cell's liquid portions read the merge's slots (the 61 other
	## cells none), the three cells keep their air ONE and the air total
	## stays 36 * ONE, the world's energy is up by the merge's energies less
	## the shares, 5_100_000 - 4_467_758 = 632_242, no message, nothing
	## handed, the one chunk marked. Break: form the share after the drop
	## (nothing leaves: A reads 5_401_634), add the slots under another
	## owner (no liquid portion), or skip a cell's second slot (C's
	## mercury).
	var w := _world()
	var p := L.props()
	var a := w.idx(2, 2)
	var b := w.idx(4, 3)
	var c := w.idx(5, 5)
	w.add_portion(a, H.WATER, ONE / 2, LIQUID)
	w.add_portion(b, H.WATER, ONE / 4, LIQUID)
	w.add_portion(c, H.WATER, ONE / 8, LIQUID)
	w.add_portion(c, H.MERCURY, ONE / 8, LIQUID)
	var painted: Array[int] = [a, b, c]
	for cell in painted:
		w.set_ambient(cell, p)
	var e_before := H.total_energy(w)
	var energies_before: Array[int] = [w.energy[a], w.energy[b], w.energy[c]]
	var shares: Array[int] = [w.liquid_energy_share(a, p), w.liquid_energy_share(b, p), w.liquid_energy_share(c, p)]
	var solver := _solver(w, p)
	_particle(solver, w, a, H.WATER, KIND_LIQUID, ONE / 2, 3_000_000)
	_particle(solver, w, b, H.WATER, KIND_LIQUID, ONE / 4, 1_000_000)
	_particle(solver, w, c, H.WATER, KIND_LIQUID, ONE / 8, 500_000)
	_particle(solver, w, c, H.MERCURY, KIND_LIQUID, ONE / 8, 600_000)
	var bridge := LiquidBridge.new(w, p)
	var sleep := H.awake(w)
	var messages := PackedStringArray()
	bridge.build(solver, sleep, messages)
	var mirror := true
	var first_off := -1
	for cell in range(w.cell_count):
		if _liquid_portions(w, cell) != _merge_slots(bridge.readback, cell):
			mirror = false
			if first_off < 0:
				first_off = cell
	var energies: Array[int] = [w.energy[a], w.energy[b], w.energy[c]]
	var ok := (mirror and energies_before == [2_401_634, 1_201_506, 868_767] and shares == [2_400_251, 1_200_123, 867_384]
		and energies == [3_001_383, 1_001_383, 1_101_383]
		and H.gas_of(w, 2, 2, H.AIR) == ONE and H.gas_of(w, 4, 3, H.AIR) == ONE and H.gas_of(w, 5, 5, H.AIR) == ONE
		and H.total_amount(w, H.AIR) == 36 * ONE and H.total_energy(w) == e_before + 632_242
		and messages.is_empty() and bridge.ledger.handed.is_empty() and bridge.ledger.handed_energy == 0
		and sleep.changed == PackedInt32Array([1]))
	var msg := ("expected the portions to mirror the slots in every cell, the energies before [2401634, 1201506, 868767], "
		+ "the shares [2400251, 1200123, 867384], after [3001383, 1001383, 1101383], air ONE in the three cells and "
		+ "36 * ONE in all, the energy up 632242, no message, nothing handed, changed [1]; got mirror %s (first off at "
		+ "cell %d: %s vs %s), before %s, shares %s, after %s, air %d %d %d, total %d, energy up %d, messages %s, handed "
		+ "%s / %d, changed %s") % [
			str(mirror), first_off, str(_liquid_portions(w, first_off) if first_off >= 0 else []),
			str(_merge_slots(bridge.readback, first_off) if first_off >= 0 else []), str(energies_before), str(shares),
			str(energies), H.gas_of(w, 2, 2, H.AIR), H.gas_of(w, 4, 3, H.AIR), H.gas_of(w, 5, 5, H.AIR),
			H.total_amount(w, H.AIR), H.total_energy(w) - e_before, str(messages), str(bridge.ledger.handed),
			bridge.ledger.handed_energy, str(sleep.changed)]
	return H.result("bridge_build_mirror", ok, msg)


static func _test_build_share_leaves() -> Dictionary:
	## Design 7.4 step 1 (builder check question 1): the liquid's share
	## leaves by the function that formed the apply's set_energy,
	## liquid_energy_share on the cell before its portions are dropped, and
	## the merge's energy enters, so the cell reads before - share +
	## merge_energy whatever the twin holds. Cell (2, 2) = 18 of the 8x8
	## ring world: air ONE and water ONE / 2 at 300 K: coarse mass 524_589,
	## energy_at = (524_589 * 300 * 65_536) >> 22 = (524_589 * 19_660_800)
	## >> 22 = 2_459_010 (remainder 3_932_160); fine masses 536_870_912 of
	## 537_180_077, share = mul_div(2_459_010, 536_870_912, 537_180_077) =
	## 2_457_594 (remainder 407_162_382; the air keeps 1416). The twin holds
	## that water, ONE / 2, at 1_000_000: after the build the cell reads
	## 2_459_010 - 2_457_594 + 1_000_000 = 1_001_416 with the air ONE and the
	## water ONE / 2 as before, the chunk marked (the energy changed), the
	## world's energy down by 2_457_594 - 1_000_000 = 1_457_594. Break: share
	## by the coarse masses (floor(2_459_010 * 524_288 / 524_589) =
	## 2_457_599, after 1_001_411), form the share after the drop (nothing
	## leaves: 3_459_010), or enter the merge's energy without the share
	## leaving.
	var w := _world()
	var p := L.props()
	var cell := w.idx(2, 2)
	w.add_portion(cell, H.WATER, ONE / 2, LIQUID)
	w.energy[cell] = w.energy_at(w.thermal_mass(cell, p), 300 * TEMP)
	var before := w.energy[cell]
	var share := w.liquid_energy_share(cell, p)
	var e_before := H.total_energy(w)
	var solver := _solver(w, p)
	_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE / 2, 1_000_000)
	var bridge := LiquidBridge.new(w, p)
	var sleep := H.awake(w)
	bridge.build(solver, sleep, PackedStringArray())
	var ok := (before == 2_459_010 and share == 2_457_594 and w.energy[cell] == 1_001_416
		and w.energy[cell] == before - share + 1_000_000
		and H.gas_of(w, 2, 2, H.AIR) == ONE and _liquid_portions(w, cell) == [H.WATER, ONE / 2]
		and H.total_energy(w) == e_before - 1_457_594 and sleep.changed == PackedInt32Array([1]))
	var msg := ("expected energy 2459010 before, share 2457594, 1001416 after, air ONE and water ONE / 2 kept, the "
		+ "world's energy down 1457594, changed [1]; got %d, %d, %d (%s), energy down %d, changed %s") % [
			before, share, w.energy[cell], _slots_text(w, cell), e_before - H.total_energy(w), str(sleep.changed)]
	return H.result("bridge_build_share_leaves", ok, msg)


static func _test_build_displaces_to_open_neighbour() -> Dictionary:
	## Design 7.4 step 2 (builder check question 3, the user's call): a cell
	## holding atmosphere gas that the merge's room-taking slots would close
	## joins the displacement blob and its gas moves to an open neighbour
	## before the slots are added, all of it (keep 0: liquid has no pores).
	## The 8x8 ring world with (2, 1) walled too, so cell (1, 1) = 9 (air
	## ONE at 1378) has one open neighbour, (1, 2) = 17 (air ONE at 1378);
	## the twin holds water ONE at 4_800_512 (ambient_energy_of(ONE, water))
	## in cell 9. The blob: cell 9's gas is ONE > 0, its room after step 1
	## less the merge's ONE is 0, and the merge's liquid ONE reaches
	## LIQ_MIN_Q; cell 17's merge is empty, so it is open and the one exit.
	## leaves = ONE and share = ((ONE * ONE) >> 20) / 1 = ONE: the whole
	## portion moves with its whole energy (s_moved is the cell's whole fine
	## mass): cell 17 holds air 2 * ONE at 2756; cell 9, left empty at 0,
	## takes water ONE at 4_800_512: one portion, OWNER_LIQUID, no gas, room
	## 0. The identity holds with the twin's water as the previous tick's
	## request, before and after a gas pass (no sky, every chunk active),
	## which finds cell 9 closed without gas and raises no request. Break:
	## skip the displacement (cell 9 keeps air ONE beside the water at room
	## 0 and the gas pass raises a request of ONE), keep the pore share
	## (52_428 of air stays), or refuse every exit (the same).
	var w := _world()
	var p := L.props()
	_wall(w, p, w.idx(2, 1))
	var cell := w.idx(1, 1)
	var below := w.idx(1, 2)
	var start := _start(w, p, {H.WATER: ONE})
	var start_e := H.total_energy(w) + E_WATER
	var solver := _solver(w, p)
	_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var bridge := LiquidBridge.new(w, p)
	var sleep := H.awake(w)
	bridge.build(solver, sleep, PackedStringArray())
	var books := L.books_hold(w, p, bridge, null, start, start_e)
	var after_build: Array[int] = [H.gas_of(w, 1, 2, H.AIR), w.energy[below], w.count[cell], w.gas_quantity(cell), w.room(cell),
		w.energy[cell]]
	var portions := _liquid_portions(w, cell)
	GasPass.new().run(w, p, NO_SKY, sleep)
	var books_after := L.books_hold(w, p, bridge, null, start, start_e)
	var ok := (after_build == [2 * ONE, 2756, 1, 0, 0, E_WATER] and portions == [H.WATER, ONE]
		and books == "ok" and w.spawn_requests.is_empty() and books_after == "ok")
	var msg := ("expected [the neighbour's air, its energy, cell 9's count, gas, room, energy] = [%d, 2756, 1, 0, 0, %d] "
		+ "with the water ONE as its portion, the books ok, no spawn request after the gas pass and the books still ok; "
		+ "got %s, portions %s, books %s, %d request(s), books after %s") % [
			2 * ONE, E_WATER, str(after_build), str(portions), books, w.spawn_requests.size(), books_after]
	return H.result("bridge_build_displaces_to_open_neighbour", ok, msg)


static func _test_build_no_way_out_traps() -> Dictionary:
	## Design 7.4 step 2: gas with no way out stays and the gas pass's
	## closed rule traps it at the next tick as a bubble request; a cell the
	## merge closes is no exit ("a cell under liquid takes none"), judged on
	## the merged content, since after step 1 no cell holds liquid and the
	## closed rule on the cell as it then stands would make every cell an
	## exit. The world of the open-neighbour test with cell 17 a pool cell
	## (water ONE as OWNER_LIQUID, no air, at 4_800_512) and the twin holding
	## water ONE at 4_800_512 in cells 9 and 17 (cell 17's particle mirrors
	## its portion, cell 9's stands as the previous tick's request). Step 1
	## drops both; the blob is cell 9 alone (cell 17 holds no gas); cell 17's
	## merge closes it (room ONE less ONE, liquid ONE), so cell 9 has no exit
	## and its air stays: after the build it holds air ONE (gas) and water
	## ONE (liquid) at 1378 + 4_800_512 = 4_801_890 with room 0, cell 17 its
	## water ONE at 4_800_512. The gas pass next (no sky, every chunk
	## active): cell 9 is closed and traps its air as the one request {cell
	## 9, air, KIND_GAS, ONE, e} with e = energy_share(9, 309_165) =
	## mul_div(4_801_890, 309_165, 2^30 + 309_165) = mul_div(4_801_890,
	## 309_165, 1_074_050_989) = 1382, the cell keeping the water at
	## 4_800_508; the identity holds with the request booked as handed, as
	## the apply will book it. Break: judge the exit on the cell as it
	## stands after the drop (cell 17 reads open, takes the air, and the
	## request comes from cell 17 with its energy share of a cell holding
	## two of water), or let a cell in the blob count as its own exit.
	var w := _world()
	var p := L.props()
	_wall(w, p, w.idx(2, 1))
	var cell := w.idx(1, 1)
	var below := w.idx(1, 2)
	_pool_cell(w, p, below)
	var start := _start(w, p, {H.WATER: ONE})
	var start_e := H.total_energy(w) + E_WATER
	var solver := _solver(w, p)
	_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE, E_WATER)
	_particle(solver, w, below, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var bridge := LiquidBridge.new(w, p)
	var sleep := H.awake(w)
	bridge.build(solver, sleep, PackedStringArray())
	var after_build: Array[int] = [H.gas_of(w, 1, 1, H.AIR), w.energy[cell], w.room(cell), w.count[cell],
		w.count[below], w.energy[below]]
	var portions: Array[int] = []
	portions.append_array(_liquid_portions(w, cell))
	portions.append_array(_liquid_portions(w, below))
	var books := L.books_hold(w, p, bridge, null, start, start_e)
	GasPass.new().run(w, p, NO_SKY, sleep)
	var request: Array[int] = []
	if w.spawn_requests.size() == 1:
		var r: Dictionary = w.spawn_requests[0]
		request = [int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])]
	bridge.ledger.book_handed(w.spawn_requests)
	var books_after := L.books_hold(w, p, bridge, null, start, start_e)
	var ok := (after_build == [ONE, 4_801_890, 0, 2, 1, E_WATER] and portions == [H.WATER, ONE, H.WATER, ONE]
		and books == "ok" and request == [cell, H.AIR, KIND_GAS, ONE, 1382] and w.energy[cell] == 4_800_508
		and w.count[cell] == 1 and books_after == "ok")
	var msg := ("expected [cell 9's air, energy, room, count, cell 17's count, energy] = [%d, 4801890, 0, 2, 1, %d] with "
		+ "water ONE in both, the books ok, then one request [9, %d, %d, %d, 1382] leaving cell 9 at 4800508 with one "
		+ "portion and the books ok; got %s, portions %s, books %s, request %s (%d in all), energy %d, count %d, "
		+ "books after %s") % [
			ONE, E_WATER, H.AIR, KIND_GAS, ONE, str(after_build), str(portions), books, str(request),
			w.spawn_requests.size(), w.energy[cell], w.count[cell], books_after]
	return H.result("bridge_build_no_way_out_traps", ok, msg)


static func _test_build_overflow_logged_nothing_dropped() -> Dictionary:
	## Review Focus 4 and design 7.4 step 3: a cell with no free slot for a
	## portion is logged and nothing is dropped. Cell (2, 2) = 18 of the 8x8
	## ring world holds six portions: air ONE as gas, sand, ash, gravel and
	## iron ONE / 8 each as powder and iron ONE / 8 as a body's
	## (OWNER_BODY_BASE), room 3 * ONE / 8, at ambient (1_664_377). The twin
	## holds water ONE / 4 at 1_000_000 in cell 18 and its escaped sums
	## carry steam ONE / 8 at 5000 for cell 18 (set by hand as the surface
	## stage leaves them). The build: the slot's add is refused (count 6,
	## add_with_energy -1) and so is the escaped entry's, in that order:
	## the messages "tick build: cell 18 has no slot for Water" and "... for
	## Steam", the world's overflow_count 2; the cell is unchanged and
	## unmarked; handed holds water 262_144 and steam 131_072 with 1_005_000
	## of energy, so the identity holds with the twin's water and the
	## escaped steam as the previous tick's requests. The refused steam is
	## carried (the twin cleared its escaped sums at the readback: nothing
	## presents it again); the refused water is not (the twin keeps its
	## particle and the next merge presents it again). Two slots freed (the
	## gravel and the powder iron zeroed, the cell compacted, its energy
	## kept) and a second build: the carried steam enters as gas and the
	## merge's water once, as OWNER_LIQUID, 262_144 and not 524_288; the cell
	## holds six portions again at 1_664_377 + 1_005_000 = 2_669_377, handed
	## is empty, nothing is carried, no message, and the identity holds from
	## the totals after the freeing with the handed figures as the start.
	## Break: drop a refused portion (handed empty, the identity off by
	## 262_144), carry the refused slot too (water 524_288 after the retry),
	## or forget the carried steam (none after the retry, the identity off by
	## 131_072).
	var w := _world()
	var p := L.props()
	var cell := w.idx(2, 2)
	var powders: Array[int] = [H.SAND, H.ASH, H.GRAVEL, H.IRON]
	for sub in powders:
		w.add_portion(cell, sub, ONE / 8, POWDER)
	w.add_portion(cell, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE)
	w.set_ambient(cell, p)
	var hash_before := w.state_hash()
	var start := _start(w, p, {H.WATER: ONE / 4, H.STEAM: ONE / 8})
	var start_e := H.total_energy(w) + 1_005_000
	var solver := _solver(w, p)
	_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE / 4, 1_000_000)
	_escape(solver, cell, H.STEAM, ONE / 8, 5000)
	var bridge := LiquidBridge.new(w, p)
	var sleep := H.awake(w)
	var messages := PackedStringArray()
	bridge.build(solver, sleep, messages)
	var first: Array[int] = [w.count[cell], w.energy[cell], w.overflow_count, int(bridge.ledger.handed.get(H.WATER, 0)),
		int(bridge.ledger.handed.get(H.STEAM, 0)), bridge.ledger.handed_energy, bridge.carried_over.size()]
	var unchanged := w.state_hash() == hash_before and sleep.changed == PackedInt32Array([0])
	var books := L.books_hold(w, p, bridge, null, start, start_e)
	var gravel := w.find_portion(cell, H.GRAVEL, POWDER)
	var iron := w.find_portion(cell, H.IRON, POWDER)
	w.amount[cell * CellWorld.SLOTS + gravel] = 0
	w.amount[cell * CellWorld.SLOTS + iron] = 0
	w.compact(cell)
	var start_2 := _start(w, p, bridge.ledger.handed)
	var start_e_2 := H.total_energy(w) + bridge.ledger.handed_energy
	var messages_2 := PackedStringArray()
	bridge.build(solver, sleep, messages_2)
	var second: Array[int] = [w.count[cell], w.energy[cell], H.gas_of(w, 2, 2, H.STEAM), H.total_amount(w, H.WATER),
		bridge.ledger.handed.size(), bridge.ledger.handed_energy, bridge.carried_over.size(), messages_2.size()]
	var books_2 := L.books_hold(w, p, bridge, null, start_2, start_e_2)
	var ok := (first == [6, 1_664_377, 2, ONE / 4, ONE / 8, 1_005_000, 1] and unchanged
		and messages == PackedStringArray(["tick build: cell 18 has no slot for Water", "tick build: cell 18 has no slot for Steam"])
		and books == "ok" and second == [6, 2_669_377, ONE / 8, ONE / 4, 0, 0, 0, 0]
		and _liquid_portions(w, cell) == [H.WATER, ONE / 4] and books_2 == "ok")
	var msg := ("expected after the first build [count, energy, overflows, handed water, handed steam, handed energy, "
		+ "carried] = [6, 1664377, 2, %d, %d, 1005000, 1], the cell unchanged and unmarked, the two messages and the books "
		+ "ok; after the retry [count, energy, steam, water total, handed keys, handed energy, carried, messages] = "
		+ "[6, 2669377, %d, %d, 0, 0, 0, 0] with water %d as the liquid portion and the books ok; got %s, unchanged %s, "
		+ "messages %s, books %s; %s, portions %s (%s), books %s") % [
			ONE / 4, ONE / 8, ONE / 8, ONE / 4, ONE / 4, str(first), str(unchanged), str(messages), books, str(second),
			str(_liquid_portions(w, cell)), _slots_text(w, cell), books_2]
	return H.result("bridge_build_overflow_logged_nothing_dropped", ok, msg)


static func _test_build_escaped_credited() -> Dictionary:
	## Design 7.4 step 3 and 7.2: the readback's escaped list is credited to
	## the atmosphere as OWNER_GAS portions with their energies, and the
	## tick's flows are booked once (ruling R31): the spigot sums into
	## spigot_in by the build, the paint by the ledger's book_paint (its
	## caller is the tick's liquid paint, plan Task 15). The 8x8 ring world;
	## the twin's escaped sums carry steam ONE / 8 at 5000 in cell (3, 3) =
	## 27 and air ONE / 16 at 100 in cell (4, 3) = 28 (set by hand), its
	## spigot sums 777 of water at 888 with a water particle of 777 at 888 in
	## cell (2, 4) = 34 standing for the stream, and a water particle of
	## 1000 at 2000 in cell (5, 4) = 37 booked as paint. After the build:
	## cell 27 holds air ONE and steam ONE / 8 as gas at 1378 + 5000 = 6378
	## (gas 9 * ONE / 8, room ONE: a credited bubble takes no room), cell 28
	## air 17 * ONE / 16 at 1478 (the air merged into its portion), cells 34
	## and 37 their water as OWNER_LIQUID at 888 and 2000 beside their air;
	## spigot_in reads {water: 777} with 888 of energy, and with paint_in
	## {water: 1000} at 2000 the identity holds from the world before the
	## build, the escaped gas standing as the previous tick's requests. A
	## second build (the readback rebuilt with the flows the twin cleared at
	## the first) credits and books nothing more: the two gas cells and
	## spigot_in read the same, the steam total stays ONE / 8. Break: credit
	## an escaped entry as OWNER_LIQUID (a bubble: cell 27's room 7 * ONE /
	## 8), drop its energy (6378 reads 1378), book the spigot from the
	## second readback again (1554), or skip the paint term of the identity.
	var w := _world()
	var p := L.props()
	var steam_cell := w.idx(3, 3)
	var air_cell := w.idx(4, 3)
	var stream_cell := w.idx(2, 4)
	var paint_cell := w.idx(5, 4)
	var start := _start(w, p, {H.STEAM: ONE / 8, H.AIR: ONE / 16})
	var start_e := H.total_energy(w) + 5100
	var solver := _solver(w, p)
	_escape(solver, steam_cell, H.STEAM, ONE / 8, 5000)
	_escape(solver, air_cell, H.AIR, ONE / 16, 100)
	solver.state.spigot["substance"] = H.WATER
	solver.state.spigot_amount = 777
	solver.state.spigot_energy = 888
	_particle(solver, w, stream_cell, H.WATER, KIND_LIQUID, 777, 888)
	_particle(solver, w, paint_cell, H.WATER, KIND_LIQUID, 1000, 2000)
	var bridge := LiquidBridge.new(w, p)
	bridge.ledger.book_paint(H.WATER, 1000, 2000)
	var sleep := H.awake(w)
	bridge.build(solver, sleep, PackedStringArray())
	var first: Array[int] = [H.gas_of(w, 3, 3, H.STEAM), H.gas_of(w, 3, 3, H.AIR), w.energy[steam_cell], w.gas_quantity(steam_cell),
		w.room(steam_cell), H.gas_of(w, 4, 3, H.AIR), w.energy[air_cell], w.count[air_cell],
		w.energy[stream_cell], w.energy[paint_cell], int(bridge.ledger.spigot_in.get(H.WATER, 0)), bridge.ledger.spigot_energy_in,
		int(bridge.ledger.paint_in.get(H.WATER, 0)), bridge.ledger.paint_energy_in]
	var portions: Array[int] = []
	portions.append_array(_liquid_portions(w, stream_cell))
	portions.append_array(_liquid_portions(w, paint_cell))
	var books := L.books_hold(w, p, bridge, null, start, start_e)
	bridge.build(solver, sleep, PackedStringArray())
	var second: Array[int] = [H.gas_of(w, 3, 3, H.STEAM), w.energy[steam_cell], H.gas_of(w, 4, 3, H.AIR), w.energy[air_cell],
		int(bridge.ledger.spigot_in.get(H.WATER, 0)), bridge.ledger.spigot_energy_in, H.total_amount(w, H.STEAM)]
	var ok := (first == [ONE / 8, ONE, 6378, 9 * ONE / 8, ONE, 17 * ONE / 16, 1478, 1, 888 + E_AIR, 2000 + E_AIR, 777, 888, 1000, 2000]
		and portions == [H.WATER, 777, H.WATER, 1000] and books == "ok"
		and second == [ONE / 8, 6378, 17 * ONE / 16, 1478, 777, 888, ONE / 8])
	var msg := ("expected after the build [cell 27's steam, air, energy, gas, room; cell 28's air, energy, count; the "
		+ "energies of cells 34 and 37; spigot_in water and energy; paint_in water and energy] = [%d, %d, 6378, %d, %d, %d, "
		+ "1478, 1, %d, %d, 777, 888, 1000, 2000] with the water portions [4, 777, 4, 1000] and the books ok, and after "
		+ "a second build [steam, energy, air, energy, spigot_in, spigot energy, steam total] = [%d, 6378, %d, 1478, 777, "
		+ "888, %d]; got %s, portions %s, books %s, %s") % [
			ONE / 8, ONE, 9 * ONE / 8, ONE, 17 * ONE / 16, 888 + E_AIR, 2000 + E_AIR, ONE / 8, 17 * ONE / 16, ONE / 8,
			str(first), str(portions), books, str(second)]
	return H.result("bridge_build_escaped_credited", ok, msg)


static func _test_build_marks_changed_cells() -> Dictionary:
	## The build marks every cell whose portions or energy changed and no
	## other, so a resting pool whose merge returns what its cells gave
	## wakes nothing (design 6.4 on the cell world's side). A 16x8 ring
	## world, two chunks (x 0 to 7 and 8 to 15). First world: cell (2, 2) =
	## 34 holds water ONE / 2 painted before its air (slots water then air)
	## at ambient, 2_401_634, and the twin the same water at 2_400_251, the
	## share itself: after the build the cell holds the same portions (air
	## then water now: the order of the slots is not a change) at the same
	## energy, and chunk 0 is not marked; cell (10, 2) = 42 holds the same
	## and the twin water ONE / 4 at 2_400_251: the portion differs, chunk 1
	## is marked: changed [0, 1]. Second world: cell 34 as before with the
	## twin's water at 2_400_252, one quantum more: the energy changes to
	## 2_401_635, chunk 0 is marked, chunk 1 holds nothing of the twin's and
	## stays: changed [1, 0]. Break: mark every cell the merge touches (the
	## first world reads [1, 1]), compare the slots in order (its cell 34
	## marked too), or compare the amounts alone (the second world reads
	## [0, 0]).
	var p := L.props()
	var w := _world(16, 8)
	var same := w.idx(2, 2)
	var other := w.idx(10, 2)
	var air_slot := w.find_portion(same, H.AIR, GAS)
	w.amount[same * CellWorld.SLOTS + air_slot] = 0
	w.compact(same)
	w.add_portion(same, H.WATER, ONE / 2, LIQUID)
	w.add_portion(same, H.AIR, ONE, GAS)
	w.set_ambient(same, p)
	w.add_portion(other, H.WATER, ONE / 2, LIQUID)
	w.set_ambient(other, p)
	var order_before: Array[int] = [w.substance[same * CellWorld.SLOTS], w.substance[same * CellWorld.SLOTS + 1]]
	var solver := _solver(w, p)
	_particle(solver, w, same, H.WATER, KIND_LIQUID, ONE / 2, 2_400_251)
	_particle(solver, w, other, H.WATER, KIND_LIQUID, ONE / 4, 2_400_251)
	var sleep := H.awake(w)
	LiquidBridge.new(w, p).build(solver, sleep, PackedStringArray())
	var order_after: Array[int] = [w.substance[same * CellWorld.SLOTS], w.substance[same * CellWorld.SLOTS + 1]]
	var first: Array[int] = [w.energy[same], w.count[same], w.energy[other]]
	var first_changed := sleep.changed.duplicate()
	var v := _world(16, 8)
	v.add_portion(same, H.WATER, ONE / 2, LIQUID)
	v.set_ambient(same, p)
	var solver_v := _solver(v, p)
	_particle(solver_v, v, same, H.WATER, KIND_LIQUID, ONE / 2, 2_400_252)
	var sleep_v := H.awake(v)
	LiquidBridge.new(v, p).build(solver_v, sleep_v, PackedStringArray())
	var ok := (order_before == [H.WATER, H.AIR] and order_after == [H.AIR, H.WATER] and first == [2_401_634, 2, 2_401_634]
		and _liquid_portions(w, same) == [H.WATER, ONE / 2] and _liquid_portions(w, other) == [H.WATER, ONE / 4]
		and first_changed == PackedInt32Array([0, 1])
		and v.energy[same] == 2_401_635 and sleep_v.changed == PackedInt32Array([1, 0]))
	var msg := ("expected the first world's cell 34 slots [4, 1] before and [1, 4] after, [its energy, count, cell 42's "
		+ "energy] = [2401634, 2, 2401634] with water ONE / 2 and ONE / 4, changed [0, 1]; the second world's cell 34 at "
		+ "2401635, changed [1, 0]; got %s, %s, %s, %s and %s, changed %s; %d, changed %s") % [
			str(order_before), str(order_after), str(first), str(_liquid_portions(w, same)), str(_liquid_portions(w, other)),
			str(first_changed), v.energy[same], str(sleep_v.changed)]
	return H.result("bridge_build_marks_changed_cells", ok, msg)
