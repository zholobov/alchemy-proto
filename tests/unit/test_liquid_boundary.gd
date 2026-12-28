class_name TestLiquidBoundary
extends RefCounted
## Unit tests for the twin's tick boundary (liquids design 2026-11-02,
## sections 3, 4, 5, 7.2, 7.3 and 8; plan Tasks 10 and 15b; rulings R9,
## R10, R18, R75, R78 and R79 of the plan's ledger): the merge readback
## (the slots per (substance, kind) in id order, the fifth key's
## overflow, the velocity field, the escaped list, the spigot sums, the
## changed flag), the edits (the remove walk, the energy partition, the
## motion flag of R18 and the clear that the bridge's reused queue takes
## at every apply), compaction, the hashed spawns with a request above a
## cell entering as particles within a cell (R79) and the expansion
## bounded by a limit (R137), the energy partition past 63 bits (R65,
## R135), the merge and the split of design 5 with the merge's ceiling,
## the spawn amount (R78), and the amount's range guard (R75), the
## solver's readback skip, save, load and hash (P6, P7), and the sink
## credit, word 14, wherever the boundary touches a particle (settling
## design 2026-11-23, 6.9 and 6.11, with 7.3's N9 for the merge's two
## products: a mean at a merge and a mend, a copy at a split, 0 at a
## spawn, untouched by an edit, hashed and saved). Every expected
## quantum is derived by hand in its test's comment (exact T1) except a
## spawn's position and a split's axis, which FixedMath.hash32 fixes (P2)
## and the test derives through the same hash, on grids of a few cells
## (design 9). The stage tests build a LiquidState through
## LiquidTestHelpers and run the stages by hand; the solver tests drive a
## LiquidTwinSolver over the fixture's substances with the wall ring as
## its mask.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const FRAC_ONE := FixedMath.FRAC_ONE
const SPAWN := LiquidConstants.SPAWN_AMOUNT_Q
const SLOTS := LiquidConstants.MERGE_SLOTS
const LIQUID := LiquidConstants.KIND_LIQUID
const GAS := LiquidConstants.KIND_GAS
const SEDIMENT := LiquidConstants.KIND_SEDIMENT
const WORDS := LiquidConstants.PARTICLE_WORDS
const W_POS_X := LiquidConstants.W_POS_X
const W_POS_Y := LiquidConstants.W_POS_Y
const W_VEL_X := LiquidConstants.W_VEL_X
const W_VEL_Y := LiquidConstants.W_VEL_Y
const W_SUBSTANCE := LiquidConstants.W_SUBSTANCE
const W_KIND := LiquidConstants.W_KIND
const W_AMOUNT := LiquidConstants.W_AMOUNT
const W_ENERGY := LiquidConstants.W_ENERGY
const W_SOLUTE_A := LiquidConstants.W_SOLUTE_A
const W_SOLUTE_AMT_A := LiquidConstants.W_SOLUTE_AMT_A
const W_SOLUTE_B := LiquidConstants.W_SOLUTE_B
const W_SOLUTE_AMT_B := LiquidConstants.W_SOLUTE_AMT_B
const W_CARRY_X := LiquidConstants.W_CARRY_X
const W_CARRY_Y := LiquidConstants.W_CARRY_Y
const W_SINK_CREDIT := LiquidConstants.W_SINK_CREDIT
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
## A particle no clause of the boundary's walk touches when it is alone
## in its cell: no sliver (16_384 or more) and under two slivers
## (32_768), so that the lone clause of amendment 3 (S33) leaves it. The
## tests of a pool asleep through an apply lay it: a lone particle of
## the spawn amount is divided at its first boundary, which wakes the
## solver (bridge_lone_film_divided_at_first_apply).
const SMALL := 30_000
## The source of the merge and the split, for the test that reads the
## lines asserting N9 (a failed assert cannot be caught).
const MERGE_SPLIT_SOURCE := "res://src/liquids/twin/stage_merge_split.gd"


static func run_tests() -> Array:
	return [
		_test_merge_order_free(),
		_test_merge_slots_substance_order(),
		_test_merge_fifth_substance_overflows(),
		_test_merge_velocity_field(),
		_test_apply_remove_walk_quanta(),
		_test_apply_remove_share_at_the_portion_bound(),
		_test_apply_remove_dead_particle_gives_all(),
		_test_apply_set_energy_partition(),
		_test_apply_set_energy_past_63_bits(),
		_test_edits_clear_empties_every_column(),
		_test_compact_stable_prefix(),
		_test_spawn_positions_hashed(),
		_test_spawn_request_above_cell_enters_as_parts(),
		_test_spawn_expand_parts_law(),
		_test_spawn_expand_within_a_limit(),
		_test_merge_above_merges_lowest_pair(),
		_test_mend_takes_slivers_before_the_merge(),
		_test_merge_skips_a_partner_past_the_spawn_amount(),
		_test_merge_no_pair_within_spawn_amount_changes_nothing(),
		_test_merge_cell_of_a_cell_ends_with_sixteen(),
		_test_merge_count_a_neighbours_half_stays_in_its_cell(),
		_test_particle_amount_range_guard(),
		_test_split_below_halves(),
		_test_split_half_stays_in_its_cell(),
		_test_merge_escaped_list_order(),
		_test_apply_energy_edit_keeps_flag_clear(),
		_test_readback_held_flows_once(),
		_test_apply_merge_wakes_solver(),
		_test_apply_walks_sized(),
		_test_twin_save_load_hash(),
		_test_twin_hash_covers_pressure(),
		_test_credit_merge_and_mend_mean(),
		_test_credit_split_copies(),
		_test_credit_spawn_and_spigot_zero(),
		_test_credit_edits_leave_it(),
		_test_sediment_carries_no_solutes(),
		_test_scale_solute_floors(),
		_test_apply_assert_lines_guard(),
		_test_credit_hashed_and_saved(),
		_test_credit_range_merge_products(),
	]


static func _solver(w: int, h: int, run_seed: int) -> LiquidTwinSolver:
	## A w by h twin solver over the fixture's substances with the wall
	## ring (the obstacle mask of LiquidTestHelpers.state) uploaded as its
	## mask.
	var solver := LiquidTwinSolver.new()
	solver.setup(w, h, L.props(), run_seed)
	solver.set_obstacles(L.state(w, h).obstacle)
	return solver


static func _event(on: bool, x_q: int, y_q: int, vy: int, rate: int) -> Dictionary:
	## A spigot event (design 6.7) of water at (x_q, y_q), aimed (0, vy)
	## at rate per tick.
	return {"on": on, "x_q": x_q, "y_q": y_q, "vel_x_q": 0, "vel_y_q": vy, "substance": H.WATER, "rate_q": rate}


static func _off() -> Dictionary:
	## A spigot event that is off.
	return _event(false, 0, 0, 0, 0)


static func _add_at(s: LiquidState, cell_x: int, cell_y: int, sub: int, kind: int, amount: int, energy: int) -> int:
	## A particle at the centre of cell (cell_x, cell_y) with velocity 0.
	return L.add(s, cell_x * POS_ONE + HALF, cell_y * POS_ONE + HALF, 0, 0, sub, kind, amount, energy)


static func _amounts(s: LiquidState) -> Array[int]:
	## Every particle's amount in index order.
	var a: Array[int] = []
	for i in range(s.live):
		a.append(s.particle(i, W_AMOUNT))
	return a


static func _energies(s: LiquidState) -> Array[int]:
	## Every particle's energy in index order.
	var a: Array[int] = []
	for i in range(s.live):
		a.append(s.particle(i, W_ENERGY))
	return a


static func _cell_slots(r: BridgeReadback, cell: int) -> Array[int]:
	## The cell's four slots as [substance, kind, count, amount, energy]
	## in slot order, twenty ints.
	var a: Array[int] = []
	for k in range(SLOTS):
		var at := cell * SLOTS + k
		a.append_array([r.slot_substance[at], r.slot_kind[at], r.slot_count[at], r.slot_amount[at], r.slot_energy[at]])
	return a


static func _test_merge_order_free() -> Dictionary:
	## The merge is order-free (design 7.2, exact P3): the scatter into the
	## (cell, substance, kind) scratch is a sum, and the compaction walks
	## the scratch in id order, so the same particles appended in two
	## orders give equal slots and an equal overflow. On a 5x4 state, cell
	## A = (1, 1) = 6 holds six particles at its centre: water LIQUID
	## 100_000 at energy 1000 carrying the solute IRON (id 6) at 700 and
	## water LIQUID 50_000 at 500 carrying the solute ASH (id 3) at 300 in
	## its first solute slot (one key: amount 150_000, energy 1500, count 2,
	## and two solute ids met in either order, which the compaction ranks
	## by id: solute_a 3 with the amount 300, solute_b 6 with 700, in both
	## states), steam GAS 30_000
	## at 300, sand SEDIMENT 20_000 at 200, ash SEDIMENT 10_000 at 100 and
	## mercury LIQUID 40_000 at 400: five keys, so the four lowest ids take
	## the slots in id order, [(2, SEDIMENT), (3, SEDIMENT), (4, LIQUID),
	## (5, GAS)] with the amounts [20_000, 10_000, 150_000, 30_000], the
	## energies [200, 100, 1500, 300] and the counts [1, 1, 2, 1], and
	## mercury, the fifth, goes to overflow as {cell 6, substance 8, kind
	## LIQUID, amount 40_000, energy 400}. State b holds the same six
	## appended in the reverse order; every slot column, the overflow and
	## live (6) are equal between the two. Break: compact in the order of
	## first appearance (b's slots would start with mercury), keep the
	## solute ids in the order they were met (a reads [6, 700, 3, 300] and
	## b [3, 300, 6, 700]), or take the solute id from the last particle
	## seen instead of summing by id.
	var a := L.state(5, 4)
	var b := L.state(5, 4)
	var specs: Array[PackedInt32Array] = [
		PackedInt32Array([H.WATER, LIQUID, 100_000, 1000, H.IRON, 700]),
		PackedInt32Array([H.WATER, LIQUID, 50_000, 500, H.ASH, 300]),
		PackedInt32Array([H.STEAM, GAS, 30_000, 300, 0, 0]),
		PackedInt32Array([H.SAND, SEDIMENT, 20_000, 200, 0, 0]),
		PackedInt32Array([H.ASH, SEDIMENT, 10_000, 100, 0, 0]),
		PackedInt32Array([H.MERCURY, LIQUID, 40_000, 400, 0, 0]),
	]
	for k in range(specs.size()):
		_add_spec(a, specs[k])
		_add_spec(b, specs[specs.size() - 1 - k])
	var ra := LiqMerge.run(a)
	var rb := LiqMerge.run(b)
	var columns_equal := (ra.slot_substance == rb.slot_substance and ra.slot_kind == rb.slot_kind
		and ra.slot_count == rb.slot_count and ra.slot_amount == rb.slot_amount and ra.slot_energy == rb.slot_energy
		and ra.slot_solute_a == rb.slot_solute_a and ra.slot_solute_amt_a == rb.slot_solute_amt_a
		and ra.slot_solute_b == rb.slot_solute_b and ra.slot_solute_amt_b == rb.slot_solute_amt_b
		and ra.overflow == rb.overflow and ra.live == rb.live)
	var slots := _cell_slots(ra, 6)
	var expected_slots: Array[int] = [
		H.SAND, SEDIMENT, 1, 20_000, 200,
		H.ASH, SEDIMENT, 1, 10_000, 100,
		H.WATER, LIQUID, 2, 150_000, 1500,
		H.STEAM, GAS, 1, 30_000, 300,
	]
	var water_slot := 6 * SLOTS + 2
	var solutes: Array[int] = [ra.slot_solute_a[water_slot], ra.slot_solute_amt_a[water_slot],
		ra.slot_solute_b[water_slot], ra.slot_solute_amt_b[water_slot]]
	var expected_overflow: Array[Dictionary] = [{"cell": 6, "substance": H.MERCURY, "kind": LIQUID, "amount": 40_000, "energy": 400}]
	var solutes_b: Array[int] = [rb.slot_solute_a[water_slot], rb.slot_solute_amt_a[water_slot],
		rb.slot_solute_b[water_slot], rb.slot_solute_amt_b[water_slot]]
	var ok := (columns_equal and slots == expected_slots and solutes == [H.ASH, 300, H.IRON, 700] and solutes_b == solutes
		and ra.overflow == expected_overflow and ra.live == 6)
	var msg := "expected equal slot columns, overflow and live between the two orders, cell 6's slots %s, the water slot's solutes [3, 300, 6, 700] in both and the overflow %s; got equal %s, slots %s, solutes %s and %s, overflow %s, live %d and %d" % [
		str(expected_slots), str(expected_overflow), str(columns_equal), str(slots), str(solutes), str(solutes_b), str(ra.overflow), ra.live, rb.live]
	return H.result("merge_order_free", ok, msg)


static func _add_spec(s: LiquidState, spec: PackedInt32Array) -> void:
	## A particle of [substance, kind, amount, energy, solute id, solute
	## amount] at the centre of cell (1, 1), the solute in its first slot
	## when the id is above 0.
	var i := _add_at(s, 1, 1, spec[0], spec[1], spec[2], spec[3])
	if spec[4] > 0:
		s.set_particle(i, W_SOLUTE_A, spec[4])
		s.set_particle(i, W_SOLUTE_AMT_A, spec[5])


static func _test_merge_slots_substance_order() -> Dictionary:
	## The slots are keyed by (substance, kind) in substance-id order then
	## kind order (design 7.2, exact P3), an empty slot's substance 0, and
	## the readback's helpers read them. On a 5x4 state, cell B = (2, 1) = 7
	## holds, appended in this order, water LIQUID SPAWN_AMOUNT_Q at energy
	## 10, steam GAS SPAWN_AMOUNT_Q at 20, sand SEDIMENT SPAWN_AMOUNT_Q at
	## 30 and sand LIQUID 1000 at 40 (the brief's three ids 4, 5, 2 plus
	## sand in a second kind, so the kind order within an id shows), and a
	## dead water (amount 0, energy 999), which the scatter skips (ruling
	## R10). The four slots of cell 7, at 28 to 31, read [(2, LIQUID, 1,
	## 1000, 40), (2, SEDIMENT, 1, 131_072, 30), (4, LIQUID, 1, 131_072,
	## 10), (5, GAS, 1, 131_072, 20)]: the dead water adds neither to the
	## count nor to the energy. slot_index gives 28 for (7, SAND, LIQUID),
	## 29 for (7, SAND, SEDIMENT), 30 for (7, WATER, LIQUID), 31 for (7,
	## STEAM, GAS), -1 for (7, STEAM, LIQUID) and -1 for (6, WATER, LIQUID)
	## (cell 6 is empty: its four slots read substance 0). cell_fill_liquid(7)
	## is the liquid and sediment slots' sum, 1000 + 2 * 131_072 = 263_144,
	## the bubble excluded; cell_energy(7) is 100; both read 0 for cell 6.
	## The readback is 5 by 4 with live 5 (the dead slot counts until
	## compaction), 20 velocity entries per axis and 80 slot entries per
	## column; changed reads the previous substep's verdict, changed[1 -
	## flag], false here and true once that word is set by hand. Break:
	## order the slots by kind first ((2, LIQUID), (4, LIQUID), (5, GAS),
	## (2, SEDIMENT)), count a dead particle (the water slot's count 2 and
	## energy 1009), count the bubble in cell_fill_liquid (394_216), or
	## read changed from the word the next substep writes.
	var s := L.state(5, 4)
	_add_at(s, 2, 1, H.WATER, LIQUID, SPAWN, 10)
	_add_at(s, 2, 1, H.STEAM, GAS, SPAWN, 20)
	_add_at(s, 2, 1, H.SAND, SEDIMENT, SPAWN, 30)
	_add_at(s, 2, 1, H.SAND, LIQUID, 1000, 40)
	_add_at(s, 2, 1, H.WATER, LIQUID, 0, 999)
	var r := LiqMerge.run(s)
	var slots := _cell_slots(r, 7)
	var expected_slots: Array[int] = [
		H.SAND, LIQUID, 1, 1000, 40,
		H.SAND, SEDIMENT, 1, SPAWN, 30,
		H.WATER, LIQUID, 1, SPAWN, 10,
		H.STEAM, GAS, 1, SPAWN, 20,
	]
	var got: Array[int] = [
		r.slot_index(7, H.SAND, LIQUID), r.slot_index(7, H.SAND, SEDIMENT), r.slot_index(7, H.WATER, LIQUID),
		r.slot_index(7, H.STEAM, GAS), r.slot_index(7, H.STEAM, LIQUID), r.slot_index(6, H.WATER, LIQUID),
		r.cell_fill_liquid(7), r.cell_energy(7), r.cell_fill_liquid(6), r.cell_energy(6),
		r.slot_substance[24] + r.slot_substance[25] + r.slot_substance[26] + r.slot_substance[27],
		r.width, r.height, r.live, r.vel_x.size(), r.vel_y.size(), r.slot_substance.size(), r.slot_energy.size(),
		1 if r.changed else 0,
	]
	s.changed[1 - s.flag] = 1
	var again := LiqMerge.run(s)
	got.append(1 if again.changed else 0)
	var expected: Array[int] = [28, 29, 30, 31, -1, -1, 263_144, 100, 0, 0, 0, 5, 4, 5, 20, 20, 80, 80, 0, 1]
	var ok := slots == expected_slots and got == expected
	var msg := "expected cell 7's slots %s and [the six slot_index readings, cell 7's fill_liquid and energy, cell 6's, cell 6's substance sum, width, height, live, the two velocity sizes, two slot column sizes, changed before and after the verdict word is set] = %s; got %s and %s" % [
		str(expected_slots), str(expected), str(slots), str(got)]
	return H.result("merge_slots_substance_order", ok, msg)


static func _test_merge_fifth_substance_overflows() -> Dictionary:
	## A fifth key in a cell goes to the overflow list with nothing dropped
	## (design 7.2: the build step logs it and raises MERGE_SLOTS), and the
	## energy sum takes two words (design B3). On a 5x4 state, cell A = (1,
	## 1) = 6 holds mercury LIQUID 55_555 at energy 5 (appended first),
	## then sand SEDIMENT 11_111 at 1, ash SEDIMENT 22_222 at 2, water
	## LIQUID 33_333 at 3 and steam GAS 44_444 at 4: the slots take ids 2,
	## 3, 4, 5 in order, [(2, SEDIMENT, 1, 11_111, 1), (3, SEDIMENT, 1,
	## 22_222, 2), (4, LIQUID, 1, 33_333, 3), (5, GAS, 1, 44_444, 4)], and
	## the overflow holds one entry, {cell 6, substance 8, kind LIQUID,
	## amount 55_555, energy 5}; the slots' amounts plus the overflow's sum
	## to the particles' 166_665. Cell B = (2, 1) = 7 holds three waters at
	## the energies 2_147_483_647, 2_147_483_647 and 2, whose sum 2^32 =
	## 4_294_967_296 passes a word: the scratch's words at merge_index(7,
	## WATER, LIQUID) read (1, 0) after the merge (the scratch is zeroed at
	## the next merge's start, not after), and the slot's energy, joined by
	## to_i64, is 4_294_967_296 with the count 3 and the amount 3 *
	## 131_072 = 393_216. Break: drop the fifth key (the sum 111_110),
	## overflow the first key seen instead of the fifth in id order (sand),
	## or keep the energy sum in one word (the slot would read 0).
	var s := L.state(5, 4)
	_add_at(s, 1, 1, H.MERCURY, LIQUID, 55_555, 5)
	_add_at(s, 1, 1, H.SAND, SEDIMENT, 11_111, 1)
	_add_at(s, 1, 1, H.ASH, SEDIMENT, 22_222, 2)
	_add_at(s, 1, 1, H.WATER, LIQUID, 33_333, 3)
	_add_at(s, 1, 1, H.STEAM, GAS, 44_444, 4)
	_add_at(s, 2, 1, H.WATER, LIQUID, SPAWN, 2_147_483_647)
	_add_at(s, 2, 1, H.WATER, LIQUID, SPAWN, 2_147_483_647)
	_add_at(s, 2, 1, H.WATER, LIQUID, SPAWN, 2)
	var r := LiqMerge.run(s)
	var slots := _cell_slots(r, 6)
	var expected_slots: Array[int] = [
		H.SAND, SEDIMENT, 1, 11_111, 1,
		H.ASH, SEDIMENT, 1, 22_222, 2,
		H.WATER, LIQUID, 1, 33_333, 3,
		H.STEAM, GAS, 1, 44_444, 4,
	]
	var expected_overflow: Array[Dictionary] = [{"cell": 6, "substance": H.MERCURY, "kind": LIQUID, "amount": 55_555, "energy": 5}]
	var total := 0
	for k in range(SLOTS):
		total += r.slot_amount[6 * SLOTS + k]
	var over: Dictionary = r.overflow[0] if r.overflow.size() == 1 else {}
	var over_amount: int = over.get("amount", 0)
	total += over_amount
	var at := s.merge_index(7, H.WATER, LIQUID)
	var water := 7 * SLOTS
	var got: Array[int] = [total, s.merge_energy_hi[at], s.merge_energy_lo[at],
		r.slot_energy[water], r.slot_count[water], r.slot_amount[water], r.slot_substance[water], r.slot_kind[water]]
	var expected: Array[int] = [166_665, 1, 0, 4_294_967_296, 3, 393_216, H.WATER, LIQUID]
	var ok := slots == expected_slots and r.overflow == expected_overflow and got == expected
	var msg := "expected cell 6's slots %s, the overflow %s and [the amount total, cell 7's scratch energy words, its slot's energy, count, amount, substance, kind] = %s; got %s, %s and %s" % [
		str(expected_slots), str(expected_overflow), str(expected), str(slots), str(r.overflow), str(got)]
	return H.result("merge_fifth_substance_overflows", ok, msg)


static func _test_merge_velocity_field() -> Dictionary:
	## The velocity field (design 7.2): per cell the mean of its two u
	## faces and of its two v faces, each pair's sum divided by 2 by
	## orientation (design B5: the magnitude floored, the sign restored).
	## On a 4x4 state with the faces set by hand, u(1, 1) = 6 at 100, u(2,
	## 1) = 7 at 200, u(3, 1) = 8 at -5, v(1, 1) = 5 at -300, v(2, 2) = 10
	## at -5 and v(2, 3) = 14 at -6 (u(x, y) = y * 5 + x is the face left
	## of cell (x, y), v(x, y) = y * 4 + x the face above it): cell (1, 1)
	## = 5 reads vel_x = (100 + 200) / 2 = 150 and vel_y = (-300 + 0) / 2
	## = -150 (the brief's case); cell (2, 1) = 6, sharing face 7, reads
	## (200 - 5) / 2 = 195 / 2 = 97 and (0 - 5) / 2 = -2 by orientation,
	## where a floor would give -3; cell (3, 1) = 7 reads (-5 + 0) / 2 =
	## -2 and 0; cell (2, 2) = 10 reads 0 and (-5 - 6) / 2 = -11 / 2 = -5
	## (a floor -6); cell (2, 3) = 14 reads 0 and (-6 + 0) / 2 = -3; the
	## faces are shared, so cell (0, 1) = 4 reads (0 + 100) / 2 = 50 and
	## cell (1, 0) = 1 reads vel_y (0 - 300) / 2 = -150; every other cell
	## 0, so the totals are 50 + 150 + 97 - 2 = 295 and -150 - 150 - 2 - 5
	## - 3 = -310. Break: floor the sums (-3, -6 and -4 in place of -2, -5
	## and -3; the vel_y total -314), average the four faces together, or
	## index the v faces by the u stride.
	var s := L.state(4, 4)
	s.u[6] = 100
	s.u[7] = 200
	s.u[8] = -5
	s.v[5] = -300
	s.v[10] = -5
	s.v[14] = -6
	var r := LiqMerge.run(s)
	var got: Array[int] = [r.vel_x[5], r.vel_y[5], r.vel_x[6], r.vel_y[6], r.vel_x[7], r.vel_y[7],
		r.vel_x[10], r.vel_y[10], r.vel_x[14], r.vel_y[14], r.vel_x[4], r.vel_y[1],
		L.sum_of(r.vel_x), L.sum_of(r.vel_y)]
	var expected: Array[int] = [150, -150, 97, -2, -2, 0, 0, -5, 0, -3, 50, -150, 295, -310]
	var ok := got == expected
	var msg := "expected [vel_x and vel_y of cells 5, 6, 7, 10, 14, vel_x of 4, vel_y of 1, the two totals] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("merge_velocity_field", ok, msg)


