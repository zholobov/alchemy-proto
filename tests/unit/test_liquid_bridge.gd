class_name TestLiquidBridge
extends RefCounted
## Unit tests for the liquid bridge's build and apply steps and the bridge
## ledger (liquids design 2026-11-02, sections 3 steps 2 and 4, 6.4, 6.8,
## 7.2, 7.3 and 7.4; builder check questions 1 and 3; plan Tasks 12, 13
## and 15b). The build: the share that leaves and the merge that enters,
## the mirror of the slots, the displacement of the atmosphere a closing
## cell holds, the trap of gas with no way out, the refused add that
## drops nothing, the escaped gas credited with the flows booked once,
## the marks, and the sky as the world's boundary for the solver's
## matter (ruling R76: what the merge reports in a sky cell leaves the
## world, booked and removed, and a sky cell is not displaced). The
## apply: no edit for a resting pool, SET_ENERGY with the share
## for a cell the passes touched or an amount edit touched, the edits
## landing on the merge's particles, the requests spawned and booked, the
## figure of a cell whose merge portion the build refused (ruling R35) and
## the obstacle mask from the walls and the settled powder. The save and
## the load (exact P6; ruling R46; plan Task 16): the carried-over escaped
## portions saved as a copy and restored, the obstacle mask formed from
## the world again and uploaded at the load. Every expected
## quantum is derived by hand in its test's comment from the chains of
## CellWorld, GasDisplacement and the twin's stages (exact T1) and every
## assertion is an integer equality. The fixtures: an 8x8 (or 16x8) world
## with an iron ring and air ONE at ambient in every open cell, a
## LiquidTwinSolver over the same grid whose particles are placed by hand,
## at rest, so a readback is the merge of exactly those particles, and
## for the identity a CellTick over them with a bare vessel; the T2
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
const KIND_SEDIMENT := LiquidConstants.KIND_SEDIMENT
const REMOVE := LiquidEdits.REMOVE
const SET_ENERGY := LiquidEdits.SET_ENERGY
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const W_POS_Y := LiquidConstants.W_POS_Y
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
## The most ticks bridge_lone_film_spreads_and_sleeps runs its film
## for.
const LONE_FILM_CAP := 400
## The replay pin of bridge_lone_film_spreads_and_sleeps: [the tick
## whose twelve substeps were all skipped, the substeps run in all, the
## twin's live particles, the water of the floor cells 49 to 54]. Not
## derived by hand: made by replay in Task F6's Part 2b (amendment 3,
## 2026-12-26), the replay run twice. The film that sleeps is a slope
## and not a level: each cell holds 1208 to 2025 less than the cell on
## its left, under the level law's step of 2 * SHARE_MIN_Q - 1 = 2047,
## at which the flat law passes no share.
const LONE_FILM_END: Array[int] = [3, 32, 12, 69_822, 68_034, 66_826, 64_830, 62_805, 60_899]
const NO_SKY: PackedInt32Array = []
## The sky cells of _sky_world: the top row from x 1 to 6.
const SKY_ROW: PackedInt32Array = [1, 2, 3, 4, 5, 6]
## ambient_energy_of(ONE, air): a cell of air alone at ambient.
const E_AIR := 1378
## ambient_energy_of(ONE, water): a full cell of water at ambient.
const E_WATER := 4_800_512


static func run_tests() -> Array:
	return [
		_test_build_mirror(),
		_test_build_share_leaves(),
		_test_build_displaces_to_open_neighbour(),
		_test_build_closing_cell_leaves_no_gas(),
		_test_build_no_way_out_traps(),
		_test_build_overflow_logged_nothing_dropped(),
		_test_build_escaped_credited(),
		_test_build_marks_changed_cells(),
		_test_build_marks_escaped_gas_of_no_energy(),
		_test_build_sky_slot_leaves_the_world(),
		_test_build_sky_cell_every_kind_leaves(),
		_test_build_sky_key_in_several_places_leaves_whole(),
		_test_build_sky_fifth_key_in_two_entries_leaves_whole(),
		_test_build_sky_cell_is_not_displaced(),
		_test_tick_liquid_thrown_into_sky_leaves(),
		_test_apply_sleeping_pool_no_edits(),
		_test_lone_film_divided_at_first_apply(),
		_test_lone_film_spreads_and_sleeps(),
		_test_apply_heated_cell_set_energy(),
		_test_apply_amount_edit_forces_set_energy(),
		_test_apply_targets_merge_particles(),
		_test_apply_requests_become_particles(),
		_test_apply_request_above_cell_enters_as_parts(),
		_test_apply_refused_merge_energy_books(),
		_test_apply_mask_from_settled_powder(),
		_test_kind_agrees(),
		_test_save_load_carried_over(),
		_test_carried_rows_hashed(),
		_test_load_uploads_mask(),
		_test_save_is_a_copy(),
		_test_save_load_assert_the_hash_point(),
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


static func _sky_world() -> CellWorld:
	## The 8x8 ring world (_world) with its top row opened to the sky from
	## x 1 to 6 (SKY_ROW): MASK_SKY, no wall substance, air ONE at ambient
	## (1378), as the gas pass's sky reset leaves a sky cell. The corners
	## stay wall.
	var w := _world()
	var p := L.props()
	for cell in SKY_ROW:
		w.mask[cell] = CellWorld.MASK_SKY
		w.wall_substance[cell] = 0
		w.add_portion(cell, H.AIR, ONE, GAS)
		w.set_ambient(cell, p)
	return w


static func _sky_solver(w: CellWorld, p: CellProps) -> LiquidTwinSolver:
	## A twin solver over a world with sky cells: the walls alone as its
	## obstacle mask (a sky cell is open to the solver, design 6.8), run
	## seed 42, no particle.
	var solver := LiquidTwinSolver.new()
	solver.setup(w.width, w.height, p, 42)
	var mask := PackedInt32Array()
	mask.resize(w.cell_count)
	for cell in range(w.cell_count):
		mask[cell] = 1 if w.mask[cell] == CellWorld.MASK_WALL else 0
	solver.set_obstacles(mask)
	return solver


static func _tick(w: CellWorld, p: CellProps, solver: LiquidTwinSolver) -> CellTick:
	## A CellTick over the ring world with a bare Vessel (no burner, boundary
	## or sky cell: the ring's walls are painted by hand) and the twin
	## attached as its solver, so its bridge, ledgers and run_tick serve the
	## tests of the identity and of the apply.
	var t := CellTick.new(w, p, Vessel.new())
	t.solver = solver
	return t


static func _film(solver: LiquidTwinSolver, w: CellWorld, cell: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## One particle at rest at the bottom of the cell (y one quantum above
	## the cell below), the fixture of the boundary suite's driver tests: on
	## a cell over a wall the floor carries it and it rests at the first
	## substep (design 6.4, ruling R25).
	return L.add(solver.state, w.cell_x(cell) * POS_ONE + HALF, (w.cell_y(cell) + 1) * POS_ONE - 1, 0, 0, sub, kind, amount, energy)


static func _edit_rows(e: LiquidEdits) -> Array[int]:
	## The edits as [cell, kind, a, b, c, d, ...] in their order.
	var rows: Array[int] = []
	for i in range(e.size()):
		rows.append_array([e.cell[i], e.kind[i], e.a[i], e.b[i], e.c[i], e.d[i]])
	return rows


static func _words(solver: LiquidTwinSolver, i: int) -> Array[int]:
	## Particle i's PARTICLE_WORDS words.
	var words: Array[int] = []
	for word in range(LiquidConstants.PARTICLE_WORDS):
		words.append(solver.state.particle(i, word))
	return words


static func _energies(solver: LiquidTwinSolver) -> Array[int]:
	## Every particle's energy word in index order.
	var e: Array[int] = []
	for i in range(solver.live_count()):
		e.append(solver.state.particle(i, W_ENERGY))
	return e


static func _amounts(solver: LiquidTwinSolver) -> Array[int]:
	## Every particle's amount word in index order.
	var a: Array[int] = []
	for i in range(solver.live_count()):
		a.append(solver.state.particle(i, W_AMOUNT))
	return a


static func _particle(solver: LiquidTwinSolver, w: CellWorld, cell: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## One particle at rest at the centre of the cell.
	return L.add(solver.state, w.cell_x(cell) * POS_ONE + HALF, w.cell_y(cell) * POS_ONE + HALF, 0, 0, sub, kind, amount, energy)


static func _escape(solver: LiquidTwinSolver, cell: int, sub: int, amount: int, energy: int) -> void:
	## Sets the twin's escaped sums for (cell, sub) by hand, as the surface
	## stage leaves them (the energy in its low word).
	var at := cell * solver.state.sub_cap + sub
	solver.state.escaped_amount[at] = amount
	solver.state.escaped_energy_lo[at] = energy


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
	bridge.take_readback(solver)
	bridge.build(sleep, messages)
	var mirror := true
	var first_off := -1
	for cell in range(w.cell_count):
		if L.liquid_portions(w, cell) != _merge_slots(bridge.readback, cell):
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
			str(mirror), first_off, str(L.liquid_portions(w, first_off) if first_off >= 0 else []),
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
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
	var ok := (before == 2_459_010 and share == 2_457_594 and w.energy[cell] == 1_001_416
		and w.energy[cell] == before - share + 1_000_000
		and H.gas_of(w, 2, 2, H.AIR) == ONE and L.liquid_portions(w, cell) == [H.WATER, ONE / 2]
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
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var sleep := H.awake(w)
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
	var books := L.books_hold(t, start, start_e)
	var after_build: Array[int] = [H.gas_of(w, 1, 2, H.AIR), w.energy[below], w.count[cell], w.gas_quantity(cell), w.room(cell),
		w.energy[cell]]
	var portions := L.liquid_portions(w, cell)
	t.gas.run(w, p, NO_SKY, sleep)
	var books_after := L.books_hold(t, start, start_e)
	var ok := (after_build == [2 * ONE, 2756, 1, 0, 0, E_WATER] and portions == [H.WATER, ONE]
		and books == "ok" and w.spawn_requests.is_empty() and books_after == "ok")
	var msg := ("expected [the neighbour's air, its energy, cell 9's count, gas, room, energy] = [%d, 2756, 1, 0, 0, %d] "
		+ "with the water ONE as its portion, the books ok, no spawn request after the gas pass and the books still ok; "
		+ "got %s, portions %s, books %s, %d request(s), books after %s") % [
			2 * ONE, E_WATER, str(after_build), str(portions), books, w.spawn_requests.size(), books_after]
	return H.result("bridge_build_displaces_to_open_neighbour", ok, msg)


static func _test_build_closing_cell_leaves_no_gas() -> Dictionary:
	## Design 7.4 step 2 where the share does not divide (Task 14b, ruling
	## R66): the cell the merge closes gives all of its gas, the floor's
	## remainder going with the first share. The 8x8 ring world; cell (1, 1)
	## = 9 holds air ONE - 1 = 1_048_575 at ambient (1378: the thermal mass
	## 301 of a full cell; fine mass 309_165) and has two open neighbours,
	## (1, 2) = 17 below it and (2, 1) = 10 on its right, air ONE at 1378
	## each; the twin holds water ONE at 4_800_512 in cell 9. The merge
	## closes cell 9 and neither neighbour, so both are exits, down before
	## right: share = 1_048_575 / 2 = 524_287, remainder 1. Cell 17 takes
	## 524_288 with mul_div(1378, 154_582, 309_165) = 688 and cell 10 the
	## last 524_287 with the 690 left: 1_572_864 at 2066 and 1_572_863 at
	## 2068. Cell 9, left empty at 0, takes the water: one portion, no gas,
	## room 0, energy 4_800_512. The gas pass that follows (no sky, every
	## chunk active) finds cell 9 closed without gas and raises no request;
	## the identity holds before and after it. Until Task 14b the remainder
	## stayed with the giver (exact R1): cell 9 kept one quantum of air under
	## its water and the gas pass trapped it, a bubble of one quantum.
	## Break: leave the remainder with the giver (cell 9 holds two portions
	## and gas 1, cell 17 reads 1_572_863, and the gas pass raises one
	## request, [9, air, KIND_GAS, 1, 0]).
	var w := _world()
	var p := L.props()
	var cell := w.idx(1, 1)
	var below := w.idx(1, 2)
	var right := w.idx(2, 1)
	w.amount[cell * CellWorld.SLOTS] = ONE - 1
	w.set_ambient(cell, p)
	var start := _start(w, p, {H.WATER: ONE})
	var start_e := H.total_energy(w) + E_WATER
	var solver := _solver(w, p)
	_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var sleep := H.awake(w)
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
	var books := L.books_hold(t, start, start_e)
	var after_build: Array[int] = [H.gas_of(w, 1, 2, H.AIR), w.energy[below], H.gas_of(w, 2, 1, H.AIR), w.energy[right],
		w.count[cell], w.gas_quantity(cell), w.room(cell), w.energy[cell]]
	var portions := L.liquid_portions(w, cell)
	t.gas.run(w, p, NO_SKY, sleep)
	var requests: Array[int] = []
	for r: Dictionary in w.spawn_requests:
		requests.append_array([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
	var books_after := L.books_hold(t, start, start_e)
	var ok := (after_build == [1_572_864, 2066, 1_572_863, 2068, 1, 0, 0, E_WATER] and portions == [H.WATER, ONE]
		and books == "ok" and requests.is_empty() and books_after == "ok")
	var msg := ("expected [the air below, its energy, the air on the right, its energy, cell 9's count, gas, room, "
		+ "energy] = [1572864, 2066, 1572863, 2068, 1, 0, 0, %d] with the water ONE as its portion, the books ok, no "
		+ "spawn request after the gas pass and the books still ok; got %s, portions %s, books %s, requests %s, "
		+ "books after %s") % [E_WATER, str(after_build), str(portions), books, str(requests), books_after]
	return H.result("bridge_build_closing_cell_leaves_no_gas", ok, msg)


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
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var sleep := H.awake(w)
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
	var after_build: Array[int] = [H.gas_of(w, 1, 1, H.AIR), w.energy[cell], w.room(cell), w.count[cell],
		w.count[below], w.energy[below]]
	var portions: Array[int] = []
	portions.append_array(L.liquid_portions(w, cell))
	portions.append_array(L.liquid_portions(w, below))
	var books := L.books_hold(t, start, start_e)
	t.gas.run(w, p, NO_SKY, sleep)
	var request: Array[int] = []
	if w.spawn_requests.size() == 1:
		var r: Dictionary = w.spawn_requests[0]
		request = [int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])]
	bridge.ledger.book_handed(w.spawn_requests)
	var books_after := L.books_hold(t, start, start_e)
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
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var sleep := H.awake(w)
	var messages := PackedStringArray()
	bridge.take_readback(solver)
	bridge.build(sleep, messages)
	var first: Array[int] = [w.count[cell], w.energy[cell], w.overflow_count, int(bridge.ledger.handed.get(H.WATER, 0)),
		int(bridge.ledger.handed.get(H.STEAM, 0)), bridge.ledger.handed_energy, bridge.carried_over.size()]
	var unchanged := w.state_hash() == hash_before and sleep.changed == PackedInt32Array([0])
	var books := L.books_hold(t, start, start_e)
	var gravel := w.find_portion(cell, H.GRAVEL, POWDER)
	var iron := w.find_portion(cell, H.IRON, POWDER)
	w.amount[cell * CellWorld.SLOTS + gravel] = 0
	w.amount[cell * CellWorld.SLOTS + iron] = 0
	w.compact(cell)
	var start_2 := _start(w, p, bridge.ledger.handed)
	var start_e_2 := H.total_energy(w) + bridge.ledger.handed_energy
	var messages_2 := PackedStringArray()
	bridge.take_readback(solver)
	bridge.build(sleep, messages_2)
	var second: Array[int] = [w.count[cell], w.energy[cell], H.gas_of(w, 2, 2, H.STEAM), H.total_amount(w, H.WATER),
		bridge.ledger.handed.size(), bridge.ledger.handed_energy, bridge.carried_over.size(), messages_2.size()]
	var books_2 := L.books_hold(t, start_2, start_e_2)
	var ok := (first == [6, 1_664_377, 2, ONE / 4, ONE / 8, 1_005_000, 1] and unchanged
		and messages == PackedStringArray(["tick build: cell 18 has no slot for Water", "tick build: cell 18 has no slot for Steam"])
		and books == "ok" and second == [6, 2_669_377, ONE / 8, ONE / 4, 0, 0, 0, 0]
		and L.liquid_portions(w, cell) == [H.WATER, ONE / 4] and books_2 == "ok")
	var msg := ("expected after the first build [count, energy, overflows, handed water, handed steam, handed energy, "
		+ "carried] = [6, 1664377, 2, %d, %d, 1005000, 1], the cell unchanged and unmarked, the two messages and the books "
		+ "ok; after the retry [count, energy, steam, water total, handed keys, handed energy, carried, messages] = "
		+ "[6, 2669377, %d, %d, 0, 0, 0, 0] with water %d as the liquid portion and the books ok; got %s, unchanged %s, "
		+ "messages %s, books %s; %s, portions %s (%s), books %s") % [
			ONE / 4, ONE / 8, ONE / 8, ONE / 4, ONE / 4, str(first), str(unchanged), str(messages), books, str(second),
			str(L.liquid_portions(w, cell)), _slots_text(w, cell), books_2]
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
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	bridge.ledger.book_paint(H.WATER, 1000, 2000)
	var sleep := H.awake(w)
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
	var first: Array[int] = [H.gas_of(w, 3, 3, H.STEAM), H.gas_of(w, 3, 3, H.AIR), w.energy[steam_cell], w.gas_quantity(steam_cell),
		w.room(steam_cell), H.gas_of(w, 4, 3, H.AIR), w.energy[air_cell], w.count[air_cell],
		w.energy[stream_cell], w.energy[paint_cell], int(bridge.ledger.spigot_in.get(H.WATER, 0)), bridge.ledger.spigot_energy_in,
		int(bridge.ledger.paint_in.get(H.WATER, 0)), bridge.ledger.paint_energy_in]
	var portions: Array[int] = []
	portions.append_array(L.liquid_portions(w, stream_cell))
	portions.append_array(L.liquid_portions(w, paint_cell))
	var books := L.books_hold(t, start, start_e)
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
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
	var bridge := LiquidBridge.new(w, p)
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
	var order_after: Array[int] = [w.substance[same * CellWorld.SLOTS], w.substance[same * CellWorld.SLOTS + 1]]
	var first: Array[int] = [w.energy[same], w.count[same], w.energy[other]]
	var first_changed := sleep.changed.duplicate()
	var v := _world(16, 8)
	v.add_portion(same, H.WATER, ONE / 2, LIQUID)
	v.set_ambient(same, p)
	var solver_v := _solver(v, p)
	_particle(solver_v, v, same, H.WATER, KIND_LIQUID, ONE / 2, 2_400_252)
	var sleep_v := H.awake(v)
	var bridge_v := LiquidBridge.new(v, p)
	bridge_v.take_readback(solver_v)
	bridge_v.build(sleep_v, PackedStringArray())
	var ok := (order_before == [H.WATER, H.AIR] and order_after == [H.AIR, H.WATER] and first == [2_401_634, 2, 2_401_634]
		and L.liquid_portions(w, same) == [H.WATER, ONE / 2] and L.liquid_portions(w, other) == [H.WATER, ONE / 4]
		and first_changed == PackedInt32Array([0, 1])
		and v.energy[same] == 2_401_635 and sleep_v.changed == PackedInt32Array([1, 0]))
	var msg := ("expected the first world's cell 34 slots [4, 1] before and [1, 4] after, [its energy, count, cell 42's "
		+ "energy] = [2401634, 2, 2401634] with water ONE / 2 and ONE / 4, changed [0, 1]; the second world's cell 34 at "
		+ "2401635, changed [1, 0]; got %s, %s, %s, %s and %s, changed %s; %d, changed %s") % [
			str(order_before), str(order_after), str(first), str(L.liquid_portions(w, same)), str(L.liquid_portions(w, other)),
			str(first_changed), v.energy[same], str(sleep_v.changed)]
	return H.result("bridge_build_marks_changed_cells", ok, msg)


static func _test_build_marks_escaped_gas_of_no_energy() -> Dictionary:
	## Design 7.4 step 2 and the build's marks (Task 16's review, minor 1,
	## its mutant Z2): an escaped portion credited to a cell marks the
	## cell's chunk by the credit itself (LiquidBridge._add_gas), whatever
	## energy it carries. The comparison that marks the other changed
	## cells (_changed) reads the cell's energy and its room-taking liquid
	## portions, and an escaped portion of energy 0 in a cell with no
	## liquid changes neither: without the credit's own mark the gas would
	## lie in a chunk left asleep, and the gas pass works on the active
	## cells alone (a crumb of gas trapped under water carries a share
	## that floors to 0). The 8x8 ring world, air ONE at 1378 in every
	## open cell, the twin holding nothing but an escaped portion in (3,
	## 3) = 27: five quanta of steam at energy 0. After the build cell 27
	## holds steam 5 as gas beside its air ONE, its energy is still 1378
	## (0 was added), it holds no liquid portion, the one chunk is marked,
	## [1], no message is logged and the books hold, the start counting
	## the five quanta on the solver's side at energy 0. Pins existing
	## behaviour. Break: drop the mark from _add_gas (the chunk reads [0];
	## no other test of the bridge, the inputs, the hand-offs or the tick
	## sees it).
	var w := _world()
	var p := L.props()
	var cell := w.idx(3, 3)
	var start := _start(w, p, {H.STEAM: 5})
	var start_e := H.total_energy(w)
	var solver := _solver(w, p)
	_escape(solver, cell, H.STEAM, 5, 0)
	var t := _tick(w, p, solver)
	var sleep := H.awake(w)
	var messages := PackedStringArray()
	t.bridge.take_readback(solver)
	t.bridge.build(sleep, messages)
	var got: Array[int] = [cell, H.gas_of(w, 3, 3, H.STEAM), H.gas_of(w, 3, 3, H.AIR), w.energy[cell], L.liquid_portions(w, cell).size()]
	var books := L.books_hold(t, start, start_e)
	var ok := got == [27, 5, ONE, E_AIR, 0] and sleep.changed == PackedInt32Array([1]) and messages.is_empty() and books == "ok"
	var msg := ("expected [the cell, its steam as gas, its air, its energy, its liquid portions] = [27, 5, %d, %d, 0], the "
		+ "chunk marked [1], no message and the books ok; got %s, changed %s, messages %s, books %s") % [
			ONE, E_AIR, str(got), str(sleep.changed), str(messages), books]
	return H.result("bridge_build_marks_escaped_gas_of_no_energy", ok, msg)


static func _test_apply_sleeping_pool_no_edits() -> Dictionary:
	## Design 6.4 and 7.3 on the bridge's side: a resting pool whose cells
	## the passes did not touch gets no edit from the apply and the solver
	## stays asleep. The 8x8 ring world with cells (2, 6), (3, 6) and (4, 6)
	## = 50, 51, 52 (the floor row) holding air 7 * ONE / 8 at ambient
	## (coarse thermal mass 263, energy (263 * 19_202_048) >> 22 = 1204),
	## the room a film of water takes, the cells (1, 6) and (5, 6) beside
	## them walls, and the twin holding two water particles of ONE / 16 =
	## 65_536 at 300_032 each (ONE / 8 at 600_064 a cell, ambient for an
	## eighth of water) at the bottom of each of the three (the floor
	## carries them). The film is one the boundary's walk and the settle
	## stage leave: two of one key a cell, so the lone clause of amendment
	## 3 (S33) divides nothing, and level between walls, so no pair of the
	## flat law has an amount to pass (the film this test laid until
	## amendment 3, one particle of SPAWN_AMOUNT_Q a cell on an open
	## floor, is halved at its first apply and then spreads:
	## bridge_lone_film_divided_at_first_apply). run_substeps
	## (0, 12) runs one substep, which moves nothing, and skips eleven,
	## asleep. Tick 0 (run_tick): the build enters each film into its cell
	## at 1204 + 600_064 = 601_268, the ambient energy of the merged mass
	## 263 + 131_072 = 131_335 ((131_335 * 19_202_048) >> 22 = 601_268), so
	## the heat pass moves nothing (every pair's q floors to 0), the gas
	## pass sees the cells at capacity and the powder pass nothing; the
	## apply forms SET_ENERGY for the three cells with the share
	## mul_div(601_268, 134_217_728, 134_217_728 + 270_520) = 600_058 (the
	## fine masses of water ONE / 8 and air 7 * ONE / 8; the air keeps
	## 1210), which differs from the merge's 600_064: three edits on cells
	## 50, 51, 52 with a 600_058 (a cell's two particles take 300_029
	## each), and energy edits wake nothing, so
	## run_substeps skips twelve more (1 run, 23 skipped). Tick 1: the
	## build (the readback rebuilt, 2, since the apply carried edits)
	## returns 600_058 to a cell that gave 600_058: nothing changes and
	## nothing is marked, the passes touch nothing, and the apply forms no
	## edit (the share 600_058 equals the merge's), so the next readback is
	## the held one (still 2) and run_substeps skips twelve again (1 run,
	## 35 skipped); no chunk is marked. The apply's two edits objects swap
	## (S5: none is made per tick): after tick 1 the queue, bridge.edits,
	## is the object that carried tick 0's three edits, cleared (size 0),
	## and sent is the other one. Vacuity: the three cells hold water
	## ONE / 8 and tick 0 did send three edits. Break: send the edit on
	## every liquid cell (three at tick 1 too), compare the share with the
	## cell's whole energy (the same), wake the solver on an energy edit
	## (tick 1 runs a substep: 2 run), make an edits object at every apply
	## (the queue is neither of the two), or swap without the clear (the
	## queue keeps tick 0's three edits, which tick 2's apply would send
	## again).
	var w := _world()
	var p := L.props()
	var cells: Array[int] = [w.idx(2, 6), w.idx(3, 6), w.idx(4, 6)]
	for cell in cells:
		var air := w.find_portion(cell, H.AIR, GAS)
		w.amount[cell * CellWorld.SLOTS + air] = 7 * ONE / 8
		w.set_ambient(cell, p)
	_wall(w, p, w.idx(1, 6))
	_wall(w, p, w.idx(5, 6))
	var solver := _solver(w, p)
	for cell in cells:
		for _k in range(2):
			_film(solver, w, cell, H.WATER, KIND_LIQUID, SPAWN / 2, 300_032)
	solver.run_substeps(0, SUBSTEPS)
	var t := _tick(w, p, solver)
	var rested: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), w.energy[cells[0]]]
	t.run_tick()
	var first_batch := t.bridge.sent
	var first_edits := _edit_rows(first_batch)
	var first: Array[int] = [w.energy[cells[0]], w.energy[cells[1]], w.energy[cells[2]]]
	var shares := _energies(solver)
	t.run_substeps()
	var after_first: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run()]
	t.run_tick()
	var second: Array[int] = [t.bridge.sent.size(), w.energy[cells[0]], w.energy[cells[1]], w.energy[cells[2]],
		w.liquid_amount(cells[0], p), w.liquid_amount(cells[1], p), w.liquid_amount(cells[2], p), solver.readbacks_run()]
	var swap: Array[int] = [t.bridge.edits.size(), 1 if t.bridge.edits == first_batch else 0,
		1 if t.bridge.sent == first_batch else 0]
	var marked := t.sleep.changed.duplicate()
	t.run_substeps()
	solver.readback()
	var after_second: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run()]
	var expected_edits: Array[int] = [cells[0], SET_ENERGY, 600_058, 0, 0, 0, cells[1], SET_ENERGY, 600_058, 0, 0, 0,
		cells[2], SET_ENERGY, 600_058, 0, 0, 0]
	var ok := (rested == [1, 11, 1204] and first_edits == expected_edits and first == [601_268, 601_268, 601_268]
		and shares == [300_029, 300_029, 300_029, 300_029, 300_029, 300_029]
		and after_first == [1, 23, 1] and second == [0, 601_268, 601_268, 601_268, ONE / 8, ONE / 8, ONE / 8, 2]
		and swap == [0, 1, 0] and marked == PackedInt32Array([0]) and after_second == [1, 35, 2])
	var msg := ("expected [run, skipped, cell 50's energy] = [1, 11, 1204] before tick 0, the edits %s and the energies "
		+ "[601268, 601268, 601268] after it (the six particles at 300029), [run, skipped, readbacks] = [1, 23, 1] after its substeps; after tick 1 "
		+ "[edits sent, the three energies, the three liquid amounts, readbacks] = [0, 601268 x3, %d x3, 2], [the queue's "
		+ "size, the queue is tick 0's batch object, sent is it] = [0, 1, 0], no chunk marked and [1, 35, 2] after its "
		+ "substeps and a held readback; got %s, edits %s, %s (the particles at %s), %s; %s, swap %s, marked %s, %s") % [
			str(expected_edits), ONE / 8, str(rested), str(first_edits), str(first), str(shares), str(after_first), str(second),
			str(swap), str(marked), str(after_second)]
	return H.result("bridge_apply_sleeping_pool_no_edits", ok, msg)