static func _test_apply_remove_walk_quanta() -> Dictionary:
	## The remove walk of design 7.3 (exact R1, P3) and LiquidEdits' sort
	## and queries. On a 5x4 state, cell A = (1, 1) = 6 holds three waters
	## of 100_000 at the energies 10, 20, 30 (indices 0 to 2) and a steam
	## bubble of SPAWN_AMOUNT_Q at energy 5 (index 4), cell B = (2, 1) = 7
	## one water of 100_000 at energy 0 (index 3), and cell C = (3, 1) = 8
	## three waters of 1, 1 and 100_000 at the energies 7, 8, 9 (indices 5
	## to 7). The edits, added as set_energy(7, 1234), remove(6, WATER,
	## LIQUID, up_to 200_000, total 300_000) and remove(8, WATER, LIQUID,
	## 100_001, 100_002): add_remove returns c = min(up_to, total), 200_000
	## and 100_001 (and 300_000 for an up_to of 500_000 over 300_000, on a
	## list of its own); sort orders them by cell, [6, 7, 8] with the kinds
	## [REMOVE, SET_ENERGY, REMOVE]; cells_with_edits is [6, 7, 8];
	## has_amount_edit holds for 6 and 8 and not for 7 (an energy edit) or
	## 11 (no edit); size 3. The walk on A: each matching particle gives
	## floor(100_000 * 200_000 / 300_000) = floor(66_666.67) = 66_666,
	## 199_998 in all, and the remainder 2 is taken from index 0, the first
	## that still holds some: the amounts [33_332, 33_334, 33_334] (the
	## brief's case), the bubble untouched (a rule on substance and kind),
	## the energies kept. On C: the shares floor(1 * 100_001 / 100_002) = 0,
	## 0 and floor(100_000 * 100_001 / 100_002) = floor(99_999.00002) =
	## 99_999, so the remainder 2 is taken one quantum from index 5 (now 0:
	## dead, its energy 7 set to 0), then one from index 6 (dead, energy
	## 0), and index 7 keeps 1 at energy 9. On B the energy edit lands
	## whole: M = fine(100_000) = 100_000 * 2^40 >> 30 = 102_400_000 and
	## floor(1234 * M / M) = 1234. A REMOVE changes amounts, motion words,
	## so changed[flag] reads 1 (R18). Break: give the remainder a quantum
	## per particle in turn (A reads [33_333, 33_333, 33_334]), take it from
	## the last particle, skip a dead particle's energy, or sort by kind
	## before cell.
	var s := L.state(5, 4)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 10)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 20)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 30)
	_add_at(s, 2, 1, H.WATER, LIQUID, 100_000, 0)
	_add_at(s, 1, 1, H.STEAM, GAS, SPAWN, 5)
	_add_at(s, 3, 1, H.WATER, LIQUID, 1, 7)
	_add_at(s, 3, 1, H.WATER, LIQUID, 1, 8)
	_add_at(s, 3, 1, H.WATER, LIQUID, 100_000, 9)
	var e := LiquidEdits.new()
	e.add_set_energy(7, 1234)
	var c6 := e.add_remove(6, H.WATER, LIQUID, 200_000, 300_000)
	var c8 := e.add_remove(8, H.WATER, LIQUID, 100_001, 100_002)
	var capped := LiquidEdits.new().add_remove(6, H.WATER, LIQUID, 500_000, 300_000)
	var before := e.cell.duplicate()
	e.sort()
	var queries: Array[int] = [c6, c8, capped, e.size(),
		1 if e.has_amount_edit(6) else 0, 1 if e.has_amount_edit(7) else 0,
		1 if e.has_amount_edit(8) else 0, 1 if e.has_amount_edit(11) else 0]
	LiqCellLists.run(s)
	LiqApply.run(s, e)
	var amounts := _amounts(s)
	var energies := _energies(s)
	var expected_amounts: Array[int] = [33_332, 33_334, 33_334, 100_000, SPAWN, 0, 0, 1]
	var expected_energies: Array[int] = [10, 20, 30, 1234, 5, 0, 0, 9]
	var ok := (before == PackedInt32Array([7, 6, 8]) and e.cell == PackedInt32Array([6, 7, 8])
		and e.kind == PackedInt32Array([LiquidEdits.REMOVE, LiquidEdits.SET_ENERGY, LiquidEdits.REMOVE])
		and e.cells_with_edits() == PackedInt32Array([6, 7, 8])
		and queries == [200_000, 100_001, 300_000, 3, 1, 0, 1, 0]
		and amounts == expected_amounts and energies == expected_energies and s.changed[s.flag] == 1)
	var msg := "expected the cells [7, 6, 8] before the sort and [6, 7, 8] after with the kinds [0, 1, 0], cells_with_edits [6, 7, 8], [c for A, c for C, the capped c, size, has_amount_edit of 6, 7, 8, 11] = [200000, 100001, 300000, 3, 1, 0, 1, 0], the amounts %s, the energies %s and the flag 1; got %s, %s, kinds %s, %s, %s, %s, %s, flag %d" % [
		str(expected_amounts), str(expected_energies), str(before), str(e.cell), str(e.kind), str(e.cells_with_edits()),
		str(queries), str(amounts), str(energies), s.changed[s.flag]]
	return H.result("apply_remove_walk_quanta", ok, msg)


static func _test_apply_remove_share_at_the_portion_bound() -> Dictionary:
	## A remove's share at the portion's bound (design 7.3; the tests'
	## review of the safety item, Important 2 b): a particle gives
	## floor(amount_i * c / d), a product of its amount, at most 2^20, and
	## the remove's amount, a word: 2^45 when a particle of FRAC_ONE gives
	## to a remove of 2^25 quanta, the bound. A 5x4 state, thirty-three
	## water particles of FRAC_ONE in cell (1, 1) = 6, 34_603_008 quanta;
	## REMOVE of c = 33_554_432 of d = 34_603_008: each share is floor(2^20
	## * 2^25 / (33 * 2^20)) = floor(33_554_432 / 33) = 1_016_800 (33 *
	## 1_016_800 = 33_554_400), the remainder 32 leaves index 0, which holds
	## 1_048_576 - 1_016_800 - 32 = 31_744, and every other particle holds
	## 31_776: 31_744 + 32 * 31_776 = 1_048_576, the cell that was not
	## asked for. The bridge's own removes never show the share (a key's
	## removes ask its whole between them, and the remainder walk then
	## takes every quantum whatever the shares gave), so the share is held
	## here, on the stage, by a remove of part of a key. Break: form the
	## product in fewer than 46 bits (at 44 the share is 0, the walk takes
	## the first thirty-two particles whole and the last keeps FRAC_ONE).
	var s := L.state(5, 4)
	for _k in range(33):
		_add_at(s, 1, 1, H.WATER, LIQUID, FRAC_ONE, 0)
	var e := LiquidEdits.new()
	e.add_remove(6, H.WATER, LIQUID, CellWorld.PORTION_MAX_Q, 33 * FRAC_ONE)
	LiqCellLists.run(s)
	LiqApply.run(s, e)
	var want: Array[int] = [31_744]
	for _k in range(32):
		want.append(31_776)
	var got := _amounts(s)
	var left := 0
	for amount in got:
		left += amount
	var ok := got == want and left == FRAC_ONE and CellWorld.PORTION_MAX_Q == 33_554_432 and FRAC_ONE * CellWorld.PORTION_MAX_Q == 1 << 45
	var msg := "expected the thirty-three amounts after a remove of 33554432 of 34603008 = 31744 and thirty-two of 31776, 1048576 left; got %s, %d left" % [str(got), left]
	return H.result("apply_remove_share_at_the_portion_bound", ok, msg)


static func _test_apply_remove_dead_particle_gives_all() -> Dictionary:
	## A remove of the whole slot (design 7.3: c = min(up_to, T) is T when
	## up_to reaches it) leaves every matching particle at amount 0, dead,
	## with its energy and solute amounts 0, and compaction drops the dead
	## slots with live reduced (design 5). On a 5x4 state, cell A = (1, 1)
	## = 6 holds three waters of 100_000 at the energies 5, 6, 7, the second
	## carrying the solute IRON at 50, and cell B = (2, 1) = 7 one water of
	## 100_000 at energy 9 (index 3). add_remove(6, WATER, LIQUID,
	## 1_000_000, 300_000) returns 300_000; the walk gives floor(100_000 *
	## 300_000 / 300_000) = 100_000 per particle, every share whole and no
	## remainder: the amounts [0, 0, 0, 100_000], the energies [0, 0, 0,
	## 9], the solute amount 0 with its id kept (IRON: compaction drops the
	## slot). LiqCompact then keeps index 3 alone, at index 0, live 1 and 16
	## words, its cell 7 and its energy 9. Break: cap c under T, leave a
	## dead particle's energy, or compact by swapping the last live slot in
	## (the same here; compact_stable_prefix tells).
	var s := L.state(5, 4)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 5)
	var second := _add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 6)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 7)
	_add_at(s, 2, 1, H.WATER, LIQUID, 100_000, 9)
	s.set_particle(second, W_SOLUTE_A, H.IRON)
	s.set_particle(second, W_SOLUTE_AMT_A, 50)
	var e := LiquidEdits.new()
	var removed := e.add_remove(6, H.WATER, LIQUID, 1_000_000, 300_000)
	e.sort()
	LiqCellLists.run(s)
	LiqApply.run(s, e)
	var amounts := _amounts(s)
	var energies := _energies(s)
	var solute: Array[int] = [s.particle(second, W_SOLUTE_A), s.particle(second, W_SOLUTE_AMT_A)]
	LiqCompact.run(s)
	var got: Array[int] = [removed, s.live, s.particles.size(), s.cell_of_particle(0), s.particle(0, W_ENERGY), s.particle(0, W_AMOUNT)]
	var expected: Array[int] = [300_000, 1, 16, 7, 9, 100_000]
	var ok := (amounts == [0, 0, 0, 100_000] and energies == [0, 0, 0, 9] and solute == [H.IRON, 0] and got == expected)
	var msg := "expected the amounts [0, 0, 0, 100000], the energies [0, 0, 0, 9], the second's solute [6, 0], then [removed, live, words, the survivor's cell, energy, amount] = %s; got %s, %s, %s, %s" % [
		str(expected), str(amounts), str(energies), str(solute), str(got)]
	return H.result("apply_remove_dead_particle_gives_all", ok, msg)


static func _test_apply_set_energy_partition() -> Dictionary:
	## The energy partition of design 7.3 (exact R2): a cell's figure is
	## shared among its particles by fine thermal mass, floor(a * m_i /
	## M) with m_i = fine(amount_i, substance_i) = (amount * density_q *
	## heat_capacity_q) >> 30 on the substance table, the remainder to the
	## lowest-index particle with amount above 0, everything to it when M
	## is 0, and 0 to a dead one; the partition sums to the figure exactly.
	## Water's fine mass is amount * 2^40 >> 30 = amount * 1024, so waters
	## of 3 and 5 have the masses 3072 and 5120 in the ratio 3 to 5, M =
	## 8192. On a 5x4 state: cell A = (1, 1) = 6 holds them (indices 0, 1)
	## and set_energy(6, 1001) gives floor(1001 * 3072 / 8192) =
	## floor(375.375) = 375 and floor(1001 * 5120 / 8192) = floor(625.625)
	## = 625, 1000 in all, the remainder 1 to index 0: [376, 625] (the
	## brief's case); a second state with 1000 gives 375 and 625 exactly,
	## [375, 625]. Cell B = (2, 1) = 7 holds steam bubbles of amounts 1 and
	## 2 (indices 2, 3), whose fine masses floor to 0 (1 * 629 * 524_288 >>
	## 30 = 329_777_152 >> 30 = 0), so M = 0 and set_energy(7, 42) gives
	## everything to index 2: [42, 0]. Cell C = (3, 1) = 8 holds two dead
	## waters (amount 0) left at the energies 11 and 12 (indices 4, 5):
	## set_energy(8, 0), the figure of a cell whose liquid is gone, gives
	## none and zeroes both, [0, 0]. Cell D = (1, 2) = 11 holds a water of
	## 3 (index 6), a dead water at energy 99 (index 7) and a steam bubble
	## of 1 (index 8): M = 3072, set_energy(11, 10) gives floor(10 * 3072 /
	## 3072) = 10 to the water, 0 to the bubble (mass 0) and 0 to the dead
	## one: [10, 0, 0]. Every store is of the energy word, so changed[flag]
	## stays 0 (ruling R18). Break: round instead of floor (A reads [375,
	## 626]), give the remainder to the last particle ([375, 626]), share
	## by amount instead of fine mass (B reads [14, 28]), leave a dead
	## particle's energy (C reads [11, 12]), or set the flag on an energy
	## word.
	var s := L.state(5, 4)
	_add_at(s, 1, 1, H.WATER, LIQUID, 3, 0)
	_add_at(s, 1, 1, H.WATER, LIQUID, 5, 0)
	_add_at(s, 2, 1, H.STEAM, GAS, 1, 0)
	_add_at(s, 2, 1, H.STEAM, GAS, 2, 0)
	_add_at(s, 3, 1, H.WATER, LIQUID, 0, 11)
	_add_at(s, 3, 1, H.WATER, LIQUID, 0, 12)
	_add_at(s, 1, 2, H.WATER, LIQUID, 3, 0)
	_add_at(s, 1, 2, H.WATER, LIQUID, 0, 99)
	_add_at(s, 1, 2, H.STEAM, GAS, 1, 0)
	var e := LiquidEdits.new()
	e.add_set_energy(11, 10)
	e.add_set_energy(8, 0)
	e.add_set_energy(7, 42)
	e.add_set_energy(6, 1001)
	e.sort()
	LiqCellLists.run(s)
	LiqApply.run(s, e)
	var energies := _energies(s)
	var flag := s.changed[s.flag]
	var t := L.state(5, 4)
	_add_at(t, 1, 1, H.WATER, LIQUID, 3, 0)
	_add_at(t, 1, 1, H.WATER, LIQUID, 5, 0)
	var f := LiquidEdits.new()
	f.add_set_energy(6, 1000)
	f.sort()
	LiqCellLists.run(t)
	LiqApply.run(t, f)
	var exact := _energies(t)
	var expected: Array[int] = [376, 625, 42, 0, 0, 0, 10, 0, 0]
	var ok := energies == expected and flag == 0 and exact == [375, 625] and _amounts(s) == [3, 5, 1, 2, 0, 0, 3, 0, 1]
	var msg := "expected the energies %s with the flag 0, [375, 625] for the exact figure and the amounts untouched; got %s, flag %d, %s, amounts %s" % [
		str(expected), str(energies), flag, str(exact), str(_amounts(s))]
	return H.result("apply_set_energy_partition", ok, msg)


static func _dense_cell(energy: int) -> Array[int]:
	## The energies SET_ENERGY(DENSE_CELL, energy) leaves in the cell of
	## LiquidTestHelpers.dense_cell: thirty-three particles of Dense (the
	## registry's ceiling: density 1_999_999 ppm by heat capacity
	## 2_000_000 ppm, quanta 2_097_150 and 2^21, their product P =
	## 4_398_042_316_800), thirty-one of FRAC_ONE, one of FRAC_ONE / 2 and
	## one of FRAC_ONE / 2 + 7, 33_554_439 quanta, seven past the bound.
	## The edit is applied by LiqApply over the cell's list; the energies
	## come back in index order.
	var s := L.dense_cell()
	var e := LiquidEdits.new()
	e.add_set_energy(L.DENSE_CELL, energy)
	LiqApply.run(s, e)
	return _energies(s)


static func _dense_partition(energy: int, full: int, half: int, last: int) -> Array[int]:
	## The partition _dense_cell must leave for a figure whose three floors
	## are given: thirty-one particles at `full`, the first of them with the
	## remainder, energy less the floors' sum, then `half` and `last`.
	var remainder := energy - 31 * full - half - last
	var want: Array[int] = [full + remainder]
	for _k in range(30):
		want.append(full)
	want.append_array([half, last])
	return want


static func _test_apply_set_energy_past_63_bits() -> Dictionary:
	## SET_ENERGY's partition holds where the figure times a particle's
	## fine mass passes 63 bits (design 7.3, exact R2; rulings R65 and R135
	## of 2026-11-12): floor(a * m_i / M) by FixedMath.mul_div_wide, the
	## quotient the device's stage forms in 96 bits (liq_apply's
	## mul_div_wide), where the twin's 64-bit product wrapped. The cell of
	## _dense_cell: fine masses m = (amount * P) >> 30 with P =
	## 4_398_042_316_800, so a particle of FRAC_ONE has P >> 10 =
	## 4_294_963_200, one of FRAC_ONE / 2 has 2_147_481_600 and one of
	## FRAC_ONE / 2 + 7 has that and floor(7 * P / 2^30) = floor(28_671.97)
	## = 28_671, 2_147_510_271; M = 31 * 4_294_963_200 + 2_147_481_600 +
	## 2_147_510_271 = 137_438_851_071. A figure times 4_294_963_200 fits
	## 63 bits up to 2_147_485_696 (the product 9_223_372_036_846_387_200,
	## 8_388_608 under 2^63): a cell of Dense at the bound holds
	## 2_147_481_600 at 1024 degrees, just inside, and 2_149_578_750 at
	## 1025, past it.
	##   2_147_485_696  the floors 67_108_914, 33_554_457 and 33_554_904,
	##                  the remainder 1: the last figure mul_div carries,
	##                  the same before and after
	##   2_147_485_697  67_108_914, 33_554_457 and 33_554_905, remainder 1
	##                  (the product is 2^63 + 4_286_574_592, which wraps
	##                  in 64 bits: mul_div read -67_108_913)
	##   4_194_312_345  (2000 degrees and 12_345 more) 131_072_233,
	##                  65_536_116 and 65_536_991, remainder 15, so index 0
	##                  holds 131_072_248
	## Every floor is put to the independent big-number model
	## (BigIntHelpers.floors_to over [figure, m_i] and M); each partition
	## sums to its figure and every share is far inside a signed word.
	## Break: FixedMath.mul_div in the share (the second and third rows
	## read negative shares and the store of index 0 stops on its range).
	var rows: Array[Array] = L.DENSE_PARTITIONS.slice(0, 3)
	var masses: Array[int] = L.DENSE_MASSES
	var total := 31 * masses[0] + masses[1] + masses[2]
	var wrong := PackedStringArray()
	for row in rows:
		var figure: int = row[0]
		var want := _dense_partition(figure, row[1], row[2], row[3])
		var got := _dense_cell(figure)
		if got != want:
			wrong.append("figure %d: expected %s, got %s" % [figure, str(want), str(got)])
		for k in range(3):
			var share: int = row[1 + k]
			if not BigIntHelpers.floors_to([figure, masses[k]], total, share):
				wrong.append("figure %d: the model refuses the floor %d over the mass %d" % [figure, share, masses[k]])
	var ok := wrong.is_empty() and total == 137_438_851_071
	var msg := "expected the three partitions [figure, the floor of a full particle, of the half, of the last] as written over the mass sum 137438851071, index 0 with the remainder, each floor held by the big-number model; got the sum %d and %d wrong: %s" % [
		total, wrong.size(), "; ".join(wrong)]
	return H.result("apply_set_energy_past_63_bits", ok, msg)


static func _test_edits_clear_empties_every_column() -> Dictionary:
	## LiquidEdits.clear (the bridge's scratch: its queue and the batch it
	## sent swap at every apply, so no edits object is made per tick): every
	## column is back at no entry and the object takes the next tick's edits
	## as a new one would. One edit of each kind is queued, a remove on cell
	## 6 (add_remove(6, WATER, LIQUID, 5, 3) returns c = min(5, 3) = 3), a
	## set_energy on cell 7, a scale_solute on cell 8 and an add_solute on
	## cell 9: each of the six columns holds 4 entries, size() is 4,
	## has_amount_edit(6) is true and cells_with_edits is [6, 7, 8, 9], so
	## the batch cleared is not empty. clear() leaves the six columns at 0
	## entries, size() at 0, has_amount_edit(6) false and cells_with_edits
	## empty. Then add_remove(9, WATER, LIQUID, 2, 5) returns min(2, 5) = 2
	## and each column reads that one edit alone, the cell [9], the kind
	## [REMOVE], a = [WATER], b = [LIQUID], c = [2] and d = [5]: nothing of
	## the cleared batch stands before it. A clear of an object that holds
	## nothing leaves it at size 0. Break: clear the cell column alone
	## (size() reads 0 while the other five keep their 4 entries and the next
	## edit's operands land behind them), or leave one column out of the
	## clear (it keeps its 4 entries).
	var e := LiquidEdits.new()
	var removed := e.add_remove(6, H.WATER, LIQUID, 5, 3)
	e.add_set_energy(7, 1234)
	e.add_scale_solute(8, H.IRON, 1, 2)
	e.add_add_solute(9, H.WATER, H.IRON, 10)
	var filled: Array[int] = [removed, e.cell.size(), e.kind.size(), e.a.size(), e.b.size(), e.c.size(), e.d.size(), e.size(),
		1 if e.has_amount_edit(6) else 0]
	var filled_cells := e.cells_with_edits()
	e.clear()
	var cleared: Array[int] = [e.cell.size(), e.kind.size(), e.a.size(), e.b.size(), e.c.size(), e.d.size(), e.size(),
		1 if e.has_amount_edit(6) else 0, e.cells_with_edits().size()]
	var again := e.add_remove(9, H.WATER, LIQUID, 2, 5)
	var empty := LiquidEdits.new()
	empty.clear()
	var ok := (filled == [3, 4, 4, 4, 4, 4, 4, 4, 1] and filled_cells == PackedInt32Array([6, 7, 8, 9])
		and cleared == [0, 0, 0, 0, 0, 0, 0, 0, 0] and again == 2 and e.size() == 1
		and e.cell == PackedInt32Array([9]) and e.kind == PackedInt32Array([LiquidEdits.REMOVE])
		and e.a == PackedInt64Array([H.WATER]) and e.b == PackedInt64Array([LIQUID])
		and e.c == PackedInt64Array([2]) and e.d == PackedInt64Array([5]) and empty.size() == 0)
	var msg := ("expected [removed, the six columns' sizes, size, has_amount_edit(6)] = [3, 4, 4, 4, 4, 4, 4, 4, 1] and the cells "
		+ "[6, 7, 8, 9] before the clear, [the six columns' sizes, size, has_amount_edit(6), cells with edits] = nine zeros after "
		+ "it, then the remove returning 2 and the columns [9], [0], [%d], [%d], [2], [5] with size 1, and an empty object's clear "
		+ "at size 0; got %s, %s; %s; %d, %s, %s, %s, %s, %s, %s, size %d; %d") % [
			H.WATER, LIQUID, str(filled), str(filled_cells), str(cleared), again, str(e.cell), str(e.kind), str(e.a), str(e.b),
			str(e.c), str(e.d), e.size(), empty.size()]
	return H.result("edits_clear_empties_every_column", ok, msg)