static func _lone_film() -> Array:
	## The film bridge_apply_sleeping_pool_no_edits laid until amendment
	## 3, as [world, props, solver, the three cells]: the 8x8 ring world
	## with cells (2, 6), (3, 6) and (4, 6) = 50, 51, 52 of the floor row
	## holding air 7 * ONE / 8 at ambient, the floor open on both sides
	## of them ((1, 6) = 49 and (5, 6), (6, 6) = 53, 54 hold air alone),
	## and the twin holding one water particle of SPAWN_AMOUNT_Q = ONE /
	## 8 at 600_064 at the bottom of each of the three (_film), the
	## indices 0, 1, 2.
	var w := _world()
	var p := L.props()
	var cells: Array[int] = [w.idx(2, 6), w.idx(3, 6), w.idx(4, 6)]
	for cell in cells:
		var air := w.find_portion(cell, H.AIR, GAS)
		w.amount[cell * CellWorld.SLOTS + air] = 7 * ONE / 8
		w.set_ambient(cell, p)
	var solver := _solver(w, p)
	for cell in cells:
		_film(solver, w, cell, H.WATER, KIND_LIQUID, SPAWN, 600_064)
	return [w, p, solver, cells]


static func _row_water(solver: LiquidTwinSolver, first: int, count: int) -> Array[int]:
	## The twin's live water in each of the `count` cells from `first`
	## on, in cell order.
	var held: Array[int] = []
	held.resize(count)
	held.fill(0)
	var s := solver.state
	for i in range(s.live):
		var at := s.cell_of_particle(i) - first
		if at >= 0 and at < count and s.particle(i, LiquidConstants.W_SUBSTANCE) == H.WATER:
			held[at] += s.particle(i, W_AMOUNT)
	return held


static func _test_lone_film_divided_at_first_apply() -> Dictionary:
	## What the lone clause of amendment 3 (S33) does to a resting film
	## of one spawned particle a cell, through the bridge (ruling R420):
	## the film is divided at its first boundary, which wakes the solver,
	## and the flat law then has amounts to pass. The film of _lone_film,
	## by hand:
	##   - As laid it rests: run_substeps(0, 12) runs one substep and
	##     skips eleven. Between two film cells the sums are equal and
	##     S13's optimum is 0; between an end cell and the open floor
	##     beside it the optimum is half the film, (131_072 - 0) / 2 =
	##     65_536, but the cell's one particle, 131_072, would pass it
	##     (S28: it is the stopper and does not cross whole), the empty
	##     cell holds no receiver for a share, and a crossing with change
	##     wants a second particle of the key in the giver's cell to take
	##     the change: there is none. A lone particle cannot be levelled,
	##     which is what S33 is for.
	##   - Tick 0 (run_tick): the bridge's side is as it was (the three
	##     SET_ENERGY edits of 600_058,
	##     bridge_apply_sleeping_pool_no_edits). The twin's apply takes
	##     the edits (each particle 600_058) and then walks the size
	##     rule: each film particle is liquid, alone of its key in its
	##     cell, of 131_072, two slivers (32_768) or more, in a cell of
	##     one, under MERGE_ABOVE, and not in flight (the cell below is
	##     the ring's wall: the floor carries it), so S33 halves it by
	##     the split's law: 65_536 and 65_536 at the energies 300_029
	##     and 300_029, the half appended, in cell order: the indices 3,
	##     4, 5 for the cells 50, 51, 52, six live. The half stands
	##     SPLIT_OFFSET_Q = 8192 from its particle on the axis
	##     FixedMath.hash32(42, 0, cell, 0x5157) & 1 (run seed 42, tick
	##     0): forward on x (32_768 + 8192 is inside the cell), backward
	##     on y (the particle stands one quantum above the cell's lower
	##     face, so 8192 forward leaves the cell: R91).
	##   - The division stored amounts, so the solver is awake, and the
	##     next substep runs (2 run, 11 skipped after run_substeps(0,
	##     1)). Nothing but the settle stage moves a word in it (every
	##     particle at rest on the floor). Its flat law, the pairs quiet
	##     and the guard open (water in halves of a sixteenth), phase by
	##     phase on the floor row (cells 49 to 54, the film in 50, 51,
	##     52):
	##       phase 0, the pairs (50, 51) and (52, 53). (50, 51): equal
	##         sums, the optimum 0. (52, 53): the optimum (131_072 - 0)
	##         / 2 = 65_536; cell 52's first particle, index 2, 65_536,
	##         is within it and crosses whole; no rest is left for a
	##         share. Cell 52 holds 65_536 and cell 53 65_536.
	##       phase 1, the pairs (49, 50), (51, 52) and (53, 54). (49,
	##         50): the optimum -65_536, b to a; cell 50's first
	##         particle, index 0, crosses whole into 49. (51, 52): the
	##         sums 131_072 and 65_536, the optimum 32_768; cell 51's
	##         first particle, index 1, 65_536, would pass it: the
	##         stopper and the giver; cell 52's one particle, index 5,
	##         is the receiver; the share is 32_768, paced by water (S12:
	##         viscosity 300_000 ppm = 314_572 q, above SHARE_PACE_Q):
	##         32_768 * 157_286 / 314_572 = 16_384. (53, 54): the optimum
	##         32_768; cell 53's one particle would pass it, cell 54
	##         holds no receiver and cell 53 no second particle for a
	##         change: nothing.
	##       phases 2 and 3: the row above is empty and the row below
	##         the ring; a vertical pair's transfer would pass from the
	##         empty cell: nothing.
	##     The floor row's water after that substep: [65_536, 65_536,
	##     114_688, 81_920, 65_536, 0] in the cells 49 to 54, 393_216 in
	##     all as laid, six live.
	## What follows (how long the film spreads, where it ends and when
	## the solver sleeps again) is not derived: it is pinned by replay
	## in bridge_lone_film_spreads_and_sleeps. Break: leave S33 out (the
	## film stays three particles and the solver asleep: 1 run, 12
	## skipped after the one-substep call, the row [0, 131_072 x 3, 0,
	## 0]), divide a particle in flight only or by another law (the
	## amounts, energies or places of the halves), or keep the solver
	## asleep after a division (the same counts with six live).
	var scene := _lone_film()
	var w: CellWorld = scene[0]
	var p: CellProps = scene[1]
	var solver: LiquidTwinSolver = scene[2]
	var cells: Array[int] = []
	cells.assign(scene[3])
	solver.run_substeps(0, SUBSTEPS)
	var t := _tick(w, p, solver)
	var rested: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), solver.live_count()]
	t.run_tick()
	var edits := _edit_rows(t.bridge.sent)
	var s := solver.state
	var at: Array[int] = []
	var places: Array[int] = []
	var want_places: Array[int] = []
	for i in range(solver.live_count()):
		at.append(s.cell_of_particle(i))
	for k in range(3):
		var axis := FixedMath.hash32(42, 0, cells[k], 0x5157) & 1
		var x := w.cell_x(cells[k]) * POS_ONE + HALF
		var y := 7 * POS_ONE - 1
		want_places.append_array([x, y, x + (8192 if axis == 0 else 0), y - (8192 if axis == 1 else 0)])
		if solver.live_count() == 6:
			places.append_array([s.particle(k, LiquidConstants.W_POS_X), s.particle(k, W_POS_Y),
				s.particle(3 + k, LiquidConstants.W_POS_X), s.particle(3 + k, W_POS_Y)])
	var divided_amounts := _amounts(solver)
	var divided_energies := _energies(solver)
	solver.run_substeps(0, 1)
	var woken: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), solver.live_count()]
	var row := _row_water(solver, w.idx(1, 6), 6)
	var expected_edits: Array[int] = [cells[0], SET_ENERGY, 600_058, 0, 0, 0, cells[1], SET_ENERGY, 600_058, 0, 0, 0,
		cells[2], SET_ENERGY, 600_058, 0, 0, 0]
	var half: Array[int] = [SPAWN / 2, SPAWN / 2, SPAWN / 2, SPAWN / 2, SPAWN / 2, SPAWN / 2]
	var ok := (cells == [50, 51, 52] and rested == [1, 11, 3] and edits == expected_edits and divided_amounts == half
		and divided_energies == [300_029, 300_029, 300_029, 300_029, 300_029, 300_029] and at == [50, 51, 52, 50, 51, 52]
		and places == want_places and woken == [2, 11, 6] and row == [65_536, 65_536, 114_688, 81_920, 65_536, 0])
	var msg := ("expected [run, skipped, live] = [1, 11, 3] as laid; after tick 0 the three edits of 600058, six particles "
		+ "of 65536 at 300029 in the cells [50, 51, 52, 50, 51, 52], each particle and its half at %s; after one more "
		+ "substep [run, skipped, live] = [2, 11, 6] and the floor row's water [65536, 65536, 114688, 81920, 65536, 0]; got "
		+ "%s; edits %s, amounts %s, energies %s, cells %s, places %s; %s and %s") % [
			str(want_places), str(rested), str(edits), str(divided_amounts), str(divided_energies), str(at), str(places),
			str(woken), str(row)]
	return H.result("bridge_lone_film_divided_at_first_apply", ok, msg)