static func _test_compact_stable_prefix() -> Dictionary:
	## Compaction (design 5, exact P3): a prefix sum over amount > 0 in
	## index order, so the survivors keep their order and a dead
	## particle's words are gone. On a 5x4 state, five waters at the
	## energies 10 to 50 and the x positions POS_ONE + 1 to POS_ONE + 5
	## (cell (1, 1)); indices 1 and 3 are set dead (amount 0): after
	## LiqCompact live is 3, the buffer 48 words, the energies [10, 30, 50]
	## and the positions [POS_ONE + 1, POS_ONE + 3, POS_ONE + 5]. A state
	## with no dead particle is unchanged (live 5, the same buffer), and
	## one whose every particle is dead empties (live 0, no word). Break:
	## swap the last live slot into a hole ([10, 50, 30]), or leave live
	## as it was.
	var s := L.state(5, 4)
	for k in range(5):
		L.add(s, POS_ONE + 1 + k, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 10 * (k + 1))
	s.set_particle(1, W_AMOUNT, 0)
	s.set_particle(3, W_AMOUNT, 0)
	LiqCompact.run(s)
	var positions: Array[int] = []
	for i in range(s.live):
		positions.append(s.particle(i, W_POS_X))
	var whole := L.state(5, 4)
	for k in range(5):
		_add_at(whole, 1, 1, H.WATER, LIQUID, SPAWN, k)
	var kept := whole.particles.duplicate()
	LiqCompact.run(whole)
	var dead := L.state(5, 4)
	_add_at(dead, 1, 1, H.WATER, LIQUID, 0, 1)
	_add_at(dead, 1, 1, H.WATER, LIQUID, 0, 2)
	LiqCompact.run(dead)
	var got: Array[int] = [s.live, s.particles.size(), whole.live, dead.live, dead.particles.size()]
	var ok := (got == [3, 48, 5, 0, 0] and _energies(s) == [10, 30, 50]
		and positions == [POS_ONE + 1, POS_ONE + 3, POS_ONE + 5] and whole.particles == kept)
	var msg := "expected [live, words, the whole state's live, the dead state's live and words] = [3, 48, 5, 0, 0] with the energies [10, 30, 50], the positions [POS_ONE + 1, +3, +5] and the whole buffer kept; got %s, %s, %s, kept %s" % [
		str(got), str(_energies(s)), str(positions), str(whole.particles == kept)]
	return H.result("compact_stable_prefix", ok, msg)


static func _test_spawn_positions_hashed() -> Dictionary:
	## The boundary's spawns (design 7.3, exact P2, P3): the sorted
	## requests are appended in order, each at the position cell_x *
	## POS_ONE + (h & 0xFFFF), cell_y * POS_ONE + ((h >> 16) & 0xFFFF) for
	## h = FixedMath.hash32(run_seed, tick, cell, k), k the request's rank
	## within its cell (each request here is within a cell, so one
	## particle; spawn_request_above_cell_enters_as_parts has the others,
	## ruling R79), with velocity 0, carries 0, solutes 0 and the
	## request's substance, kind, amount and energy; the two fractions are
	## under POS_ONE, so the particle is inside its cell. On a 4x4 state
	## with run seed 1 at tick 3, three requests: water LIQUID 1000 at
	## energy 11 and steam GAS 2000 at 22 in cell (1, 1) = 5 (ranks 0 and
	## 1), sand SEDIMENT 3000 at 33 in cell (2, 1) = 6 (rank 0): the
	## positions the test derives through the same hash for (1, 3, 5, 0),
	## (1, 3, 5, 1) and (1, 3, 6, 0), cell_of_particle 5, 5, 6, live 3, and
	## changed[flag] set (a spawn appends). An empty list appends nothing
	## and leaves the flag 0. Break: rank the requests over the whole list
	## (the second request would draw k = 1 in cell 6), hash the cell's x
	## and y apart, or give a spawn the spigot's velocity.
	var s := L.state(4, 4)
	var spawns: Array[Dictionary] = [
		{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 1000, "energy": 11},
		{"cell": 5, "substance": H.STEAM, "kind": GAS, "amount": 2000, "energy": 22},
		{"cell": 6, "substance": H.SAND, "kind": SEDIMENT, "amount": 3000, "energy": 33},
	]
	var none: Array[Dictionary] = []
	LiqSpawn.run(s, none, 3, 1)
	var flag_empty := s.changed[s.flag]
	var live_empty := s.live
	LiqSpawn.run(s, spawns, 3, 1)
	var expected: Array[int] = []
	var ranks: Array[int] = [0, 1, 0]
	for k in range(3):
		var request := spawns[k]
		var cell: int = request["cell"]
		var h := FixedMath.hash32(1, 3, cell, ranks[k])
		expected.append_array([(cell % 4) * POS_ONE + (h & 0xFFFF), (cell / 4) * POS_ONE + ((h >> 16) & 0xFFFF),
			0, 0, request["substance"], request["kind"], request["amount"], request["energy"], 0, 0, 0, 0, 0, 0, 0, 0])
	var cells: Array[int] = [s.cell_of_particle(0), s.cell_of_particle(1), s.cell_of_particle(2)]
	var ok := (flag_empty == 0 and live_empty == 0 and s.live == 3 and s.particles == PackedInt32Array(expected)
		and cells == [5, 5, 6] and s.changed[s.flag] == 1)
	var msg := "expected no spawn and the flag 0 from the empty list, then live 3, the buffer %s, the cells [5, 5, 6] and the flag 1; got flag %d, live %d, then live %d, buffer %s, cells %s, flag %d" % [
		str(expected), flag_empty, live_empty, s.live, str(s.particles), str(cells), s.changed[s.flag]]
	return H.result("spawn_positions_hashed", ok, msg)


static func _above_cell_requests() -> Array[Dictionary]:
	## The five requests of the R79 tests, in the list's order by cell: in
	## cell (1, 1) = 5 of a 4x4 state air GAS of a cell and a quantum at
	## energy 1382, then water LIQUID 1000 at 11; in cell (2, 1) = 6 steam
	## GAS of two cells at 2764; in cell (1, 2) = 9 air GAS of two cells
	## and two quanta at 2765; in cell (2, 2) = 10 water LIQUID of exactly
	## a cell at 4_800_512.
	return [
		{"cell": 5, "substance": H.AIR, "kind": GAS, "amount": FRAC_ONE + 1, "energy": 1382},
		{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 1000, "energy": 11},
		{"cell": 6, "substance": H.STEAM, "kind": GAS, "amount": 2 * FRAC_ONE, "energy": 2764},
		{"cell": 9, "substance": H.AIR, "kind": GAS, "amount": 2 * FRAC_ONE + 2, "energy": 2765},
		{"cell": 10, "substance": H.WATER, "kind": LIQUID, "amount": FRAC_ONE, "energy": 4_800_512},
	]


static func _above_cell_parts() -> Array[Array]:
	## The particles those requests enter as, [request, cell, rank,
	## substance, kind, amount, energy] in the order of the appends,
	## derived in spawn_request_above_cell_enters_as_parts' comment.
	return [
		[0, 5, 0, H.AIR, GAS, 524_289, 691],
		[0, 5, 1, H.AIR, GAS, 524_288, 691],
		[1, 5, 2, H.WATER, LIQUID, 1000, 11],
		[2, 6, 0, H.STEAM, GAS, 1_048_576, 1382],
		[2, 6, 1, H.STEAM, GAS, 1_048_576, 1382],
		[3, 9, 0, H.AIR, GAS, 699_052, 922],
		[3, 9, 1, H.AIR, GAS, 699_051, 922],
		[3, 9, 2, H.AIR, GAS, 699_051, 921],
		[4, 10, 0, H.WATER, LIQUID, 1_048_576, 4_800_512],
	]


static func _test_spawn_request_above_cell_enters_as_parts() -> Dictionary:
	## Ruling R79 (design 4 and 7.3): a spawn request of amount A above a
	## cell enters as n = (A + FRAC_ONE - 1) / FRAC_ONE particles, its
	## amount and its energy each divided in n equal parts with the odd
	## quanta one each to the lowest ranks (part k of a word W holds W / n
	## + 1 when k < W % n, else W / n), each part at the next rank of its
	## cell for its hashed position. On a 4x4 state with run seed 1 at tick
	## 3, the five requests of _above_cell_requests. Cell 5: air of
	## 1_048_577 at 1382: n = 2_097_152 / 1_048_576 = 2, the amount 524_288
	## each with one odd quantum, so 524_289 and 524_288, the energy 691
	## and 691, ranks 0 and 1; the water of 1000 at 11 after it is one
	## particle at rank 2, the rank after the parts. Cell 6: steam of
	## 2_097_152 at 2764: n = 3_145_727 / 1_048_576 = 2, two of 1_048_576
	## at 1382, ranks 0 and 1. Cell 9: air of 2_097_154 at 2765: n =
	## 3_145_729 / 1_048_576 = 3, the amount 699_051 each with one odd
	## quantum, 699_052, 699_051, 699_051, the energy 921 each with two,
	## 922, 922, 921, ranks 0 to 2. Cell 10: water of exactly FRAC_ONE at
	## 4_800_512: n = 2_097_151 / 1_048_576 = 1, one particle at rank 0, as
	## before the ruling. Nine particles in that order (_above_cell_parts),
	## each at cell_x * POS_ONE + (h & 0xFFFF), cell_y * POS_ONE + ((h >>
	## 16) & 0xFFFF) for h = FixedMath.hash32(1, 3, cell, rank), derived
	## through the same hash, with velocity 0, carries 0, solutes 0 and the
	## request's substance and kind; the parts of each request sum to its
	## amount and to its energy; live 9, the cells 5, 5, 5, 6, 6, 9, 9, 9,
	## 10, no amount above FRAC_ONE and the flag set. Break: append a
	## request whole (the append's guard refuses the three above a cell:
	## live 2, and under -d the run stops at the first), give the odd
	## quanta to the last ranks (524_288 first), divide the energy by the
	## floor alone (2765 enters as three of 921, two quanta lost), give the
	## parts of a request one rank (two particles at one position), or
	## start a cell's next request at the rank after the request before it,
	## not after its parts (the water of cell 5 at rank 1, the second
	## part's position).
	var s := L.state(4, 4)
	var spawns := _above_cell_requests()
	LiqSpawn.run(s, spawns, 3, 1)
	var expected := PackedInt32Array()
	var amount_sums: Array[int] = [0, 0, 0, 0, 0]
	var energy_sums: Array[int] = [0, 0, 0, 0, 0]
	for row: Array in _above_cell_parts():
		var request: int = row[0]
		var cell: int = row[1]
		var rank: int = row[2]
		var amount: int = row[5]
		var energy: int = row[6]
		var h := FixedMath.hash32(1, 3, cell, rank)
		expected.append_array([(cell % 4) * POS_ONE + (h & 0xFFFF), (cell / 4) * POS_ONE + ((h >> 16) & 0xFFFF),
			0, 0, int(row[3]), int(row[4]), amount, energy, 0, 0, 0, 0, 0, 0, 0, 0])
		amount_sums[request] += amount
		energy_sums[request] += energy
	var summed := true
	for k in range(spawns.size()):
		summed = summed and amount_sums[k] == int(spawns[k]["amount"]) and energy_sums[k] == int(spawns[k]["energy"])
	var cells: Array[int] = []
	var above := 0
	for i in range(s.live):
		cells.append(s.cell_of_particle(i))
		if s.particle(i, W_AMOUNT) > FRAC_ONE:
			above += 1
	var ok := (s.live == 9 and s.particles == expected and summed and cells == [5, 5, 5, 6, 6, 9, 9, 9, 10]
		and above == 0 and s.changed[s.flag] == 1)
	var msg := ("expected live 9, the buffer %s, each request's parts summing to its amount and its energy, the cells [5, 5, "
		+ "5, 6, 6, 9, 9, 9, 10], no amount above FRAC_ONE and the flag 1; got live %d, buffer %s, summed %s (amounts %s, "
		+ "energies %s), cells %s, above %d, flag %d") % [
			str(expected), s.live, str(s.particles), str(summed), str(amount_sums), str(energy_sums), str(cells), above,
			s.changed[s.flag]]
	return H.result("spawn_request_above_cell_enters_as_parts", ok, msg)


static func _entry_rows(entries: Array[Dictionary]) -> Array[int]:
	## LiqSpawn.expand's entries as [cell, substance, kind, amount, energy,
	## rank, ...] in their order; an entry with other keys than those six
	## reads as a row of -1.
	var rows: Array[int] = []
	for e in entries:
		if e.size() != 6 or not e.has_all(["cell", "substance", "kind", "amount", "energy", "rank"]):
			rows.append_array([-1, -1, -1, -1, -1, -1])
			continue
		rows.append_array([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"]), int(e["rank"])])
	return rows


static func _test_spawn_expand_parts_law() -> Dictionary:
	## LiqSpawn.expand and LiqSpawn.part_of (ruling R79): the expansion of
	## the request list into one entry per particle, {cell, substance,
	## kind, amount, energy, rank}, a pure function of the list that the
	## twin's stage runs and the GPU's driver uploads from. The parts,
	## part_of(W, n, k) = W / n + 1 when k < W % n, else W / n: 1_048_577
	## in 2 is 524_289, 524_288; 1382 in 2 is 691, 691; 2_097_154 in 3 is
	## 699_052, 699_051, 699_051; 2765 in 3 is 922, 922, 921; 1 in 2 is 1,
	## 0 (an energy under the count: its one quantum to rank 0); 0 in 3 is
	## 0, 0, 0; 5 in 1 is 5; 7 in 7 is seven of 1. The count n = (A +
	## FRAC_ONE - 1) / FRAC_ONE at its edges, one request each: amounts 1,
	## FRAC_ONE - 1 and FRAC_ONE give 1 entry, FRAC_ONE + 1 and 2 *
	## FRAC_ONE give 2, 2 * FRAC_ONE + 1 gives 3. The largest amount a word
	## holds, 2^31 - 1 = 2_147_483_647, at energy 2_830_337: n =
	## 2_148_532_222 / 1_048_576 = 2048; 2_147_483_647 = 2048 * 1_048_575 +
	## 2047, so the ranks 0 to 2046 hold 1_048_576 and rank 2047 holds
	## 1_048_575; 2_830_337 = 2048 * 1382 + 1, so rank 0 holds 1383 and the
	## others 1382; the ranks are 0 to 2047, every amount is 1 to FRAC_ONE
	## and the parts sum to the request's two figures. The five requests of
	## _above_cell_requests give _above_cell_parts' nine entries with their
	## ranks (a later request of a cell goes on from the parts' ranks; a
	## new cell starts at 0). The function is pure: the request list reads
	## the same after it, a second call gives the same entries, and the
	## empty list gives none. Break: count n = A / FRAC_ONE + 1 (exactly a
	## cell enters as two halves), or n = A / FRAC_ONE (a request under a
	## cell enters as no particle and a cell and a quantum whole), give the
	## odd quanta to the highest ranks, restart the rank at each request,
	## or write the expansion back into the request list (the list reads
	## nine entries).
	var parts: Array[int] = []
	for row: Array in [[1_048_577, 2], [1382, 2], [2_097_154, 3], [2765, 3], [1, 2], [0, 3], [5, 1], [7, 7]]:
		var whole: int = row[0]
		var count: int = row[1]
		for k in range(count):
			parts.append(LiqSpawn.part_of(whole, count, k))
	var parts_expected: Array[int] = [524_289, 524_288, 691, 691, 699_052, 699_051, 699_051, 922, 922, 921, 1, 0, 0, 0, 0, 5,
		1, 1, 1, 1, 1, 1, 1]
	var counts: Array[int] = []
	for amount: int in [1, FRAC_ONE - 1, FRAC_ONE, FRAC_ONE + 1, 2 * FRAC_ONE, 2 * FRAC_ONE + 1]:
		var one: Array[Dictionary] = [{"cell": 5, "substance": H.AIR, "kind": GAS, "amount": amount, "energy": 0}]
		counts.append(LiqSpawn.expand(one, LiqSpawn.NO_LIMIT).size())
	var word: Array[Dictionary] = [{"cell": 5, "substance": H.AIR, "kind": GAS, "amount": 2_147_483_647, "energy": 2_830_337}]
	var most := LiqSpawn.expand(word, LiqSpawn.NO_LIMIT)
	var most_amount := 0
	var most_energy := 0
	var most_ok := most.size() == 2048
	for k in range(most.size()):
		var e := most[k]
		most_amount += int(e["amount"])
		most_energy += int(e["energy"])
		most_ok = (most_ok and int(e["rank"]) == k and int(e["cell"]) == 5 and int(e["substance"]) == H.AIR and int(e["kind"]) == GAS
			and int(e["amount"]) == (1_048_576 if k < 2047 else 1_048_575) and int(e["energy"]) == (1383 if k == 0 else 1382))
	var spawns := _above_cell_requests()
	var before := spawns.duplicate(true)
	var entries := LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT)
	var again := LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT)
	var expected: Array[int] = []
	for row: Array in _above_cell_parts():
		expected.append_array([int(row[1]), int(row[3]), int(row[4]), int(row[5]), int(row[6]), int(row[2])])
	var pure := spawns.size() == 5 and spawns == before and _entry_rows(again) == _entry_rows(entries)
	var none: Array[Dictionary] = []
	var ok := (parts == parts_expected and counts == [1, 1, 1, 2, 2, 3] and most_ok and most_amount == 2_147_483_647
		and most_energy == 2_830_337 and _entry_rows(entries) == expected and pure and LiqSpawn.expand(none, LiqSpawn.NO_LIMIT).is_empty())
	var msg := ("expected the parts %s, the counts [1, 1, 1, 2, 2, 3], the word's request as 2048 entries (2047 of 1048576 "
		+ "and the last of 1048575, the first at 1383 and the others at 1382, ranks 0 to 2047) summing to 2147483647 and "
		+ "2830337, the five requests' entries [cell, substance, kind, amount, energy, rank] = %s, the list unchanged, a second "
		+ "call equal and the empty list empty; got parts %s, counts %s, the word's %s (%d entries, sums %d and %d), entries "
		+ "%s, pure %s, empty %s") % [
			str(parts_expected), str(expected), str(parts), str(counts), str(most_ok), most.size(), most_amount, most_energy,
			str(_entry_rows(entries)), str(pure), str(LiqSpawn.expand(none, LiqSpawn.NO_LIMIT).is_empty())]
	return H.result("spawn_expand_parts_law", ok, msg)


static func _limit_requests() -> Array[Dictionary]:
	## Three sorted requests, nine entries, the two above a cell each with
	## several odd quanta in its amount and in its energy: into cell 3,
	## sand as sediment, 900 at energy 9 (one part), and water as liquid, 2
	## * FRAC_ONE + 6 = 2_097_158 at 11 (three parts with two odd quanta
	## each: 699_053 at 4 twice, then 699_052 at 3); into cell 7, air as
	## gas, 4 * FRAC_ONE + 4 = 4_194_308 at 6913 (five parts with three odd
	## quanta each: 838_862 at 1383 three times, then 838_861 at 1382
	## twice).
	return [
		{"cell": 3, "substance": H.SAND, "kind": SEDIMENT, "amount": 900, "energy": 9},
		{"cell": 3, "substance": H.WATER, "kind": LIQUID, "amount": 2 * FRAC_ONE + 6, "energy": 11},
		{"cell": 7, "substance": H.AIR, "kind": GAS, "amount": 4 * FRAC_ONE + 4, "energy": 6913},
	]


static func _part_rows(entries: Array[Dictionary]) -> Array[int]:
	## Entries or requests as [cell, substance, kind, amount, energy, ...]
	## in their order, without a rank.
	var rows: Array[int] = []
	for e in entries:
		rows.append_array([int(e["cell"]), int(e["substance"]), int(e["kind"]), int(e["amount"]), int(e["energy"])])
	return rows


static func _tail_rows(spawns: Array[Dictionary], full: Array[Dictionary], limit: int) -> Array[int]:
	## What lies behind the first `limit` entries of the whole expansion
	## `full`, summed request by request as [cell, substance, kind, amount,
	## energy, ...]: the reference LiqSpawn.rest_of is held to, formed from
	## the entries themselves.
	var rows: Array[int] = []
	var at := 0
	for request in spawns:
		var parts := LiqSpawn.parts_of(int(request["amount"]))
		var amount := 0
		var energy := 0
		for k in range(maxi(at, limit), at + parts):
			amount += int(full[k]["amount"])
			energy += int(full[k]["energy"])
		if at + parts > limit:
			rows.append_array([int(request["cell"]), int(request["substance"]), int(request["kind"]), amount, energy])
		at += parts
	return rows


static func _test_spawn_expand_within_a_limit() -> Dictionary:
	## The expansion is bounded by what the pool can take (liquids design
	## 7.3; rulings R79, R108 and R137 of the plan's ledger):
	## expand(spawns, limit) forms the first `limit` entries of the whole
	## expansion and no more, and rest_of(spawns, limit) holds what lies
	## behind them without forming it, a row a request: the request whole
	## when none of its parts is within the limit, else the sum of its
	## parts past it. The three requests of _limit_requests are nine
	## entries: the sand's one (rank 0 of cell 3), the water's three (ranks
	## 1 to 3) and the air's five (ranks 0 to 4 of cell 7). For every limit
	## from 0 to 10 the entries are the first min(limit, 9) of the whole
	## list, word for word, ranks included; the rest is the tail summed
	## request by request (_tail_rows); the entries with the rest expanded
	## behind them are the whole list's parts, in order (a rest row divides
	## into the parts it was the sum of: m parts of a request of n hold
	## more than m - 1 cells, and the odd quanta stand at the lowest ranks,
	## so the tail keeps the ones it had); and the amounts and energies of
	## the two sum to the requests'. By hand: at 2 the rest is the water's
	## last two parts as one row, 699_053 + 699_052 = 1_398_105 at 4 + 3 =
	## 7 (one of the request's two odd quanta of each stays with the part
	## within), and the air whole, 4_194_308 at 6913; at 5 it is four of
	## the air's parts, 2 * 838_862 + 2 * 838_861 = 3_355_446 at 2 * 1383 +
	## 2 * 1382 = 5530 (two of its three odd quanta of each); at 9 and at
	## 10 nothing. With no limit (NO_LIMIT) the list is whole and nothing
	## lies past it: rest_of gives no row (ruling R149: the two read the
	## constant in one sense). Then the request no pool can take: 2^45
	## quanta at energy 2^33, which is 2^25 = 33_554_432 parts of FRAC_ONE
	## at 256; within a limit of 3 it is three entries and a rest of 2^45 -
	## 3 * 2^20 = 35_184_368_943_104 at 2^33 - 768 = 8_589_933_824, formed
	## in three steps where the whole list is thirty-three million
	## dictionaries (the row is asked only once the rows above held, so
	## that a regression fails here instead of stalling the suite). Break:
	## form every entry whatever the limit, stop a part early or late, keep
	## a request's rest as its whole, count at most one or two of a
	## request's odd quanta in the parts within, or give every request
	## whole as the rest past no limit.
	var spawns := _limit_requests()
	var before := spawns.duplicate(true)
	var full := LiqSpawn.expand(spawns, LiqSpawn.NO_LIMIT)
	var wrong := PackedStringArray()
	for limit in range(11):
		var got := LiqSpawn.expand(spawns, limit)
		if _entry_rows(got) != _entry_rows(full.slice(0, mini(limit, full.size()))):
			wrong.append("limit %d: the entries %s" % [limit, str(_entry_rows(got))])
		var rest := LiqSpawn.rest_of(spawns, limit)
		if _part_rows(rest) != _tail_rows(spawns, full, limit):
			wrong.append("limit %d: the rest %s, expected %s" % [limit, str(_part_rows(rest)), str(_tail_rows(spawns, full, limit))])
		var again := got.duplicate()
		again.append_array(LiqSpawn.expand(rest, LiqSpawn.NO_LIMIT))
		if _part_rows(again) != _part_rows(full):
			wrong.append("limit %d: the entries and the rest expanded are not the whole list's parts" % limit)
	var by_hand := [_part_rows(LiqSpawn.rest_of(spawns, 2)), _part_rows(LiqSpawn.rest_of(spawns, 5)), _part_rows(LiqSpawn.rest_of(spawns, 9)),
		_part_rows(LiqSpawn.rest_of(spawns, 10))]
	var want_by_hand := [[3, H.WATER, LIQUID, 1_398_105, 7, 7, H.AIR, GAS, 4_194_308, 6913], [7, H.AIR, GAS, 3_355_446, 5530], [], []]
	var whole := (full.size() == 9 and spawns == before and LiqSpawn.rest_of(spawns, LiqSpawn.NO_LIMIT).is_empty()
		and _entry_rows(full.slice(1, 4)) == [3, H.WATER, LIQUID, 699_053, 4, 1, 3, H.WATER, LIQUID, 699_053, 4, 2, 3, H.WATER, LIQUID, 699_052, 3, 3]
		and int(full[4]["amount"]) == 838_862 and int(full[6]["energy"]) == 1383 and int(full[7]["amount"]) == 838_861 and int(full[8]["energy"]) == 1382)
	var huge: Array[Dictionary] = [{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 1 << 45, "energy": 1 << 33}]
	var many: Array = []
	if wrong.is_empty() and by_hand == want_by_hand:
		many = [_entry_rows(LiqSpawn.expand(huge, 3)), _part_rows(LiqSpawn.rest_of(huge, 3)), LiqSpawn.entries_of(huge)]
	var want_many := [[5, H.WATER, LIQUID, 1_048_576, 256, 0, 5, H.WATER, LIQUID, 1_048_576, 256, 1, 5, H.WATER, LIQUID, 1_048_576, 256, 2],
		[5, H.WATER, LIQUID, 35_184_368_943_104, 8_589_933_824], 33_554_432]
	var ok := wrong.is_empty() and by_hand == want_by_hand and whole and many == want_many
	var msg := "expected, for every limit from 0 to 10, the first entries of the nine, the rest as the tail's sums and the two together as the whole list's parts; the rest at 2, 5, 9 and 10 = %s; the whole list's nine parts by hand, no rest past no limit and the list unchanged; and the request of 2^45 quanta within 3 as [entries, rest, entries_of] = %s; got %d wrong: %s; by hand %s; whole %s; the many-cell request %s" % [
		str(want_by_hand), str(want_many), wrong.size(), "; ".join(wrong), str(by_hand), str(whole), str(many)]
	return H.result("spawn_expand_within_a_limit", ok, msg)