static func _test_lone_film_spreads_and_sleeps() -> Dictionary:
	## Where the film of bridge_lone_film_divided_at_first_apply ends
	## (ruling R420): whole ticks, run_tick and its twelve substeps,
	## until a tick's substeps are all skipped (the solver asleep again),
	## LONE_FILM_CAP ticks at most. By hand: the water is conserved, the
	## 393_216 laid being all the floor row holds at the end (the twin
	## has no other liquid and no cell above the row takes any at rest),
	## and the film that sleeps holds no lone particle of two slivers or
	## more (S33 would divide it at the next boundary and wake the
	## solver). The figures [the tick whose substeps were all skipped,
	## the substeps run in all, the particles alive, the floor row's
	## water in the cells 49 to 54] are LONE_FILM_END, a replay pin.
	## Break: keep the film awake (no tick's substeps all skipped under
	## the cap), lose or make water at a division or a share (the row's
	## sum), or leave a lone particle of 32_768 or more in a sleeping
	## film.
	var scene := _lone_film()
	var w: CellWorld = scene[0]
	var p: CellProps = scene[1]
	var solver: LiquidTwinSolver = scene[2]
	solver.run_substeps(0, SUBSTEPS)
	var t := _tick(w, p, solver)
	var slept_at := -1
	for tick in range(LONE_FILM_CAP):
		t.run_tick()
		var before := solver.substeps_run()
		t.run_substeps()
		if solver.substeps_run() == before:
			slept_at = tick
			break
	var row := _row_water(solver, w.idx(1, 6), 6)
	var total := 0
	for held in row:
		total += held
	var s := solver.state
	var lone := 0
	LiqCellLists.run(s)
	for i in range(s.live):
		var cell := s.cell_of_particle(i)
		if s.particle(i, W_AMOUNT) >= 2 * LiquidConstants.SIZE_MIN_Q and s.cell_start[cell + 1] - s.cell_start[cell] == 1:
			lone += 1
	var got: Array[int] = [slept_at, solver.substeps_run(), solver.live_count()]
	got.append_array(row)
	var by_hand := slept_at >= 0 and total == 3 * SPAWN and lone == 0
	var ok := by_hand and got == LONE_FILM_END
	var msg := ("expected the solver asleep again under %d ticks, the floor row's water 393216 in all and no lone particle "
		+ "of 32768 or more, with [the tick, the substeps run, live, the row's six cells] = %s (a replay pin); got "
		+ "asleep at %d, the sum %d, %d lone, %s") % [
			LONE_FILM_CAP, str(LONE_FILM_END), slept_at, total, lone, str(got)]
	return H.result("bridge_lone_film_spreads_and_sleeps", ok, msg)


static func _test_apply_heated_cell_set_energy() -> Dictionary:
	## Design 7.3: a liquid cell whose energy the passes changed gets one
	## SET_ENERGY with liquid_energy_share on the cell as it stands, and
	## the solver's cell then reads that figure. Cell (2, 2) = 18 of the
	## 8x8 ring world holds air ONE and water ONE / 2 at ambient, 2_401_634
	## (the mirror test's cell A, share 2_400_251), and the twin four water
	## particles of ONE / 8 at its centre at 600_063, 600_063, 600_063 and
	## 600_062, the share itself (four particles: neither the merge nor the
	## split touches the cell). After a build the cell is as it was
	## (2_401_634 - 2_400_251 + 2_400_251) and an apply forms no edit: the
	## share equals the merge's energy (the guard). A second build returns
	## the same, and the test then raises the cell's energy by 1000, as
	## conduction from a hot neighbour would, to 2_402_634: the share is
	## mul_div(2_402_634, 536_870_912, 537_180_077) = 2_401_251 (the air
	## keeps 1383), so the apply forms one edit, SET_ENERGY on cell 18 with
	## a = 2_401_251, and the readback after it (rebuilt, since the apply
	## carried an edit) reads cell_energy 2_401_251: the partition
	## floor(2_401_251 / 4) = 600_312 to each particle (equal fine masses)
	## and the remainder 3 to the lowest index, 600_315. Break: send the
	## raise (1000) instead of the share, send the merge's figure back
	## (2_400_251), or skip the comparison (an edit before the raise).
	var w := _world()
	var p := L.props()
	var cell := w.idx(2, 2)
	w.add_portion(cell, H.WATER, ONE / 2, LIQUID)
	w.set_ambient(cell, p)
	var solver := _solver(w, p)
	var energies: Array[int] = [600_063, 600_063, 600_063, 600_062]
	for e in energies:
		_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE / 8, e)
	var t := _tick(w, p, solver)
	var sleep := H.awake(w)
	t.bridge.take_readback(solver)
	t.bridge.build(sleep, PackedStringArray())
	t.bridge.apply(solver, 0, CellTick.spigot_off())
	var guard: Array[int] = [w.energy[cell], w.liquid_energy_share(cell, p), t.bridge.sent.size()]
	t.bridge.take_readback(solver)
	t.bridge.build(sleep, PackedStringArray())
	var rebuilt := w.energy[cell]
	w.energy[cell] += 1000
	var share := w.liquid_energy_share(cell, p)
	t.bridge.apply(solver, 1, CellTick.spigot_off())
	var rows := _edit_rows(t.bridge.sent)
	var r := solver.readback()
	var ok := (guard == [2_401_634, 2_400_251, 0] and rebuilt == 2_401_634 and share == 2_401_251
		and rows == [cell, SET_ENERGY, 2_401_251, 0, 0, 0] and r.cell_energy(cell) == 2_401_251
		and _energies(solver) == [600_315, 600_312, 600_312, 600_312])
	var msg := ("expected [energy, share, edits] = [2401634, 2400251, 0] after the first apply, 2401634 after the second "
		+ "build, the share 2401251 after the raise, the edits [18, SET_ENERGY, 2401251, 0, 0, 0], the readback's cell "
		+ "energy 2401251 and the particles at [600315, 600312, 600312, 600312]; got %s, %d, %d, %s, %d, %s") % [
			str(guard), rebuilt, share, str(rows), r.cell_energy(cell), str(_energies(solver))]
	return H.result("bridge_apply_heated_cell_set_energy", ok, msg)


static func _test_apply_amount_edit_forces_set_energy() -> Dictionary:
	## Design 7.3: a cell an amount edit touched this tick gets SET_ENERGY
	## after that edit even when its share still equals the merge's energy,
	## since the solver repartitions energy through SET_ENERGY alone (a
	## REMOVE leaves a live particle's energy as it was). Cell (2, 2) = 18
	## of the 8x8 ring world is a pool cell (water ONE as OWNER_LIQUID, no
	## air, at 4_800_512) and the twin holds four water particles of ONE / 4
	## at 1_200_128 each and a steam bubble (KIND_GAS) of ONE / 8 at 5000,
	## five particles (no merge, no split). The build enters the water (the
	## mirror) and the bubble as OWNER_LIQUID: 4_800_512 + 5000 = 4_805_512
	## over liquid-owned portions alone, so the share is the whole and
	## equals the merge's. A taker then takes one quantum of the bubble as
	## it would queue it: add_remove(18, steam, KIND_GAS, 1, ONE / 8) returns
	## 1 and the world's portion drops to ONE / 8 - 1 with no energy
	## leaving, since the fine thermal mass of one quantum of steam is (1 *
	## 629 * 524_288) >> 30 = 0 and its share 0; the share stays 4_805_512
	## and still equals the merge's. The apply forms SET_ENERGY after the
	## REMOVE all the same: the edits sent are [REMOVE 18 steam KIND_GAS c 1
	## d 131_072, SET_ENERGY 18 a 4_805_512] in that order. In the solver the
	## bubble gives floor(131_072 * 1 / 131_072) = 1 (no remainder) and the
	## energy is partitioned by fine thermal mass, water 268_435_456 each
	## and steam (131_071 * 629 * 524_288) >> 30 = 40_255, M =
	## 1_073_782_079: water floor(4_805_512 * 268_435_456 / M) = 1_201_332
	## each, steam floor(4_805_512 * 40_255 / M) = 180, 4_805_508 given and
	## the remainder 4 to particle 0, 1_201_336; the readback after reads
	## the water slot ONE with count 4 and the steam slot 131_071 with
	## count 1 at cell energy 4_805_512. Break: drop the has_amount_edit
	## clause (one edit sent, the bubble keeping 5000 and the water
	## 1_200_128 each), or send SET_ENERGY before the REMOVE (the twin
	## defers it anyway: the sorted order is pinned).
	var w := _world()
	var p := L.props()
	var cell := w.idx(2, 2)
	_pool_cell(w, p, cell)
	var solver := _solver(w, p)
	for _i in range(4):
		_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE / 4, 1_200_128)
	_particle(solver, w, cell, H.STEAM, KIND_GAS, ONE / 8, 5000)
	var t := _tick(w, p, solver)
	t.bridge.take_readback(solver)
	t.bridge.build(H.awake(w), PackedStringArray())
	var before: Array[int] = [w.energy[cell], w.liquid_energy_share(cell, p), t.bridge.readback.cell_energy(cell)]
	var removed := t.bridge.edits.add_remove(cell, H.STEAM, KIND_GAS, 1, ONE / 8)
	var leaving := w.energy_share(cell, w.thermal_mass_fine_of(1, H.STEAM, p), p)
	var slot := w.find_portion(cell, H.STEAM, LIQUID)
	w.amount[cell * CellWorld.SLOTS + slot] -= 1
	w.energy[cell] -= leaving
	var after_take: Array[int] = [removed, leaving, w.liquid_energy_share(cell, p)]
	t.bridge.apply(solver, 0, CellTick.spigot_off())
	var rows := _edit_rows(t.bridge.sent)
	var r := solver.readback()
	var water := r.slot_index(cell, H.WATER, KIND_LIQUID)
	var steam := r.slot_index(cell, H.STEAM, KIND_GAS)
	var slots: Array[int] = [r.slot_amount[water], r.slot_count[water], r.slot_amount[steam], r.slot_count[steam], r.cell_energy(cell)]
	var ok := (before == [4_805_512, 4_805_512, 4_805_512] and after_take == [1, 0, 4_805_512]
		and rows == [cell, REMOVE, H.STEAM, KIND_GAS, 1, ONE / 8, cell, SET_ENERGY, 4_805_512, 0, 0, 0]
		and _amounts(solver) == [ONE / 4, ONE / 4, ONE / 4, ONE / 4, ONE / 8 - 1]
		and _energies(solver) == [1_201_336, 1_201_332, 1_201_332, 1_201_332, 180]
		and slots == [ONE, 4, ONE / 8 - 1, 1, 4_805_512])
	var msg := ("expected [energy, share, merge energy] = [4805512, 4805512, 4805512] after the build, [removed, energy "
		+ "leaving, share] = [1, 0, 4805512] after the take, the edits [18, REMOVE, %d, %d, 1, %d, 18, SET_ENERGY, 4805512, "
		+ "0, 0, 0], the amounts [%d x4, %d], the energies [1201336, 1201332, 1201332, 1201332, 180] and the readback "
		+ "[water amount, count, steam amount, count, cell energy] = [%d, 4, %d, 1, 4805512]; got %s, %s, %s, %s, %s, %s") % [
			H.STEAM, KIND_GAS, ONE / 8, ONE / 4, ONE / 8 - 1, ONE, ONE / 8 - 1, str(before), str(after_take), str(rows),
			str(_amounts(solver)), str(_energies(solver)), str(slots)]
	return H.result("bridge_apply_amount_edit_forces_set_energy", ok, msg)


static func _test_apply_targets_merge_particles() -> Dictionary:
	## Review Focus 2 and design 3 step 4: an edit lands on exactly the
	## particles the merge described, since no substep runs between the
	## readback and the apply. Cell (3, 3) = 27 of the 8x8 ring world (open
	## below: the water would fall) holds air ONE at 1378 and the twin four
	## water particles of ONE / 4 at 1_200_128 each at its centre. The build
	## closes the cell (the merge's ONE fills it): its air is displaced to
	## its four open neighbours with all of its energy (the last move takes
	## everything) and the cell holds water ONE alone at 4_800_512; the
	## readback's water slot counts 4 and the solver's live count is 4. A
	## taker then takes all but one quantum as it would queue it:
	## add_remove(27, water, KIND_LIQUID, ONE - 1, ONE) returns 1_048_575,
	## the world's portion drops to 1 and the energy leaving is
	## energy_share(27, fine(1_048_575) = 1_073_740_800) = mul_div(
	## 4_800_512, 1_073_740_800, 1_073_741_824) = 4_800_507, the cell keeping
	## 5. The apply: the edits are [REMOVE 27 water KIND_LIQUID c 1_048_575 d
	## ONE, SET_ENERGY 27 a 5] (the amount edit forces the second); in the
	## solver each particle gives floor(262_144 * 1_048_575 / 1_048_576) =
	## 262_143, 1_048_572 in all, and the remainder 3 is taken in index
	## order, one quantum each from particles 0, 1 and 2, which die (amount
	## 0, energy 0); particle 3 keeps 1 quantum and takes the whole 5 (its
	## fine mass 1024 is the cell's); compaction drops the three dead: live
	## 1, and the readback after reads the water slot at amount 1, count 1,
	## energy 5, the cell world's portion being water 1 at 5: the mirror.
	## Twelve substeps then move the survivor (it falls toward the open cell
	## below), which is why the apply precedes them. Break: run a substep
	## between the readback and the apply (the particles have left cell 27:
	## the remove finds less than it takes), or skip the compaction (live
	## 4).
	var w := _world()
	var p := L.props()
	var cell := w.idx(3, 3)
	var solver := _solver(w, p)
	for _i in range(4):
		_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE / 4, 1_200_128)
	var t := _tick(w, p, solver)
	t.bridge.take_readback(solver)
	t.bridge.build(H.awake(w), PackedStringArray())
	var r := t.bridge.readback
	var before: Array[int] = [w.count[cell], w.energy[cell], r.slot_count[r.slot_index(cell, H.WATER, KIND_LIQUID)], solver.live_count()]
	var removed := t.bridge.edits.add_remove(cell, H.WATER, KIND_LIQUID, ONE - 1, ONE)
	var leaving := w.energy_share(cell, w.thermal_mass_fine_of(removed, H.WATER, p), p)
	var slot := w.find_portion(cell, H.WATER, LIQUID)
	w.amount[cell * CellWorld.SLOTS + slot] -= removed
	w.energy[cell] -= leaving
	t.bridge.apply(solver, 0, CellTick.spigot_off())
	var rows := _edit_rows(t.bridge.sent)
	var again := solver.readback()
	var water := again.slot_index(cell, H.WATER, KIND_LIQUID)
	var after: Array[int] = [removed, leaving, w.energy[cell], solver.live_count(), again.slot_amount[water], again.slot_count[water],
		again.slot_energy[water]]
	var y_before := solver.state.particle(0, W_POS_Y)
	solver.run_substeps(0, SUBSTEPS)
	var fell := solver.state.particle(0, W_POS_Y) > y_before
	var ok := (before == [1, 4_800_512, 4, 4] and rows == [cell, REMOVE, H.WATER, KIND_LIQUID, ONE - 1, ONE, cell, SET_ENERGY, 5, 0, 0, 0]
		and after == [ONE - 1, 4_800_507, 5, 1, 1, 1, 5] and L.liquid_portions(w, cell) == [H.WATER, 1]
		and _amounts(solver) == [1] and _energies(solver) == [5] and fell)
	var msg := ("expected [count, energy, the slot's count, live] = [1, 4800512, 4, 4] after the build, the edits [27, REMOVE, "
		+ "%d, %d, %d, %d, 27, SET_ENERGY, 5, 0, 0, 0], then [removed, energy leaving, the cell's energy, live, the slot's "
		+ "amount, count, energy] = [%d, 4800507, 5, 1, 1, 1, 5] with the portion water 1, the particle at amount 1 and "
		+ "energy 5, and the survivor fallen after twelve substeps; got %s, %s, %s, portions %s, amounts %s, energies %s, "
		+ "fell %s") % [
			H.WATER, KIND_LIQUID, ONE - 1, ONE, ONE - 1, str(before), str(rows), str(after), str(L.liquid_portions(w, cell)),
			str(_amounts(solver)), str(_energies(solver)), str(fell)]
	return H.result("bridge_apply_targets_merge_particles", ok, msg)