static func _test_merge_above_merges_lowest_pair() -> Dictionary:
	## The merge of design 5 (exact P3): a cell holding more than
	## MERGE_ABOVE = 16 live particles merges its two lowest-index
	## particles that share substance, kind and both solute ids into the
	## lower index, the amounts, energies and solute amounts summed, the
	## position and velocity the amount-weighted means floored by
	## orientation, the higher index dead, until the count is 16 or no pair
	## shares a key. The particles here are halves of the spawn amount,
	## SPAWN_AMOUNT_Q / 2 = 65_536, so every pair sums to exactly the
	## spawn amount, the most a merge joins (ruling R78; a pair a quantum
	## past it is merge_no_pair_within_spawn_amount_changes_nothing's, and a
	## candidate past it, passed over for the next, is
	## merge_skips_a_partner_past_the_spawn_amount's). On a 5x4 state:
	## cell A = (1, 1) = 6 holds 17 waters of 65_536, index 0 at (POS_ONE
	## + 100, POS_ONE + 200) with velocity (10, -7) at energy 111, index 1
	## at (POS_ONE + 301, POS_ONE + 400) with (-25, -8) at 222, the
	## fifteen others at the centre at rest at energy 1: one merge, of 0
	## and 1: index 0 holds 2 * 65_536 = 131_072 at the position ((100 +
	## 301) / 2, (200 + 400) / 2) = (200, 300) past POS_ONE (200.5
	## floors), the velocity ((10 - 25) /
	## 2, (-7 - 8) / 2) = (-7, -7) by orientation (a floor would give -8)
	## and the energy 333; index 1 is dead at energy 0; 16 live particles
	## remain in the cell (the brief's case). Cell B = (2, 1) = 7 holds a
	## sand grain (SEDIMENT) at index 17 and 16 waters at 18 to 33: the
	## grain has no partner, so 18 and 19 merge (18 holds 131_072, 19 is
	## dead, 17 keeps 65_536). Cell C = (3, 1) = 8 holds 17 waters at 34 to
	## 50 whose first carries the solute IRON at 10: 35 and 36 merge, 34
	## keeps its amount and solute. A second run changes nothing (16 is not
	## above 16): live stays 51 and the buffer is the same. Break: merge
	## the two highest indices, merge across kinds or solute ids (17 or 34
	## would merge), floor the velocity mean (-8), or merge while the count
	## is 16.
	var half := SPAWN / 2
	var s := laid_merge_above()
	LiqCellLists.run(s)
	LiqMergeSplit.run(s, 0, 1)
	var got: Array[int] = [s.particle(0, W_AMOUNT), s.particle(0, W_POS_X), s.particle(0, W_POS_Y),
		s.particle(0, W_VEL_X), s.particle(0, W_VEL_Y), s.particle(0, W_ENERGY),
		s.particle(1, W_AMOUNT), s.particle(1, W_ENERGY), _live_in(s, 6),
		s.particle(17, W_AMOUNT), s.particle(18, W_AMOUNT), s.particle(19, W_AMOUNT), _live_in(s, 7),
		s.particle(34, W_AMOUNT), s.particle(34, W_SOLUTE_AMT_A), s.particle(35, W_AMOUNT), s.particle(36, W_AMOUNT), _live_in(s, 8),
		s.live]
	var kept := s.particles.duplicate()
	LiqCellLists.run(s)
	LiqMergeSplit.run(s, 0, 1)
	var expected: Array[int] = [SPAWN, POS_ONE + 200, POS_ONE + 300, -7, -7, 333,
		0, 0, 16,
		half, SPAWN, 0, 16,
		half, 10, SPAWN, 0, 16,
		51]
	var ok := got == expected and s.particles == kept and s.live == 51
	var msg := "expected [index 0's amount, position, velocity, energy; index 1's amount and energy; A's live count; the amounts of 17, 18, 19 and B's count; 34's amount and solute, 35's and 36's amounts and C's count; live] = %s and a second run changing nothing; got %s, unchanged %s, live %d" % [
		str(expected), str(got), str(s.particles == kept), s.live]
	return H.result("merge_above_merges_lowest_pair", ok, msg)


static func laid_merge_above() -> LiquidState:
	## The scene of merge_above_merges_lowest_pair as laid, the lists not
	## yet built: a 5x4 state whose cells 6, 7 and 8 hold seventeen
	## particles of SPAWN_AMOUNT_Q / 2 each, as that test's comment places
	## them. A builder, so that the size rule's suite walks the same state
	## (size_walk_in_force_within).
	var half := SPAWN / 2
	var s := L.state(5, 4)
	L.add(s, POS_ONE + 100, POS_ONE + 200, 10, -7, H.WATER, LIQUID, half, 111)
	L.add(s, POS_ONE + 301, POS_ONE + 400, -25, -8, H.WATER, LIQUID, half, 222)
	for _k in range(15):
		_add_at(s, 1, 1, H.WATER, LIQUID, half, 1)
	_add_at(s, 2, 1, H.SAND, SEDIMENT, half, 1)
	for _k in range(16):
		_add_at(s, 2, 1, H.WATER, LIQUID, half, 1)
	var iron := _add_at(s, 3, 1, H.WATER, LIQUID, half, 1)
	s.set_particle(iron, W_SOLUTE_A, H.IRON)
	s.set_particle(iron, W_SOLUTE_AMT_A, 10)
	for _k in range(16):
		_add_at(s, 3, 1, H.WATER, LIQUID, half, 1)
	return s


static func _live_in(s: LiquidState, cell: int) -> int:
	## The number of live particles in a cell by the particles' positions.
	var n := 0
	for i in range(s.live):
		if s.particle(i, W_AMOUNT) > 0 and s.cell_of_particle(i) == cell:
			n += 1
	return n


static func _word_if_live(s: LiquidState, i: int, word: int) -> int:
	## Particle i's word, or -1 when i is past the live count (a half a
	## walk did not append).
	return s.particle(i, word) if i < s.live else -1


static func _words_of(s: LiquidState, i: int) -> PackedInt32Array:
	## Particle i's sixteen words.
	return s.particles.slice(i * WORDS, (i + 1) * WORDS)


static func _test_mend_takes_slivers_before_the_merge() -> Dictionary:
	## Rulings R75 and R78 (design 5's merge) under the size rule's mend
	## (settling design 6.11; ruling R188; the fold of the settling
	## plan's Task 14). The merge joins a pair only when its summed amount
	## does not exceed the spawn amount, SPAWN_AMOUNT_Q = FRAC_ONE / 8 =
	## 131_072, and builds no lump; since the fold the walk mends first,
	## whatever the cell's count: a sliver (under SIZE_MIN_Q = 16_384)
	## joins its lowest-index partner of its key, before it or after it,
	## within SIZE_MAX_Q = 262_144, into the lower index. On this state,
	## laid when the merge alone mended fragments, every cell's
	## fragments are slivers of 7500 (A's index 2 is 15_000, a sliver
	## too) beside a particle of their key, and the mend takes them all
	## into the cell's lowest index before the merge looks: no cell is
	## left above MERGE_ABOVE, so the merge's ceiling is not reached on
	## this state (merge_above_merges_lowest_pair holds pairs of exactly
	## the spawn amount, merge_no_pair_within_spawn_amount_changes_nothing
	## pairs a quantum past it and more). These are the figures
	## TestLiquidSizeRule.size_walk_in_force_departs derives (its state
	## 1, where the places of index 0 are derived a join at a time). On a
	## 6x4 state, four cells of waters, one walk at tick 0, run seed 1.
	## Cell A = (1, 1) = 7 holds 17: indices 0 and 1 of 125_000 at the
	## energies 100 and 200, index 2 of 15_000 at (POS_ONE + 1000,
	## POS_ONE + 3000) with velocity (9, -3) at energy 5, index 3 of 7500
	## at (POS_ONE + 4000, POS_ONE + 6000) with (0, 6) at energy 7, and
	## thirteen of 7500 at the centre at rest at energy 1 (4 to 16).
	## Index 0 is the lowest partner of each sliver in turn (125_000 +
	## 15_000 + 14 * 7500 = 245_000, within the size): it holds 245_000
	## at energy 100 + 5 + 7 + 13 = 125 at (95_473, 95_656) with velocity
	## (0, 0) by orientation, and 2 to 16 are dead. Two are left, under
	## SPLIT_BELOW, so the clause in force halves index 0: 122_500 at
	## energy 63, the half (index 69) 122_500 at energy 62; index 1
	## keeps every word. Three live in A.
	## Cell B = (2, 1) = 8 holds 17: index 17 of 125_000 at energy 300,
	## 18 of 62_500 at energy 50, 19 of 75_000, 20 of 68_572 at energy
	## 70, thirteen of 7500 (21 to 33). Index 17 takes the thirteen:
	## 222_500 at energy 313. Four live and none above the size: nothing
	## splits; 18, 19 and 20 keep every word (the merge in force would
	## have joined 18 and 20, exactly the spawn amount).
	## Cell C = (3, 1) = 9 holds 17: index 34 of 65_536 at energy 1, 35
	## of 65_537, 36 of 65_536, fourteen of 7500 (37 to 50). Index 34
	## takes the fourteen: 170_536 at energy 15; three are left and the
	## clause in force halves it: 85_268 at energy 8, and the half (index
	## 70) 85_268 at energy 7. 35 and 36 keep every word. Four live.
	## Cell D = (4, 1) = 10 holds 18: indices 51 and 52 of 62_500 at
	## energy 1, sixteen of 7500 (53 to 68). Index 51 takes the sixteen:
	## 182_500 at energy 17; two are left and it is halved: 91_250 at
	## energy 9, the half (index 71) 91_250 at energy 8. 52 keeps every
	## word. Three live.
	## run returns true, the flag is set and live is 69 + 3 = 72
	## (compaction is the apply's next stage). Break: gate the mend by
	## the cell's count, the merge then joining pairs within the spawn
	## amount until sixteen are left (A's index 2 takes 3 and holds
	## 22_500, B's 18 takes 20 and holds 131_072, C's 34 takes 36, D's 51
	## takes 52 and 53 takes 54; sixteen live a cell, live 69: the
	## figures the walk before the fold left), hold a partner's sum to
	## the spawn amount (A's index 0 takes no sliver, 125_000 + 7500
	## passing it, and index 2 takes the rest: 120_000), or stop the mend
	## at sixteen as the merge does (A's index 0 at 140_000).
	var s := laid_merge_mends()
	var untouched: Array[int] = [1, 18, 19, 20, 35, 36, 52]
	var before: Array[PackedInt32Array] = []
	for i in untouched:
		before.append(_words_of(s, i))
	LiqCellLists.run(s)
	s.changed[s.flag] = 0
	var mended := LiqMergeSplit.run(s, 0, 1)
	var kept := true
	for k in range(untouched.size()):
		kept = kept and _words_of(s, untouched[k]) == before[k]
	var got: Array[int] = [
		s.particle(0, W_AMOUNT), s.particle(0, W_ENERGY), s.particle(0, W_POS_X), s.particle(0, W_POS_Y), s.particle(0, W_VEL_X),
		s.particle(0, W_VEL_Y), s.particle(1, W_AMOUNT), s.particle(2, W_AMOUNT), s.particle(3, W_AMOUNT),
		_word_if_live(s, 69, W_AMOUNT), _word_if_live(s, 69, W_ENERGY), _live_in(s, 7),
		s.particle(17, W_AMOUNT), s.particle(17, W_ENERGY), s.particle(18, W_AMOUNT), s.particle(20, W_AMOUNT), s.particle(21, W_AMOUNT),
		_live_in(s, 8),
		s.particle(34, W_AMOUNT), s.particle(34, W_ENERGY), s.particle(36, W_AMOUNT), s.particle(37, W_AMOUNT),
		_word_if_live(s, 70, W_AMOUNT), _word_if_live(s, 70, W_ENERGY), _live_in(s, 9),
		s.particle(51, W_AMOUNT), s.particle(51, W_ENERGY), s.particle(52, W_AMOUNT), s.particle(53, W_AMOUNT), s.particle(54, W_AMOUNT),
		_word_if_live(s, 71, W_AMOUNT), _word_if_live(s, 71, W_ENERGY), _live_in(s, 10),
		s.live, s.changed[s.flag],
	]
	var expected: Array[int] = [
		122_500, 63, 95_473, 95_656, 0, 0, 125_000, 0, 0, 122_500, 62, 3,
		222_500, 313, 62_500, 68_572, 0, 4,
		85_268, 8, 65_536, 0, 85_268, 7, 4,
		91_250, 9, 62_500, 0, 0, 91_250, 8, 3,
		72, 1,
	]
	var ok := got == expected and kept and mended
	var msg := ("expected [A: index 0's amount, energy, position and velocity, the amounts of 1, 2 and 3, the half's (69) "
		+ "amount and energy, the count; B: 17's amount and energy, the amounts of 18, 20 and 21, the count; C: 34's amount and "
		+ "energy, the amounts of 36 and 37, the half's (70) amount and energy, the count; D: 51's amount and energy, the "
		+ "amounts of 52 to 54, the half's (71) amount and energy, the count; live; the flag] = %s, the particles 1, 18, 19, "
		+ "20, 35, 36 and 52 keeping every word and run returning true; got %s, kept %s, returned %s") % [
			str(expected), str(got), str(kept), str(mended)]
	return H.result("mend_takes_slivers_before_the_merge", ok, msg)


static func _test_merge_skips_a_partner_past_the_spawn_amount() -> Dictionary:
	## The merge's partner search passes over a candidate that does not
	## fit (rulings R75 and R78, design 5's merge; the settling plan's
	## ruling R238: the clause's hand pin, which cell B of
	## mend_takes_slivers_before_the_merge, then named
	## merge_mends_up_to_spawn_amount, held until the size rule's mend
	## took that cell's slivers first). LiqMergeSplit._lowest_pair: the
	## lowest-index live particle that has a partner, with its
	## lowest-index partner, a partner being a live particle of a higher
	## index, of its key, whose amount with its own is at most
	## SPAWN_AMOUNT_Q = 131_072; a candidate of the key that passes the
	## spawn amount is passed over and the search goes on to the next. A
	## 5x4 state (laid_crowd), cell
	## (1, 1) = 6, seventeen waters at the cell's centre at rest, at the
	## energies 1 to 17: index 0 of 125_000, 1 of 62_500, 2 of 75_000, 3
	## of 68_572 and thirteen of 70_000 (4 to 16); one walk at tick 0, run
	## seed 1. No particle is a sliver (the least, 62_500, is not under
	## SIZE_MIN_Q = 16_384), so the mend does nothing. Seventeen is above
	## MERGE_ABOVE = 16, so the merge looks: index 0 has no partner
	## (125_000 with the least of the others, 62_500, is 187_500) and is
	## passed over; index 1 meets index 2 first, of its key, and 62_500 +
	## 75_000 = 137_500 passes the spawn amount, so it is passed over;
	## index 3 fits, 62_500 + 68_572 = 131_072, exactly the spawn amount:
	## 1 holds 131_072 at energy 2 + 4 = 6 at the centre, 3 is dead at
	## amount 0 and energy 0, and sixteen are left, so the merge stops.
	## Nothing splits: sixteen is not under SPLIT_BELOW, and no amount is
	## above the spawn amount (131_072 is not) or the size. 0, 2 and 4 to
	## 16 keep their amounts; live stays 17 (the compaction is the
	## apply's) and run returns true. Break: end the search at the first
	## candidate of the key that does not fit (no pair is found in the
	## cell: 1 keeps 62_500, 3 keeps 68_572, seventeen live in the cell and
	## run returns false), or take the first candidate of the key whatever
	## its amount (0 takes 1: 187_500, past the spawn amount, and 3 keeps
	## 68_572).
	var amounts: Array[int] = [125_000, 62_500, 75_000, 68_572]
	for _k in range(13):
		amounts.append(70_000)
	var s := laid_crowd(amounts, 1)
	LiqCellLists.run(s)
	var merged := LiqMergeSplit.run(s, 0, 1)
	var others: Array[int] = []
	for i in range(4, 17):
		others.append(s.particle(i, W_AMOUNT))
	var got: Array[int] = [s.particle(0, W_AMOUNT), s.particle(1, W_AMOUNT), s.particle(1, W_ENERGY), s.particle(1, W_POS_X),
		s.particle(1, W_POS_Y), s.particle(2, W_AMOUNT), s.particle(3, W_AMOUNT), s.particle(3, W_ENERGY), _live_in(s, 6), s.live]
	var expected: Array[int] = [125_000, SPAWN, 6, POS_ONE + HALF, POS_ONE + HALF, 75_000, 0, 0, 16, 17]
	var thirteen: Array[int] = []
	for _k in range(13):
		thirteen.append(70_000)
	var ok := got == expected and others == thirteen and merged
	var msg := "expected [0's amount; 1's amount, energy and position; 2's amount; 3's amount and energy; the cell's live count; live] = %s, the thirteen others at 70_000 and run returning true; got %s, %s, returned %s" % [
		str(expected), str(got), str(others), str(merged)]
	return H.result("merge_skips_a_partner_past_the_spawn_amount", ok, msg)


static func laid_merge_mends() -> LiquidState:
	## The scene of mend_takes_slivers_before_the_merge as laid, the lists
	## not yet built: a 6x4 state whose cells 7, 8, 9 and 10 hold 17, 17,
	## 17 and 18 waters, as that test's comment places them. A builder, so
	## that the size rule's suite walks the same state
	## (size_walk_in_force_departs: the cells hold slivers of 7500 and of
	## 15_000 beside partners, which the mend takes).
	var s := L.state(6, 4)
	_add_at(s, 1, 1, H.WATER, LIQUID, 125_000, 100)
	_add_at(s, 1, 1, H.WATER, LIQUID, 125_000, 200)
	L.add(s, POS_ONE + 1000, POS_ONE + 3000, 9, -3, H.WATER, LIQUID, 15_000, 5)
	L.add(s, POS_ONE + 4000, POS_ONE + 6000, 0, 6, H.WATER, LIQUID, 7500, 7)
	for _k in range(13):
		_add_at(s, 1, 1, H.WATER, LIQUID, 7500, 1)
	_add_at(s, 2, 1, H.WATER, LIQUID, 125_000, 300)
	_add_at(s, 2, 1, H.WATER, LIQUID, 62_500, 50)
	_add_at(s, 2, 1, H.WATER, LIQUID, 75_000, 60)
	_add_at(s, 2, 1, H.WATER, LIQUID, 68_572, 70)
	for _k in range(13):
		_add_at(s, 2, 1, H.WATER, LIQUID, 7500, 1)
	_add_at(s, 3, 1, H.WATER, LIQUID, SPAWN / 2, 1)
	_add_at(s, 3, 1, H.WATER, LIQUID, SPAWN / 2 + 1, 2)
	_add_at(s, 3, 1, H.WATER, LIQUID, SPAWN / 2, 3)
	for _k in range(14):
		_add_at(s, 3, 1, H.WATER, LIQUID, 7500, 1)
	_add_at(s, 4, 1, H.WATER, LIQUID, 62_500, 1)
	_add_at(s, 4, 1, H.WATER, LIQUID, 62_500, 1)
	for _k in range(16):
		_add_at(s, 4, 1, H.WATER, LIQUID, 7500, 1)
	return s


static func laid_crowd(amounts: Array[int], first_energy: int) -> LiquidState:
	## A 5x4 state whose cell (1, 1) = 6 holds one water at rest at the
	## cell's centre an amount, in the order given, particle k at the
	## energy first_energy + k; the lists not yet built. The crowds of
	## merge_no_pair_within_spawn_amount_changes_nothing and of
	## merge_cell_of_a_cell_ends_with_sixteen are this, each under its
	## name below, so that the size rule's suite walks the same states
	## (size_walk_in_force_within).
	var s := L.state(5, 4)
	for k in range(amounts.size()):
		_add_at(s, 1, 1, H.WATER, LIQUID, amounts[k], first_energy + k)
	return s


static func _one_then(first: int, amount: int, count: int) -> Array[int]:
	## `count` amounts: `first`, then `amount` count - 1 times.
	var a: Array[int] = [first]
	for _k in range(count - 1):
		a.append(amount)
	return a


static func laid_no_pair() -> LiquidState:
	## Seventeen waters of 65_537: no two within the spawn amount.
	return laid_crowd(_one_then(SPAWN / 2 + 1, SPAWN / 2 + 1, 17), 0)


static func laid_no_pair_control() -> LiquidState:
	## Seventeen waters of 65_536: any two sum to the spawn amount.
	return laid_crowd(_one_then(SPAWN / 2, SPAWN / 2, 17), 0)


static func laid_three_keys() -> LiquidState:
	## Exactly a cell in seventeen particles of three keys: fifteen waters
	## with no pair (65_536 and fourteen of 65_537), a sand grain of
	## 32_761 at energy 15 and a mercury of 32_761 at energy 16.
	var s := laid_crowd(_one_then(SPAWN / 2, SPAWN / 2 + 1, 15), 0)
	_add_at(s, 1, 1, H.SAND, SEDIMENT, 32_761, 15)
	_add_at(s, 1, 1, H.MERCURY, LIQUID, 32_761, 16)
	return s


static func laid_cell_in_32() -> LiquidState:
	## Exactly a cell in 32 waters of 32_768 at the energies 100 to 131.
	return laid_crowd(_one_then(FRAC_ONE / 32, FRAC_ONE / 32, 32), 100)


static func laid_cell_in_17() -> LiquidState:
	## Exactly a cell in seventeen waters, sixteen of 61_680 and the last
	## of 61_696.
	var amounts := _one_then(61_680, 61_680, 16)
	amounts.append(61_696)
	return laid_crowd(amounts, 0)


static func laid_over_a_cell() -> LiquidState:
	## The least matter that keeps seventeen: 65_536 and sixteen of
	## 65_537, 65_552 quanta above a cell.
	return laid_crowd(_one_then(SPAWN / 2, SPAWN / 2 + 1, 17), 0)


static func _test_merge_no_pair_within_spawn_amount_changes_nothing() -> Dictionary:
	## Rulings R75 and R78: a cell with no pair whose sum is within the
	## spawn amount stays as it is, as a cell with no shared key does. On a
	## 5x4 state, cell (1, 1) = 6 holds 17 waters of 65_537 each, half the
	## spawn amount and a quantum: any two sum to 131_074, two quanta past
	## SPAWN_AMOUNT_Q, so nothing merges although 17 is above MERGE_ABOVE:
	## LiqMergeSplit.run returns false, the buffer is the same 272 words,
	## live stays 17 and the changed flag stays 0. Seventeen such particles
	## are 1_114_129 quanta, more than a cell: a cell keeps more than 16
	## only above the target fill (merge_cell_of_a_cell_ends_with_sixteen
	## derives the bound). The control, the same cell with 17 of 65_536:
	## any two sum to SPAWN_AMOUNT_Q, so 0 and 1 merge once, index 0 holds
	## 131_072, 16 live remain and run returns true. The bound is a key's,
	## not a cell's: a third state holds exactly a cell in 17 particles of
	## three keys, fifteen waters with no pair (index 0 of 65_536 and
	## fourteen of 65_537, 983_054: any two sum to 131_073 at the least), a
	## sand grain (SEDIMENT) of 32_761 and a mercury of 32_761, 983_054 +
	## 65_522 = 1_048_576: the grain and the mercury would fit one particle
	## (65_522) and share no key, so run returns false and no word
	## changes. Break: merge whatever the sum, or hold it to a cell (the
	## first state returns true and its index 0 holds 131_074), or merge
	## across keys (the third state's index 0 takes the grain, 98_297).
	var s := laid_no_pair()
	var before := s.particles.duplicate()
	LiqCellLists.run(s)
	s.changed[s.flag] = 0
	var merged := LiqMergeSplit.run(s, 0, 1)
	var control := laid_no_pair_control()
	LiqCellLists.run(control)
	var control_merged := LiqMergeSplit.run(control, 0, 1)
	var mixed := laid_three_keys()
	var mixed_before := mixed.particles.duplicate()
	LiqCellLists.run(mixed)
	var mixed_merged := LiqMergeSplit.run(mixed, 0, 1)
	var got: Array[int] = [s.live, s.particles.size(), s.changed[s.flag], _live_in(s, 6),
		control.particle(0, W_AMOUNT), control.particle(1, W_AMOUNT), control.particle(2, W_AMOUNT), _live_in(control, 6),
		_live_in(mixed, 6), L.sum_of(PackedInt32Array(_amounts(mixed)))]
	var ok := (not merged and s.particles == before and got == [17, 272, 0, 17, SPAWN, 0, SPAWN / 2, 16, 17, FRAC_ONE]
		and control_merged and not mixed_merged and mixed.particles == mixed_before)
	var msg := ("expected run to return false with the buffer unchanged and [live, words, the flag, the cell's count; the "
		+ "control's index 0, index 1, index 2 and count; the cell of three keys' count and amount sum] = [17, 272, 0, 17, %d, "
		+ "0, %d, 16, 17, %d], the control returning true, the cell of three keys returning false unchanged; got returned %s, "
		+ "unchanged %s, %s, the control returned %s, the cell of three keys returned %s and unchanged %s") % [
			SPAWN, SPAWN / 2, FRAC_ONE, str(merged), str(s.particles == before), str(got), str(control_merged),
			str(mixed_merged), str(mixed.particles == mixed_before)]
	return H.result("merge_no_pair_within_spawn_amount_changes_nothing", ok, msg)


static func _test_merge_cell_of_a_cell_ends_with_sixteen() -> Dictionary:
	## Ruling R78's consequence: a cell holding at most a cell of one key
	## ends the boundary with at most MERGE_ABOVE = 16 particles (no
	## neighbour's half arrives: a
	## split's half stays in its particle's cell, ruling R91:
	## merge_count_a_neighbours_half_stays_in_its_cell). Seventeen
	## particles with no pair within SPAWN_AMOUNT_Q = 131_072 hold at most
	## one of 65_536 or less, so sixteen of 65_537 or more: 1_048_592
	## quanta, more than FRAC_ONE = 1_048_576. Three cells, each alone on a
	## 5x4 state, every particle a water at rest at the centre of cell (1,
	## 1) = 6 (a mean of equal positions is that position, of velocities 0,
	## 0). First, exactly a cell in 32 particles of 32_768 with the
	## energies 100 to 131 by index: the walk merges the lowest index with
	## its next three partners (65_536, 98_304, 131_072), then finds it
	## full and goes on to the next: 0 takes 1, 2 and 3, 4 takes 5 to 7, 8
	## takes 9 to 11, 12 takes 13 to 15, 16 takes 17 to 19, and 20 takes 21
	## as the count reaches 16: sixteen merges. Indices 0, 4, 8, 12 and 16
	## hold 131_072 at the energies 406, 422, 438, 454 and 470 (100 + 101 +
	## 102 + 103 and on), index 20 holds 65_536 at 241, indices 22 to 31
	## keep 32_768 at their own energies, and the sixteen others are dead
	## at amount 0 and energy 0; the amounts still sum to FRAC_ONE; the
	## whole buffer is as derived, word for word. Second, exactly a cell
	## in 17 particles, sixteen of 61_680 and the last of 61_696: 0 and 1
	## merge into 123_360 and 16 remain. Third, the least matter that keeps
	## seventeen: index 0 of 65_536 and sixteen of 65_537, 1_114_128
	## quanta, 65_552 above a cell: no two sum within 131_072 (131_073 at
	## the least), run returns false and no word changes. Its relief is
	## not the merge's: since the settling plan's Task 14 it is the settle
	## stage's (stage 14b's compression term, LiqSettlePotential, relieves
	## an over-full cell; the density correction that relieved it before
	## left the solver then, LiqDivergence's header). Break: hold the sum to a
	## cell (the first cell ends with index 0 at 557_056 and fifteen of
	## 32_768; the third merges), or stop a walk at the first index without
	## a partner (the first cell keeps 29).
	var cx := POS_ONE + HALF
	var cy := POS_ONE + HALF
	var s := laid_cell_in_32()
	LiqCellLists.run(s)
	var merged := LiqMergeSplit.run(s, 0, 1)
	var amounts: Array[int] = []
	var energies: Array[int] = []
	for k in range(32):
		if k < 20:
			amounts.append(SPAWN if k % 4 == 0 else 0)
			energies.append(4 * (100 + k) + 6 if k % 4 == 0 else 0)
		elif k == 20:
			amounts.append(SPAWN / 2)
			energies.append(120 + 121)
		elif k == 21:
			amounts.append(0)
			energies.append(0)
		else:
			amounts.append(FRAC_ONE / 32)
			energies.append(100 + k)
	var expected := PackedInt32Array()
	var total := 0
	for k in range(32):
		expected.append_array([cx, cy, 0, 0, H.WATER, LIQUID, amounts[k], energies[k], 0, 0, 0, 0, 0, 0, 0, 0])
		total += amounts[k]
	var derived := (energies.slice(0, 21) == [406, 0, 0, 0, 422, 0, 0, 0, 438, 0, 0, 0, 454, 0, 0, 0, 470, 0, 0, 0, 241]
		and total == FRAC_ONE)
	var whole := laid_cell_in_17()
	LiqCellLists.run(whole)
	var whole_merged := LiqMergeSplit.run(whole, 0, 1)
	var over := laid_over_a_cell()
	var over_before := over.particles.duplicate()
	LiqCellLists.run(over)
	var over_merged := LiqMergeSplit.run(over, 0, 1)
	var got: Array[int] = [_live_in(s, 6), s.live, whole.particle(0, W_AMOUNT), whole.particle(1, W_AMOUNT), _live_in(whole, 6),
		L.sum_of(PackedInt32Array(_amounts(whole))), _live_in(over, 6), L.sum_of(PackedInt32Array(_amounts(over)))]
	var ok := (merged and s.particles == expected and derived and whole_merged
		and got == [16, 32, 123_360, 0, 16, FRAC_ONE, 17, 1_114_128] and not over_merged and over.particles == over_before)
	var msg := ("expected the cell of 32 to end as derived (amounts %s, energies %s) with run returning true, and [its count, "
		+ "its live; the cell of 17's index 0, index 1, count and amount sum; the cell above a cell's count and amount sum] = "
		+ "[16, 32, 123360, 0, 16, %d, 17, 1114128] with that last cell unchanged and run returning false for it; got "
		+ "returned %s, as derived %s (amounts %s, energies %s), the derivation %s, %s, the cell of 17 returned %s, the cell "
		+ "above a cell returned %s and unchanged %s") % [
			str(amounts), str(energies), FRAC_ONE, str(merged), str(s.particles == expected), str(_amounts(s)), str(_energies(s)),
			str(derived), str(got), str(whole_merged), str(over_merged), str(over.particles == over_before)]
	return H.result("merge_cell_of_a_cell_ends_with_sixteen", ok, msg)


static func _amount_in(s: LiquidState, cell: int) -> int:
	## The amount sum of the live particles in a cell by the particles'
	## positions.
	var sum := 0
	for i in range(s.live):
		if s.cell_of_particle(i) == cell:
			sum += s.particle(i, W_AMOUNT)
	return sum


static func half_across_border(in_a: int) -> LiquidState:
	## The scene of merge_count_a_neighbours_half_stays_in_its_cell (the
	## size rule's suite walks it too, size_walk_in_force_within):
	## a 6x4 state holding index 0, one water of 262_144 at energy 100 in
	## cell B = (1, 1) = 7, 4096 quanta from its border with cell A = (2,
	## 1) = 8 (x = 2 * POS_ONE - 4096, y the cell's middle), and indices 1
	## to in_a, waters of 30_000 at energy 1 at A's centre; the lists
	## built, the stage not yet run.
	var s := L.state(6, 4)
	L.add(s, 2 * POS_ONE - 4096, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, 2 * SPAWN, 100)
	for _k in range(in_a):
		_add_at(s, 2, 1, H.WATER, LIQUID, 30_000, 1)
	LiqCellLists.run(s)
	return s


static func _test_merge_count_a_neighbours_half_stays_in_its_cell() -> Dictionary:
	## Ruling R78's count consequence as first worded, which ruling R91
	## restores (the review of plan Task 15b, its probe F, and the review
	## of plan Task 16b): a cell holding at most a cell of one key ends the
	## boundary with at most 16 particles. A split's half is placed 8192
	## forward on the drawn axis when that place is inside its particle's
	## cell and 8192 back when it is not, so no half arrives from the
	## cell to the left or above. The scene of half_across_border with 17
	## in A, run seed 1 at tick 2, where the split's draw for cell 7 is the
	## x axis (FixedMath.hash32(1, 2, 7, 0x5157) = 2_200_360_450, even). B
	## is walked first: one live particle, under SPLIT_BELOW, of 262_144,
	## above SPAWN_AMOUNT_Q, so it splits: index 0 keeps 131_072 at energy
	## 50 and the half, index 18, is 131_072 at energy 50. Forward it
	## would stand at x = 2 * POS_ONE - 4096 + 8192 = 2 * POS_ONE + 4096,
	## inside A; so it is placed back, at x = 2 * POS_ONE - 4096 - 8192 =
	## 2 * POS_ONE - 12_288 = 118_784, inside B, at rest. Then A: its list
	## holds indices 1 to 17, 510_000 quanta of one key, under half a
	## cell; 17 is above MERGE_ABOVE, so 1 and 2 merge (60_000 at energy 2,
	## index 2 dead) and 16 are left, the bound: by position A holds 16
	## live particles, 60_000 + 15 * 30_000 = 510_000 quanta, and B holds
	## two of 131_072, 262_144; run returns true and the buffer holds 19.
	## The next boundary (compaction, the lists, the stage at tick 3): the
	## half is index 17 and in B's list; B's two of exactly SPAWN_AMOUNT_Q
	## do not split, A's 16 are not above MERGE_ABOVE, and the stage
	## reshapes nothing (run returns false): 18 live, A 16 with 510_000, B
	## two with 262_144. The control, 16 in A: A's merge does nothing
	## (index 1 keeps 30_000), B's half stays in B: A ends the stage with
	## 16 and 480_000, B with two, 18 live. Break: place every half
	## forward (the half lands in A, which ends the first stage with 17
	## particles and 641_072 quanta, and with 17 in the control).
	var s := half_across_border(17)
	var axis := FixedMath.hash32(1, 2, 7, 0x5157) & 1
	var reshaped := LiqMergeSplit.run(s, 2, 1)
	var first: Array[int] = [axis, s.particle(0, W_AMOUNT), s.particle(0, W_ENERGY), s.particle(1, W_AMOUNT), s.particle(1, W_ENERGY),
		s.particle(2, W_AMOUNT), s.particle(3, W_AMOUNT), _live_in(s, 7), _live_in(s, 8), _amount_in(s, 7), _amount_in(s, 8), s.live]
	var half := _words_of(s, 18) if s.live == 19 else PackedInt32Array()
	LiqCompact.run(s)
	LiqCellLists.run(s)
	var reshaped_next := LiqMergeSplit.run(s, 3, 1)
	var second: Array[int] = [s.live, s.particle(0, W_AMOUNT), s.particle(1, W_AMOUNT), s.particle(1, W_ENERGY), s.particle(2, W_AMOUNT),
		s.particle(17, W_AMOUNT) if s.live == 18 else -1, _live_in(s, 7), _live_in(s, 8), _amount_in(s, 7), _amount_in(s, 8)]
	var control := half_across_border(16)
	var reshaped_control := LiqMergeSplit.run(control, 2, 1)
	var third: Array[int] = [control.live, control.particle(0, W_AMOUNT), control.particle(1, W_AMOUNT),
		control.particle(17, W_AMOUNT) if control.live == 18 else -1,
		_live_in(control, 7), _live_in(control, 8), _amount_in(control, 8)]
	var expected_half := PackedInt32Array([2 * POS_ONE - 12_288, POS_ONE + HALF, 0, 0, H.WATER, LIQUID, SPAWN, 50, 0, 0, 0, 0, 0, 0, 0, 0])
	var ok := (reshaped and first == [0, SPAWN, 50, 60_000, 2, 0, 30_000, 2, 16, 2 * SPAWN, 510_000, 19] and half == expected_half
		and not reshaped_next and second == [18, SPAWN, 60_000, 2, 30_000, SPAWN, 2, 16, 2 * SPAWN, 510_000]
		and reshaped_control and third == [18, SPAWN, 30_000, SPAWN, 2, 16, 480_000])
	var msg := ("expected the stage to reshape with [the draw's axis; index 0's amount and energy; index 1's amount and energy; "
		+ "the amounts of 2 and 3; B's and A's live counts; B's and A's amount sums; live] = [0, %d, 50, 60000, 2, 0, 30000, 2, "
		+ "16, %d, 510000, 19] and the half's words %s; the next boundary reshaping nothing, [live; the amounts of 0 and 1, "
		+ "1's energy, the amounts of 2 and 17; B's and A's counts and sums] = [18, %d, 60000, 2, 30000, %d, 2, 16, %d, 510000]; "
		+ "the control reshaped with [live; the amounts of 0, 1 and 17; B's and A's counts; A's sum] = [18, %d, 30000, %d, 2, "
		+ "16, 480000]; got reshaped %s, %s, half %s; reshaped %s, %s; reshaped %s, %s") % [
			SPAWN, 2 * SPAWN, str(expected_half), SPAWN, SPAWN, 2 * SPAWN, SPAWN, SPAWN, str(reshaped), str(first), str(half),
			str(reshaped_next), str(second), str(reshaped_control), str(third)]
	return H.result("merge_count_a_neighbours_half_stays_in_its_cell", ok, msg)


static func _test_particle_amount_range_guard() -> Dictionary:
	## Ruling R75 (design 4: amount 1 to FRAC_ONE, 0 dead): LiquidState
	## asserts the range where a particle's amount is stored, in
	## set_particle for the word W_AMOUNT and in append_particle for the
	## particle's words, through amount_in_range. A failed assert cannot be
	## caught, so the test checks the predicate in its place (as
	## state_set_particle_rejects_wrap does for fits_word): true for 0 (a
	## dead particle), 1 and FRAC_ONE = 1_048_576; false for -1, for
	## FRAC_ONE + 1 and for 2^31 - 1, which fits a word and is no amount.
	## The two extremes are stored and read back: a particle appended at
	## FRAC_ONE, then set_particle(0, W_AMOUNT, 0) and back to FRAC_ONE.
	## The range is the amount's alone: the particle is appended with an
	## energy of 2 * FRAC_ONE and set_particle then stores 3 * FRAC_ONE in
	## that word. And each store carries the assert: the code of
	## set_particle and of append_particle in src/liquids/liquid_state.gd
	## holds one line each that asserts amount_in_range, read with the
	## static guards' scanner (comments and messages left out), the reading
	## that stands for an assert no test can trip. Break: let the predicate
	## accept FRAC_ONE + 1 or refuse 0, drop the assert from either store,
	## or hold another word than the amount to the range.
	var s := L.state(5, 4)
	var whole := _add_at(s, 1, 1, H.WATER, LIQUID, FRAC_ONE, 2 * FRAC_ONE)
	var appended: Array[int] = [s.live, s.particle(whole, W_AMOUNT), s.particle(whole, W_ENERGY)]
	s.set_particle(whole, W_AMOUNT, 0)
	var dead := s.particle(whole, W_AMOUNT)
	s.set_particle(whole, W_AMOUNT, FRAC_ONE)
	s.set_particle(whole, W_ENERGY, 3 * FRAC_ONE)
	var text := FileAccess.get_file_as_string("res://src/liquids/liquid_state.gd")
	var pattern: PackedStringArray = ["\\bassert\\(.*\\bamount_in_range\\("]
	var in_set := TestStaticGuards.findings(L.body_of(text, "func set_particle("), pattern, "set_particle").size()
	var in_append := TestStaticGuards.findings(L.body_of(text, "func append_particle("), pattern, "append_particle").size()
	var checks: Array[bool] = [
		LiquidState.amount_in_range(0),
		LiquidState.amount_in_range(1),
		LiquidState.amount_in_range(FRAC_ONE),
		not LiquidState.amount_in_range(-1),
		not LiquidState.amount_in_range(FRAC_ONE + 1),
		not LiquidState.amount_in_range(2_147_483_647),
		appended == [1, FRAC_ONE, 2 * FRAC_ONE],
		dead == 0,
		s.particle(whole, W_AMOUNT) == FRAC_ONE,
		s.particle(whole, W_ENERGY) == 3 * FRAC_ONE,
		in_set == 1,
		in_append == 1,
	]
	var failed: Array[int] = []
	for k in range(checks.size()):
		if not checks[k]:
			failed.append(k)
	var msg := ("expected the %d checks to hold (the predicate on 0, 1, FRAC_ONE, -1, FRAC_ONE + 1 and 2^31 - 1, the appended "
		+ "particle's live count, amount and energy, the round trips, the energy stored outside the amount's range, one "
		+ "asserting line in set_particle and one in append_particle); got failing check indices %s (asserting lines %d and %d)") % [
			checks.size(), str(failed), in_set, in_append]
	return H.result("particle_amount_range_guard", failed.is_empty(), msg)