static func _test_apply_requests_become_particles() -> Dictionary:
	## Design 7.3 and 7.4: the tick's spawn requests become particles at the
	## apply, booked as handed until the next build returns them through the
	## merge, and the identity holds at both hash points (ruling R34: each
	## tick's identity starts from the previous hash point's total plus
	## handed). The trap scene of the build tests: the 8x8 ring world with
	## (2, 1) walled, cell (1, 1) = 9 holding air ONE at 1378 and cell (1, 2)
	## = 17 a pool cell (water ONE at 4_800_512); the twin holds four water
	## particles of ONE / 4 at 1_200_128 in each of the two cells (cell 9's
	## stand as the previous tick's request, so the start is the world's
	## totals plus water ONE and 4_800_512 of energy). Tick 0 (run_tick):
	## the build leaves the air in cell 9 (no way out) beside the merge's
	## water, 1378 + 4_800_512 = 4_801_890; the heat pass moves nothing (the
	## cell is at the ambient energy of its mass 1_048_877 and q floors to
	## 0); the gas pass traps the air as the request {9, air, KIND_GAS, ONE,
	## 1382} (1382 = mul_div(4_801_890, 309_165, 2^30 + 309_165)), leaving
	## 4_800_508; the apply sends SET_ENERGY on cell 9 with 4_800_508 (the
	## share, which now differs from the merge's 4_800_512; 1_200_127 to
	## each of its four particles) and the request as one spawn: particle
	## 8, air KIND_GAS of ONE at 1382 at (65_536 + 6296, 65_536 + 1635) =
	## (71_832, 67_171), the low and high halves of h = FixedMath.hash32(42,
	## 0, 9, 0) = 107_157_656 (the run seed, the tick, the cell, rank 0),
	## velocity 0. The apply's walk then takes the size rule (settling
	## design 6.11; the settling plan's Task 14 runs it at every apply):
	## the spawn is above SIZE_MAX_Q, a quarter of a cell, so it splits
	## whatever the cell's count, once in this walk: particle 8 keeps
	## 524_288 at 691 where it stands and its half, 524_288 at 691 (ONE / 2
	## and 1382 / 2), is appended as particle 9 an eighth of a cell along
	## the axis the cell's draw chooses; live 10; handed reads {air: ONE}
	## with 1382 of energy, the books hold and there is no message. Tick
	## 1: the build returns the two halves as a bubble, an OWNER_LIQUID
	## portion of air ONE at 1382 beside the water (cell 9 at 4_801_890
	## again, room 0, liquid_amount ONE: a bubble is not liquid), handed is
	## cleared, the passes touch nothing (the bubble is not atmosphere),
	## the apply forms no edit (the share is the whole, 4_801_890, the
	## merge's figure) and no spawn, and its walk splits each half again
	## (524_288 is still above SIZE_MAX_Q): live 12, and the books hold
	## from the previous hash point. Break: book the request without
	## spawning it (live 8), spawn without booking (the identity off by ONE
	## of air at tick 0), or keep the previous tick's handed figure through
	## the build (off at tick 1).
	var w := _world()
	var p := L.props()
	_wall(w, p, w.idx(2, 1))
	var cell := w.idx(1, 1)
	var below := w.idx(1, 2)
	_pool_cell(w, p, below)
	var start := _start(w, p, {H.WATER: ONE})
	var start_e := H.total_energy(w) + E_WATER
	var solver := _solver(w, p)
	for c: int in [cell, below]:
		for _i in range(4):
			_particle(solver, w, c, H.WATER, KIND_LIQUID, ONE / 4, 1_200_128)
	var t := _tick(w, p, solver)
	t.run_tick()
	var rows := _edit_rows(t.bridge.sent)
	var first: Array[int] = [w.energy[cell], w.count[cell], solver.live_count(), int(t.bridge.ledger.handed.get(H.AIR, 0)),
		t.bridge.ledger.handed.size(), t.bridge.ledger.handed_energy, t.messages.size()]
	var spawned := _words(solver, 8)
	var books := L.books_hold(t, start, start_e)
	var point := L.hash_point(t)
	t.run_tick()
	var bubble := w.find_portion(cell, H.AIR, LIQUID)
	var second: Array[int] = [w.energy[cell], w.count[cell], w.room(cell), w.liquid_amount(cell, p),
		w.amount[cell * CellWorld.SLOTS + bubble] if bubble >= 0 else -1, t.bridge.ledger.handed.size(), t.bridge.ledger.handed_energy,
		t.bridge.sent.size(), w.spawn_requests.size(), solver.live_count()]
	var books_2 := L.books_hold(t, point["amounts"], point["energy"])
	var expected_spawn: Array[int] = [71_832, 67_171, 0, 0, H.AIR, KIND_GAS, ONE / 2, 691, 0, 0, 0, 0, 0, 0, 0, 0]
	var ok := (rows == [cell, SET_ENERGY, 4_800_508, 0, 0, 0] and first == [4_800_508, 1, 10, ONE, 1, 1382, 0]
		and spawned == expected_spawn and _energies(solver).slice(0, 4) == [1_200_127, 1_200_127, 1_200_127, 1_200_127]
		and books == "ok" and second == [4_801_890, 2, 0, ONE, ONE, 0, 0, 0, 0, 12] and books_2 == "ok")
	var msg := ("expected after tick 0 the edits [9, SET_ENERGY, 4800508, 0, 0, 0], [energy, count, live, handed air, handed "
		+ "keys, handed energy, messages] = [4800508, 1, 10, %d, 1, 1382, 0], particle 8 = %s, cell 9's particles at 1200127 "
		+ "and the books ok; after tick 1 [energy, count, room, liquid amount, the bubble's amount, handed keys, handed "
		+ "energy, edits sent, requests, live] = [4801890, 2, 0, %d, %d, 0, 0, 0, 0, 12] and the books ok; got %s, %s, %s, "
		+ "%s, books %s; %s, books %s") % [
			ONE, str(expected_spawn), ONE, ONE, str(rows), str(first), str(spawned), str(_energies(solver).slice(0, 4)), books,
			str(second), books_2]
	return H.result("bridge_apply_requests_become_particles", ok, msg)


static func _trap_above_cell(air: int) -> Dictionary:
	## The trap scene of bridge_apply_requests_become_particles with the
	## air of cell (1, 1) = 9 set to `air` at ambient, run for three ticks
	## through run_tick with the substeps between. Returns "requests", the
	## requests of tick 0 as [cell, substance, kind, amount, energy, ...];
	## "edits", the edits sent at tick 0; "first", [cell 9's energy, its
	## count, live, the handed air, the handed keys, the handed energy, the
	## messages] after tick 0; "spawned", the words of the particles from
	## index 8 on after tick 0; "water", the energies of cell 9's four
	## water particles after tick 0; "books", the identities that failed
	## at the three hash points; "above", how many particles above
	## FRAC_ONE the twin held over the three hash points.
	var w := _world()
	var p := L.props()
	_wall(w, p, w.idx(2, 1))
	var cell := w.idx(1, 1)
	var below := w.idx(1, 2)
	_pool_cell(w, p, below)
	w.amount[cell * CellWorld.SLOTS] = air
	w.set_ambient(cell, p)
	var solver := _solver(w, p)
	for c: int in [cell, below]:
		for _i in range(4):
			_particle(solver, w, c, H.WATER, KIND_LIQUID, ONE / 4, 1_200_128)
	var t := _tick(w, p, solver)
	var point := {"amounts": _start(w, p, {H.WATER: ONE}), "energy": H.total_energy(w) + E_WATER}
	var books := PackedStringArray()
	var got := {}
	var above := 0
	for tick in range(3):
		point = L.tick_booked(t, point, books)
		if tick == 0:
			var requests: Array[int] = []
			for r in w.spawn_requests:
				requests.append_array([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
			var first: Array[int] = [w.energy[cell], w.count[cell], solver.live_count(), int(t.bridge.ledger.handed.get(H.AIR, 0)),
				t.bridge.ledger.handed.size(), t.bridge.ledger.handed_energy, t.messages.size()]
			var spawned: Array[int] = []
			for i in range(8, solver.live_count()):
				spawned.append_array(_words(solver, i))
			var waters: Array[int] = []
			for i in range(4):
				waters.append(solver.state.particle(i, W_ENERGY))
			got = {"requests": requests, "edits": _edit_rows(t.bridge.sent), "first": first, "spawned": spawned,
				"water": waters}
		for a in _amounts(solver):
			if a > ONE:
				above += 1
		t.run_substeps()
	got["books"] = books
	got["above"] = above
	return got


static func _test_apply_request_above_cell_enters_as_parts() -> Dictionary:
	## Ruling R79 through the tick (design 4, 7.3 and 7.4): the gas pass's
	## trap requests the whole of a closed cell's atmosphere gas, which may
	## be more than a cell, and the request enters the solver as particles
	## within a cell. The trap scene of bridge_apply_requests_become_
	## particles (the 8x8 ring world, (2, 1) walled, cell (1, 1) = 9 over
	## the pool cell (1, 2) = 17, the twin holding four waters of ONE / 4
	## at 1_200_128 in each) with cell 9's air at ambient raised twice.
	## First to 1_048_577, a cell and a quantum: its thermal mass is
	## ((1_048_577 * 1258) >> 20) * 251_658 >> 20 = (1258 * 251_658) >> 20
	## = 301 and its ambient energy (301 * 19_202_048) >> 22 = 1378, as a
	## cell's; the build leaves it beside the merge's water at 1378 +
	## 4_800_512 = 4_801_890; its fine mass is (1_048_577 * 316_585_764) >>
	## 30 = 309_166, so the trap's request is {9, air, KIND_GAS, 1_048_577,
	## 1382}, 1382 = mul_div(4_801_890, 309_166, 2^30 + 309_166), the cell
	## keeping 4_800_508; the apply sends SET_ENERGY on cell 9 with
	## 4_800_508 (1_200_127 to each water) and the request as n = 2_097_152
	## / 1_048_576 = 2 particles, 8 and 9: air KIND_GAS of 524_289 at 691
	## at (71_832, 67_171), the halves of FixedMath.hash32(42, 0, 9, 0) =
	## 107_157_656 (6296 and 1635) past the cell's corner, and of 524_288
	## at 691 at (88_080, 93_282), the halves of hash32(42, 0, 9, 1) =
	## 1_818_384_400 (22_544 and 27_746) past it. The apply's walk then
	## takes the size rule (settling design 6.11; the settling plan's Task
	## 14 runs it at every apply): each part is above SIZE_MAX_Q, a quarter
	## of a cell, and splits whatever the cell's count, once in this walk,
	## keeping the odd quanta (R1): particle 8 to 262_145 at 346 and 9 to
	## 262_144 at 346, their halves of 262_144 at 345 appended as 10 and
	## 11 at SPLIT_OFFSET_Q = 8192 along x (the axis hash32(42, 0, 9,
	## SPLIT_AXIS_SALT) & 1 draws), (80_024, 67_171) and (96_272, 93_282);
	## live 12, handed {air: 1_048_577} at 1382, no message. Then to 2_097_152, two
	## cells: thermal mass (2516 * 251_658) >> 20 = 603, ambient energy
	## (603 * 19_202_048) >> 22 = 2760, the cell at 2760 + 4_800_512 =
	## 4_803_272 after the build, fine mass 316_585_764 >> 9 = 618_331, the
	## request {9, air, KIND_GAS, 2_097_152, 2764}, 2764 =
	## mul_div(4_803_272, 618_331, 2^30 + 618_331), the cell keeping
	## 4_800_508 again; n = 3_145_727 / 1_048_576 = 2 particles of
	## 1_048_576 at 1382 at the same two positions, which the walk splits
	## as before into four of 524_288 at 691; live 12, handed {air:
	## 2_097_152} at 2764. In both runs the books hold at the hash points
	## of ticks 0, 1 and 2 (the request handed, then returned through the
	## merge), the twin holds no particle above FRAC_ONE at any of them
	## and nothing is raised (the suite runs under -d, where a failed
	## assert stops it). Break: append a request whole (the append's guard
	## raises, live stays 8 and the air's identity is short by the request
	## at tick 1), or drop the parts' odd quanta (the first run's
	## particles hold 524_288 each and the air's identity is short by a
	## quantum at tick 1).
	var one := _trap_above_cell(ONE + 1)
	var two := _trap_above_cell(2 * ONE)
	var h0 := FixedMath.hash32(42, 0, 9, 0)
	var h1 := FixedMath.hash32(42, 0, 9, 1)
	var at0: Array[int] = [POS_ONE + (h0 & 0xFFFF), POS_ONE + ((h0 >> 16) & 0xFFFF)]
	var at1: Array[int] = [POS_ONE + (h1 & 0xFFFF), POS_ONE + ((h1 >> 16) & 0xFFFF)]
	var off := LiquidConstants.SPLIT_OFFSET_Q
	var spawned_one: Array[int] = [at0[0], at0[1], 0, 0, H.AIR, KIND_GAS, 262_145, 346, 0, 0, 0, 0, 0, 0, 0, 0,
		at1[0], at1[1], 0, 0, H.AIR, KIND_GAS, 262_144, 346, 0, 0, 0, 0, 0, 0, 0, 0,
		at0[0] + off, at0[1], 0, 0, H.AIR, KIND_GAS, 262_144, 345, 0, 0, 0, 0, 0, 0, 0, 0,
		at1[0] + off, at1[1], 0, 0, H.AIR, KIND_GAS, 262_144, 345, 0, 0, 0, 0, 0, 0, 0, 0]
	var spawned_two: Array[int] = [at0[0], at0[1], 0, 0, H.AIR, KIND_GAS, ONE / 2, 691, 0, 0, 0, 0, 0, 0, 0, 0,
		at1[0], at1[1], 0, 0, H.AIR, KIND_GAS, ONE / 2, 691, 0, 0, 0, 0, 0, 0, 0, 0,
		at0[0] + off, at0[1], 0, 0, H.AIR, KIND_GAS, ONE / 2, 691, 0, 0, 0, 0, 0, 0, 0, 0,
		at1[0] + off, at1[1], 0, 0, H.AIR, KIND_GAS, ONE / 2, 691, 0, 0, 0, 0, 0, 0, 0, 0]
	var edits: Array[int] = [9, SET_ENERGY, 4_800_508, 0, 0, 0]
	var water: Array[int] = [1_200_127, 1_200_127, 1_200_127, 1_200_127]
	var runs: Array[Dictionary] = [one, two]
	var airs: Array[int] = [ONE + 1, 2 * ONE]
	var energies: Array[int] = [1382, 2764]
	var parts: Array[Array] = [spawned_one, spawned_two]
	var ok := at0 == [71_832, 67_171] and at1 == [88_080, 93_282]
	var lines := PackedStringArray()
	for k in range(2):
		var run := runs[k]
		var requests: Array[int] = run["requests"]
		var sent: Array[int] = run["edits"]
		var first: Array[int] = run["first"]
		var spawned: Array[int] = run["spawned"]
		var waters: Array[int] = run["water"]
		var books: PackedStringArray = run["books"]
		var above: int = run["above"]
		var expected_request: Array[int] = [9, H.AIR, KIND_GAS, airs[k], energies[k]]
		var expected_first: Array[int] = [4_800_508, 1, 12, airs[k], 1, energies[k], 0]
		var expected_spawned: Array[int] = parts[k]
		ok = (ok and requests == expected_request and sent == edits and first == expected_first and spawned == expected_spawned
			and waters == water and books.is_empty() and above == 0)
		lines.append(("with air %d: expected the request %s, the edits %s, [energy, count, live, handed air, handed keys, handed "
			+ "energy, messages] = %s, the particles from 8 on %s, cell 9's waters at %s, the books ok at three hash points and "
			+ "no particle above FRAC_ONE; got %s, %s, %s, %s, waters %s, books %s, above %d") % [
				airs[k], str(expected_request), str(edits), str(expected_first), str(expected_spawned), str(water),
				str(requests), str(sent), str(first), str(spawned), str(waters), str(books), above])
	var msg := "expected the positions [71832, 67171] for rank 0 and [88080, 93282] for rank 1, got %s and %s; %s" % [
		str(at0), str(at1), "; ".join(lines)]
	return H.result("bridge_apply_request_above_cell_enters_as_parts", ok, msg)


static func _test_apply_refused_merge_energy_books() -> Dictionary:
	## Ruling R35 over R33 and R34: while a merge portion the build refused
	## waits in the twin, its cell's SET_ENERGY figure is the liquid share
	## plus the refused portion's energy, so the edit leaves that energy on
	## the twin's particles and the identity holds when the portion enters.
	## The 8x8 ring world; cell (2, 5) = 42, over the floor row's cell (2, 6)
	## = 50, holds five portions: air 3 * ONE / 8 - 1 = 393_215 as gas, iron
	## ONE / 8 under each of three bodies (owners OWNER_BODY_BASE, + 1 and +
	## 2: no pass moves a body's portion, and their coverage, 3 / 8, is under
	## POWDER_SOLID_Q, so the cell stays free) and one quantum of grit as
	## powder, a grain, at ambient. Grit is a ninth fixture substance, a
	## powder denser than both liquids (20_000_000 ppm, density_q
	## 20_971_520; heat capacity 10_000 ppm, 10_485): a grain no denser than
	## the liquid above it would be lifted from cell 50 at any speed and
	## come back for a slot of cell 42 (the lift law, rulings R56 and R62:
	## ash under the water, any fixture powder under the water and mercury
	## of tick 1, whose liquid_density is (2 * 1_048_576 + 14_155_776) / 3 =
	## 5_417_642). Grit's critical speed is isqrt(2_748_695_184 * 19) =
	## 228_528 under the water and 88_833 under the two, and the particles
	## are at rest. The air's mass_of is (393_215 * 1258) >>
	## 20 = 471 and its thermal mass (471 * 251_658) >> 20 = 113, an iron
	## portion's mass_of (131_072 * 8_252_293) >> 20 = 1_031_536 and its
	## thermal mass (1_031_536 * 115_343) >> 20 = 113_468, the grain's 0
	## (its mass_of is 20_971_520 >> 20 = 20, and (20 * 10_485) >> 20 = 0):
	## 113 + 3 * 113_468 = 340_517, and the energy (340_517 * 19_202_048)
	## >> 22 = 1_558_929. The twin holds in cell 42 four water particles of
	## ONE / 16 at 300_032 (1_200_128 between them, ambient for a quarter of
	## water: 262_144 * 293 / 64) and four mercury particles of ONE / 32 at
	## 25_000 (100_000 between them): eight particles, which the merge and
	## split stage leaves as they are. Both substances stand as the previous
	## tick's requests: the start is the world's totals plus water ONE / 4,
	## mercury ONE / 8 and 1_300_128 of energy. Tick 0: the build enters the
	## water as the cell's sixth portion, 1_558_929 + 1_200_128 = 2_759_057,
	## the ambient energy of the mass 340_517 + 262_144 = 602_661 ((602_661 *
	## 19_202_048) >> 22), so the heat pass moves nothing; the mercury's add
	## is refused, logged "tick build: cell 42 has no slot for Mercury" (and
	## by the tick "tick 0: 1 portion overflows") and booked as handed, ONE /
	## 8 with 100_000 (R33). The powder pass drops the grain into cell 50,
	## which frees its slot: its fine thermal mass is (1 * 20_971_520 *
	## 10_485) >> 30 = 204 of the cell's 617_127_362, so it carries
	## mul_div(2_759_057, 204, 617_127_362) = 0 of energy, and the air it
	## displaces comes back up, (ONE * frac) >> 20 = 1 quantum with frac =
	## ONE - mul_div(ONE - 1, ONE, ONE) = 1, with no energy either (a quantum
	## of air has the fine mass (1258 * 251_658) >> 30 = 0). Cell 42 then
	## holds five portions at 2_759_057, its air 3 * ONE / 8 in a room of 3 *
	## ONE / 8, and cell 50 the grain and air ONE - 1 in a room of ONE - 1 at
	## 1378: every cell's gas is its capacity, and an air parcel's weight,
	## 1258, is under no neighbour's density index (1256 in cell 42,
	## mul_div(471, ONE, 393_216); 1257 in cell 50; 1258 elsewhere), so the
	## gas pass moves nothing. The apply: cell 42's fine masses are the air's
	## (393_216 * 1258 * 251_658) >> 30 = 115_937, an iron portion's (131_072
	## * 8_252_293 * 115_343) >> 30 = 116_191_922 three times and the water's
	## 2^28 = 268_435_456, 617_127_159 in all, so the share is
	## mul_div(2_759_057, 268_435_456, 617_127_159) = 1_200_123 and the
	## figure 1_200_123 + 100_000 = 1_300_123, which differs from the merge's
	## 1_300_128 (both slots): the one edit sent is [42, SET_ENERGY,
	## 1_300_123] and the twin's eight particles hold 1_300_123 between them,
	## the world's share plus what the ledger reads as handed; the books
	## hold. Tick 1 (no substep ran, so the particles stay): the build takes
	## the share out and both slots enter, water then mercury (id order), the
	## sixth slot free since tick 0's powder pass: the mercury is in the
	## world one tick after its refusal, handed is empty, nothing overflows
	## and there is no message. The world's energy is up by 1_300_123 -
	## 1_200_123 = 100_000, what handed held (the passes of tick 1 move
	## energy between cells, cell 42 being over pressure and under ambient
	## now, and none in or out: no sky, burner or boundary cell), so the
	## books hold from tick 0's hash point. Tick 2: nothing waits and the
	## books hold again; the refused figure is its own build's, and one kept
	## from tick 0 would put 100_000 more on the particles at tick 1's apply
	## and into the world at tick 2's build. Break: send the share alone (the
	## edit reads 1_200_123, the particles hold 1_200_123 and tick 1's books
	## are short of the mercury's 100_000), or keep the refused energy past
	## the build that enters the portion (tick 2's books are over by
	## 100_000).
	var w := _world()
	var p := L.props()
	var grit := p.add_ppm("Grit", SubstanceDef.Phase.POWDER, 20_000_000, 10_000, 100_000, 10_000_000, Color.WHITE, 1_000_000)
	var cell := w.idx(2, 5)
	var below := w.idx(2, 6)
	var air := w.find_portion(cell, H.AIR, GAS)
	w.amount[cell * CellWorld.SLOTS + air] = 3 * ONE / 8 - 1
	for body in range(3):
		w.add_portion(cell, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE + body)
	w.add_portion(cell, grit, 1, POWDER)
	w.set_ambient(cell, p)
	var before: Array[int] = [w.count[cell], w.energy[cell]]
	var start := _start(w, p, {H.WATER: ONE / 4, H.MERCURY: ONE / 8})
	var start_e := H.total_energy(w) + 1_300_128
	var solver := _solver(w, p)
	for _i in range(4):
		_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE / 16, 300_032)
	for _i in range(4):
		_particle(solver, w, cell, H.MERCURY, KIND_LIQUID, ONE / 32, 25_000)
	var t := _tick(w, p, solver)
	t.run_tick()
	var rows := _edit_rows(t.bridge.sent)
	var held := 0
	for e in _energies(solver):
		held += e
	var first: Array[int] = [w.count[cell], w.energy[cell], w.count[below], w.energy[below], w.overflow_count,
		int(t.bridge.ledger.handed.get(H.MERCURY, 0)), t.bridge.ledger.handed.size(), t.bridge.ledger.handed_energy, held]
	var first_liquid := L.liquid_portions(w, cell)
	var first_messages := t.messages.duplicate()
	var books := L.books_hold(t, start, start_e)
	var point := L.hash_point(t)
	t.run_tick()
	var second: Array[int] = [w.count[cell], w.overflow_count, t.bridge.ledger.handed.size(), t.bridge.ledger.handed_energy,
		t.messages.size()]
	var second_liquid := L.liquid_portions(w, cell)
	var books_2 := L.books_hold(t, point["amounts"], point["energy"])
	var point_2 := L.hash_point(t)
	t.run_tick()
	var books_3 := L.books_hold(t, point_2["amounts"], point_2["energy"])
	var expected_messages := PackedStringArray(["tick build: cell 42 has no slot for Mercury", "tick 0: 1 portion overflows"])
	var ok := (before == [5, 1_558_929] and rows == [cell, SET_ENERGY, 1_300_123, 0, 0, 0]
		and first == [5, 2_759_057, 2, E_AIR, 1, ONE / 8, 1, 100_000, 1_300_123] and first_liquid == [H.WATER, ONE / 4]
		and first_messages == expected_messages and books == "ok" and second == [6, 0, 0, 0, 0]
		and second_liquid == [H.WATER, ONE / 4, H.MERCURY, ONE / 8] and books_2 == "ok" and books_3 == "ok")
	var msg := ("expected [count, energy] = [5, 1558929] before tick 0; after it the edits [42, SET_ENERGY, 1300123, 0, 0, 0], "
		+ "[count, energy, count below, energy below, overflows, handed mercury, handed keys, handed energy, the particles' "
		+ "energy] = [5, 2759057, 2, 1378, 1, %d, 1, 100000, 1300123], the liquid portions [water, %d], the messages %s and "
		+ "the books ok; after tick 1 [count, overflows, handed keys, handed energy, messages] = [6, 0, 0, 0, 0], the liquid "
		+ "portions [water, %d, mercury, %d] and the books ok; after tick 2 the books ok; got %s; %s, %s, %s (%s; below %s), "
		+ "%s, books %s; %s, %s (%s), books %s; books %s") % [
			ONE / 8, ONE / 4, str(expected_messages), ONE / 4, ONE / 8, str(before), str(rows), str(first), str(first_liquid),
			_slots_text(w, cell), _slots_text(w, below), str(first_messages), books, str(second), str(second_liquid),
			_slots_text(w, cell), books_2, books_3]
	return H.result("bridge_apply_refused_merge_energy_books", ok, msg)


static func _test_apply_mask_from_settled_powder() -> Dictionary:
	## Design 6.8: the obstacle mask is the wall mask plus every settled
	## powder cell at or above POWDER_SOLID_Q, rebuilt at every apply and
	## uploaded only when it changed, and a changed mask wakes the solver.
	## The 8x8 ring world with sand ONE / 2 (POWDER_SOLID_Q) as OWNER_POWDER
	## in cell (3, 6) = 51 and sand ONE / 2 - 1 in cell (4, 6) = 52, both on
	## the floor row over the wall (no exit: the powder pass leaves them
	## and its end sets settled on both), and a twin with no particle and
	## no mask, run for one substep that leaves its flag clear: asleep (1
	## run). Tick 0: the powder pass settles both cells; the apply's mask
	## holds 1 on the 28 ring cells and on cell 51 (ONE / 2 reaches the
	## threshold), 0 on cell 52 and on every other open cell, 29 ones in
	## all; it is uploaded (the first apply) and the twin's obstacle array
	## equals it, and the change wakes the solver: run_substeps(0, 1) runs
	## the substep (2 run, 0 skipped) and leaves it asleep again. Tick 1:
	## the sand is still settled, the mask is the same and is not uploaded,
	## nothing else wakes the solver (no request, no remove, no particle),
	## so run_substeps(0, 1) skips (2 run, 1 skipped) and the mask still
	## holds its 29 ones. Break: read the threshold without settled (a
	## falling grain would block), compare with > (cell 51 out: 28 ones),
	## upload the same mask every tick (the same: set_obstacles wakes on a
	## change alone) but rebuild it with a cell wrong (tick 1 runs a
	## substep: 3 run), or leave the walls out (the twin's mask 1 one).
	var w := _world()
	var p := L.props()
	var solid := w.idx(3, 6)
	var light := w.idx(4, 6)
	w.add_portion(solid, H.SAND, PowderPass.POWDER_SOLID_Q, POWDER)
	w.add_portion(light, H.SAND, PowderPass.POWDER_SOLID_Q - 1, POWDER)
	w.set_ambient(solid, p)
	w.set_ambient(light, p)
	var solver := LiquidTwinSolver.new()
	solver.setup(w.width, w.height, p, 42)
	solver.run_substeps(0, 1)
	var t := _tick(w, p, solver)
	var rested: Array[int] = [solver.substeps_run(), solver.substeps_skipped()]
	t.run_tick()
	var mask := t.bridge.obstacle_mask.duplicate()
	var ones := L.sum_of(mask)
	var first: Array[int] = [w.settled[solid], w.settled[light], mask[solid], mask[light], ones, 1 if solver.state.obstacle == mask else 0]
	t.run_substeps(0, 1)
	var after_first: Array[int] = [solver.substeps_run(), solver.substeps_skipped()]
	t.run_tick()
	t.run_substeps(0, 1)
	var after_second: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), L.sum_of(t.bridge.obstacle_mask),
		1 if t.bridge.obstacle_mask == mask else 0]
	var ok := (rested == [1, 0] and first == [1, 1, 1, 0, 29, 1] and after_first == [2, 0] and after_second == [2, 1, 29, 1])
	var msg := ("expected [run, skipped] = [1, 0] before tick 0, [settled 51, settled 52, mask 51, mask 52, ones, the twin's "
		+ "mask equal] = [1, 1, 1, 0, 29, 1] after it, [2, 0] after one substep, and [run, skipped, ones, the mask unchanged] "
		+ "= [2, 1, 29, 1] after tick 1 and one substep; got %s, %s, %s, %s") % [
			str(rested), str(first), str(after_first), str(after_second)]
	return H.result("bridge_apply_mask_from_settled_powder", ok, msg)