static func _test_split_below_halves() -> Dictionary:
	## The split of design 5 (exact P2, P3): over a cell's list in index
	## order, while the cell holds fewer than SPLIT_BELOW = 4 live
	## particles, a particle above SPAWN_AMOUNT_Q splits: the new particle
	## takes amount / 2 (the odd quantum stays), energy and solute amounts
	## likewise, the same velocity, substance, kind and solute ids, and the
	## position offset by SPLIT_OFFSET_Q = 8192 on the axis
	## FixedMath.hash32(run_seed, tick, cell, 0x5157) & 1 chooses (0 x, 1
	## y) when that place is inside the particle's cell and 8192 back on
	## that axis when it is not (ruling R91), appended at the end; each particle of the
	## list is considered once, so a half still above SPAWN_AMOUNT_Q splits
	## again at the next boundary. On a 5x4 state with run seed 1 at tick
	## 2: index 0, a water of 300_001 alone in cell A = (1, 1) = 6 at
	## (POS_ONE + 1000, POS_ONE + 2000) with velocity (3, 4), energy 1001
	## and the solute IRON at 11, splits into 150_001 (energy 501, solute 6)
	## and a new particle of 150_000 (energy 500, solute 5, the same
	## velocity, solute id and words, carries 0) offset by 8192 on A's axis
	## (the brief's case). Indices 1 to 3, waters of 131_073 at the centre
	## of cell B = (2, 1) = 7 at the energies 20, 21, 22: index 1 splits
	## into 65_537 (energy 10) and 65_536 (energy 10), then the count is 4
	## and 2 and 3 stay. Indices 4 to 7, four of 131_073 in cell (3, 1) = 8:
	## the count is 4, nothing. Index 8, a water of exactly 131_072 at the
	## centre of cell (1, 2) = 11: not above, so the split of design 5
	## leaves it; the lone clause of amendment 3 (S33) halves it, by the
	## same law: it is liquid, alone of its key in its cell, of two
	## slivers or more (32_768), in a cell of one, and the floor carries
	## it (the cell below is the ring, an obstacle: not in flight): 65_536
	## and a new particle of 65_536, 8192 forward of the centre on the
	## cell's axis. Index 9, a water of 262_146 at (4 *
	## POS_ONE + 65_000, POS_ONE + 65_000) in the ring cell (4, 1) = 9: two
	## of 131_073; the particle stands 536 quanta from its cell's far edge
	## on either axis, so 8192 forward leaves the cell and the new one is
	## placed 8192 back on the axis drawn, at x 318_952 when it is x and at
	## y 122_344 when it is y. The cells are walked in order, so the new particles are
	## indices 10 (from A), 11 (from B), 12 (from the ring cell, 9) and
	## 13 (from cell 11, S33's), live 14, and the flag is set (amounts are
	## motion words). A second run: A holds two, both above 131_072, so
	## index 0 splits into 75_001 and 75_000 (index 14) and index 10 into
	## 75_000 and 75_000 (index 15), the count 4; B holds four; the ring
	## cell's two split likewise (16, 17); cell 11's two of 65_536 are
	## not above the spawn amount and are two of one key, so no clause
	## divides them: live 18. Break: keep splitting the same particle in
	## one run (A would hold four after the first run), give the new
	## particle the odd quantum (150_000 and 150_001), skip the energy's
	## split, offset both axes, let the offset leave the particle's cell,
	## leave the lone clause out (index 8 keeps 131_072: live 13, then
	## 17), or let it divide a half again (cell 11 holds three or four
	## after the second run).
	var s := laid_split_below()
	LiqCellLists.run(s)
	s.changed[s.flag] = 0
	LiqMergeSplit.run(s, 2, 1)
	var flag := s.changed[s.flag]
	var axis_a := FixedMath.hash32(1, 2, 6, 0x5157) & 1
	var axis_b := FixedMath.hash32(1, 2, 7, 0x5157) & 1
	var axis_ring := FixedMath.hash32(1, 2, 9, 0x5157) & 1
	var axis_floor := FixedMath.hash32(1, 2, 11, 0x5157) & 1
	var expected_words: Array[int] = [
		POS_ONE + 1000 + (8192 if axis_a == 0 else 0), POS_ONE + 2000 + (8192 if axis_a == 1 else 0),
		3, 4, H.WATER, LIQUID, 150_000, 500, H.IRON, 5, 0, 0, 0, 0, 0, 0,
	]
	var new_words: Array[int] = []
	for w in range(WORDS):
		new_words.append(s.particle(10, w))
	var got: Array[int] = [
		s.particle(0, W_AMOUNT), s.particle(0, W_ENERGY), s.particle(0, W_SOLUTE_AMT_A), s.particle(0, W_POS_X), s.particle(0, W_POS_Y),
		s.particle(1, W_AMOUNT), s.particle(1, W_ENERGY), s.particle(11, W_AMOUNT), s.particle(11, W_ENERGY),
		s.particle(11, W_POS_X), s.particle(11, W_POS_Y),
		s.particle(2, W_AMOUNT), s.particle(3, W_AMOUNT),
		s.particle(4, W_AMOUNT) + s.particle(5, W_AMOUNT) + s.particle(6, W_AMOUNT) + s.particle(7, W_AMOUNT),
		s.particle(8, W_AMOUNT), _word_if_live(s, 13, W_AMOUNT), _word_if_live(s, 13, W_POS_X), _word_if_live(s, 13, W_POS_Y),
		s.particle(9, W_AMOUNT), s.particle(12, W_AMOUNT), s.particle(12, W_POS_X), s.particle(12, W_POS_Y),
		s.live, flag,
	]
	var expected: Array[int] = [
		150_001, 501, 6, POS_ONE + 1000, POS_ONE + 2000,
		65_537, 10, 65_536, 10,
		2 * POS_ONE + HALF + (8192 if axis_b == 0 else 0), POS_ONE + HALF + (8192 if axis_b == 1 else 0),
		SPAWN + 1, SPAWN + 1,
		4 * (SPAWN + 1),
		SPAWN / 2, SPAWN / 2, POS_ONE + HALF + (8192 if axis_floor == 0 else 0), 2 * POS_ONE + HALF + (8192 if axis_floor == 1 else 0),
		SPAWN + 1, SPAWN + 1, 4 * POS_ONE + 65_000 - (8192 if axis_ring == 0 else 0), POS_ONE + 65_000 - (8192 if axis_ring == 1 else 0),
		14, 1,
	]
	LiqCellLists.run(s)
	LiqMergeSplit.run(s, 2, 1)
	var second: Array[int] = [s.particle(0, W_AMOUNT), s.particle(10, W_AMOUNT), _word_if_live(s, 14, W_AMOUNT), _word_if_live(s, 15, W_AMOUNT),
		_live_in(s, 6), _live_in(s, 7), s.live, s.particle(8, W_AMOUNT), _word_if_live(s, 13, W_AMOUNT), _live_in(s, 11)]
	var ok := got == expected and new_words == expected_words and second == [75_001, 75_000, 75_000, 75_000, 4, 4, 18, 65_536, 65_536, 2]
	var msg := "expected [index 0's amount, energy, solute amount, position; 1's amount and energy, 11's amount, energy and position; 2's and 3's amounts; the sum over 4 to 7; 8's and 13's amounts and 13's position; 9's and 12's amounts and 12's position; live; the flag] = %s with index 10's words %s, then after a second run [0, 10, 14, 15's amounts, A's and B's counts, live, 8's and 13's amounts, cell 11's count] = [75001, 75000, 75000, 75000, 4, 4, 18, 65536, 65536, 2]; got %s, %s, %s" % [
		str(expected), str(expected_words), str(got), str(new_words), str(second)]
	return H.result("split_below_halves", ok, msg)


static func laid_split_below() -> LiquidState:
	## The scene of split_below_halves as laid, the lists not yet built: a
	## 5x4 state with ten waters in five cells, as that test's comment
	## places them. A builder, so that the size rule's suite walks the
	## same state (size_walk_in_force_within).
	var s := L.state(5, 4)
	var first := L.add(s, POS_ONE + 1000, POS_ONE + 2000, 3, 4, H.WATER, LIQUID, 300_001, 1001)
	s.set_particle(first, W_SOLUTE_A, H.IRON)
	s.set_particle(first, W_SOLUTE_AMT_A, 11)
	for k in range(3):
		_add_at(s, 2, 1, H.WATER, LIQUID, SPAWN + 1, 20 + k)
	for _k in range(4):
		_add_at(s, 3, 1, H.WATER, LIQUID, SPAWN + 1, 0)
	_add_at(s, 1, 2, H.WATER, LIQUID, SPAWN, 0)
	L.add(s, 4 * POS_ONE + 65_000, POS_ONE + 65_000, 0, 0, H.WATER, LIQUID, 2 * SPAWN + 2, 0)
	return s


static func laid_split_edges() -> LiquidState:
	## The scene of split_half_stays_in_its_cell as laid, the lists not
	## yet built: a 6x4 state with the cells 8 and 15 obstacles and five
	## waters of 262_144 at energy 100, each alone in its cell, at the
	## places that test's comment gives. A builder, so that the size
	## rule's suite walks the same state (size_walk_in_force_within).
	var s := L.state(6, 4)
	s.obstacle[8] = 1
	s.obstacle[15] = 1
	var places: Array = [[POS_ONE + 60_000, POS_ONE + 30_000], [3 * POS_ONE + 30_000, POS_ONE + 60_000],
		[4 * POS_ONE + 30_000, POS_ONE + 1000], [POS_ONE + 57_343, 2 * POS_ONE + 30_000], [4 * POS_ONE + 57_344, 2 * POS_ONE + 30_000]]
	for place: Array in places:
		L.add(s, int(place[0]), int(place[1]), 0, 0, H.WATER, LIQUID, 2 * SPAWN, 100)
	return s


static func _test_split_half_stays_in_its_cell() -> Dictionary:
	## Ruling R91 (2026-11-11, plan Task 16b; design 5): a split's half is
	## placed SPLIT_OFFSET_Q = 8192 forward on the drawn axis when that
	## place is inside its particle's cell, and 8192 back otherwise; 8192
	## is an eighth of a cell, so one of the two is inside. Before the
	## ruling the half went forward, clamped to the grid alone, and could
	## land in the next cell: in an obstacle, from which stage 14's
	## push-out put it in the obstacle's first open neighbour, liquid on a
	## wall's rim it never flowed over, the mirror law of 7.4 failing at
	## that hash point. A 6x4 state, run seed 1 at tick 2, five waters of
	## 262_144 at energy 100, each alone in its cell, so each splits into
	## two of 131_072; the draws FixedMath.hash32(1, 2, cell, 0x5157) & 1
	## are x for the cells 7, 13 and 16 and y for 9 and 10 (2_200_360_450,
	## 2_299_020_336 and 4_063_597_144 even; 623_160_739 and 466_250_751
	## odd). Fractions of the cell on the drawn axis:
	##   - cell (1, 1) = 7, x at 60_000, the cell to its right, 8, an
	##     obstacle: forward is 68_192, in the obstacle; the half is
	##     placed back, at x = 65_536 + 60_000 - 8192 = 117_344;
	##   - cell (3, 1) = 9, y at 60_000, the cell below it, 15, an
	##     obstacle: the half at y = 65_536 + 60_000 - 8192 = 117_344;
	##   - cell (4, 1) = 10, y at 1000, away from the edge: forward as
	##     before, y = 65_536 + 1000 + 8192 = 74_728;
	##   - cell (1, 2) = 13, x at 57_343, the last place from which
	##     forward is inside: x = 65_536 + 57_343 + 8192 = 131_071;
	##   - cell (4, 2) = 16, x at 57_344, the first from which it is
	##     not: x = 4 * 65_536 + 57_344 - 8192 = 311_296.
	## Every half is in its particle's cell (indices 5 to 9 in the cells
	## 7, 9, 10, 13 and 16), the other coordinate is the particle's, the
	## two obstacle cells hold no particle and the buffer holds 10. Fails
	## before the ruling's change. Break: place every half forward (the
	## halves of cells 7, 9 and 16 stand in the cells 8, 15 and 17).
	var s := laid_split_edges()
	LiqCellLists.run(s)
	LiqMergeSplit.run(s, 2, 1)
	var cells: Array[int] = [7, 9, 10, 13, 16]
	var axes: Array[int] = []
	for cell in cells:
		axes.append(FixedMath.hash32(1, 2, cell, 0x5157) & 1)
	var halves: Array[int] = []
	var amounts: Array[int] = []
	for k in range(5):
		var i := 5 + k
		if i < s.live:
			halves.append_array([s.cell_of_particle(i), s.particle(i, W_POS_X), s.particle(i, W_POS_Y)])
			amounts.append_array([s.particle(k, W_AMOUNT), s.particle(i, W_AMOUNT)])
	var expected: Array[int] = [
		7, 117_344, POS_ONE + 30_000,
		9, 3 * POS_ONE + 30_000, 117_344,
		10, 4 * POS_ONE + 30_000, 74_728,
		13, 131_071, 2 * POS_ONE + 30_000,
		16, 311_296, 2 * POS_ONE + 30_000,
	]
	var in_obstacles := _live_in(s, 8) + _live_in(s, 15)
	var ok := (axes == [0, 1, 1, 0, 0] and halves == expected and amounts == [SPAWN, SPAWN, SPAWN, SPAWN, SPAWN, SPAWN, SPAWN, SPAWN, SPAWN, SPAWN]
		and in_obstacles == 0 and s.live == 10)
	var msg := ("expected the draws [0, 1, 1, 0, 0], each half's [cell, x, y] = %s, every particle and half at %d, no particle "
		+ "in the obstacle cells 8 and 15 and 10 live; got draws %s, halves %s, amounts %s, in obstacles %d, live %d") % [
			str(expected), SPAWN, str(axes), str(halves), str(amounts), in_obstacles, s.live]
	return H.result("split_half_stays_in_its_cell", ok, msg)


static func _test_merge_escaped_list_order() -> Dictionary:
	## The escaped list and the spigot sums of the readback (design 7.2;
	## ruling R9 of 2026-11-02): one entry per non-zero (cell, substance)
	## of the escaped sums, cell ascending then substance ascending, the
	## energy joined from its two words, and the spigot's substance and the
	## tick's two sums; LiquidTwinSolver.readback copies them out and then
	## clears the sums (LiquidState.clear_escaped), so the next readback
	## lists nothing. A 4x4 twin solver (sub_cap 9) with the sums set by
	## hand: cell 9's steam entry (9 * 9 + 5 = 86) amount 1000 with the
	## energy words (0, 70); cell 5's steam entry (50) amount 2000 with the
	## words (1, 5), 2^32 + 5 = 4_294_967_301; cell 5's air entry (46)
	## amount 300 with (0, 3); the spigot's substance WATER, spigot_amount
	## 777, spigot_energy 888. The lists: cells [5, 5, 9], substances [1, 5,
	## 5], amounts [300, 2000, 1000], energies [3, 4_294_967_301, 70]; the
	## spigot fields 4, 777, 888; readbacks_run 1; then the state's escaped
	## amount and energy words and its spigot sums are 0, and a second
	## readback (a fresh solver is awake, so it is built: readbacks_run 2)
	## lists nothing with the spigot sums 0. Break: list by substance then
	## cell ([5, 9, 5]), join the energy words by addition (2^32 + 5 reads
	## 6), or leave the sums to LiqClear (the second readback lists them
	## again).
	var solver := _solver(4, 4, 1)
	var s := solver.state
	s.escaped_amount[86] = 1000
	s.escaped_energy_lo[86] = 70
	s.escaped_amount[50] = 2000
	s.escaped_energy_hi[50] = 1
	s.escaped_energy_lo[50] = 5
	s.escaped_amount[46] = 300
	s.escaped_energy_lo[46] = 3
	s.spigot["substance"] = H.WATER
	s.spigot_amount = 777
	s.spigot_energy = 888
	var r := solver.readback()
	var cleared: Array[int] = [L.sum_of(s.escaped_amount), L.sum_of(s.escaped_energy_lo), L.sum_of(s.escaped_energy_hi),
		s.spigot_amount, s.spigot_energy, solver.readbacks_run()]
	var again := solver.readback()
	var after: Array[int] = [again.escaped_cell.size(), again.escaped_amount.size(), again.spigot_amount, again.spigot_energy, solver.readbacks_run()]
	var spigot: Array[int] = [r.spigot_substance, r.spigot_amount, r.spigot_energy]
	var ok := (r.escaped_cell == PackedInt32Array([5, 5, 9]) and r.escaped_substance == PackedInt32Array([H.AIR, H.STEAM, H.STEAM])
		and r.escaped_amount == PackedInt64Array([300, 2000, 1000]) and r.escaped_energy == PackedInt64Array([3, 4_294_967_301, 70])
		and spigot == [H.WATER, 777, 888] and cleared == [0, 0, 0, 0, 0, 1] and after == [0, 0, 0, 0, 2])
	var msg := "expected the cells [5, 5, 9], the substances [1, 5, 5], the amounts [300, 2000, 1000], the energies [3, 4294967301, 70], the spigot [4, 777, 888], the state cleared with readbacks_run 1 ([0, 0, 0, 0, 0, 1]) and the second readback empty ([0, 0, 0, 0, 2]); got %s, %s, %s, %s, %s, %s, %s" % [
		str(r.escaped_cell), str(r.escaped_substance), str(r.escaped_amount), str(r.escaped_energy), str(spigot), str(cleared), str(after)]
	return H.result("merge_escaped_list_order", ok, msg)


static func _test_apply_energy_edit_keeps_flag_clear() -> Dictionary:
	## Design 6.4 and 7.3 on the twin's apply and readback (rulings R18 and
	## the readback skip of plan Task 10): an energy edit sets no flag and
	## wakes nothing, so a heated pool at rest stays asleep, yet the readback
	## after it is built since the merge changed; a REMOVE sets the flag and
	## wakes the solver. A 4x4 twin solver with one water particle of
	## 30_000 (SMALL) at energy 0 resting on the floor of cell (1, 2) = 9
	## (driver_skip_exact's fixture at another amount: the floor carries
	## it, a fixed point whatever it holds; until amendment 3 the particle
	## was of SPAWN_AMOUNT_Q, which the lone clause, S33, halves at the
	## first apply, waking the solver: 30_000 is under two slivers, 32_768,
	## and no sliver, so the apply's walk leaves it at every boundary).
	## run_substeps(0, 12): 1 run, 11 skipped, asleep; the first readback is
	## built (readbacks_run 1) with cell 9's energy 0. apply with
	## set_energy(9, 5000) at tick 1: the particle's energy is 5000 (M =
	## fine(30_000) = 30_000 * 1024 above 0, one particle takes all), both
	## changed words read 0, and run_substeps(0, 12) skips all twelve (1 run,
	## 23 skipped); the readback is built again (2) with cell 9's energy
	## 5000, and the readback after that, nothing having changed, is the
	## held one (still 2, the same object). apply with remove(9, WATER,
	## LIQUID, 1000, 30_000) at tick 2: the amount is 30_000 - 1000 =
	## 29_000 (floor(30_000 * 1000 / 30_000) = 1000, no remainder),
	## changed[flag] reads 1, and run_substeps(0, 12) runs one substep (the
	## wake) whose verdict is clear again (2 run, 34 skipped); the readback
	## is built (3) and the water slot of cell 9 holds 29_000. Break: set
	## the flag on the energy word (the second run_substeps would run a
	## substep: [2, 22]), wake on an energy edit (the same), skip the
	## readback after an edit (the second would hold energy 0), or build a
	## readback when nothing changed (the third reading 3).
	var solver := _solver(4, 4, 1)
	var s := solver.state
	var no_spawns: Array[Dictionary] = []
	L.add(s, POS_ONE + HALF, 3 * POS_ONE - 1, 0, 0, H.WATER, LIQUID, SMALL, 0)
	solver.run_substeps(0, SUBSTEPS)
	var first := solver.readback()
	var got: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run(), first.cell_energy(9)]
	var heat := LiquidEdits.new()
	heat.add_set_energy(9, 5000)
	solver.apply(heat, no_spawns, _off(), 1)
	got.append_array([s.particle(0, W_ENERGY), s.changed[0], s.changed[1]])
	solver.run_substeps(0, SUBSTEPS)
	var second := solver.readback()
	got.append_array([solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run(), second.cell_energy(9)])
	var third := solver.readback()
	got.append_array([solver.readbacks_run(), 1 if third == second else 0])
	var remove := LiquidEdits.new()
	remove.add_remove(9, H.WATER, LIQUID, 1000, SMALL)
	solver.apply(remove, no_spawns, _off(), 2)
	got.append_array([s.particle(0, W_AMOUNT), s.changed[s.flag]])
	solver.run_substeps(0, SUBSTEPS)
	var fourth := solver.readback()
	got.append_array([solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run(),
		fourth.slot_amount[fourth.slot_index(9, H.WATER, LIQUID)]])
	var expected: Array[int] = [1, 11, 1, 0, 5000, 0, 0, 1, 23, 2, 5000, 2, 1, SMALL - 1000, 1, 2, 34, 3, SMALL - 1000]
	var ok := got == expected
	var msg := "expected [run, skipped, readbacks, cell 9's energy after the first tick; the energy and the two changed words after set_energy; run, skipped, readbacks, the energy after the second tick; readbacks and sameness of the held readback; the amount and the flag after the remove; run, skipped, readbacks, the slot amount after the third tick] = %s; got %s" % [
		str(expected), str(got)]
	return H.result("apply_energy_edit_keeps_flag_clear", ok, msg)


static func _floor_water(solver: LiquidTwinSolver) -> void:
	## A pool of four cells, (1, 4) to (4, 4) of a 6x6 grid, four waters of
	## SPAWN_AMOUNT_Q at the quarter points of each, at rest, energy 0.
	var quarters: Array[int] = [POS_ONE / 4, 3 * POS_ONE / 4]
	for x in range(1, 5):
		for sy in quarters:
			for sx in quarters:
				L.add(solver.state, x * POS_ONE + sx, 4 * POS_ONE + sy, 0, 0, H.WATER, LIQUID, SPAWN, 0)


static func _pour_ticks(solver: LiquidTwinSolver, event: Dictionary, substeps: int) -> void:
	## Drives the solver through substeps of ticks of twelve as the
	## boundary does: at each tick's first substep an apply with no edits
	## and no spawns and the event, then run_substeps(substep, 1).
	var no_spawns: Array[Dictionary] = []
	for k in range(substeps):
		var tick := k / SUBSTEPS
		var sub := k - tick * SUBSTEPS
		if sub == 0:
			solver.apply(LiquidEdits.new(), no_spawns, event, tick)
		solver.run_substeps(sub, 1)


static func _test_twin_save_load_hash() -> Dictionary:
	## The save of P6 and the hash of P7 (design 8; ruling R30 of the
	## plan's ledger): save returns the particle buffer (live * 16 words),
	## live, p, the spigot state with its carry and the tick index,
	## integers alone; load restores them and marks the solver awake; a
	## save and load mid-run changes no hash. 6x6 twin solvers (run seed 7)
	## with _floor_water's pool and the spigot on from tick 0, water at the
	## centre of cell (2, 1) aimed down at POS_ONE per tick at rate 349_525
	## = 12 * 29_127 + 1 per tick (each substep spawns one particle of
	## 29_127 and the carry grows by one, wrapping at the twelfth, so after
	## eighteen substeps it is 6, a saved remainder above 0), driven as the
	## boundary drives them (an apply at each tick's first substep). The
	## whole run: two ticks, 24 substeps. The cut run: tick 0 and six
	## substeps of tick 1, then save; a fresh solver loads the save and runs
	## substeps 6 to 11 of tick 1: its hash, its particle buffer, its p and
	## its live count equal the whole run's, and it ran the 6 substeps
	## (awake after the load). The save's particles are data["live"] * 16
	## words, its p 36 entries, its carry 6, its tick 1; the hash at the cut
	## differs from the end's (the stream kept falling: the vacuity
	## guard); and a solver loaded from the same save with the tick
	## overwritten to 0 ends at another hash, since the spigot's spread
	## draws are keyed by the tick (design 6.7, P2): the tick is state the
	## save must carry (R30). Break: leave the tick out of the save (the
	## resumed run draws tick 0's spreads: the wrong-tick hash), leave the
	## carry out (the resumed spigot's schedule drifts from the whole
	## run's by the twelfth substep), leave p out (the pressure restarts
	## from 0), or load the solver asleep (the resumed run skips).
	var event := _event(true, 2 * POS_ONE + HALF, POS_ONE + HALF, POS_ONE, 349_525)
	var whole := _solver(6, 6, 7)
	_floor_water(whole)
	_pour_ticks(whole, event, 2 * SUBSTEPS)
	var cut := _solver(6, 6, 7)
	_floor_water(cut)
	_pour_ticks(cut, event, SUBSTEPS + 6)
	var mid_hash := cut.state_hash()
	var data := cut.save()
	var resumed := _solver(6, 6, 7)
	resumed.load(data)
	resumed.run_substeps(6, 6)
	var wrong_tick := _solver(6, 6, 7)
	var altered := data.duplicate(true)
	altered["tick"] = 0
	wrong_tick.load(altered)
	wrong_tick.run_substeps(6, 6)
	var saved_particles: PackedInt32Array = data["particles"]
	var saved_p: PackedInt32Array = data["p"]
	var saved_spigot: Dictionary = data["spigot"]
	var saved_live: int = data["live"]
	var saved_carry: int = saved_spigot["carry"]
	var saved_tick: int = data["tick"]
	var got: Array[int] = [saved_particles.size(), saved_live * 16, saved_p.size(), saved_carry, saved_tick,
		resumed.substeps_run(), resumed.substeps_skipped(), whole.substeps_run(), whole.live_count(), resumed.live_count()]
	var expected: Array[int] = [saved_live * 16, saved_live * 16, 36, 6, 1, 6, 0, 24, whole.live_count(), whole.live_count()]
	var same := (whole.state_hash() == resumed.state_hash() and whole.state.particles == resumed.state.particles
		and whole.state.p == resumed.state.p)
	var moved := mid_hash != whole.state_hash() and saved_live > 16
	var tick_matters := wrong_tick.state_hash() != whole.state_hash()
	var ok := got == expected and same and moved and tick_matters
	var msg := "expected [the saved words, live * 16, p's size, the carry, the tick, the resumed run's counts, the whole run's count, the two live counts] = %s with equal hashes, buffers and p, the cut hash different from the end's and the wrong-tick hash different too; got %s, same %s, moved %s, tick matters %s (hashes %d, %d, cut %d, wrong tick %d)" % [
		str(expected), str(got), str(same), str(moved), str(tick_matters), whole.state_hash(), resumed.state_hash(), mid_hash, wrong_tick.state_hash()]
	return H.result("twin_save_load_hash", ok, msg)