static func _test_kind_agrees() -> Dictionary:
	## R51 as tightened by R60: the world stores no kind, a portion's kind
	## is its substance's phase, and the build asserts
	## LiquidBridge.kind_agrees for every entry it enters. The predicate is
	## true exactly when the kind is the one the phase gives: KIND_LIQUID
	## (0) for a liquid-phase substance, KIND_GAS (1) for a gas-phase one,
	## KIND_SEDIMENT (2) for a powder-phase one; no kind agrees with a
	## solid-phase substance and no value outside the three agrees with
	## anything. The fixture's substances 1 to 8 have the phases gas (air),
	## powder (sand), powder (ash), liquid (water), gas (steam), solid
	## (iron), powder (gravel) and liquid (mercury), SubstanceDef.Phase 3,
	## 1, 1, 2, 3, 0, 1, 2: each of the four phases. The table below holds,
	## per substance, whether it agrees with the kinds -1, 0, 1, 2 and 3: a
	## gas phase [0, 0, 1, 0, 0], a powder phase [0, 0, 0, 1, 0], a liquid
	## phase [0, 1, 0, 0, 0], the solid phase [0, 0, 0, 0, 0]: 7 cells of
	## 40 true.
	## Break: leave KIND_LIQUID to every phase that is neither gas nor
	## powder (R51's reading: iron then agrees with kind 0), judge the gas
	## and sediment kinds alone (water, mercury and iron then agree with -1
	## and 3), swap two phases' kinds, drop a phase's pair (it agrees with
	## nothing), or let a phase without a pair agree (iron with every
	## value).
	var p := L.props()
	var kinds: Array[int] = [-1, KIND_LIQUID, KIND_GAS, KIND_SEDIMENT, 3]
	var phases: Array[int] = []
	var got: Array[int] = []
	for sub in range(1, 9):
		phases.append(p.phase[sub])
		for kind in kinds:
			got.append(1 if LiquidBridge.kind_agrees(p, sub, kind) else 0)
	var want_phases: Array[int] = [3, 1, 1, 2, 3, 0, 1, 2]
	var want: Array[int] = [
		0, 0, 1, 0, 0,
		0, 0, 0, 1, 0,
		0, 0, 0, 1, 0,
		0, 1, 0, 0, 0,
		0, 0, 1, 0, 0,
		0, 0, 0, 0, 0,
		0, 0, 0, 1, 0,
		0, 1, 0, 0, 0,
	]
	var enums_ok := (SubstanceDef.Phase.SOLID == 0 and SubstanceDef.Phase.POWDER == 1 and SubstanceDef.Phase.LIQUID == 2
		and SubstanceDef.Phase.GAS == 3 and kinds == [-1, 0, 1, 2, 3])
	var ok := enums_ok and phases == want_phases and got == want
	var msg := ("expected the phases %s of substances 1 to 8 and, per substance, [agrees with kind -1, 0, 1, 2, 3] as "
		+ "%s; got the enums as expected: %s, phases %s, %s") % [
			str(want_phases), str(want), str(enums_ok), str(phases), str(got)]
	return H.result("bridge_kind_agrees", ok, msg)


static func _test_build_sky_slot_leaves_the_world() -> Dictionary:
	## Ruling R76 (core 6.5.7 extended to the solver's matter; design 7.4
	## step 3): the sky is the world's boundary, so a merge slot of a sky
	## cell enters nothing. Its amount and its energy sum are booked in the
	## bridge ledger's sky figures and a remove of the slot's whole amount
	## is queued, which the tick's apply sends: the solver's particles of
	## that key in the cell die. The sky world with (3, 2) = 19 a pool cell
	## (water ONE at 4_800_512, no air). The twin holds two waters in the
	## sky cell (3, 0) = 3, ONE / 8 at 600_064 and ONE / 4 at 1_000_000
	## (indices 0 and 1), and eight of ONE / 8 at 600_064 in the pool cell
	## (2 to 9), which mirror its portion. The merge's slot for cell 3 is
	## water KIND_LIQUID 393_216 at 1_600_064, count 2. After the build:
	## cell 3 holds its air ONE alone at 1378, room ONE, no OWNER_LIQUID
	## portion; the ledger reads sky_out {water: 393_216} and
	## sky_energy_out 1_600_064; the queue holds the one edit [3, REMOVE,
	## water, KIND_LIQUID, 393_216, 393_216]; the pool cell reads water ONE
	## at 4_800_512 as before; no message, nothing handed; and the books
	## hold from the world before the build with the sky cell's water as
	## the previous tick's request, world + handed = start - sky out: ONE =
	## (ONE + 393_216) - 393_216 of water, and the energy likewise. The
	## apply sends that one edit (the sky cell holds no liquid, so no
	## SET_ENERGY follows the amount edit, and the pool cell's share is its
	## merge's figure): the two particles die and are compacted away, live
	## 8, the eight pool particles keep every word, the next readback has
	## no slot in cell 3 and the books hold still. Break: let the slot
	## enter (cell 3 holds water 393_216 as OWNER_LIQUID at 1_601_442), drop
	## it without booking (the identity is off by 393_216), book it and
	## queue no remove (live stays 10 and the next merge presents the slot
	## again), or remove a part of it.
	var w := _sky_world()
	var p := L.props()
	var sky := w.idx(3, 0)
	var pool := w.idx(3, 2)
	_pool_cell(w, p, pool)
	var start := _start(w, p, {H.WATER: 3 * ONE / 8})
	var start_e := H.total_energy(w) + 1_600_064
	var solver := _sky_solver(w, p)
	_particle(solver, w, sky, H.WATER, KIND_LIQUID, ONE / 8, 600_064)
	_particle(solver, w, sky, H.WATER, KIND_LIQUID, ONE / 4, 1_000_000)
	for _i in range(8):
		_particle(solver, w, pool, H.WATER, KIND_LIQUID, ONE / 8, 600_064)
	var pool_words := solver.state.particles.slice(2 * LiquidConstants.PARTICLE_WORDS)
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var messages := PackedStringArray()
	bridge.take_readback(solver)
	bridge.build(H.awake(w), messages)
	var r := bridge.readback
	var slot := r.slot_index(sky, H.WATER, KIND_LIQUID)
	var merged: Array[int] = []
	if slot >= 0:
		merged = [r.slot_amount[slot], r.slot_energy[slot], r.slot_count[slot]]
	var ledger := bridge.ledger
	var built: Array[int] = [w.count[sky], H.gas_of(w, 3, 0, H.AIR), w.energy[sky], w.room(sky), L.liquid_portions(w, sky).size(),
		int(ledger.sky_out.get(H.WATER, 0)), ledger.sky_out.size(), ledger.sky_energy_out,
		w.energy[pool], ledger.handed.size(), messages.size()]
	var queued := _edit_rows(bridge.edits)
	var books := L.books_hold(t, start, start_e)
	bridge.apply(solver, 0, CellTick.spigot_off())
	var sent := _edit_rows(bridge.sent)
	var again := solver.readback()
	var after: Array[int] = [solver.live_count(), again.slot_index(sky, H.WATER, KIND_LIQUID), H.total_amount(w, H.WATER)]
	var kept := solver.state.particles == pool_words
	var books_after := L.books_hold(t, start, start_e)
	var remove: Array[int] = [sky, REMOVE, H.WATER, KIND_LIQUID, 3 * ONE / 8, 3 * ONE / 8]
	var ok := (merged == [3 * ONE / 8, 1_600_064, 2]
		and built == [1, ONE, E_AIR, ONE, 0, 3 * ONE / 8, 1, 1_600_064, E_WATER, 0, 0]
		and queued == remove and L.liquid_portions(w, pool) == [H.WATER, ONE] and books == "ok"
		and sent == remove and after == [8, -1, ONE] and kept and books_after == "ok")
	var msg := ("expected the merge's slot [amount, energy, count] = [393216, 1600064, 2]; after the build [cell 3's count, air, "
		+ "energy, room, liquid portions; sky_out water, its keys, sky_energy_out; the pool cell's energy; handed keys; "
		+ "messages] = [1, %d, 1378, %d, 0, 393216, 1, 1600064, %d, 0, 0], the queue %s, the pool cell's water ONE and the "
		+ "books ok; after the apply the same edit sent, [live, the slot's index in the next readback, the world's water] = "
		+ "[8, -1, %d], the pool particles keeping every word and the books ok; got %s, %s, queue %s, pool %s, books %s; "
		+ "sent %s, %s, kept %s, books %s") % [
			ONE, ONE, E_WATER, str(remove), ONE, str(merged), str(built), str(queued), str(L.liquid_portions(w, pool)), books,
			str(sent), str(after), str(kept), books_after]
	return H.result("bridge_build_sky_slot_leaves_the_world", ok, msg)


static func _test_build_sky_cell_every_kind_leaves() -> Dictionary:
	## Ruling R76: every merge slot and every overflow entry of a sky cell
	## leaves the world, a bubble and sediment as liquid does, and the
	## cells beside it are built as before. The sky world; the twin holds
	## five keys in the sky cell (3, 0) = 3, one particle each: sand
	## KIND_SEDIMENT ONE / 8 at 300_031, ash KIND_SEDIMENT ONE / 8 at
	## 60_006, water KIND_LIQUID ONE / 4 at 1_200_128, a steam bubble
	## (KIND_GAS) ONE / 8 at 5000 and mercury KIND_LIQUID ONE / 8 at
	## 267_328; one more mercury of ONE / 8 at 267_328 in the sky cell (5,
	## 0) = 5; water ONE / 2 in the open cell under cell 3, (3, 1) = 11,
	## four particles of ONE / 8 at 600_064; and its escaped sums carry air
	## ONE / 16 at 100 for cell 3. The merge gives cell 3 the four slots
	## sand, ash, water and steam in id order and the fifth key, mercury,
	## as an overflow entry, and cell 5 a mercury slot. After the build:
	## cell 3 holds one portion, its air, 17 * ONE / 16 at 1478 (the
	## escaped air is credited to the atmosphere as in any cell), and no
	## OWNER_LIQUID portion; sky_out reads sand, ash and steam 131_072
	## each, water 262_144 and mercury 262_144 (the two cells'),
	## sky_energy_out 300_031 + 60_006 + 1_200_128 + 5000 + 2 * 267_328 =
	## 2_099_821; six removes are queued in the walk's order, cell 3's
	## slots, its overflow entry, then cell 5's slot, each of its own
	## key's whole amount in its own cell (cell 5's mercury 131_072 of
	## 131_072: the entry of cell 3 is no part of it); the fifth key is
	## logged as in any cell; cell 11 takes its slot as before, water ONE /
	## 2 as OWNER_LIQUID beside its air at 1378 + 2_400_256 = 2_401_634;
	## nothing is handed and the books hold (the twin's particles and the
	## escaped air standing as the previous tick's requests). The apply
	## sends the six removes and SET_ENERGY for cell 11 at its share,
	## mul_div(2_401_634, 536_870_912, 537_180_077) = 2_400_251 (a film's
	## first tick, as before): the six particles of the sky cells die,
	## live 4, the survivors cell 11's four at 600_065, 600_062, 600_062
	## and 600_062 (a quarter of the share each, the remainder 3 to the
	## lowest index); the next readback has no slot in cell 3 or 5 and no
	## overflow entry. A gas pass with the six sky cells listed then resets
	## cell 3 to air ONE at 1378, booking the sixteenth of air that left,
	## and the books hold with both sky terms. Break: let a bubble or a
	## sediment slot enter a sky cell (cell 3 holds an OWNER_LIQUID
	## portion), leave the overflow entry out of the walk (mercury enters
	## cell 3), count another cell's entry into a key's total (cell 5's
	## remove reads 131_072 of 262_144), keep the escaped air out of a sky
	## cell (its air reads ONE), or treat the open cell under the sky as
	## sky (cell 11 holds no water).
	var w := _sky_world()
	var p := L.props()
	var sky := w.idx(3, 0)
	var other := w.idx(5, 0)
	var under := w.idx(3, 1)
	var start := _start(w, p, {H.SAND: ONE / 8, H.ASH: ONE / 8, H.WATER: ONE / 4 + ONE / 2, H.STEAM: ONE / 8,
		H.MERCURY: ONE / 4, H.AIR: ONE / 16})
	var start_e := H.total_energy(w) + 2_099_821 + 2_400_256 + 100
	var solver := _sky_solver(w, p)
	_particle(solver, w, sky, H.SAND, KIND_SEDIMENT, ONE / 8, 300_031)
	_particle(solver, w, sky, H.ASH, KIND_SEDIMENT, ONE / 8, 60_006)
	_particle(solver, w, sky, H.WATER, KIND_LIQUID, ONE / 4, 1_200_128)
	_particle(solver, w, sky, H.STEAM, KIND_GAS, ONE / 8, 5000)
	_particle(solver, w, sky, H.MERCURY, KIND_LIQUID, ONE / 8, 267_328)
	_particle(solver, w, other, H.MERCURY, KIND_LIQUID, ONE / 8, 267_328)
	for _i in range(4):
		_particle(solver, w, under, H.WATER, KIND_LIQUID, ONE / 8, 600_064)
	_escape(solver, sky, H.AIR, ONE / 16, 100)
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var sleep := H.awake(w)
	var messages := PackedStringArray()
	bridge.take_readback(solver)
	bridge.build(sleep, messages)
	var ledger := bridge.ledger
	var left: Array[int] = [int(ledger.sky_out.get(H.SAND, 0)), int(ledger.sky_out.get(H.ASH, 0)),
		int(ledger.sky_out.get(H.WATER, 0)), int(ledger.sky_out.get(H.STEAM, 0)), int(ledger.sky_out.get(H.MERCURY, 0)),
		ledger.sky_out.size(), ledger.sky_energy_out]
	var built: Array[int] = [w.count[sky], H.gas_of(w, 3, 0, H.AIR), w.energy[sky], L.liquid_portions(w, sky).size(),
		L.liquid_portions(w, other).size(), bridge.readback.overflow.size(), w.energy[under], H.gas_of(w, 3, 1, H.AIR),
		ledger.handed.size()]
	var queued := _edit_rows(bridge.edits)
	var books := L.books_hold(t, start, start_e)
	bridge.apply(solver, 0, CellTick.spigot_off())
	var sent := _edit_rows(bridge.sent)
	var again := solver.readback()
	var after: Array[int] = [solver.live_count(), _merge_slots(again, sky).size(), _merge_slots(again, other).size(),
		again.overflow.size()]
	var survivors := _merge_slots(again, under)
	var books_applied := L.books_hold(t, start, start_e)
	t.gas.run(w, p, SKY_ROW, sleep)
	var reset: Array[int] = [H.gas_of(w, 3, 0, H.AIR), w.energy[sky], w.count[sky]]
	var books_reset := L.books_hold(t, start, start_e)
	var removes: Array[int] = [
		sky, REMOVE, H.SAND, KIND_SEDIMENT, ONE / 8, ONE / 8,
		sky, REMOVE, H.ASH, KIND_SEDIMENT, ONE / 8, ONE / 8,
		sky, REMOVE, H.WATER, KIND_LIQUID, ONE / 4, ONE / 4,
		sky, REMOVE, H.STEAM, KIND_GAS, ONE / 8, ONE / 8,
		sky, REMOVE, H.MERCURY, KIND_LIQUID, ONE / 8, ONE / 8,
		other, REMOVE, H.MERCURY, KIND_LIQUID, ONE / 8, ONE / 8,
	]
	var all_sent := removes.duplicate()
	all_sent.append_array([under, SET_ENERGY, 2_400_251, 0, 0, 0])
	var ok := (left == [ONE / 8, ONE / 8, ONE / 4, ONE / 8, ONE / 4, 5, 2_099_821]
		and built == [1, 17 * ONE / 16, 1478, 0, 0, 1, 2_401_634, ONE, 0] and queued == removes
		and messages == PackedStringArray(["tick build: cell 3 holds a fifth substance, raise MERGE_SLOTS"])
		and L.liquid_portions(w, under) == [H.WATER, ONE / 2] and books == "ok"
		and sent == all_sent and after == [4, 0, 0, 0] and survivors == [H.WATER, ONE / 2]
		and _energies(solver) == [600_065, 600_062, 600_062, 600_062] and books_applied == "ok"
		and reset == [ONE, E_AIR, 1] and books_reset == "ok")
	var msg := ("expected sky_out [sand, ash, water, steam, mercury, its keys, sky_energy_out] = [%d, %d, %d, %d, %d, 5, 2099821]; "
		+ "after the build [cell 3's count, air, energy, liquid portions; cell 5's liquid portions; overflow entries; cell "
		+ "11's energy and air; handed keys] = [1, %d, 1478, 0, 0, 1, 2401634, %d, 0], the six removes %s queued, the "
		+ "fifth-key message, cell 11's water ONE / 2 and the books ok; after the apply those edits and [11, SET_ENERGY, "
		+ "2400251, 0, 0, 0] sent, [live, cell 3's slots, cell 5's slots and the overflow entries of the next readback] = [4, "
		+ "0, 0, 0], cell 11's slot [4, %d] with the energies [600065, 600062, 600062, 600062] and the books ok; after the "
		+ "gas pass cell 3's [air, energy, count] = [%d, 1378, 1] and the books ok; got %s, %s, queue %s, messages %s, cell "
		+ "11 %s, books %s; sent %s, %s, slot %s, energies %s, books %s; %s, books %s") % [
			ONE / 8, ONE / 8, ONE / 4, ONE / 8, ONE / 4, 17 * ONE / 16, ONE, str(removes), ONE / 2, ONE, str(left), str(built),
			str(queued), str(messages), str(L.liquid_portions(w, under)), books, str(sent), str(after), str(survivors),
			str(_energies(solver)), books_applied, str(reset), books_reset]
	return H.result("bridge_build_sky_cell_every_kind_leaves", ok, msg)