static func _test_twin_hash_covers_pressure() -> Dictionary:
	## The hash of P7 covers the particle buffer word by word, then p, then
	## the spigot state with its carry. Five 4x4 twin solvers each holding
	## one water particle of SPAWN_AMOUNT_Q at energy 10 at the centre of
	## cell (1, 1): a and e are the same and hash the same; b differs in
	## p[5] = 7 alone; c in the spigot's carry = 3 alone; d in the
	## particle's energy word, 11; each hashes differently from a; a fresh
	## solver without the particle hashes differently too. Break: fold the
	## particles alone (b, c and d read a's hash), or the motion words
	## alone (d reads a's).
	var solvers: Array[LiquidTwinSolver] = []
	for _k in range(5):
		var solver := _solver(4, 4, 1)
		_add_at(solver.state, 1, 1, H.WATER, LIQUID, SPAWN, 10)
		solvers.append(solver)
	solvers[1].state.p[5] = 7
	solvers[2].state.spigot["carry"] = 3
	solvers[3].state.set_particle(0, W_ENERGY, 11)
	var a := solvers[0].state_hash()
	var hashes: Array[int] = [solvers[1].state_hash(), solvers[2].state_hash(), solvers[3].state_hash(), solvers[4].state_hash(), _solver(4, 4, 1).state_hash()]
	var ok := hashes[0] != a and hashes[1] != a and hashes[2] != a and hashes[3] == a and hashes[4] != a
	var msg := "expected b, c, d and the empty solver to hash differently from a = %d and e the same; got %s" % [a, str(hashes)]
	return H.result("twin_hash_covers_pressure", ok, msg)


static func _test_readback_held_flows_once() -> Dictionary:
	## Ruling R31 of the plan's ledger (design 7.2, 6.4): a held readback
	## carries the tick's flows once. readback returns the escaped list
	## and the spigot sums on the readback it builds, and every held
	## return hands back the merge with the flows empty, so a bridge that
	## credits the escaped gas and books the spigot sums from a held
	## readback books nothing twice. A 4x4 twin solver with a water
	## particle of 30_000 (SMALL: under two slivers, so the lone clause of
	## amendment 3, S33, leaves it at the apply; a particle of
	## SPAWN_AMOUNT_Q, as this test laid until then, is halved there and
	## wakes the solver) resting on the floor of cell (2, 2) = 10
	## and a steam bubble of SPAWN_AMOUNT_Q at energy 333 at the centre of
	## cell (1, 2) = 9, whose cell above, (1, 1) = 5, is open and empty:
	## run_substeps(0, 12): at substep 0 the bubble, carried by the floor
	## and at rest, converts (stage 15: its cell's fill_liquid 0, the cell
	## above open at 0), which sets the flag; substep 1 maps the state to
	## itself (the dead bubble is absent, the water rests) and the rest
	## are skipped: 2 run, 10 skipped. The spigot sums are set by hand to
	## 777 and 888 (the spigot is off: a tick of its own would keep the
	## solver awake). The first readback is built (readbacks_run 1): the
	## escaped list [cell 9, STEAM, 131_072, 333], the spigot sums 777 and
	## 888, cell 10's water slot at 30_000 and no slot for cell 9. An
	## empty apply at tick 1 (compaction drops the dead bubble: live 1; no
	## mend, merge or split, so nothing wakes) and run_substeps(0, 12), all
	## twelve skipped (2 run, 22 skipped): the second readback is the held
	## one (readbacks_run 1), its escaped arrays empty, its spigot sums 0,
	## its live 1 and its slot columns equal to the first's. Break: hand
	## the held readback back as it was (the escaped entry and the sums
	## again), or rebuild it (readbacks_run 2).
	var solver := _solver(4, 4, 1)
	var s := solver.state
	var no_spawns: Array[Dictionary] = []
	L.add(s, 2 * POS_ONE + HALF, 3 * POS_ONE - 1, 0, 0, H.WATER, LIQUID, SMALL, 0)
	_add_at(s, 1, 2, H.STEAM, GAS, SPAWN, 333)
	solver.run_substeps(0, SUBSTEPS)
	s.spigot_amount = 777
	s.spigot_energy = 888
	var first := solver.readback()
	var first_slots: Array[int] = []
	first_slots.append_array(_cell_slots(first, 10))
	first_slots.append_array(_cell_slots(first, 9))
	var got: Array[int] = [solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run(),
		first.escaped_cell.size(), first.spigot_amount, first.spigot_energy, first.live, first.slot_index(9, H.STEAM, GAS)]
	var first_escaped: Array[int] = []
	if first.escaped_cell.size() == 1:
		first_escaped = [first.escaped_cell[0], first.escaped_substance[0], first.escaped_amount[0], first.escaped_energy[0]]
	solver.apply(LiquidEdits.new(), no_spawns, _off(), 1)
	solver.run_substeps(0, SUBSTEPS)
	var second := solver.readback()
	var second_slots: Array[int] = []
	second_slots.append_array(_cell_slots(second, 10))
	second_slots.append_array(_cell_slots(second, 9))
	got.append_array([solver.substeps_run(), solver.substeps_skipped(), solver.readbacks_run(),
		second.escaped_cell.size(), second.escaped_substance.size(), second.escaped_amount.size(), second.escaped_energy.size(),
		second.spigot_amount, second.spigot_energy, second.live, s.live])
	var expected: Array[int] = [2, 10, 1, 1, 777, 888, 2, -1, 2, 22, 1, 0, 0, 0, 0, 0, 0, 1, 1]
	var ok := got == expected and first_escaped == [9, H.STEAM, SPAWN, 333] and second_slots == first_slots and first_slots[3] == SMALL
	var msg := "expected [run, skipped, readbacks, the escaped entries, the spigot sums, live, cell 9's steam slot after the first tick; run, skipped, readbacks, the four escaped sizes, the spigot sums, the readback's live, the state's live after the held return] = %s with the escaped entry [9, 5, 131072, 333] and the slot columns of cells 10 and 9 equal between the two readbacks; got %s, entry %s, slots %s and %s" % [
		str(expected), str(got), str(first_escaped), str(first_slots), str(second_slots)]
	return H.result("readback_held_flows_once", ok, msg)


static func _test_apply_merge_wakes_solver() -> Dictionary:
	## Ruling R29 of the plan's ledger (design 5, 6.4; exact P5): a merge
	## or a split in the apply is new motion state no substep has mapped to
	## itself, so it wakes the solver and marks the readback as an edit
	## does. Two 3x4 twin solvers, the skip on and off, whose wall ring
	## leaves an interior one cell wide, (1, 1) = 4 over (1, 2) = 7, each
	## with 17 waters of 30_000 at rest at distinct positions in cell 7
	## over the floor (x = POS_ONE + 1000 + 3000 k, y = 2 * POS_ONE + 100 +
	## 50 k, k = 0 to 16, all inside the cell). Why one cell wide: since
	## the settling plan's Task 14 the settle stage (stage 14b) levels a
	## pool into an open cell beside it, so a pool in cell 9 of a 4x4 grid
	## beside the open cell 10 would spread there and be no fixed point.
	## Substep 0 maps
	## the state to itself, stage by stage: fill_all 510_000 is under
	## FLUID_FILL_Q, so cell 7 is AIR, and cell 4 is empty and AIR; with
	## no FLUID cell the solve has no equation and the faces no pressure
	## to take (cell 7 presses by S22, at rest and borne by the floor, but
	## only a FLUID neighbour reads a pressing cell, and it has none); the
	## floor, an obstacle, carries every particle (carried_below), so
	## stage 13 blends each as a pool particle on a field at rest, its
	## velocity 0 kept, and stage 14 gives it no gravity and a step of 0;
	## stage 13b skips liquid; the settle stage's horizontal pairs all
	## hold an obstacle and are skipped, and of its vertical pairs only
	## (4, 7) runs, one class, every candidate of which would lift water
	## from 7 into 4 and none lowers the potential: nothing is taken;
	## stage 15 has no gas. run_substeps(0, 12): the skip-on solver runs
	## 1 and skips 11, asleep, and its first readback is built
	## (readbacks_run 1) with cell 7's water slot at count 17. An apply at
	## tick 1 with no edit, no spawn and the spigot off: the walk with the
	## size rule finds no sliver (30_000 is not under SIZE_MIN_Q =
	## 16_384), and 17 is above MERGE_ABOVE, so it merges the two
	## lowest-index particles (60_000, within the spawn amount, at the
	## mean position (POS_ONE + 2500, 2 * POS_ONE + 125), velocity 0); 16
	## are left, not under SPLIT_BELOW, and none above the spawn amount,
	## so nothing splits. The apply wakes the solver, so run_substeps(0,
	## 12) runs the first substep, which maps the merged state to itself
	## as above (2 run, 22 skipped), and the next readback is rebuilt
	## (readbacks_run 2) with the slot at count 16 and amount 510_000;
	## live_count 16. The skip-off twin, driven the same way, runs all 24
	## and ends at the same hash (the skip exact, P5). Break: wake on
	## edits, spawns and the spigot alone (the skip-on solver reads 1 run
	## and 23 skipped, the merged state never run; the readback, marked by
	## the merge, is still rebuilt: 2, at count 16), or mark the readback
	## on them alone as well (readbacks_run 1 and a slot count of 17 from
	## the held readback).
	var a := _solver(3, 4, 1)
	var b := _solver(3, 4, 1)
	b.skip_enabled = false
	var no_spawns: Array[Dictionary] = []
	for k in range(17):
		L.add(a.state, POS_ONE + 1000 + 3000 * k, 2 * POS_ONE + 100 + 50 * k, 0, 0, H.WATER, LIQUID, 30_000, 0)
		L.add(b.state, POS_ONE + 1000 + 3000 * k, 2 * POS_ONE + 100 + 50 * k, 0, 0, H.WATER, LIQUID, 30_000, 0)
	a.run_substeps(0, SUBSTEPS)
	b.run_substeps(0, SUBSTEPS)
	var first := a.readback()
	b.readback()
	var got: Array[int] = [a.substeps_run(), a.substeps_skipped(), a.readbacks_run(), first.slot_count[first.slot_index(7, H.WATER, LIQUID)]]
	a.apply(LiquidEdits.new(), no_spawns, _off(), 1)
	b.apply(LiquidEdits.new(), no_spawns, _off(), 1)
	a.run_substeps(0, SUBSTEPS)
	b.run_substeps(0, SUBSTEPS)
	var second := a.readback()
	var slot := second.slot_index(7, H.WATER, LIQUID)
	got.append_array([a.substeps_run(), a.substeps_skipped(), a.readbacks_run(), second.slot_count[slot], second.slot_amount[slot],
		a.live_count(), b.substeps_run(), b.substeps_skipped(), b.live_count()])
	var expected: Array[int] = [1, 11, 1, 17, 2, 22, 2, 16, 510_000, 16, 24, 0, 16]
	var same := a.state_hash() == b.state_hash()
	var ok := got == expected and same
	var msg := "expected [run, skipped, readbacks, the slot count after the first tick; run, skipped, readbacks, the slot count and amount, live after the merging apply and the second tick; the skip-off twin's counts and live] = %s with equal hashes; got %s, equal %s" % [
		str(expected), str(got), str(same)]
	return H.result("apply_merge_wakes_solver", ok, msg)


static func _test_apply_walks_sized() -> Dictionary:
	## The boundary's walk is the sized walk (settling design 2026-11-23,
	## 6.11; the settling plan's Task 14 wires it): LiquidTwinSolver.apply
	## mends a sliver and divides a particle above SIZE_MAX_Q whatever
	## the cell's count, where the walk before the size rule merged above
	## MERGE_ABOVE and split under SPLIT_BELOW alone. A 5x4 twin (cells y
	## * 5 + x) with two cells laid, every particle water at its cell's
	## centre at rest:
	##   - cell (1, 2) = 11: one of three eighths, 393_216 (index 0), and
	##     five of SPAWN_AMOUNT_Q, 131_072 (1 to 5). Six live particles,
	##     not under SPLIT_BELOW, so the clause in force leaves the cell;
	##     393_216 is above SIZE_MAX_Q = 262_144, so the size clause
	##     halves it: the new particle takes 393_216 / 2 = 196_608 and is
	##     appended at index 8, the original keeps 393_216 - 196_608 =
	##     196_608;
	##   - cell (3, 2) = 13: one of 100_000 (index 6) and a sliver of
	##     10_000 (index 7), under SIZE_MIN_Q = 16_384. Two live
	##     particles, neither above the spawn amount, so the clause in
	##     force leaves the cell; the sliver has a partner (100_000 +
	##     10_000 = 110_000 is within SIZE_MAX_Q), so the mend joins it
	##     into the lower index, 6, at 110_000, and index 7 is dead. The
	##     split pass then finds index 6 alone of its key in its cell
	##     (the dead sliver is no particle), liquid, of two slivers or
	##     more and on the floor row (the cell below is the ring, an
	##     obstacle: the floor carries it, it is not in flight), so the
	##     lone clause of amendment 3 (S33) halves it: the new particle
	##     takes 110_000 / 2 = 55_000 and is appended at index 9, after
	##     cell 11's (the cells are walked in order), and index 6 keeps
	##     55_000.
	## One apply at tick 1 with no edit, no spawn and the spigot off,
	## then the compaction the apply ends with (the dead slot dropped,
	## the order kept): nine live particles of amounts [196_608, 131_072
	## x 5, 55_000, 196_608, 55_000], their cells [11 x 6, 13, 11, 13],
	## the sum 1_158_576 as laid (393_216 + 5 * 131_072 + 110_000). Break:
	## call the walk before the size rule from the apply (the amounts
	## read [393_216, 131_072 x 5, 100_000, 10_000]), drop the mend
	## ([196_608, 131_072 x 5, 100_000, 10_000, 196_608]: beside its
	## partner neither of cell 13's two is a lone particle),
	## drop the size clause of the split ([393_216, 131_072 x 5, 55_000,
	## 55_000]), or leave the lone clause out of the apply's walk
	## ([196_608, 131_072 x 5, 110_000, 196_608], eight live).
	var solver := _solver(5, 4, 1)
	var s := solver.state
	_add_at(s, 1, 2, H.WATER, LIQUID, 393_216, 0)
	for _k in range(5):
		_add_at(s, 1, 2, H.WATER, LIQUID, SPAWN, 0)
	_add_at(s, 3, 2, H.WATER, LIQUID, 100_000, 0)
	_add_at(s, 3, 2, H.WATER, LIQUID, 10_000, 0)
	var no_spawns: Array[Dictionary] = []
	solver.apply(LiquidEdits.new(), no_spawns, _off(), 1)
	var amounts: Array[int] = []
	var cells: Array[int] = []
	var total := 0
	for i in range(s.live):
		amounts.append(s.particle(i, W_AMOUNT))
		cells.append(s.cell_of_particle(i))
		total += s.particle(i, W_AMOUNT)
	var expected: Array[int] = [196_608, SPAWN, SPAWN, SPAWN, SPAWN, SPAWN, 55_000, 196_608, 55_000]
	var expected_cells: Array[int] = [11, 11, 11, 11, 11, 11, 13, 11, 13]
	var ok := amounts == expected and cells == expected_cells and total == 1_158_576 and solver.live_count() == 9
	var msg := "expected the amounts %s in the cells %s after one apply, their sum 1_158_576, live 9; got %s in %s, sum %d, live %d" % [
		str(expected), str(expected_cells), str(amounts), str(cells), total, solver.live_count()]
	return H.result("apply_walks_sized", ok, msg)


static func _credits(s: LiquidState) -> Array[int]:
	## Every particle's sink credit, word 14, in index order.
	var a: Array[int] = []
	for i in range(s.live):
		a.append(s.particle(i, W_SINK_CREDIT))
	return a


static func laid_credit_means() -> LiquidState:
	## The scene of credit_merge_and_mend_mean, the lists built: a 6x4
	## state with three cells of seventeen waters, one of two and one of
	## three, the credits as that test's comment gives them.
	var s := L.state(6, 4)
	var pairs: Array = [[60_000, 0], [-60_000, 0], [60_000, -30_000]]
	for k in range(3):
		var pair: Array = pairs[k]
		var of_large: int = pair[0]
		var of_small: int = pair[1]
		var large := _add_at(s, 1 + k, 1, H.WATER, LIQUID, 100_000, 0)
		var small := _add_at(s, 1 + k, 1, H.WATER, LIQUID, 31_072, 0)
		s.set_particle(large, W_SINK_CREDIT, of_large)
		s.set_particle(small, W_SINK_CREDIT, of_small)
		for _n in range(15):
			_add_at(s, 1 + k, 1, H.WATER, LIQUID, SPAWN / 2 + 1, 0)
	var passing := _add_at(s, 4, 1, H.WATER, LIQUID, 114_681, 0)
	var sliver := _add_at(s, 4, 1, H.WATER, LIQUID, 16_383, 0)
	s.set_particle(passing, W_SINK_CREDIT, -20_001)
	s.set_particle(sliver, W_SINK_CREDIT, POS_ONE)
	_add_at(s, 1, 2, H.WATER, LIQUID, 16_383, 0)
	var below := _add_at(s, 1, 2, H.WATER, LIQUID, 114_681, 0)
	s.set_particle(below, W_SINK_CREDIT, 40_000)
	_add_at(s, 1, 2, H.WATER, LIQUID, 20_000, 0)
	LiqCellLists.run(s)
	return s


static func _credit_means_pins(s: LiquidState) -> Array[int]:
	## [amount, credit] of the particles 0, 17, 34, 51 and 53 of
	## laid_credit_means, ten ints.
	var pins: Array[int] = []
	for i: int in [0, 17, 34, 51, 53]:
		pins.append_array([s.particle(i, W_AMOUNT), s.particle(i, W_SINK_CREDIT)])
	return pins


static func _test_credit_merge_and_mend_mean() -> Dictionary:
	## The sink credit at a merge and at a mend (settling design 6.9, "the
	## credit, wherever a particle is touched", and 6.11): the credit of
	## the particle that remains is the amount-weighted mean of the two,
	## (c_i * a_i + c_j * a_j) / (a_i + a_j), by orientation, as its
	## velocity is. A mean leaves a particle's progress in its passage
	## about where it was when a sliver joins it; "the lower index keeps
	## its own" would hand it the sliver's. A 6x4 state, one walk at tick
	## 0 with run seed 1.
	## Three cells of seventeen waters, where the merge in force joins
	## its lowest pair, the indices of 100_000 and 31_072 (131_072
	## together; the fifteen others are 65_537 and pair with nothing
	## before them), no particle being a sliver:
	##   A = 7, credits 60_000 and 0: 60_000 * 100_000 / 131_072 =
	##     6_000_000_000 / 131_072 = 45_776 (131_072 * 45_776 =
	##     5_999_951_872, 48_128 short).
	##   B = 8, credits -60_000 and 0: -45_776 by orientation (a floor
	##     gives -45_777).
	##   C = 9, credits 60_000 and -30_000: (6_000_000_000 - 30_000 *
	##     31_072) / 131_072 = 5_067_840_000 / 131_072 = 38_664 (131_072 *
	##     38_664 = 5_067_767_808, 72_192 short).
	## Two cells which the mend takes (the merge and the clause in force
	## leave them), a sliver of 16_383 with a particle of 114_681, seven
	## of it, so the mean is (7 * c + c') / 8:
	##   D = 10, index 51 of 114_681 at -20_001 and the sliver, 52, at
	##     65_536, the range's top: (7 * -20_001 + 65_536) / 8 = -74_471
	##     / 8 = -9308 by orientation (-9308.875; a floor gives -9309),
	##     into index 51.
	##   E = 13, the sliver, index 53, at 0 and index 54 of 114_681 at
	##     40_000, a particle in mid-passage: 7 * 40_000 / 8 = 35_000,
	##     into index 53, the lower index, the sliver's (54 is its
	##     lowest-index partner). A third water of 20_000 at credit 0,
	##     index 55, laid last, keeps every word.
	## The lone clause of amendment 3 (S33) divides nothing here, and
	## the scene is laid so: E's 131_064 has a second of its key in its
	## cell, the water of 20_000, which is why it is there (without it
	## S33 halves index 53 on the floor row, the half a copy with the
	## credit 35_000); D's 131_064, alone of its key, stands over an
	## open cell that reads empty, so it is in flight and S33 refuses
	## it (S4); A, B and C hold sixteen of one key.
	## The pins [amount, credit] of 0, 17, 34, 51 and 53: [131_072,
	## 45_776; 131_072, -45_776; 131_072, 38_664; 131_064, -9308;
	## 131_064, 35_000]. After the compaction that
	## follows the walk the credits that are not 0 read [45_776,
	## -45_776, 38_664, -9308, 35_000] in index order: a dead particle's
	## word is dropped with it (35's -30_000, 52's 65_536, 54's 40_000).
	## Break: leave the credit out of the means (0 keeps 60_000; 53
	## keeps 0), sum it as the amounts are summed (C reads 30_000), take
	## the larger particle's, or floor the mean (-45_777; -9309).
	var s := laid_credit_means()
	LiqMergeSplit.run(s, 0, 1)
	var pins := _credit_means_pins(s)
	LiqCompact.run(s)
	var after_compaction: Array[int] = []
	for credit in _credits(s):
		if credit != 0:
			after_compaction.append(credit)
	var expected: Array[int] = [SPAWN, 45_776, SPAWN, -45_776, SPAWN, 38_664, 131_064, -9308, 131_064, 35_000]
	var expected_after: Array[int] = [45_776, -45_776, 38_664, -9308, 35_000]
	var ok := pins == expected and after_compaction == expected_after
	var msg := ("expected [amount, credit] of 0, 17, 34, 51 and 53 %s, and the credits that are not 0 after the compaction "
		+ "%s; got %s and %s") % [str(expected), str(expected_after), str(pins), str(after_compaction)]
	return H.result("credit_merge_and_mend_mean", ok, msg)


static func laid_credit_split() -> LiquidState:
	## The scene of credit_split_copies, the lists built: a 5x4 state
	## with a water of 300_001 at the credit 12_345 alone in cell (1, 1)
	## = 6 and, in cell (2, 1) = 7, a water of 300_000 at the credit
	## -65_536 with three waters of 70_000.
	var s := L.state(5, 4)
	var alone := _add_at(s, 1, 1, H.WATER, LIQUID, 300_001, 0)
	s.set_particle(alone, W_SINK_CREDIT, 12_345)
	var crowded := _add_at(s, 2, 1, H.WATER, LIQUID, 300_000, 0)
	s.set_particle(crowded, W_SINK_CREDIT, -POS_ONE)
	for _k in range(3):
		_add_at(s, 2, 1, H.WATER, LIQUID, 70_000, 0)
	LiqCellLists.run(s)
	return s


static func _credit_split_pins(s: LiquidState) -> Array[int]:
	## [live; amount and credit of index 0, of index 5 (its half), of
	## index 1 and of the last particle] of laid_credit_split after a
	## walk, nine ints.
	var pins: Array[int] = [s.live]
	for i: int in [0, 5, 1, s.live - 1]:
		pins.append_array([s.particle(i, W_AMOUNT), s.particle(i, W_SINK_CREDIT)])
	return pins


static func _test_credit_split_copies() -> Dictionary:
	## The sink credit at a split (settling design 6.9): the half is a
	## copy of its particle's words, the credit among them, as it copies
	## the carries; both halves are the same matter at the same place in
	## its passage. The credit is no sum: it is not halved with the
	## amount. A 5x4 state, run seed 1 at tick 2. Cell (1, 1) = 6: index
	## 0, a water of 300_001 at the credit 12_345, alone, above the size:
	## 150_001 and a half, index 5, of 150_000, each at 12_345. Cell (2,
	## 1) = 7: index 1, a water of 300_000 at -65_536, the range's
	## bottom, with three of 70_000: four in the cell, so the clause in
	## force is silent and the size clause splits it: 150_000 and a
	## half, index 6, of 150_000, each at -65_536. The pins [live; amount
	## and credit of 0, of 5, of 1 and of the last particle]: [7;
	## 150_001, 12_345; 150_000, 12_345; 150_000, -65_536; 150_000,
	## -65_536]. Break: halve the credit with
	## the sums (6173 and 6172; -32_768 twice), or leave the half's at
	## 0.
	var s := laid_credit_split()
	LiqMergeSplit.run(s, 2, 1)
	var pins := _credit_split_pins(s)
	var expected: Array[int] = [7, 150_001, 12_345, 150_000, 12_345, 150_000, -POS_ONE, 150_000, -POS_ONE]
	var msg := "expected [live; amount and credit of 0, of 5, of 1 and of the last particle] %s; got %s" % [str(expected), str(pins)]
	return H.result("credit_split_copies", pins == expected, msg)