static func _sky_key_scene(waters: int) -> Dictionary:
	## The sky world with `waters` waters of ONE / 8 at 600_064 in the sky
	## cell (3, 0) = 3, the k-th carrying in its first solute slot the k-th
	## of iron, ash, gravel and sand at 10 * (k + 1); one build and one
	## apply. Returns "merged", [the key's slot amount and energy, then
	## each overflow entry's cell, substance, kind, amount and energy];
	## "built", [sky_out water, sky_energy_out, cell 3's count, energy,
	## liquid portions, handed keys] after the build; "queued", the queue's
	## rows after the build; "messages", the build's; "books", the identity
	## after the build; "live", the twin's live count after the apply;
	## "books_after", the identity after the apply.
	var w := _sky_world()
	var p := L.props()
	var sky := w.idx(3, 0)
	var start := _start(w, p, {H.WATER: waters * (ONE / 8)})
	var start_e := H.total_energy(w) + waters * 600_064
	var solver := _sky_solver(w, p)
	var solutes: Array[int] = [H.IRON, H.ASH, H.GRAVEL, H.SAND]
	for k in range(waters):
		var i := _particle(solver, w, sky, H.WATER, KIND_LIQUID, ONE / 8, 600_064)
		solver.state.set_particle(i, LiquidConstants.W_SOLUTE_A, solutes[k])
		solver.state.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A, 10 * (k + 1))
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var messages := PackedStringArray()
	bridge.take_readback(solver)
	bridge.build(H.awake(w), messages)
	var r := bridge.readback
	var slot := r.slot_index(sky, H.WATER, KIND_LIQUID)
	var merged: Array[int] = []
	if slot >= 0:
		merged = [r.slot_amount[slot], r.slot_energy[slot]]
	for e in r.overflow:
		merged.append_array([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"])])
	var ledger := bridge.ledger
	var built: Array[int] = [int(ledger.sky_out.get(H.WATER, 0)), ledger.sky_energy_out, w.count[sky], w.energy[sky],
		L.liquid_portions(w, sky).size(), ledger.handed.size()]
	var queued := _edit_rows(bridge.edits)
	var books := L.books_hold(t, start, start_e)
	bridge.apply(solver, 0, CellTick.spigot_off())
	return {"merged": merged, "built": built, "queued": queued, "messages": messages, "books": books,
		"live": solver.live_count(), "books_after": L.books_hold(t, start, start_e)}


static func _test_build_sky_key_in_several_places_leaves_whole() -> Dictionary:
	## Ruling R76 where the merge reports one key of a sky cell in more
	## than one place: a particle whose solute ids fit neither of its
	## key's two solute sums is logged apart as an overflow entry
	## (LiqMerge; the chemistry design's shape) beside the slot of the
	## same key. Every place leaves, and each remove carries the key's
	## whole amount in the cell as its total, which is what LiqApply's
	## walk divides by: each remove takes its part from every particle of
	## the key that is left and then its remainder in index order, and a
	## later remove of the key finds less than its total there, the
	## removes before it having taken theirs. The scene of _sky_key_scene.
	## Two places, three waters (iron 10, ash 20, gravel 30): the slot is
	## water 262_144 at 1_200_128 (the first two, whose ids claim the
	## key's two sums) and the third is the overflow entry, 131_072 at
	## 600_064. After the build sky_out reads water 393_216 and
	## sky_energy_out 1_800_192, the queue [3, REMOVE, water, KIND_LIQUID,
	## 262_144, 393_216] and [3, REMOVE, water, KIND_LIQUID, 131_072,
	## 393_216], the entry is logged once, cell 3 holds its air alone and
	## the books hold. The apply: the first remove takes floor(131_072 *
	## 262_144 / 393_216) = 87_381 from each and the last quantum from
	## index 0 (43_690, 43_691 and 43_691 are left), the second
	## floor(43_690 * 131_072 / 393_216) = 14_563 from each and then all
	## that is left in index order: every particle is dead, live 0, and
	## the books hold. Three places, four waters (the fourth carries sand
	## 40): the slot is 262_144 at 1_200_128 again and the third and the
	## fourth are an overflow entry each, 131_072 at 600_064, so the key's
	## whole amount is 524_288. After the build sky_out reads water
	## 524_288 and sky_energy_out 2_400_256, the queue the three removes
	## of 262_144, 131_072 and 131_072, each with the total 524_288, and
	## each entry is logged. The apply: the first remove takes
	## floor(131_072 * 262_144 / 524_288) = 65_536 from each of the four,
	## its whole amount (65_536 each are left); the second floor(65_536 *
	## 131_072 / 524_288) = 16_384 from each, 65_536 in all, and its
	## remainder 65_536 in index order, all 49_152 of index 0 and 16_384
	## of index 1 (0, 32_768, 49_152 and 49_152 are left, 131_072 of the
	## total 524_288); the third floor(32_768 / 4) = 8192 and twice
	## floor(49_152 / 4) = 12_288, 32_768 in all, and its remainder 98_304
	## as all that is left, 24_576, 36_864 and 36_864: every particle is
	## dead, live 0, and the books hold. Break: give each remove its own
	## amount as its total (in the two places the first then takes
	## everything from all three, 393_216 where 262_144 was asked, and the
	## walk's asserts fail on both removes), let an overflow entry enter
	## the sky cell as in any cell (the slot's remove then takes its
	## 262_144 from every particle of the key and none dies: live 3, and 4
	## in the three places), or count a key's first overflow entry alone
	## into its total (the three places' removes read the total 393_216
	## where the key holds 524_288).
	var two := _sky_key_scene(3)
	var three := _sky_key_scene(4)
	var sky := 3
	var runs: Array[Dictionary] = [two, three]
	var entry: Array[int] = [sky, H.WATER, KIND_LIQUID, ONE / 8, 600_064]
	var expected_merged: Array[Array] = [[ONE / 4, 1_200_128], [ONE / 4, 1_200_128]]
	var expected_built: Array[Array] = [[3 * ONE / 8, 1_800_192, 1, E_AIR, 0, 0], [ONE / 2, 2_400_256, 1, E_AIR, 0, 0]]
	var expected_queue: Array[Array] = [
		[sky, REMOVE, H.WATER, KIND_LIQUID, ONE / 4, 3 * ONE / 8,
			sky, REMOVE, H.WATER, KIND_LIQUID, ONE / 8, 3 * ONE / 8],
		[sky, REMOVE, H.WATER, KIND_LIQUID, ONE / 4, ONE / 2,
			sky, REMOVE, H.WATER, KIND_LIQUID, ONE / 8, ONE / 2,
			sky, REMOVE, H.WATER, KIND_LIQUID, ONE / 8, ONE / 2],
	]
	var ok := true
	var lines := PackedStringArray()
	for k in range(2):
		var run := runs[k]
		var merged: Array[int] = run["merged"]
		var built: Array[int] = run["built"]
		var queued: Array[int] = run["queued"]
		var messages: PackedStringArray = run["messages"]
		var books: String = run["books"]
		var live: int = run["live"]
		var books_after: String = run["books_after"]
		var want_merged: Array[int] = []
		want_merged.assign(expected_merged[k])
		var want_messages := PackedStringArray()
		for _e in range(k + 1):
			want_merged.append_array(entry)
			want_messages.append("tick build: cell 3 holds a fifth substance, raise MERGE_SLOTS")
		var want_built: Array[int] = []
		want_built.assign(expected_built[k])
		var want_queue: Array[int] = []
		want_queue.assign(expected_queue[k])
		ok = (ok and merged == want_merged and built == want_built and queued == want_queue and messages == want_messages
			and books == "ok" and live == 0 and books_after == "ok")
		lines.append(("with %d waters: expected the merge's slot and overflow entries [slot amount, slot energy; each entry's "
			+ "cell, substance, kind, amount, energy] = %s; after the build [sky_out water, sky_energy_out, cell 3's count, "
			+ "energy, liquid portions, handed keys] = %s, the queue %s, the messages %s and the books ok; after the apply live "
			+ "0 and the books ok; got %s, %s, queue %s, messages %s, books %s; live %d, books %s") % [
				k + 3, str(want_merged), str(want_built), str(want_queue), str(want_messages), str(merged), str(built),
				str(queued), str(messages), books, live, books_after])
	return H.result("bridge_build_sky_key_in_several_places_leaves_whole", ok, "; ".join(lines))


static func _test_build_sky_fifth_key_in_two_entries_leaves_whole() -> Dictionary:
	## Ruling R76 where a sky cell's fifth key is reported in two overflow
	## entries and in no slot (the other half of the probe of Task 15b's
	## review that bridge_build_sky_key_in_several_places_leaves_whole
	## took its three places from). The sky world, the sky cell (3, 0) = 3
	## holding seven particles of ONE / 8 at 600_064: sand and ash as
	## sediment, water as liquid and steam as gas, the four keys of the
	## lowest ids, which take the cell's four merge slots, and three of
	## mercury, the fifth key, carrying iron 10, ash 20 and gravel 30 in
	## their first solute slot. The third mercury's id fits neither of
	## its key's two solute sums, so the scatter logs it apart, mercury
	## 131_072 at 600_064, and the compaction logs the key itself, the
	## fifth, with the other two, mercury 262_144 at 1_200_128: two
	## entries, 393_216 of mercury between them, and no slot. After the
	## build sky_out reads sand, ash, water and steam 131_072 each and
	## mercury 393_216, sky_energy_out 7 * 600_064 = 4_200_448, each
	## entry is logged, cell 3 holds its air alone, and the queue is six
	## removes: one for each slot with its own amount as its total, and
	## mercury's two, 131_072 and 262_144, each with the total 393_216,
	## the key's whole amount (LiquidBridge._merge_key_amount: the
	## entries' sum where there is no slot). The apply: the remove of
	## 131_072 takes floor(131_072 * 131_072 / 393_216) = 43_690 from each
	## of the three and its remainder 2 from index order's first (87_380,
	## 87_382 and 87_382 are left, 262_144); the remove of 262_144 takes
	## floor(87_380 * 262_144 / 393_216) = 58_253 and twice floor(87_382 *
	## 2 / 3) = 58_254, 174_761 in all, and its remainder 87_383 as all
	## that is left, 29_127, 29_128 and 29_128: every particle is dead,
	## live 0, and the books hold. Pins existing behaviour. Break: let a
	## key without a slot count its first entry alone (both removes read
	## the total 131_072; the queue is then off and the test fails before
	## the apply, where LiqApply's asserts would stop a run under -d).
	var w := _sky_world()
	var p := L.props()
	var sky := w.idx(3, 0)
	var eighth := ONE / 8
	var energy := 600_064
	var start := _start(w, p, {H.SAND: eighth, H.ASH: eighth, H.WATER: eighth, H.STEAM: eighth, H.MERCURY: 3 * eighth})
	var start_e := H.total_energy(w) + 7 * energy
	var solver := _sky_solver(w, p)
	_particle(solver, w, sky, H.SAND, KIND_SEDIMENT, eighth, energy)
	_particle(solver, w, sky, H.ASH, KIND_SEDIMENT, eighth, energy)
	_particle(solver, w, sky, H.WATER, KIND_LIQUID, eighth, energy)
	_particle(solver, w, sky, H.STEAM, KIND_GAS, eighth, energy)
	var solutes: Array[int] = [H.IRON, H.ASH, H.GRAVEL]
	for k in range(3):
		var i := _particle(solver, w, sky, H.MERCURY, KIND_LIQUID, eighth, energy)
		solver.state.set_particle(i, LiquidConstants.W_SOLUTE_A, solutes[k])
		solver.state.set_particle(i, LiquidConstants.W_SOLUTE_AMT_A, 10 * (k + 1))
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var messages := PackedStringArray()
	bridge.take_readback(solver)
	bridge.build(H.awake(w), messages)
	var r := bridge.readback
	var slots: Array[int] = []
	for k in range(LiquidConstants.MERGE_SLOTS):
		var at := sky * LiquidConstants.MERGE_SLOTS + k
		slots.append_array([r.slot_substance[at], r.slot_kind[at], r.slot_amount[at]])
	var entries: Array[int] = []
	for e in r.overflow:
		entries.append_array([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"])])
	var ledger := bridge.ledger
	var out: Array[int] = [int(ledger.sky_out.get(H.SAND, 0)), int(ledger.sky_out.get(H.ASH, 0)), int(ledger.sky_out.get(H.WATER, 0)),
		int(ledger.sky_out.get(H.STEAM, 0)), int(ledger.sky_out.get(H.MERCURY, 0)), ledger.sky_energy_out, w.count[sky], w.energy[sky],
		L.liquid_portions(w, sky).size(), ledger.handed.size()]
	var queued := _edit_rows(bridge.edits)
	var mercury_removes: Array[int] = []
	var slot_removes := 0
	for k in range(0, queued.size(), 6):
		if queued[k] == sky and queued[k + 1] == REMOVE and queued[k + 2] == H.MERCURY and queued[k + 3] == KIND_LIQUID:
			mercury_removes.append_array([queued[k + 4], queued[k + 5]])
		elif queued[k] == sky and queued[k + 1] == REMOVE and queued[k + 4] == eighth and queued[k + 5] == eighth:
			slot_removes += 1
	var books := L.books_hold(t, start, start_e)
	var queue_ok := queued.size() == 6 * 6 and slot_removes == 4 and mercury_removes == [eighth, 3 * eighth, 2 * eighth, 3 * eighth]
	var live := -1
	var books_after := "not applied, the queue is off"
	if queue_ok:
		bridge.apply(solver, 0, CellTick.spigot_off())
		live = solver.live_count()
		books_after = L.books_hold(t, start, start_e)
	var want_slots: Array[int] = [H.SAND, KIND_SEDIMENT, eighth, H.ASH, KIND_SEDIMENT, eighth, H.WATER, KIND_LIQUID, eighth,
		H.STEAM, KIND_GAS, eighth]
	var want_entries: Array[int] = [sky, H.MERCURY, KIND_LIQUID, eighth, energy, sky, H.MERCURY, KIND_LIQUID, 2 * eighth, 2 * energy]
	var want_out: Array[int] = [eighth, eighth, eighth, eighth, 3 * eighth, 7 * energy, 1, E_AIR, 0, 0]
	var want_messages := PackedStringArray(["tick build: cell 3 holds a fifth substance, raise MERGE_SLOTS",
		"tick build: cell 3 holds a fifth substance, raise MERGE_SLOTS"])
	var ok := (slots == want_slots and entries == want_entries and out == want_out and messages == want_messages
		and queue_ok and books == "ok" and live == 0 and books_after == "ok")
	var msg := ("expected the sky cell's slots [substance, kind, amount] %s and the overflow entries [cell, substance, kind, "
		+ "amount, energy] %s; after the build [sky_out sand, ash, water, steam, mercury, sky_energy_out, cell 3's count, "
		+ "energy, liquid portions, handed keys] = %s, the messages %s, six removes of which four of a slot's own amount and "
		+ "mercury's [amount, total] [%d, %d, %d, %d], and the books ok; after the apply live 0 and the books ok; got slots "
		+ "%s, entries %s, %s, messages %s, queue %s, books %s; live %d, books %s") % [
			str(want_slots), str(want_entries), str(want_out), str(want_messages), eighth, 3 * eighth, 2 * eighth, 3 * eighth,
			str(slots), str(entries), str(out), str(messages), str(queued), books, live, books_after]
	return H.result("bridge_build_sky_fifth_key_in_two_entries_leaves_whole", ok, msg)


static func _test_build_sky_cell_is_not_displaced() -> Dictionary:
	## Ruling R76: a sky cell is exempt from the build's displacement,
	## since nothing enters it. The merge closes no sky cell, so its gas
	## stays as the gas pass left it, and it stays an exit for the gas of a
	## cell the merge does close. The sky world with (4, 1), (6, 1) and (5,
	## 2) walled, so the open cell (5, 1) = 13 has one open neighbour, the
	## sky cell (5, 0) = 5 above it. The twin holds water ONE at 4_800_512
	## in three cells, one particle each: the sky cells (2, 0) = 2 and 5
	## and the open cell 13. Read as any cell, the merge would close cells
	## 2 and 5 (room ONE less ONE, liquid ONE): cell 2 would give its air
	## to the cells around it, and cell 13, its one exit closed, would keep
	## its air beside the water. Under the ruling the blob is cell 13 alone
	## and cell 5 is its exit: cell 13's air moves up whole with its energy
	## (cell 5 holds air 2 * ONE at 2756) and cell 13 takes the water, one
	## portion at 4_800_512, room 0, no gas; cell 2 keeps its air ONE at
	## 1378 and so do the cells around it, (1, 0), (3, 0) and (2, 1); no
	## sky cell holds a liquid portion; sky_out reads water 2 * ONE at
	## 9_601_024 and the queue the removes of cells 2 and 5. The books hold
	## with the twin's 3 * ONE as the previous tick's requests. After a gas
	## pass with the six sky cells listed, which resets cell 5 to air ONE
	## at 1378 and books the air that left, they hold still, and no spawn
	## request is raised (cell 13 is closed and holds no gas). Break: let a
	## sky cell join the blob (cell 2 reads no air and its neighbours
	## more), or count a sky cell the merge would close as no exit (cell 13
	## keeps its air beside the water and the gas pass raises a request).
	var w := _sky_world()
	var p := L.props()
	var walled: Array[int] = [w.idx(4, 1), w.idx(6, 1), w.idx(5, 2)]
	for cell in walled:
		_wall(w, p, cell)
	var lone := w.idx(2, 0)
	var above := w.idx(5, 0)
	var closing := w.idx(5, 1)
	var wet: Array[int] = [lone, above, closing]
	var start := _start(w, p, {H.WATER: 3 * ONE})
	var start_e := H.total_energy(w) + 3 * E_WATER
	var solver := _sky_solver(w, p)
	for cell in wet:
		_particle(solver, w, cell, H.WATER, KIND_LIQUID, ONE, E_WATER)
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var sleep := H.awake(w)
	bridge.take_readback(solver)
	bridge.build(sleep, PackedStringArray())
	var built: Array[int] = [H.gas_of(w, 2, 0, H.AIR), w.energy[lone], w.count[lone],
		H.gas_of(w, 1, 0, H.AIR), H.gas_of(w, 3, 0, H.AIR), H.gas_of(w, 2, 1, H.AIR),
		H.gas_of(w, 5, 0, H.AIR), w.energy[above], w.count[above],
		w.count[closing], w.gas_quantity(closing), w.room(closing), w.energy[closing],
		int(bridge.ledger.sky_out.get(H.WATER, 0)), bridge.ledger.sky_energy_out]
	var portions: Array[int] = []
	for cell in wet:
		portions.append_array(L.liquid_portions(w, cell))
	var queued := _edit_rows(bridge.edits)
	var books := L.books_hold(t, start, start_e)
	t.gas.run(w, p, SKY_ROW, sleep)
	var after: Array[int] = [H.gas_of(w, 5, 0, H.AIR), w.energy[above], w.spawn_requests.size()]
	var books_after := L.books_hold(t, start, start_e)
	var removes: Array[int] = [lone, REMOVE, H.WATER, KIND_LIQUID, ONE, ONE, above, REMOVE, H.WATER, KIND_LIQUID, ONE, ONE]
	var ok := (built == [ONE, E_AIR, 1, ONE, ONE, ONE, 2 * ONE, 2756, 1, 1, 0, 0, E_WATER, 2 * ONE, 2 * E_WATER]
		and portions == [H.WATER, ONE] and queued == removes and books == "ok"
		and after == [ONE, E_AIR, 0] and books_after == "ok")
	var msg := ("expected after the build [cell 2's air, energy, count; the air of (1, 0), (3, 0) and (2, 1); cell 5's air, energy, "
		+ "count; cell 13's count, gas, room, energy; sky_out water, sky_energy_out] = [%d, 1378, 1, %d, %d, %d, %d, 2756, 1, 1, "
		+ "0, 0, %d, %d, %d], the one liquid portion cell 13's water ONE, the queue %s and the books ok; after the gas pass "
		+ "[cell 5's air, energy, requests] = [%d, 1378, 0] and the books ok; got %s, portions %s, queue %s, books %s; %s, "
		+ "books %s") % [
			ONE, ONE, ONE, ONE, 2 * ONE, E_WATER, 2 * ONE, 2 * E_WATER, str(removes), ONE, str(built), str(portions),
			str(queued), books, str(after), books_after]
	return H.result("bridge_build_sky_cell_is_not_displaced", ok, msg)


static func _test_tick_liquid_thrown_into_sky_leaves() -> Dictionary:
	## Ruling R76 at the tick's level: liquid thrown into the sky row is
	## gone from the world and from the solver at the next hash point, and
	## the identity closes at every tick with the ledger's sky term. The
	## 8x8 cauldron (the vessel's sky row is y 0; (3, 1) = 11 is the open
	## cell under (3, 0) = 3); the twin holds three waters of ONE / 8 at
	## 600_064 at the centre of cell 11 with velocity (0, -131_072), two
	## cells a tick upward: the cell holds under half a cell, so it is AIR
	## and they fly free. Tick 0: the build enters them as water 393_216
	## beside the cell's air at 1378 + 1_800_192 = 1_801_570, the ambient
	## energy of that cell, so the heat pass moves nothing; the gas pass
	## pools the vessel's air with the sky (gas 9.1): cell 11, its room
	## 655_360 beside the water, gives 393_216 of air with its share of the
	## energy, mul_div(1_801_570, 115_937, 402_962_349) = 518 (the fine
	## masses of that air, (393_216 * 1258 * 251_658) >> 30, and of the
	## cell, 402_653_184 + 309_165), and holds air 655_360 at 1_801_052;
	## the apply sends SET_ENERGY with the liquid's share, mul_div(
	## 1_801_052, 402_653_184, 402_653_184 + 193_228) = 1_800_188. The
	## tick's twelve substeps carry the particles into the sky cell, where
	## the grid's top edge stops them: at -131_072 + 3276 k a tick in
	## substep k they rise 109_778 in twelve substeps, more than the 98_304
	## to the edge. Tick 1: the build drops cell 11's share, 1_800_188 (its
	## air keeps 864), and finds the slot in the sky cell: nothing enters;
	## sky_out reads water 393_216 and sky_energy_out 1_800_188; the apply
	## sends the one remove, [3, REMOVE, water, KIND_LIQUID, 393_216,
	## 393_216]: the world holds no water and the solver no particle.
	## Ticks 2 and 3: the sky figures are the tick's own, cleared, and
	## nothing more leaves. The books hold at the four hash points. With
	## one quantum taken from tick 1's sky figure the identity's line
	## names the term, "substance 4: world 0 + handed 0 = 0, expected start
	## 393216 + paint 0 + spigot 0 - sky net 0 - sky out 393215 = 1", and
	## so does the energy's with one quantum taken from its figure. Break:
	## leave the sky figures out of the identity, keep them across ticks
	## (tick 2's line is off by 393_216), or build the sky cell as any cell
	## (the water stays in the world at tick 1 and falls back).
	var t := L.cauldron(8, 8)
	var w := t.world
	var twin := t.solver as LiquidTwinSolver
	var under := w.idx(3, 1)
	var sky := w.idx(3, 0)
	for _i in range(3):
		L.add(twin.state, 3 * POS_ONE + HALF, POS_ONE + HALF, 0, -2 * POS_ONE, H.WATER, KIND_LIQUID, ONE / 8, 600_064)
	var amounts := _start(w, t.props, {H.WATER: 3 * ONE / 8})
	var energy := H.total_energy(w) + 1_800_192
	var books := PackedStringArray()
	var rows := []
	var sent := []
	var named := ""
	var named_energy := ""
	for tick in range(4):
		t.run_tick()
		var held := L.books_hold(t, amounts, energy)
		if held != "ok":
			books.append("tick %d: %s" % [tick, held])
		var ledger := t.bridge.ledger
		rows.append([H.total_amount(w, H.WATER), twin.live_count(), int(ledger.sky_out.get(H.WATER, 0)), ledger.sky_out.size(),
			ledger.sky_energy_out])
		sent.append(_edit_rows(t.bridge.sent))
		if tick == 1:
			ledger.sky_out[H.WATER] = 3 * ONE / 8 - 1
			named = L.books_hold(t, amounts, energy)
			ledger.sky_out[H.WATER] = 3 * ONE / 8
			ledger.sky_energy_out -= 1
			named_energy = L.books_hold(t, amounts, energy)
			ledger.sky_energy_out += 1
		var point := L.hash_point(t)
		amounts = point["amounts"]
		energy = point["energy"]
		t.run_substeps()
	var expected := [[3 * ONE / 8, 3, 0, 0, 0], [0, 0, 3 * ONE / 8, 1, 1_800_188], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
	var expected_sent := [[under, SET_ENERGY, 1_800_188, 0, 0, 0], [sky, REMOVE, H.WATER, KIND_LIQUID, 3 * ONE / 8, 3 * ONE / 8], [], []]
	var line := "substance 4: world 0 + handed 0 = 0, expected start 393216 + paint 0 + spigot 0 - sky net 0 - sky out 393215 = 1"
	var energy_named := named_energy.begins_with("energy: world ") and named_energy.contains(" - sky out 1800187 + heat ")
	var ok := rows == expected and sent == expected_sent and books.is_empty() and named == line and energy_named
	var msg := ("expected the rows [the world's water, live, sky_out water, its keys, sky_energy_out] of ticks 0 to 3 = %s, the "
		+ "edits sent %s, the books ok at the four hash points, the tampered identity's line \"%s\" and the tampered energy's "
		+ "line naming \"- sky out 1800187\"; got %s, sent %s, books %s, line \"%s\", energy line \"%s\"") % [
			str(expected), str(expected_sent), line, str(rows), str(sent), str(books), named, named_energy]
	return H.result("tick_liquid_thrown_into_sky_leaves", ok, msg)


static func _carried_scene() -> CellTick:
	## The scene of the save's tests: the 8x8 ring world whose floor cell (2,
	## 6) = 50, over the floor wall (2, 7), holds six portions, every slot
	## taken: air ONE as gas and iron ONE / 8 under five bodies' owners,
	## OWNER_BODY_BASE to OWNER_BODY_BASE + 4 (no pass moves a body's
	## portion), room 3 * ONE / 8, at ambient. The twin holds water ONE / 4 at
	## 1_000_000 at rest on the cell's floor (_film: the floor carries it) and
	## its escaped sums carry steam ONE / 8 at 5000 for the cell, set by hand
	## as the surface stage leaves them: the fixture of
	## bridge_build_overflow_logged_nothing_dropped moved to the floor, under
	## a CellTick with a bare vessel (_tick), so that a whole tick runs over
	## it. The first build refuses both: the water stays in the twin's
	## particle and the steam, gone from the twin at the readback, is carried
	## by the bridge.
	var w := _world()
	var p := L.props()
	var cell := w.idx(2, 6)
	for k in range(5):
		w.add_portion(cell, H.IRON, ONE / 8, CellWorld.OWNER_BODY_BASE + k)
	w.set_ambient(cell, p)
	var solver := _solver(w, p)
	_film(solver, w, cell, H.WATER, KIND_LIQUID, ONE / 4, 1_000_000)
	_escape(solver, cell, H.STEAM, ONE / 8, 5000)
	return _tick(w, p, solver)


static func _carried_start(t: CellTick) -> Dictionary:
	## The start of the carried scene's first identity
	## (LiquidTestHelpers.tick_booked): the scene's totals with the twin's
	## water ONE / 4 at 1_000_000 and the escaped steam ONE / 8 at 5000 as
	## the previous tick's requests.
	return {"amounts": _start(t.world, t.props, {H.WATER: ONE / 4, H.STEAM: ONE / 8}), "energy": H.total_energy(t.world) + 1_005_000}


static func _carried_rows(bridge: LiquidBridge) -> Array:
	## The bridge's carried-over portions as [cell, substance, kind, amount,
	## energy] rows, in their order.
	var rows := []
	for e in bridge.carried_over:
		rows.append([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"])])
	return rows


static func _free_two_bodies(w: CellWorld, cell: int) -> void:
	## Frees two slots of the carried scene's cell by hand: the iron of the
	## bodies OWNER_BODY_BASE + 3 and + 4 zeroed and the cell compacted, its
	## energy kept (the fixture's own edit, as
	## bridge_build_overflow_logged_nothing_dropped frees its two).
	for k in range(3, 5):
		var s := w.find_portion(cell, H.IRON, CellWorld.OWNER_BODY_BASE + k)
		w.amount[cell * CellWorld.SLOTS + s] = 0
	w.compact(cell)


static func _test_save_load_carried_over() -> Dictionary:
	## Exact P6 with ruling R46: the bridge's carried-over escaped portions
	## are the one piece of boundary state that is in neither the world nor
	## the solver at the hash point, so the bridge's save holds them and its
	## load restores them. The carried scene (_carried_scene), tick 0: the
	## build finds no slot in cell 50 for the twin's water (it stays in the
	## twin's particle, booked as handed) nor for the escaped steam, which
	## the twin's readback has already cleared: the bridge carries it,
	## carried_over = [[50, steam, KIND_GAS, 131_072, 5000]], and the world
	## holds no steam. At that hash point the tick is saved and loaded
	## (LiquidTestHelpers.loaded over a bare vessel: the world's copy, the
	## solver's save and the bridge's): the
	## continuation hashes as the save and carries the same row. Two slots
	## of cell 50 are then freed by hand in both worlds (_free_two_bodies:
	## 2 * ONE / 8 = 262_144 of iron leaves the books' start, the energy
	## stays) and each runs its substeps and tick 1, whose build enters the
	## carried steam first, as gas, and then the merge's water: both worlds
	## hold steam 131_072 (as gas; the tick's gas pass is free to move it
	## from the cell) and water 262_144, of which cell 50's liquid-owned
	## portion is 131_072 (by replay, re-taken in the settling plan's
	## amendment Task A7: under stage 14b the film does not stand whole in
	## its cell, the settle stage levelling it along the floor; under the
	## laws before it the portion was the whole 262_144), neither bridge
	## carries anything and nothing is handed, the two
	## state hashes are equal and the books hold on both at tick 1 (and on
	## the original at tick 0), chained from the save's hash point. Break:
	## a load that does not restore carried_over (the continuation's steam
	## after tick 1 is 0 where the original's is 131_072, and its identity
	## reads "substance 5: world 0 + handed 0 = 0, expected start 131072
	## ..."), or a save that drops the rows.
	var t := _carried_scene()
	var cell := t.world.idx(2, 6)
	var books := PackedStringArray()
	var point := L.tick_booked(t, _carried_start(t), books)
	var saved_rows := _carried_rows(t.bridge)
	var saved: Array[int] = [H.total_amount(t.world, H.STEAM), H.total_amount(t.world, H.WATER), t.world.count[cell]]
	var saved_hash := t.state_hash()
	var c := L.loaded(t, "", Vessel.new())
	var loaded_hash := c.state_hash()
	var loaded_rows := _carried_rows(c.bridge)
	_free_two_bodies(t.world, cell)
	_free_two_bodies(c.world, cell)
	var amounts: Dictionary = point["amounts"]
	amounts[H.IRON] = int(amounts[H.IRON]) - 2 * (ONE / 8)
	t.run_substeps()
	c.run_substeps()
	var c_books := PackedStringArray()
	L.tick_booked(t, point, books)
	L.tick_booked(c, point, c_books)
	var after: Array[int] = [H.total_amount(t.world, H.STEAM), H.total_amount(t.world, H.WATER), t.bridge.carried_over.size(),
		t.bridge.ledger.handed.size()]
	after.append_array(L.liquid_portions(t.world, cell))
	var c_after: Array[int] = [H.total_amount(c.world, H.STEAM), H.total_amount(c.world, H.WATER), c.bridge.carried_over.size(),
		c.bridge.ledger.handed.size()]
	c_after.append_array(L.liquid_portions(c.world, cell))
	var row := [[cell, H.STEAM, KIND_GAS, ONE / 8, 5000]]
	var ok := (cell == 50 and saved_rows == row and saved == [0, 0, 6] and loaded_hash == saved_hash and loaded_rows == row
		and after == [ONE / 8, ONE / 4, 0, 0, H.WATER, ONE / 8] and c_after == after and t.state_hash() == c.state_hash()
		and c.tick_index == 2 and books.is_empty() and c_books.is_empty())
	var msg := ("expected at tick 0's hash point the carried rows %s with [steam, water, cell 50's count] = [0, 0, 6], the load "
		+ "hashing as the save with the same rows, and after tick 1 [steam, water, carried, handed keys, cell 50's liquid "
		+ "portions] = [%d, %d, 0, 0, 4, %d] in both worlds, equal state hashes and the books ok on both; got rows %s, %s, "
		+ "hashes %d and %d, loaded rows %s, after %s and %s, hashes %d and %d, tick_index %d, books %s and %s") % [
			str(row), ONE / 8, ONE / 4, ONE / 8, str(saved_rows), str(saved), saved_hash, loaded_hash, str(loaded_rows), str(after),
			str(c_after), t.state_hash(), c.state_hash(), c.tick_index, str(books), str(c_books)]
	return H.result("bridge_save_load_carried_over", ok, msg)


static func _test_carried_rows_hashed() -> Dictionary:
	## Exact P7 with the liquids plan's final review (I1, 2026-12-27): the
	## state hash covers the bridge's carried rows, as it covers what waits
	## (ruling R108), since they are matter held in neither the world nor
	## the solver at the hash point. The carried scene (_carried_scene),
	## tick 0's hash point: the bridge carries the one row [cell, steam,
	## KIND_GAS, amount, energy] = [50, 5, 1, 131_072, 5000] (cell (2, 6)
	## of the 8-wide world is 6 * 8 + 2 = 50; the escaped steam ONE / 8 =
	## 2^20 / 8 = 131_072 at 5000, which the first build found no slot for)
	## and nothing waits. CellTick.state_hash folds after what waits
	## (LiquidBridge.fold_waiting) the mark CARRIED_MARK and the row's five
	## words (LiquidBridge.fold_carried), so:
	##   - the hash with the row, with its amount raised by one quantum
	##     (131_073) and with the list emptied by hand are three different
	##     numbers;
	##   - every word of the row is folded: each of its five words (cell 50,
	##     substance 5, kind 1, amount 131_072, energy 5000) raised by one in
	##     turn, the others as laid, gives a hash other than the row's (five
	##     numbers, each compared with it);
	##   - every row is folded: a second carried row beside the first (cell
	##     51, steam, KIND_GAS, 1000 at 7, a row of the same form) gives a
	##     hash other than the first row's alone and other than the second
	##     row's alone;
	##   - with nothing carried the hash is the head's (c50c3cf) form, the
	##     world's hash folded with the solver's and with what waits alone:
	##     a bridge with nothing carried folds nothing, so no hash without a
	##     carried row moves;
	##   - the two lists are not confusable: the row put in the waiting
	##     list with none carried (folds [waiting_first, row]) hashes
	##     otherwise than the row carried with none waiting ([-1, row]),
	##     and the row both waiting and carried ([waiting_first, row, -1,
	##     row]) otherwise than the row waiting twice with none carried
	##     ([waiting_first, row, row], the same words as the former but for
	##     the mark);
	##   - the lists restored give the first hash again, and the tick saved
	##     and loaded at that point (LiquidTestHelpers.loaded over a bare
	##     vessel) hashes as it does.
	## Break: leave the carried rows out of the hash (the three hashes are
	## one number), leave the mark out (the row waiting and carried hashes
	## as the row waiting twice), leave any one of the row's five words out
	## of the fold (that word raised hashes as the row), fold the first row
	## alone (the two rows hash as the first alone), or fold the mark for an
	## empty list (the hash with nothing carried is not the head's).
	var t := _carried_scene()
	var books := PackedStringArray()
	L.tick_booked(t, _carried_start(t), books)
	var rows := _carried_rows(t.bridge)
	var waited := t.bridge.waiting.size()
	var head := t.bridge.fold_waiting(FixedMath.fnv1a64(t.world.state_hash(), t.solver.state_hash()))
	var with_row := t.state_hash()
	var kept := t.bridge.carried_over
	var waits := t.bridge.waiting
	var row: Dictionary = kept[0]
	row["amount"] = int(row["amount"]) + 1
	var raised := t.state_hash()
	row["amount"] = int(row["amount"]) - 1
	var words_raised: Array[int] = []
	for key: String in ["cell", "substance", "kind", "amount", "energy"]:
		row[key] = int(row[key]) + 1
		words_raised.append(t.state_hash())
		row[key] = int(row[key]) - 1
	var each_word := true
	for h: int in words_raised:
		each_word = each_word and h != with_row
	var second := {"cell": 51, "substance": H.STEAM, "kind": KIND_GAS, "amount": 1000, "energy": 7}
	var both_rows: Array[Dictionary] = [row, second]
	t.bridge.carried_over = both_rows
	var with_both := t.state_hash()
	var second_alone: Array[Dictionary] = [second]
	t.bridge.carried_over = second_alone
	var with_second := t.state_hash()
	t.bridge.carried_over = kept
	var none: Array[Dictionary] = []
	t.bridge.carried_over = none
	var emptied := t.state_hash()
	var one_row: Array[Dictionary] = [row]
	t.bridge.waiting = one_row
	var waiting_alone := t.state_hash()
	t.bridge.carried_over = kept
	var waiting_and_carried := t.state_hash()
	var two_rows: Array[Dictionary] = [row, row]
	t.bridge.waiting = two_rows
	t.bridge.carried_over = none
	var waiting_twice := t.state_hash()
	t.bridge.waiting = waits
	t.bridge.carried_over = kept
	var restored := t.state_hash()
	var c := L.loaded(t, "", Vessel.new())
	var loaded := c.state_hash()
	var loaded_rows := _carried_rows(c.bridge)
	var expected_rows := [[50, H.STEAM, KIND_GAS, ONE / 8, 5000]]
	var ok := (rows == expected_rows and H.STEAM == 5 and KIND_GAS == 1 and ONE / 8 == 131_072 and waited == 0
		and with_row != raised and with_row != emptied and raised != emptied and emptied == head
		and words_raised.size() == 5 and each_word and with_both != with_row and with_both != with_second
		and waiting_alone != with_row and waiting_and_carried != waiting_twice
		and restored == with_row and loaded == with_row and loaded_rows == expected_rows and books.is_empty())
	var msg := ("expected at tick 0's hash point the carried rows %s and nothing waiting, the hashes with the row, with its "
		+ "amount raised by 1 and with the list emptied three different numbers, the emptied one the head's form, each of the "
		+ "row's five words raised by 1 hashing otherwise than the row, the two rows otherwise than either alone, the row "
		+ "waiting alone not hashing as the row carried alone, the row waiting and carried not as the row waiting twice, the "
		+ "lists restored and the loaded copy hashing as the first, and the books ok; got rows %s, %d waiting, hashes %d, %d "
		+ "and %d, the head's form %d, the five words raised %s, the two rows %d against the first %d and the second %d, "
		+ "waiting alone %d, waiting and carried %d against waiting twice %d, restored %d, "
		+ "loaded %d with rows %s, books %s") % [
			str(expected_rows), str(rows), waited, with_row, raised, emptied, head, str(words_raised), with_both, with_row,
			with_second, waiting_alone, waiting_and_carried, waiting_twice, restored, loaded, str(loaded_rows), str(books)]
	return H.result("bridge_carried_rows_hashed", ok, msg)


static func _test_load_uploads_mask() -> Dictionary:
	## Ruling R46: the obstacle mask is not saved. At the hash point it is a
	## function of the world (nothing changes the world between the apply
	## and the hash point), so the load forms it again by the apply's rule
	## (design 6.8: a wall, or settled powder at or above POWDER_SOLID_Q) and
	## uploads it: a freshly set-up solver holds no obstacle, and the save
	## tick's substeps run before the next apply. The scene of
	## bridge_apply_mask_from_settled_powder (sand ONE / 2 in cell 51 and ONE
	## / 2 - 1 in cell 52 on the floor row of the 8x8 ring world), tick 0:
	## the powder pass settles both and the apply uploads the mask, 1 on the
	## 28 ring cells and on cell 51, 29 ones. Saved there and loaded
	## (LiquidTestHelpers.loaded): the new twin held no obstacle before the load (0 ones);
	## after it, before any apply, the continuation's bridge holds the saved
	## run's mask (29 ones, 1 on cell 51 and 0 on cell 52: the settled flag
	## came with the world's copy) and so does its twin. With the bridge's
	## load left out (the loader's "bridge") the new twin holds no obstacle and
	## the new bridge an empty mask: the vacuity of the two equalities. Each
	## then runs its substeps and tick 1: the masks stay equal at 29 ones
	## and the state hashes are equal. Break: a load that restores
	## carried_over alone (the new twin's obstacles stay 0: on the golden
	## scene's save at tick 7 the liquid then crosses the wall in the save
	## tick's substeps and liquids_save_load_mid_run ends at another hash),
	## a load that uploads the walls alone (28 ones), or one that uploads
	## without keeping the mask as the bridge's (the bridge's reads 0 ones,
	## and the handoff pass of the next tick would rest nothing).
	var w := _world()
	var p := L.props()
	var solid := w.idx(3, 6)
	var light := w.idx(4, 6)
	w.add_portion(solid, H.SAND, PowderPass.POWDER_SOLID_Q, POWDER)
	w.add_portion(light, H.SAND, PowderPass.POWDER_SOLID_Q - 1, POWDER)
	w.set_ambient(solid, p)
	w.set_ambient(light, p)
	var solver := LiquidTwinSolver.new()
	solver.setup(w.width, w.height, p, 42)
	var t := _tick(w, p, solver)
	t.run_tick()
	var mask := t.bridge.obstacle_mask.duplicate()
	var bare := L.loaded(t, "bridge", Vessel.new())
	var bare_twin := bare.solver as LiquidTwinSolver
	var unloaded: Array[int] = [L.sum_of(bare_twin.state.obstacle), L.sum_of(bare.bridge.obstacle_mask)]
	var c := L.loaded(t, "", Vessel.new())
	var twin := c.solver as LiquidTwinSolver
	var loaded: Array[int] = [L.sum_of(mask), L.sum_of(c.bridge.obstacle_mask), c.bridge.obstacle_mask[solid], c.bridge.obstacle_mask[light],
		1 if c.bridge.obstacle_mask == mask else 0, 1 if twin.state.obstacle == mask else 0, 1 if solver.state.obstacle == mask else 0]
	var loaded_hash := c.state_hash()
	var saved_hash := t.state_hash()
	t.run_substeps()
	c.run_substeps()
	t.run_tick()
	c.run_tick()
	var after: Array[int] = [L.sum_of(c.bridge.obstacle_mask), 1 if c.bridge.obstacle_mask == t.bridge.obstacle_mask else 0,
		1 if twin.state.obstacle == solver.state.obstacle else 0]
	var ok := (unloaded == [0, 0] and loaded == [29, 29, 1, 0, 1, 1, 1] and loaded_hash == saved_hash and after == [29, 1, 1]
		and t.state_hash() == c.state_hash())
	var msg := ("expected [the new twin's ones, the new bridge's ones] = [0, 0] without the bridge's load, [the saved mask's "
		+ "ones, the loaded bridge's ones, its entries for cells 51 and 52, the bridge's mask equal, the new twin's equal, the "
		+ "saved twin's equal] = [29, 29, 1, 0, 1, 1, 1] after it, the load hashing as the save, and after tick 1 [ones, the "
		+ "masks equal, the twins' obstacles equal] = [29, 1, 1] with equal state hashes; got %s, %s, hashes %d and %d, %s, "
		+ "hashes %d and %d") % [str(unloaded), str(loaded), saved_hash, loaded_hash, str(after), t.state_hash(), c.state_hash()]
	return H.result("bridge_load_uploads_mask", ok, msg)


static func _set_first_amount(rows: Array, amount: int) -> void:
	## Sets the amount of the first row of a list of carried rows, when it
	## has one: a list a broken save left empty has none to change, and the
	## test's rows then tell.
	if not rows.is_empty():
		(rows[0] as Dictionary)["amount"] = amount


static func _test_save_is_a_copy() -> Dictionary:
	## Ruling R46: the bridge's save is {"carried_over": a deep copy of the
	## carried rows} with what waits for the particle pool (ruling R108 of
	## 2026-11-11: "waiting", the spawn entries the pool may have refused,
	## and "waiting_first"; none here, and test_liquid_pool.gd holds them)
	## and the count of entries the last apply held sure of a slot (ruling
	## R159 of 2026-11-15: "sure"; test_liquid_lost.gd holds what it is
	## for) and nothing else, and the load takes a deep copy of the
	## data, so a save, the bridge it was taken from and a bridge loaded
	## from it share nothing. The carried scene after tick 0 (one carried
	## row, [50, steam, KIND_GAS, 131_072, 5000]). The save's keys are
	## ["carried_over", "waiting", "waiting_first", "sure"] and its one carried
	## entry holds the row's five fields. (a)
	## The save is changed, its row's amount set to 7 and a second row
	## appended: the bridge still carries the one row. (b) A second save is
	## taken and the bridge is changed, its row's amount set to 9 and the
	## list cleared: the second save still holds the one row. (c) A new
	## bridge is loaded from the second save (_tick over a copy of the
	## world, a new twin) and the save is changed after the load, its row's
	## amount set to 11: the loaded bridge still carries the one row at
	## 131_072. Break: return carried_over itself from save (case a reads
	## two rows, the first at 7, and b none), copy the list and not its
	## rows (a reads amount 7, b amount 9), keep the data's rows at the
	## load (c reads 11), or save no row (the shape fails and b and c read
	## none).
	var t := _carried_scene()
	var books := PackedStringArray()
	L.tick_booked(t, _carried_start(t), books)
	var row := [[t.world.idx(2, 6), H.STEAM, KIND_GAS, ONE / 8, 5000]]
	var first := t.bridge.save()
	var keys := first.keys()
	var entries: Array = first["carried_over"]
	var shape := entries.size() == 1 and (entries[0] as Dictionary).size() == 5
	_set_first_amount(entries, 7)
	entries.append({"cell": 1, "substance": H.STEAM, "kind": KIND_GAS, "amount": 1, "energy": 1})
	var after_a := _carried_rows(t.bridge)
	var second := t.bridge.save()
	_set_first_amount(t.bridge.carried_over, 9)
	t.bridge.carried_over.clear()
	var kept: Array = second["carried_over"]
	var after_b := []
	for e: Dictionary in kept:
		after_b.append([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"])])
	var w := CellWorld.new(t.world.width, t.world.height)
	w.copy_from(t.world)
	var c := _tick(w, t.props, _solver(w, t.props))
	c.bridge.load(second, c.solver)
	_set_first_amount(kept, 11)
	var after_c := _carried_rows(c.bridge)
	var ok := (books.is_empty() and keys == ["carried_over", "waiting", "waiting_first", "sure"] and shape and after_a == row and after_b == row
		and after_c == row)
	var msg := ("expected the save's keys [\"carried_over\", \"waiting\", \"waiting_first\", \"sure\"] with one carried entry of five fields, and the row %s still (a) on the "
		+ "bridge after the save was changed, (b) in a second save after the bridge was changed and (c) on a bridge loaded "
		+ "from that save after it was changed; got keys %s, shape %s, (a) %s, (b) %s, (c) %s, books %s") % [
			str(row), str(keys), str(shape), str(after_a), str(after_b), str(after_c), str(books)]
	return H.result("bridge_save_is_a_copy", ok, msg)


static func _test_save_load_assert_the_hash_point() -> Dictionary:
	## Ruling R46's premise (Task 16's review, minor 9): the bridge's save
	## and load are taken at the hash point, where no build stands without
	## its apply. The bridge knows that state by its flag _built, set by
	## the build and cleared by the apply, and save and load each assert
	## that it is clear. A failed assert cannot be caught, so the test
	## reads the asserting lines, as particle_amount_range_guard does: the
	## code of save and of load in src/cells/liquid_bridge.gd holds one
	## line each that asserts `not _built`, read with the static guards'
	## scanner (comments and messages left out). And the flag is what the
	## asserts take it for: on the ring world with an empty twin it is
	## clear on a new bridge, set after a build and clear again after the
	## apply, where a save is taken and loaded with no assert tripped (the
	## save's keys, carried_over with no row and, since ruling R108, what
	## waits for the particle pool, nothing, and since ruling R159 the
	## count of entries sure of a slot). Fails before the change
	## (neither function asserts the flag). Break: drop the assert from
	## either function, or let the apply leave the flag set.
	var text := FileAccess.get_file_as_string("res://src/cells/liquid_bridge.gd")
	var pattern: PackedStringArray = ["\\bassert\\(not _built\\b"]
	var in_save := TestStaticGuards.findings(L.body_of(text, "func save("), pattern, "save").size()
	var in_load := TestStaticGuards.findings(L.body_of(text, "func load("), pattern, "load").size()
	var w := _world()
	var p := L.props()
	var solver := _solver(w, p)
	var t := _tick(w, p, solver)
	var bridge := t.bridge
	var flags: Array[bool] = [bridge._built]
	bridge.take_readback(solver)
	bridge.build(H.awake(w), PackedStringArray())
	flags.append(bridge._built)
	bridge.apply(solver, 0, CellTick.spigot_off())
	flags.append(bridge._built)
	var saved := bridge.save()
	bridge.load(saved, solver)
	var rows: Array = saved["carried_over"]
	var waits: Array = saved["waiting"]
	var ok := (in_save == 1 and in_load == 1 and flags == [false, true, false] and saved.keys() == ["carried_over", "waiting", "waiting_first", "sure"]
		and rows.is_empty() and waits.is_empty() and int(saved["waiting_first"]) == 0)
	var msg := ("expected one line asserting `not _built` in save and one in load, the flag [new, after the build, after the "
		+ "apply] = [false, true, false] and the save's keys [\"carried_over\", \"waiting\", \"waiting_first\", \"sure\"] with no row, nothing waiting and 0; got %d and %d, %s, keys %s, rows %s, waiting %s") % [
			in_save, in_load, str(flags), str(saved.keys()), str(rows), str(waits)]
	return H.result("bridge_save_load_assert_the_hash_point", ok, msg)