static func _test_credit_spawn_and_spigot_zero() -> Dictionary:
	## The sink credit of a particle made (settling design 6.9): a
	## particle spawned at the boundary or by the spigot starts with a
	## credit of 0, whatever stands beside it and whatever stood in its
	## slot. A 4x4 state: index 0, a water of SPAWN_AMOUNT_Q at the
	## centre of cell (1, 1) = 5 with the credit 30_000, and index 1, a
	## water of 1000 with the credit -5, which is made dead and compacted
	## away (live 1). LiqSpawn.run at tick 3 with run seed 1 appends two
	## requests, water of 1000 into cell 5 and sand (SEDIMENT) of 3000
	## into cell 6: the indices 1, the dead particle's slot, and 2.
	## LiqSpigot.run, substep 0, with the spigot on at cell 5's centre at
	## the rate 12 * (131_072 + 1000) a tick appends the substep's
	## 132_072 as a particle of 131_072 and one of 1000: the indices 3
	## and 4. The pins [live after the compaction, the spawns taken,
	## live; the five amounts; the five credits; the five words 15,
	## still reserved] read [1, 2, 5; 131_072, 1000, 3000, 131_072, 1000;
	## 30_000, 0, 0, 0, 0; 0, 0, 0, 0, 0]. Break: make a spawn from a
	## copy of a neighbour's words (30_000), or write a spawned
	## particle's words into a slot without its motion words (the dead
	## particle's -5).
	var s := L.state(4, 4)
	var resident := _add_at(s, 1, 1, H.WATER, LIQUID, SPAWN, 0)
	s.set_particle(resident, W_SINK_CREDIT, 30_000)
	var gone := _add_at(s, 1, 1, H.WATER, LIQUID, 1000, 0)
	s.set_particle(gone, W_SINK_CREDIT, -5)
	s.set_particle(gone, W_AMOUNT, 0)
	LiqCompact.run(s)
	var got: Array[int] = [s.live]
	var spawns: Array[Dictionary] = [
		{"cell": 5, "substance": H.WATER, "kind": LIQUID, "amount": 1000, "energy": 11},
		{"cell": 6, "substance": H.SAND, "kind": SEDIMENT, "amount": 3000, "energy": 33},
	]
	got.append(LiqSpawn.run(s, spawns, 3, 1))
	s.spigot = {"on": true, "x_q": POS_ONE + HALF, "y_q": POS_ONE + HALF, "vel_x_q": 0, "vel_y_q": POS_ONE, "substance": H.WATER,
		"rate_q": SUBSTEPS * (SPAWN + 1000), "carry": 0}
	LiqSpigot.run(s, 3, 0, 1)
	got.append(s.live)
	got.append_array(_amounts(s))
	got.append_array(_credits(s))
	for i in range(s.live):
		got.append(s.particle(i, LiquidConstants.W_RESERVED_1))
	var expected: Array[int] = [1, 2, 5, SPAWN, 1000, 3000, SPAWN, 1000, 30_000, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var msg := ("expected [live after the compaction, the spawns taken, live; the amounts; the credits; word 15] %s; got %s") % [
		str(expected), str(got)]
	return H.result("credit_spawn_and_spigot_zero", got == expected, msg)


static func _test_credit_edits_leave_it() -> Dictionary:
	## The sink credit across the bridge (settling design 6.9 and 9.2):
	## never. No edit touches word 14: a REMOVE, a SET_ENERGY, a
	## SCALE_SOLUTE and an ADD_SOLUTE change amounts, energies and solute
	## amounts and leave every credit as it was, a particle's that a
	## remove kills too (its word is compaction's to drop). A 5x4 state.
	## Cell A = (1, 1) = 6: indices 0 to 2, waters of 100_000 at energy
	## 0 with the credits 1000, -2000 and 65_536, index 0 carrying the
	## solute IRON at 700. Cell B = (2, 1) = 7: index 3, a water of 1 at
	## the credit 77, and index 4, a water of 100_000 at -88. The edits,
	## sorted by LiquidEdits: on A remove(WATER, LIQUID, 150_000 of
	## 300_000), set_energy(3000), scale_solute(IRON, 1 / 2) and
	## add_solute(WATER, IRON, 10); on B remove(WATER, LIQUID, 50_001 of
	## 100_001).
	##   A: each water gives floor(100_000 * 150_000 / 300_000) = 50_000
	##     and holds 50_000. The scale leaves index 0's IRON at 350. The
	##     10 of IRON are shared by amount, floor(10 * 50_000 / 150_000)
	##     = 3 each and the remainder 1 to index 0: 354, 3 and 3 (1 and 2
	##     claim their first solute slot). The energy, last: equal fine
	##     masses, 1000 each.
	##   B: the shares are floor(1 * 50_001 / 100_001) = 0 and floor(
	##     100_000 * 50_001 / 100_001) = 50_000 (100_001 * 50_000 =
	##     5_000_050_000, 50_000 short of 5_000_100_000), and the
	##     remainder 1 is taken from index 3, the first that holds some:
	##     it is dead. Index 4 holds 50_000.
	## The amounts read [50_000, 50_000, 50_000, 0, 50_000], the energies
	## [1000, 1000, 1000, 0, 0], the IRON amounts [354, 3, 3, 0, 0], and
	## the credits [1000, -2000, 65_536, 77, -88], as laid. Break: share
	## the credit as a remove shares the amount (500, -1000, 32_768),
	## scale or add it with a solute, or clear a killed particle's motion
	## words in the edit.
	var s := L.state(5, 4)
	var laid: Array[int] = [1000, -2000, POS_ONE, 77, -88]
	for _k in range(3):
		_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 0)
	_add_at(s, 2, 1, H.WATER, LIQUID, 1, 0)
	_add_at(s, 2, 1, H.WATER, LIQUID, 100_000, 0)
	for i in range(5):
		s.set_particle(i, W_SINK_CREDIT, laid[i])
	s.set_particle(0, W_SOLUTE_A, H.IRON)
	s.set_particle(0, W_SOLUTE_AMT_A, 700)
	var e := LiquidEdits.new()
	e.add_remove(6, H.WATER, LIQUID, 150_000, 300_000)
	e.add_set_energy(6, 3000)
	e.add_scale_solute(6, H.IRON, 1, 2)
	e.add_add_solute(6, H.WATER, H.IRON, 10)
	e.add_remove(7, H.WATER, LIQUID, 50_001, 100_001)
	e.sort()
	LiqCellLists.run(s)
	LiqApply.run(s, e)
	var solutes: Array[int] = []
	for i in range(s.live):
		solutes.append(s.particle(i, W_SOLUTE_AMT_A))
	var amounts := _amounts(s)
	var energies := _energies(s)
	var credits := _credits(s)
	var ok := (amounts == [50_000, 50_000, 50_000, 0, 50_000] and energies == [1000, 1000, 1000, 0, 0]
		and solutes == [354, 3, 3, 0, 0] and credits == laid)
	var msg := ("expected the amounts [50000, 50000, 50000, 0, 50000], the energies [1000, 1000, 1000, 0, 0], the IRON amounts "
		+ "[354, 3, 3, 0, 0] and the credits %s; got %s, %s, %s, %s") % [
			str(laid), str(amounts), str(energies), str(solutes), str(credits)]
	return H.result("credit_edits_leave_it", ok, msg)


static func _test_sediment_carries_no_solutes() -> Dictionary:
	## Liquids design 5: "KIND_SEDIMENT ... carries no solutes". The one
	## place a particle's solute words are written apart from its own key
	## is the apply's add (the merge, the split and the settle stage move
	## solute amounts only between particles of one key, whose kind is in
	## it): an ADD_SOLUTE shares among the solvent's live KIND_LIQUID
	## particles alone. A 5x4 state, cell (1, 1) = 6: index 0 a water of
	## 100_000 as liquid carrying IRON 40 in its slot A, index 1 a sand of
	## 100_000 as sediment (another substance's sediment), index 2 a water
	## of 100_000 as sediment (the solvent's own sediment). The edits on
	## cell 6, sorted: scale_solute(IRON, 1 / 2), then add_solute(WATER,
	## IRON, 10).
	##   the scale: index 0's IRON floor(40 * 1 / 2) = 20; indices 1 and 2
	##     hold no IRON and are left;
	##   the add: the solvent's liquid particles are index 0 alone (index 2
	##     is water but sediment), the solvent's total 100_000: the share
	##     floor(10 * 100_000 / 100_000) = 10, nothing over: index 0's IRON
	##     20 + 10 = 30.
	## So index 0 reads [solute A, its amount, solute B, its amount] =
	## [IRON, 30, 0, 0] and both sediments [0, 0, 0, 0]. Breaks:
	##   - the add shared among every live particle of the cell (the sand
	##     and both waters, 300_000): each floor(10 * 100_000 / 300_000) =
	##     3, the remainder 1 to index 0: [IRON, 24, 0, 0, IRON, 3, 0, 0,
	##     IRON, 3, 0, 0];
	##   - the kind dropped from the solvent's test, or the solvent's own
	##     sediment accepted beside its liquid: the two waters, 200_000,
	##     each floor(10 * 100_000 / 200_000) = 5, nothing over: [IRON, 25,
	##     0, 0, 0, 0, 0, 0, IRON, 5, 0, 0].
	var s := L.state(5, 4)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 0)
	_add_at(s, 1, 1, H.SAND, SEDIMENT, 100_000, 0)
	_add_at(s, 1, 1, H.WATER, SEDIMENT, 100_000, 0)
	s.set_particle(0, W_SOLUTE_A, H.IRON)
	s.set_particle(0, W_SOLUTE_AMT_A, 40)
	var e := LiquidEdits.new()
	e.add_add_solute(6, H.WATER, H.IRON, 10)
	e.add_scale_solute(6, H.IRON, 1, 2)
	e.sort()
	LiqCellLists.run(s)
	LiqApply.run(s, e)
	var words: Array[int] = []
	for i in range(s.live):
		words.append_array([s.particle(i, W_SOLUTE_A), s.particle(i, W_SOLUTE_AMT_A), s.particle(i, W_SOLUTE_B),
			s.particle(i, W_SOLUTE_AMT_B)])
	var want: Array[int] = [H.IRON, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var ok := words == want and s.particle(1, W_KIND) == SEDIMENT and s.particle(2, W_KIND) == SEDIMENT
	var msg := ("expected the solute words [the liquid water's four, the sand sediment's four, the water sediment's four] = %s; "
		+ "got %s") % [str(want), str(words)]
	return H.result("apply_sediment_carries_no_solutes", ok, msg)


static func _test_scale_solute_floors() -> Dictionary:
	## Liquids design 7.3: "a scale floors each solute amount by num /
	## den". A 5x4 state, cell (1, 1) = 6: index 0 a water of 100_000
	## carrying IRON 700 in slot A, index 1 a water of 100_000 carrying
	## IRON 10 in slot B (its slot A empty). One edit,
	## scale_solute(IRON, 2, 3), which divides neither:
	##   index 0: 700 * 2 = 1400 = 3 * 466 + 2: floor 466, the 2 / 3 of a
	##     quantum dropped (a scale books nothing: what the solute loses
	##     is the chemistry design's to book);
	##   index 1: 10 * 2 = 20 = 3 * 6 + 2: floor 6.
	## So [index 0's slot A amount, index 1's slot B amount] = [466, 6],
	## the ids kept. Break: round the quotient up (467, 7) or to nearest
	## (467, 7).
	var s := L.state(5, 4)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 0)
	_add_at(s, 1, 1, H.WATER, LIQUID, 100_000, 0)
	s.set_particle(0, W_SOLUTE_A, H.IRON)
	s.set_particle(0, W_SOLUTE_AMT_A, 700)
	s.set_particle(1, W_SOLUTE_B, H.IRON)
	s.set_particle(1, W_SOLUTE_AMT_B, 10)
	var e := LiquidEdits.new()
	e.add_scale_solute(6, H.IRON, 2, 3)
	e.sort()
	LiqCellLists.run(s)
	LiqApply.run(s, e)
	var got: Array[int] = [s.particle(0, W_SOLUTE_A), s.particle(0, W_SOLUTE_AMT_A), s.particle(1, W_SOLUTE_B),
		s.particle(1, W_SOLUTE_AMT_B)]
	var want: Array[int] = [H.IRON, 466, H.IRON, 6]
	var ok := got == want
	var msg := "expected [index 0's slot A id, its amount, index 1's slot B id, its amount] = %s; got %s" % [str(want), str(got)]
	return H.result("apply_scale_solute_floors", ok, msg)


static func _test_apply_assert_lines_guard() -> Dictionary:
	## The twin's asserts that no test can trip (a failed assert stops the
	## engine; plan Task 24, fix round 2): a guard on the text that each
	## is written where it must stand, as particle_amount_range_guard is
	## for the amount's. Read with the static guards' scanner (comments
	## and messages left out), one line each:
	##   - set_particle (src/liquids/liquid_state.gd) asserts fits_word on
	##     the value it stores (design B1: every stored word fits int32);
	##   - LiqApply._set_energy (src/liquids/twin/stage_apply.gd) asserts
	##     a figure of 0 or more, and a live particle to take a figure
	##     above 0 (design 7.3, set_energy: "the twin asserts both").
	## Each pattern runs to the comma that ends the condition, so a
	## condition widened after it (fits_word(value) or true) is no match.
	## It holds that the asserts are written, not that they fire. Break:
	## drop any of the three lines, or weaken its condition.
	var state_text := FileAccess.get_file_as_string("res://src/liquids/liquid_state.gd")
	var apply_text := FileAccess.get_file_as_string("res://src/liquids/twin/stage_apply.gd")
	var set_energy := L.body_of(apply_text, "static func _set_energy(")
	var counts: Array[int] = [
		TestStaticGuards.findings(L.body_of(state_text, "func set_particle("), ["\\bassert\\(fits_word\\(value\\),"], "set_particle").size(),
		TestStaticGuards.findings(set_energy, ["\\bassert\\(energy >= 0,"], "_set_energy").size(),
		TestStaticGuards.findings(set_energy, ["\\bassert\\(lowest >= 0 or energy == 0,"], "_set_energy").size(),
	]
	var ok := counts == [1, 1, 1]
	var msg := ("expected one line each [set_particle's assert of fits_word(value), _set_energy's of energy >= 0, its of "
		+ "lowest >= 0 or energy == 0] = [1, 1, 1]; got %s") % str(counts)
	return H.result("apply_assert_lines_guard", ok, msg)


static func _credit_solver(credit: int) -> LiquidTwinSolver:
	## A 4x4 twin solver (run seed 1) holding one water of SPAWN_AMOUNT_Q
	## at rest on the floor of cell (1, 2) = 9 with the given sink
	## credit.
	var solver := _solver(4, 4, 1)
	var i := L.add(solver.state, POS_ONE + HALF, 3 * POS_ONE - 1, 0, 0, H.WATER, LIQUID, SPAWN, 0)
	solver.state.set_particle(i, W_SINK_CREDIT, credit)
	return solver


static func _test_credit_hashed_and_saved() -> Dictionary:
	## The sink credit in the hash and the save (settling design 6.9 and
	## 9.3): it lives in the particle buffer, which the hash of P7 folds
	## word by word and the save of P6 copies whole, so two states that
	## differ in one credit hash differently and a loaded state carries
	## the credit it was saved with. Three 4x4 twin solvers, each one
	## water of SPAWN_AMOUNT_Q at rest on the floor of cell 9, with the
	## credits 0, 1 and -65_536: three different hashes. The save of the
	## second holds 16 words whose word 14 is 1; a fresh solver that
	## loads it reads the credit 1 and has the second's hash. The same
	## for the third: -65_536, its hash. Break: fold the hash over the
	## liquids design's fourteen words (the three hash alike), or write
	## the reserved words as 0 in a save or a load (the loaded credit
	## reads 0 and the hash is the first's).
	var none := _credit_solver(0)
	var one := _credit_solver(1)
	var low := _credit_solver(-POS_ONE)
	var hashes: Array[int] = [none.state_hash(), one.state_hash(), low.state_hash()]
	var loaded: Array[int] = []
	for source: LiquidTwinSolver in [one, low]:
		var data := source.save()
		var saved: PackedInt32Array = data["particles"]
		var fresh := _solver(4, 4, 1)
		fresh.load(data)
		loaded.append_array([saved.size(), saved[W_SINK_CREDIT], fresh.state.particle(0, W_SINK_CREDIT),
			1 if fresh.state_hash() == source.state_hash() else 0])
	var distinct := hashes[0] != hashes[1] and hashes[0] != hashes[2] and hashes[1] != hashes[2]
	var expected: Array[int] = [16, 1, 1, 1, 16, -POS_ONE, -POS_ONE, 1]
	var ok := distinct and loaded == expected
	var msg := ("expected three different hashes and, for the credits 1 and -65536, [the saved words, the saved word 14, the "
		+ "loaded credit, the loaded hash equal to the saved state's] %s; got hashes %s, %s") % [str(expected), str(hashes), str(loaded)]
	return H.result("credit_hashed_and_saved", ok, msg)


static func laid_credit_edges() -> LiquidState:
	## The scene of credit_range_merge_products, the lists built: a 6x4
	## state with three cells of a water of 262_143, a water of one
	## quantum and three mercuries, the credits as that test's comment
	## gives them.
	var s := L.state(6, 4)
	var pairs: Array = [[POS_ONE, -POS_ONE], [-POS_ONE, POS_ONE], [POS_ONE, POS_ONE]]
	for k in range(3):
		var pair: Array = pairs[k]
		var of_large: int = pair[0]
		var of_quantum: int = pair[1]
		var large := _add_at(s, 1 + k, 1, H.WATER, LIQUID, LiquidConstants.SIZE_MAX_Q - 1, 0)
		var quantum := _add_at(s, 1 + k, 1, H.WATER, LIQUID, 1, 0)
		s.set_particle(large, W_SINK_CREDIT, of_large)
		s.set_particle(quantum, W_SINK_CREDIT, of_quantum)
		for _n in range(3):
			_add_at(s, 1 + k, 1, H.MERCURY, LIQUID, 30_000, 0)
	LiqCellLists.run(s)
	return s


static func _test_credit_range_merge_products() -> Dictionary:
	## The range row of N9's merge (settling design 7.3; exact T3): the
	## merged credit's two products, a credit by an amount, are under
	## 2^36 = 68_719_476_736 each in magnitude and their sum under 2^37,
	## divided by a word by orientation. The design's row counts a credit
	## of POS_ONE = 2^16 by an amount of a cell, 2^20; a join's two
	## amounts sum to at most SIZE_MAX_Q = 2^18, so neither passes
	## 262_143 and a product is at most 65_536 * 262_143 = 17_179_803_648
	## (2^34 - 2^16). The bound is a named predicate, LiqSettleSink.
	## merge_product_fits, asserted in LiqMergeSplit._join where the two
	## products are formed (the settling plan's decision 4), and the two
	## credits are asserted in their range where they are read (the
	## plan's Review Focus; LiqSettleSink.credit_fits, the range's one
	## predicate, R174); a failed assert cannot be caught, so the lines
	## are read where they stand. merge_product_fits: 0, the edge's
	## product on both signs and 2^36 - 1 on both signs fit; 2^36 and
	## -2^36 do not.
	## The bound driven, by a mend at the edge of a partner's sum, on a
	## 6x4 state, one walk: in each of three cells a water of
	## 262_143 beside a water of one quantum, a sliver (262_144
	## together), and three mercuries of 30_000, so that four are left
	## and nothing splits. The credits and the mean, into the lower
	## index:
	##   (1, 1) = 7, 65_536 and -65_536: (17_179_803_648 - 65_536) /
	##     262_144 = 17_179_738_112 / 262_144 = 65_535 (262_144 * 65_535
	##     = 17_179_607_040, 131_072 short: 65_535.5).
	##   (2, 1) = 8, -65_536 and 65_536: -65_535 by orientation (a floor
	##     gives -65_536).
	##   (3, 1) = 9, 65_536 and 65_536: 65_536 * 262_144 / 262_144 =
	##     65_536, the range's top, stored.
	## The lone clause of amendment 3 (S33) is silent on the three cells
	## for its flight test alone: each mended water of 262_144 is liquid,
	## alone of its key and of two slivers or more, in a cell of four,
	## but no stage 3 ran on the state, so its fields read every cell AIR
	## and empty, and row 1 stands over an open row: S4's test reads the
	## three in flight and S33 refuses them (with the flight test dropped
	## each is halved to 131_072 and live reads 18).
	## Break: let the predicate take its bound, form a product without
	## its assert, read a credit without its range, or form the mean in
	## fewer bits than the two products need.
	var edge := POS_ONE * (LiquidConstants.SIZE_MAX_Q - 1)
	var top := 1 << 36
	var fits: Array[bool] = [
		LiqSettleSink.merge_product_fits(0), LiqSettleSink.merge_product_fits(edge), LiqSettleSink.merge_product_fits(-edge),
		LiqSettleSink.merge_product_fits(top - 1), LiqSettleSink.merge_product_fits(1 - top), LiqSettleSink.merge_product_fits(top),
		LiqSettleSink.merge_product_fits(-top),
	]
	var join := L.body_of(FileAccess.get_file_as_string(MERGE_SPLIT_SOURCE), "static func _join(")
	var asserting: Array[int] = [
		TestStaticGuards.findings(join, PackedStringArray([
			"\\bassert\\(word != LiquidConstants\\.W_SINK_CREDIT or \\(LiqSettleSink\\.merge_product_fits\\(of_i\\) and LiqSettleSink\\.merge_product_fits\\(of_j\\)\\)",
		]), "_join").size(),
		TestStaticGuards.findings(join, PackedStringArray([
			"\\bassert\\(LiqSettleSink\\.credit_fits\\(s\\.particle\\(i, LiquidConstants\\.W_SINK_CREDIT\\)\\) and LiqSettleSink\\.credit_fits\\(s\\.particle\\(j, LiquidConstants\\.W_SINK_CREDIT\\)\\)",
		]), "_join").size(),
	]
	var s := laid_credit_edges()
	LiqMergeSplit.run(s, 0, 1)
	var got: Array[int] = [edge, s.live]
	for k in range(3):
		got.append_array([s.particle(5 * k, W_AMOUNT), s.particle(5 * k, W_SINK_CREDIT), s.particle(5 * k + 1, W_AMOUNT)])
	var expected: Array[int] = [17_179_803_648, 15, 262_144, 65_535, 0, 262_144, -65_535, 0, 262_144, POS_ONE, 0]
	var ok := fits == [true, true, true, true, true, false, false] and asserting == [1, 1] and got == expected
	var msg := ("expected merge_product_fits of [0, the edge's product, its negative, 2^36 - 1, 1 - 2^36, 2^36, -2^36] [true, "
		+ "true, true, true, true, false, false], one line of _join asserting each of [the two products, the two credits read], "
		+ "and [the edge's product, live; each cell's mended amount, its credit and the sliver's amount] %s; got %s, %s, %s") % [
			str(expected), str(fits), str(asserting), str(got)]
	return H.result("credit_range_merge_products", ok, msg)
