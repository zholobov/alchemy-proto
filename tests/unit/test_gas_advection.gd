class_name TestGasAdvection
extends RefCounted
## Unit tests for the integer GasAdvection (gas design 4.4 and 9.1 as amended
## by the exact arithmetic design 2026-10-20: RISE_SUBSTEPS column-parallel
## substeps of S1, the carry in POS_ONE accumulating the FRAC_ONE lift, the
## exchange in quanta with the remainder staying, R1, energy by the fine
## thermal mass, R2, no dust, R3, and the carries in the world state, P6).
## Every expected value is an integer derived in the test's comment from the
## chains of the pass, the field and the world; every assertion is an exact
## equality. Facts of make_props used throughout: air ONE has mass 1258,
## thermal mass 301, e_ambient 1378 and fine thermal mass 309_165; steam ONE
## has mass 629, thermal mass (629 * 524_288) >> 20 = 314, e_ambient
## floor(314 * 293 / 64) = 1437 and fine thermal mass 322_048; a cell of
## ambient air reads tau ONE and density index 1258, a cell of ambient steam
## 629. The lift of steam under ambient air is mul_div(1258 - ((629 * ONE)
## >> 20), ONE, 1258) = 629 * 2^20 / 1258 = 524_288, half, and the carry
## grows by (524_288 * POS_ONE) >> 20 = 32_768 per substep, so such a parcel
## moves at every even substep: five cells a tick.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const POS := FixedMath.POS_ONE
const GAS := CellWorld.OWNER_GAS
const POWDER := CellWorld.OWNER_POWDER
const LIQUID := CellWorld.OWNER_LIQUID
const BODY := CellWorld.OWNER_BODY_BASE
const TEMP := FixedMath.TEMP_SHIFT

## e_ambient(301) = floor(301 * 293 / 64).
const E_AIR_293 := 1378
## e_ambient(314) = floor(314 * 293 / 64) = floor(1437.53).
const E_STEAM_293 := 1437
## energy_at(314, 353 << 16) = floor(314 * 353 / 64) = floor(1731.9).
const E_STEAM_353 := 1731
## energy_at(301, 373 << 16) = floor(301 * 373 / 64) = floor(1754.27).
const E_AIR_373 := 1754
## The increment of a half lift: (524_288 * POS_ONE) >> 20.
const INC_HALF := 32_768
## The six runs of the rule's E2 tests, each a bit set: 1 the rule on, 2
## sleeping (begin_tick a tick; else mark_all a tick), 4 reverse_units. On and
## off, each sleeping and all awake, then on with reverse_units in both.
const PASS_BY_SIX := [3, 1, 2, 0, 7, 5]
## The witnesses of advection_walks_are_the_reference_walks, by index.
const W_COUNT := 44
## The ticks of each sequence of advection_walks_are_the_reference_walks,
## and the first of them without the sleeper's flags set by hand.
const WALK_TICKS := 20
const WALK_FORCED := 10
## The ticks of advection_walks_are_the_reference_walks' third world.
const THIRD_TICKS := 4
## The substances _walks_props adds to make_props.
const SEAL := 9
const VAPOUR := 10
const MIST := 11


static func run_tests() -> Array:
	return [
		_test_half_lift_five_cells(),
		_test_near_full_lift_nine_cells(),
		_test_exchange_quanta(),
		_test_remainder_stays(),
		_test_carry_in_world(),
		_test_skips_columns_without_lift(),
		_test_unit_order_independent(),
		_test_sleeping_exact(),
		_test_sinking_front_sleeping_exact(),
		_test_conserves_quanta(),
		_test_sweeps_top_down(),
		_test_exchange_keeps_pressure_and_energy(),
		_test_hot_air_convects(),
		_test_stops_at_wall_closed_and_sealed_pile(),
		_test_sealed_pair_rests(),
		_test_splits_at_a_cell_with_less_gas(),
		_test_pile_pore_per_step(),
		_test_carry_accumulates(),
		_test_heavy_gas_sinks(),
		_test_enters_sky_and_stops(),
		_test_crosses_into_sleeping_chunk(),
		_test_lists_marked_chunk(),
		_test_refused_by_full_cell(),
		_test_carry_erased_when_substance_gone(),
		_test_greatest_lift_feeds(),
		_test_lift_floor(),
		_test_constants(),
		_test_passed_segments_count(),
		_test_pass_by_dead_sinking_front(),
		_test_pass_by_dead_rising_across_border(),
		_test_pass_by_dead_odd_size(),
		_test_second_world_resizes(),
		_test_feeding_slot_is_as_it_was(),
		_test_walks_are_the_reference_walks(),
		_test_unwalked_origins_count(),
		_test_rise_origins_count(),
	]


static func _gas(w: CellWorld, x: int, y: int, sub: int, amt: int) -> void:
	## Adds amt of sub as gas at (x, y).
	w.add_portion(w.idx(x, y), sub, amt, GAS)


static func _air_column(w: CellWorld, rows: int) -> void:
	## Air ONE in rows 0 to rows - 1 of a one-cell-wide world.
	for y in range(rows):
		_gas(w, 0, y, H.AIR, ONE)


static func _rows_with(w: CellWorld, sub: int) -> PackedInt32Array:
	## Rows of a one-cell-wide world holding sub as gas, ascending.
	var rows := PackedInt32Array()
	for y in range(w.height):
		if H.gas_of(w, 0, y, sub) > 0:
			rows.append(y)
	return rows


static func _ambient_field(w: CellWorld, p: CellProps) -> GasField:
	## Every cell's energy at ambient for what it holds, then a refreshed field.
	w.reset_energy_ambient(p)
	return _refreshed(w, p)


static func _refreshed(w: CellWorld, p: CellProps) -> GasField:
	## A refreshed field over the world as it is.
	var f := GasField.new(w)
	f.refresh_all(w, p)
	return f


static func _run(w: CellWorld, p: CellProps, field: GasField, sleep: ChunkSleep) -> GasAdvection:
	## One tick of a fresh pass; returns the pass for a test that reads it.
	var adv := GasAdvection.new()
	adv.run(w, p, field, sleep)
	return adv


static func _no_carry(w: CellWorld) -> bool:
	## Whether every cell's rise carry is 0 with no substance.
	for cell in range(w.cell_count):
		if w.rise_carry[cell] != 0 or w.rise_carry_sub[cell] != -1:
			return false
	return true


static func _carries(w: CellWorld) -> String:
	## "(x,y) sub carry" for every cell whose carry or carry substance is set.
	var parts := PackedStringArray()
	for cell in range(w.cell_count):
		if w.rise_carry[cell] != 0 or w.rise_carry_sub[cell] != -1:
			parts.append("(%d,%d) %d %d" % [w.cell_x(cell), w.cell_y(cell), w.rise_carry_sub[cell], w.rise_carry[cell]])
	return "[" + ", ".join(parts) + "]"


static func _carry_is(w: CellWorld, cell: int, sub: int, carry: int) -> bool:
	## Whether the cell holds exactly this carry for this substance.
	return w.rise_carry_sub[cell] == sub and w.rise_carry[cell] == carry


static func _cells_text(w: CellWorld) -> String:
	## "(x,y) [sub amount owner ...] e energy" for every non-empty cell.
	var parts := PackedStringArray()
	for cell in range(w.cell_count):
		if w.count[cell] == 0:
			continue
		var slots := PackedStringArray()
		for s in range(w.count[cell]):
			var i := cell * CellWorld.SLOTS + s
			slots.append("%d:%d/%d" % [w.substance[i], w.amount[i], w.owner[i]])
		parts.append("(%d,%d) [%s] e %d" % [w.cell_x(cell), w.cell_y(cell), " ".join(slots), w.energy[cell]])
	return "[" + ", ".join(parts) + "]"


static func _level(w: CellWorld, q: int) -> bool:
	## Whether every cell's gas quantity is q.
	for cell in range(w.cell_count):
		if w.gas_quantity(cell) != q:
			return false
	return true


static func _test_half_lift_five_cells() -> Dictionary:
	## A 1x20 column of ambient air with steam ONE alone at (0,19). The lift
	## is 524_288 (see the file comment), the increment 32_768, so the carry
	## is 32_768 after substep 1 and POS_ONE after substep 2: the parcel
	## exchanges one cell up, the remainder 0 travelling with it, and the
	## cell above, walked earlier in the substep, is not processed again. The
	## same at substeps 4, 6, 8 and 10: exactly five cells a tick (100 cells
	## per second at full lift, half of it here), the carry 0 at the end.
	## Every exchange is up = (min(ONE, ONE) * ONE) >> 20 = ONE of steam for
	## the whole air ((ONE * ONE) / ONE), each with its whole energy, so every
	## cell keeps quantity ONE and the energies stay 1437 and 1378. After one
	## tick the steam is at row 14 alone; three more ticks put it at row 4,
	## and a fourth at row 0 by substep 8, where it has no target and rests:
	## row 0, carry 0. One column is visited. Break: process a risen parcel
	## again in the substep (walk bottom-up: it is fed again in the cell it
	## entered and climbs nine cells a tick), or keep the carry at the FRAC
	## scale (524_288 reaches POS_ONE at substep 1).
	var p := H.make_props()
	var w := CellWorld.new(1, 20)
	_air_column(w, 19)
	_gas(w, 0, 19, H.STEAM, ONE)
	var field := _ambient_field(w, p)
	var sleep := H.all_active(w)
	var adv := _run(w, p, field, sleep)
	var rows_1 := _rows_with(w, H.STEAM)
	var steam_1 := H.gas_of(w, 0, 14, H.STEAM)
	var energy_ok := w.energy[w.idx(0, 14)] == E_STEAM_293 and w.energy[w.idx(0, 19)] == E_AIR_293
	var level_1 := _level(w, ONE)
	var carry_1 := _no_carry(w)
	var visited := adv.visited_columns
	for _i in range(3):
		adv.run(w, p, field, sleep)
	var rows_4 := _rows_with(w, H.STEAM)
	var carry_4 := _no_carry(w)
	var ok := (rows_1 == PackedInt32Array([14]) and steam_1 == ONE and energy_ok and level_1 and carry_1
		and visited == 1 and rows_4 == PackedInt32Array([0]) and carry_4)
	var msg := ("expected steam ONE at row 14 only after one tick with every cell at ONE, energies 1437 / 1378, no "
		+ "carry and 1 column visited, then row 0 with no carry after four; got rows %s with steam %d, energies %s, "
		+ "level %s, carries %s, visited %d, then rows %s, carries %s") % [
			str(rows_1), steam_1, str(energy_ok), str(level_1), _carries(w) if not carry_1 else "none", visited,
			str(rows_4), _carries(w)]
	return H.result("advection_half_lift_five_cells", ok, msg)


static func _test_near_full_lift_nine_cells() -> Dictionary:
	## Full lift is the limit of a weightless parcel and is never reached by
	## one with mass. A test-local heavy gas, add_ppm density 1_200_000 and
	## heat capacity 240_000 (density_q floor(1_200_000 * 2^20 / 10^6) =
	## 1_258_291, heat_capacity_q 251_658, thermal mass (1_258_291 * 251_658)
	## >> 20 = 301_989, e_ambient floor(301_989 * 293 / 64) = 1_382_543), fills
	## rows 0 to 10 of a 1x12 column at ambient, steam ONE at (0,11). The
	## heavy cell's density index is its mass 1_258_291 at tau ONE; the
	## steam's weight (629 * ONE) >> 20 = 629: f = mul_div(1_258_291 - 629,
	## ONE, 1_258_291) = floor(1_318_754_189_312 / 1_258_291) = 1_048_051
	## (1_048_052 * 1_258_291 = 1_318_754_399_132 exceeds the product), the
	## increment (1_048_051 * POS_ONE) >> 20 = floor(65_503.19) = 65_503. The
	## carry is 65_503 after substep 1, short of POS_ONE by 33; at substep 2
	## it is 131_006, the parcel moves and 65_470 travels with it; every later
	## substep adds 65_503 to a carry above 65_470 - 33 * k, so the parcel
	## moves at substeps 2 to 10: nine cells, from row 11 to row 2, and the
	## carry it holds at the end is 65_503 * 10 - 9 * POS_ONE = 65_206 for
	## steam. Every exchange swaps ONE for ONE with the whole energies: the
	## steam cell holds 1437 and every heavy cell 1_382_543. Break: let the
	## carry start at POS_ONE (ten cells), or round the lift up to ONE.
	var p := H.make_props()
	var heavy := p.add_ppm("Heavy", SubstanceDef.Phase.GAS, 1_200_000, 240_000, 20_000, 0, Color.WHITE, 1_000_000)
	var w := CellWorld.new(1, 12)
	for y in range(11):
		_gas(w, 0, y, heavy, ONE)
	_gas(w, 0, 11, H.STEAM, ONE)
	var field := _ambient_field(w, p)
	var e_heavy := w.energy[w.idx(0, 0)]
	_run(w, p, field, H.all_active(w))
	var rows := _rows_with(w, H.STEAM)
	var landed := w.idx(0, 2)
	var carry_ok := _carry_is(w, landed, H.STEAM, 65_206) and _carry_is(w, w.idx(0, 11), -1, 0)
	var energies_ok := w.energy[landed] == E_STEAM_293 and w.energy[w.idx(0, 11)] == 1_382_543 and e_heavy == 1_382_543
	var ok := (p.density_q[heavy] == 1_258_291 and p.heat_capacity_q[heavy] == 251_658
		and rows == PackedInt32Array([2]) and H.gas_of(w, 0, 2, H.STEAM) == ONE and carry_ok and energies_ok)
	var msg := ("expected density_q 1_258_291, heat_capacity_q 251_658, steam ONE at row 2 only with carry 65_206 for "
		+ "steam, none at the origin, energies 1437 and 1_382_543; got %d, %d, rows %s with steam %d, carries %s, "
		+ "energies %d at row 2, %d at row 11, heavy at ambient %d") % [
			p.density_q[heavy], p.heat_capacity_q[heavy], str(rows), H.gas_of(w, 0, 2, H.STEAM), _carries(w),
			w.energy[landed], w.energy[w.idx(0, 11)], e_heavy]
	return H.result("advection_near_full_lift_nine_cells", ok, msg)


static func _test_exchange_quanta() -> Dictionary:
	## The exchange in quanta. 1x2 at ambient: air ONE at (0,0); steam 300_000
	## alone at (0,1), whose mass is (300_000 * 629) >> 20 = 179, thermal mass
	## (179 * 524_288) >> 20 = 89, energy floor(89 * 293 / 64) = 407 and fine
	## thermal mass (300_000 * 629 * 524_288) >> 30 = 92_138. The lift is half
	## (the air's index 1258 against 629) and the parcel moves at substep 2:
	## up = (min(300_000, ONE) * ONE) >> 20 = 300_000 of steam goes up with
	## energy_share(fine 92_138 of 92_138) = all 407 (R2: moving everything
	## carries everything), and down = (ONE * 300_000) / ONE = 300_000 of air
	## comes down with mul_div(1378, (300_000 * 1258 * 251_658) >> 30 =
	## 88_453, 309_165) = floor(394.25) = 394. After the tick: (0,0) air
	## 748_576 + steam 300_000 at 1378 - 394 + 407 = 1391, (0,1) air 300_000
	## alone at 394, the quantities ONE and 300_000 unchanged, the energy
	## total 1785 unchanged, no carry (the parcel rests at row 0 and the air
	## below it, whose weight 1254 at its tau exceeds the mix's index 1077,
	## has no lift). Break: move the parcel without the mix (quantities
	## 748_576 and 600_000), or pass the coarse thermal mass 89 to
	## energy_share (mul_div(407, 89, 92_138) = 0: the steam arrives cold and
	## (0,0) reads 984).
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	_gas(w, 0, 0, H.AIR, ONE)
	_gas(w, 0, 1, H.STEAM, 300_000)
	var field := _ambient_field(w, p)
	var e_steam := w.energy[1]
	_run(w, p, field, H.all_active(w))
	var up_ok := H.gas_of(w, 0, 0, H.STEAM) == 300_000 and H.gas_of(w, 0, 0, H.AIR) == ONE - 300_000 and w.count[0] == 2
	var down_ok := H.gas_of(w, 0, 1, H.AIR) == 300_000 and w.count[1] == 1
	var ok := (e_steam == 407 and up_ok and down_ok and w.energy[0] == 1391 and w.energy[1] == 394
		and w.gas_quantity(0) == ONE and w.gas_quantity(1) == 300_000 and _no_carry(w))
	var msg := ("expected steam 407 at ambient, (0,0) air 748_576 + steam 300_000 at 1391, (0,1) air 300_000 alone at "
		+ "394, quantities ONE / 300_000, no carry; got steam %d, %s, carries %s") % [e_steam, _cells_text(w), _carries(w)]
	return H.result("advection_exchange_quanta", ok, msg)


static func _test_remainder_stays() -> Dictionary:
	## R1: the giver keeps the remainder of a floored share. 1x2 at ambient:
	## (0,0) air 1_000_001 + steam 1 (mass (1_000_001 * 1258) >> 20 = 1199
	## plus (629) >> 20 = 0, mean mul_div(1199, ONE, 1_000_002) = 1257,
	## thermal mass (1199 * 251_658) >> 20 = 287, energy floor(287 * 293 / 64)
	## = 1313, fine thermal mass 294_843 + 0); (0,1) steam 500_000 alone (mass
	## 299, thermal mass 149, energy 682). Lift f = mul_div(1257 - 629, ONE,
	## 1257) = floor(658_505_728 / 1257) = 523_870, increment floor(523_870 /
	## 16) = 32_741: the carry is 65_482 after substep 2, one short, and the
	## parcel moves at substep 3 (32_687 travels with it). up = 500_000; the
	## shares of the mix are (1_000_001 * 500_000) / 1_000_002 = 499_999 of
	## air (499_999.5 floored) and (1 * 500_000) / 1_000_002 = 0 of steam:
	## the quantum of steam stays, and so does one quantum of air. Energies:
	## the steam's whole 682 goes up; the air's share is mul_div(1313,
	## (499_999 * 1258 * 251_658) >> 30 = 147_421, 294_843) = floor(656.49) =
	## 656. After the tick: (0,0) air 500_002 + steam 500_001 at 1313 - 656 +
	## 682 = 1339, (0,1) air 499_999 alone at 656; the quantities 1_000_003
	## and 499_999 differ from 1_000_002 and 500_000 by exactly one quantum;
	## no carry (the parcel rests at row 0 and the cold air below has no
	## lift). Break: round the shares to nearest (500_000 and 1 come down),
	## or redistribute the remainder.
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	_gas(w, 0, 0, H.AIR, 1_000_001)
	_gas(w, 0, 0, H.STEAM, 1)
	_gas(w, 0, 1, H.STEAM, 500_000)
	var field := _ambient_field(w, p)
	var e_before := H.total_energy(w)
	_run(w, p, field, H.all_active(w))
	var top_ok := (H.gas_of(w, 0, 0, H.AIR) == 500_002 and H.gas_of(w, 0, 0, H.STEAM) == 500_001
		and w.count[0] == 2 and w.energy[0] == 1339)
	var low_ok := H.gas_of(w, 0, 1, H.AIR) == 499_999 and w.count[1] == 1 and w.energy[1] == 656
	var ok := (e_before == 1313 + 682 and top_ok and low_ok and w.gas_quantity(0) == 1_000_003
		and w.gas_quantity(1) == 499_999 and H.total_energy(w) == e_before and _no_carry(w))
	var msg := ("expected energy 1995 before, (0,0) air 500_002 + steam 500_001 at 1339, (0,1) air 499_999 alone at "
		+ "656, quantities 1_000_003 / 499_999, energy conserved, no carry; got %d, %s, quantities %d / %d, energy %d, "
		+ "carries %s") % [
			e_before, _cells_text(w), w.gas_quantity(0), w.gas_quantity(1), H.total_energy(w), _carries(w)]
	return H.result("advection_remainder_stays", ok, msg)


static func _test_carry_in_world() -> Dictionary:
	## The carry is world state (P6) and enters the hash (P7). A 1x12 column
	## of ambient air with steam ONE at 353 degrees at (0,11): energy
	## floor(314 * 353 / 64) = 1731, tau mul_div(1437, ONE, 1731) = 870_481,
	## weight (629 * 870_481) >> 20 = 522 against the air's 1258: f =
	## mul_div(736, ONE, 1258) = 613_475, increment floor(613_475 / 16) =
	## 38_342. The carry after each substep, moving (and keeping carry -
	## POS_ONE) whenever it reaches POS_ONE: 38_342; 76_684 moves, 11_148;
	## 49_490; 87_832 moves, 22_296; 60_638; 98_980 moves, 33_444; 71_786
	## moves, 6_250; 44_592; 82_934 moves, 17_398; 55_740. Five moves: the
	## parcel is at row 6 with rise_carry 55_740 for the steam id, the origin
	## holds none, and the state hash differs from a copy of the world with
	## that carry cleared. (The brief's one-substep anchor at lift 0.5 is
	## 32_768 at the POS scale, (524_288 * POS_ONE) >> 20; run() has no
	## single-substep entry, so a lift whose carry survives the tick is
	## pinned instead.) Break: keep the carry in the pass (the hash is
	## unchanged by it), or drop the remainder at a move (row 6 with carry
	## 38_342).
	var p := H.make_props()
	var w := CellWorld.new(1, 12)
	_air_column(w, 11)
	_gas(w, 0, 11, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	w.energy[w.idx(0, 11)] = w.energy_at(w.thermal_mass_of(ONE, H.STEAM, p), 353 << TEMP)
	var field := _refreshed(w, p)
	_run(w, p, field, H.all_active(w))
	var rows := _rows_with(w, H.STEAM)
	var landed := w.idx(0, 6)
	var cleared := CellWorld.new(1, 12)
	cleared.copy_from(w)
	cleared.rise_carry[landed] = 0
	cleared.rise_carry_sub[landed] = -1
	var ok := (w.energy[landed] == E_STEAM_353 and rows == PackedInt32Array([6])
		and _carry_is(w, landed, H.STEAM, 55_740) and _carry_is(w, w.idx(0, 11), -1, 0)
		and w.state_hash() != cleared.state_hash())
	var msg := ("expected steam at row 6 only at energy 1731 with rise_carry 55_740 for substance %d, none at the "
		+ "origin, and a hash that differs from the carry-cleared copy; got rows %s, energy %d, carries %s, hashes "
		+ "%d and %d") % [H.STEAM, str(rows), w.energy[landed], _carries(w), w.state_hash(), cleared.state_hash()]
	return H.result("advection_carry_in_world", ok, msg)


static func _test_skips_columns_without_lift() -> Dictionary:
	## The column list is exact: a uniform atmosphere holds no portion with
	## a positive lift (air under air at equal tau: weight 1258 against index
	## 1258), so no column is listed, visited_columns is 0, nothing is marked
	## and the state hash is unchanged. An 8x8 of ambient air. Break: list
	## every column of an active chunk (visited 8).
	var p := H.make_props()
	var w := CellWorld.new(8, 8)
	H.fill_air(w, p)
	var field := _refreshed(w, p)
	var sleep := H.awake(w)
	var before := w.state_hash()
	var adv := _run(w, p, field, sleep)
	var ok := adv.visited_columns == 0 and w.state_hash() == before and sleep.changed[0] == 0
	var msg := "expected 0 columns visited, the hash %d unchanged and nothing marked; got %d, %d, changed[0] %d" % [
		before, adv.visited_columns, w.state_hash(), sleep.changed[0]]
	return H.result("advection_skips_columns_without_lift", ok, msg)


static func _puffs(sleeping: bool, reverse: bool, ticks: int) -> Dictionary:
	## A 24x24 field of ambient air with three puffs: steam ONE at 353
	## degrees (energy 1731) at (3,20); steam ONE at ambient at (12,22); and a
	## blob of steam ONE / 2 + air ONE / 2 at ambient at (18,19) and (19,19)
	## with steam ONE / 4 + air 3 ONE / 4 at energy 1500 at (19,20). Runs
	## ticks ticks of a fresh pass with reverse_units set to reverse: with
	## sleeping the tracker runs begin_tick each tick and the pass marks what
	## it changes, else every chunk is marked all each tick. Returns the
	## world, the tracker, the pass, the hash before the first tick, the
	## hash after each tick and the vacuity guard: whether some tick changed
	## the hash while fewer than all chunks were active (never with every
	## chunk marked all).
	var p := H.make_props()
	var w := CellWorld.new(24, 24)
	H.fill_air(w, p)
	var puffs := [[3, 20, ONE, 0], [12, 22, ONE, 0], [18, 19, ONE / 2, ONE / 2], [19, 19, ONE / 2, ONE / 2],
		[19, 20, ONE / 4, 3 * ONE / 4]]
	for puff in puffs:
		var c := w.idx(puff[0], puff[1])
		w.amount[c * CellWorld.SLOTS] = 0
		w.compact(c)
		_gas(w, puff[0], puff[1], H.STEAM, puff[2])
		if puff[3] > 0:
			_gas(w, puff[0], puff[1], H.AIR, puff[3])
		w.set_ambient(c, p)
	w.energy[w.idx(3, 20)] = E_STEAM_353
	w.energy[w.idx(19, 20)] = 1500
	var field := _refreshed(w, p)
	var sleep := ChunkSleep.new(24, 24)
	var adv := GasAdvection.new()
	adv.reverse_units = reverse
	var hashes := PackedInt64Array()
	var initial := w.state_hash()
	var guard := false
	var prev := initial
	for _t in range(ticks):
		if sleeping:
			sleep.begin_tick()
		else:
			sleep.mark_all()
		adv.run(w, p, field, sleep)
		var h := w.state_hash()
		hashes.append(h)
		guard = guard or H.slept_while_changing(sleep, prev, h)
		prev = h
	return {"world": w, "sleep": sleep, "adv": adv, "initial": initial, "hashes": hashes, "guard": guard}


static func _test_unit_order_independent() -> Dictionary:
	## S1: columns share no writes, so the units may run in any order. The
	## 24x24 puffs over 20 ticks with the tracker sleeping, run from equal
	## worlds with reverse_units false and true, give equal state hashes
	## after every tick, and a hash that differs from the initial world. The
	## three columns of the blob are listed together and walked in opposite
	## orders. Break: let a unit read or write a neighbouring column.
	var a := _puffs(true, false, 20)
	var b := _puffs(true, true, 20)
	var ha: PackedInt64Array = a["hashes"]
	var hb: PackedInt64Array = b["hashes"]
	var wa: CellWorld = a["world"]
	var back: GasAdvection = b["adv"]
	var initial: int = a["initial"]
	var ok := ha == hb and ha[19] != initial and back.reverse_units and ha.size() == 20
	var msg := "expected equal hashes with reverse_units false and true after each of 20 ticks, differing from the initial %d; got %d and %d at the end, equal per tick %s, steam at (3,0) %d" % [
		initial, ha[19], hb[19], str(ha == hb), H.gas_of(wa, 3, 0, H.STEAM)]
	return H.result("advection_unit_order_independent", ok, msg)


static func _test_sleeping_exact() -> Dictionary:
	## P5: a chunk asleep gives the same state as a chunk visited. The 24x24
	## puffs over 20 ticks with the tracker sleeping (the pass marking every
	## exchange and every carry change, so a cell whose carry is short stays
	## awake) hash equal, after every tick, to the same puffs with every
	## chunk marked all each tick. Vacuity guard in the tick suite's form
	## (the final review of 2026-11-01): the sleeping run had a tick where
	## the hash changed while fewer than all chunks were active, so the
	## comparison covers ticks where sleeping and change overlap; and some
	## chunk is asleep at the end (the puffs have reached row 0 and rest).
	## Break: stop marking a cell whose carry changed without a move (the hot
	## puff's short carry freezes when its chunk sleeps).
	var a := _puffs(true, false, 20)
	var b := _puffs(false, false, 20)
	var ha: PackedInt64Array = a["hashes"]
	var hb: PackedInt64Array = b["hashes"]
	var sa: ChunkSleep = a["sleep"]
	var asleep := sa.active_count() < sa.chunk_count
	var guard: bool = a["guard"]
	var ok := ha == hb and asleep and guard
	var msg := ("expected equal hashes sleeping and awake after each tick, the sleeping run partly asleep while changing "
		+ "and some chunk asleep at the end; got %d and %d at the end, equal per tick %s, guard %s, active %d of %d") % [
		ha[19], hb[19], str(ha == hb), str(guard), sa.active_count(), sa.chunk_count]
	return H.result("advection_sleeping_exact", ok, msg)


static func _steam_column(sleeping: bool, ticks: int) -> Dictionary:
	## A 1x40 column: air ONE at ambient in rows 0 to 3 over pure steam ONE at
	## ambient in rows 4 to 39, a fresh tracker and a fresh pass, run ticks
	## ticks sleeping (begin_tick each tick, the pass marking what it changes)
	## or with every chunk marked all each tick. Steam under air lifts at
	## exactly half (increment 32_768, two substeps a cell), so once the first
	## exchange has happened the air front sinks one row per substep, ten rows
	## a tick, faster than a chunk is tall. Returns the hash after each tick
	## and the vacuity guard, as _puffs does.
	var p := H.make_props()
	var w := CellWorld.new(1, 40)
	_air_column(w, 4)
	for y in range(4, 40):
		_gas(w, 0, y, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	var field := _refreshed(w, p)
	var sleep := ChunkSleep.new(1, 40)
	var adv := GasAdvection.new()
	var hashes := PackedInt64Array()
	var guard := false
	var prev := w.state_hash()
	for _t in range(ticks):
		if sleeping:
			sleep.begin_tick()
		else:
			sleep.mark_all()
		adv.run(w, p, field, sleep)
		var h := w.state_hash()
		hashes.append(h)
		guard = guard or H.slept_while_changing(sleep, prev, h)
		prev = h
	return {"world": w, "sleep": sleep, "hashes": hashes, "guard": guard}


static func _test_sinking_front_sleeping_exact() -> Dictionary:
	## P5 in the sinking direction (the final review of 2026-11-01, parked
	## then closed): an exchange refreshes the cell below the origin's view
	## in the same top-down substep (the parcel below now sees air above it),
	## and the air front of a pure steam column sinks one row per substep,
	## ten a tick, so it can reach the bottom row of a walked chunk whose
	## lower neighbour chunk is neither active nor marked. The all-awake run
	## grows that lower cell's carry in the same substep; a run that does not
	## mark the cell below an exchanged origin skips the chunk and diverges
	## (at tick 3 the carry of row 32 is skipped at substep 8 after the
	## exchange at row 31, chunk 4 asleep, so at substep 9 the front stays at
	## row 31 while the all-awake run moves it to 32). With
	## the cell below marked the lower chunk is walked live in the same
	## substep, so the 1x40 column hashes equal sleeping and awake after each
	## of 6 ticks, with the vacuity guard met. Break: drop the mark of the
	## cell below the origin after an exchange.
	var a := _steam_column(true, 6)
	var b := _steam_column(false, 6)
	var ha: PackedInt64Array = a["hashes"]
	var hb: PackedInt64Array = b["hashes"]
	var guard: bool = a["guard"]
	var first_diff := -1
	for t in range(ha.size()):
		if ha[t] != hb[t]:
			first_diff = t
			break
	var ok := ha == hb and guard
	var msg := "expected equal hashes sleeping and awake after each of 6 ticks with the sleeping run partly asleep while changing; got first differing tick %d, guard %s" % [
		first_diff, str(guard)]
	return H.result("advection_sinking_front_sleeping_exact", ok, msg)


static func _test_conserves_quanta() -> Dictionary:
	## T2 ledger: a 10x20 world, rows 0 to 14 ambient air ONE, rows 15 to 19
	## steam ONE at 353 degrees (energy 1731 each), every chunk active, 30
	## ticks: the air total 150 ONE, the steam total 50 ONE and the energy
	## total 150 * 1378 + 50 * 1731 = 293_250 are unchanged, every exchange
	## moving the same quanta and energy out of one cell into the other, and
	## the steam has risen to the top (steam ONE at (0,0), none at (0,19)).
	## Break: drop a floored share or an energy remainder anywhere.
	var p := H.make_props()
	var w := CellWorld.new(10, 20)
	for y in range(20):
		for x in range(10):
			_gas(w, x, y, H.STEAM if y >= 15 else H.AIR, ONE)
	w.reset_energy_ambient(p)
	for y in range(15, 20):
		for x in range(10):
			w.energy[w.idx(x, y)] = E_STEAM_353
	var field := _refreshed(w, p)
	var sleep := H.all_active(w)
	var air_0 := H.total_amount(w, H.AIR)
	var steam_0 := H.total_amount(w, H.STEAM)
	var e_0 := H.total_energy(w)
	var adv := GasAdvection.new()
	for _t in range(30):
		adv.run(w, p, field, sleep)
	var air_1 := H.total_amount(w, H.AIR)
	var steam_1 := H.total_amount(w, H.STEAM)
	var e_1 := H.total_energy(w)
	var ok := (air_0 == 150 * ONE and steam_0 == 50 * ONE and e_0 == 293_250 and air_1 == air_0 and steam_1 == steam_0
		and e_1 == e_0 and H.gas_of(w, 0, 0, H.STEAM) == ONE and H.gas_of(w, 0, 19, H.STEAM) == 0)
	var msg := "expected air %d, steam %d and energy 293_250 unchanged over 30 ticks with the steam at the top; got air %d -> %d, steam %d -> %d, energy %d -> %d, steam at (0,0) %d and (0,19) %d" % [
		150 * ONE, 50 * ONE, air_0, air_1, steam_0, steam_1, e_0, e_1, H.gas_of(w, 0, 0, H.STEAM),
		H.gas_of(w, 0, 19, H.STEAM)]
	return H.result("advection_conserves_quanta", ok, msg)


static func _test_sweeps_top_down() -> Dictionary:
	## Each substep walks its column top-down, so a parcel that rose is not
	## processed again and a parcel below sees what came down. 1x12, air ONE
	## in rows 0 to 9, steam ONE at (0,10) and (0,11), all at ambient. Substep
	## 1: (0,10) takes 32_768 (half lift under air); (0,11) under steam
	## (weight 629 against index 629) has no lift and rests. Substep 2:
	## (0,10) reaches POS_ONE and exchanges with (0,9), the air coming down
	## to (0,10); (0,11), walked after it, now sees air and takes 32_768.
	## From there the upper parcel moves at the even substeps (4, 6, 8, 10:
	## rows 8, 7, 6, 5) and the lower one at the odd (3, 5, 7, 9: rows 10, 9,
	## 8, 7), each with carry 0 after its move and 32_768 after the other's
	## substep. After one tick: steam ONE at rows 5 and 7, the carry 32_768
	## for steam at (0,7) and none elsewhere, every cell at ONE. Break: walk
	## bottom-up (the lower parcel is processed again in the cell it entered
	## and ends higher).
	var p := H.make_props()
	var w := CellWorld.new(1, 12)
	_air_column(w, 10)
	_gas(w, 0, 10, H.STEAM, ONE)
	_gas(w, 0, 11, H.STEAM, ONE)
	_run(w, p, _ambient_field(w, p), H.all_active(w))
	var rows := _rows_with(w, H.STEAM)
	var lower := w.idx(0, 7)
	var others := true
	for cell in range(w.cell_count):
		if cell != lower:
			others = others and _carry_is(w, cell, -1, 0)
	var ok := (rows == PackedInt32Array([5, 7]) and H.gas_of(w, 0, 5, H.STEAM) == ONE
		and H.gas_of(w, 0, 7, H.STEAM) == ONE and _carry_is(w, lower, H.STEAM, INC_HALF) and others and _level(w, ONE))
	var msg := "expected steam ONE at rows 5 and 7 only, carry 32_768 for steam at (0,7) alone, every cell at ONE; got rows %s, (0,5) %d, (0,7) %d, carries %s, level %s" % [
		str(rows), H.gas_of(w, 0, 5, H.STEAM), H.gas_of(w, 0, 7, H.STEAM), _carries(w), str(_level(w, ONE))]
	return H.result("advection_sweeps_top_down", ok, msg)


static func _test_exchange_keeps_pressure_and_energy() -> Dictionary:
	## 1x3: air ONE at ambient in rows 0 and 1, steam ONE at 353 degrees at
	## (0,2): energy 1731, tau mul_div(1437, ONE, 1731) = 870_481, weight
	## (629 * 870_481) >> 20 = 522, f = mul_div(1258 - 522, ONE, 1258) =
	## 613_475, increment 38_342. The carry is 76_684 at substep 2: the parcel
	## swaps with the air above whole, both at their whole energies, and
	## 11_148 travels with it; 49_490 at substep 3, 87_832 at substep 4: it
	## swaps into (0,0) with 22_296, where it has no target and rests at
	## substep 5 with carry 0. After the tick: steam ONE alone at (0,0) with
	## 1731, air ONE alone at 1378 in rows 1 and 2, the energy total 4487
	## unchanged, no carry. Refreshed by the exchanges, the field reads (0,0)
	## at tau 870_481, capacity (ONE * 870_481) >> 20 = 870_481 and pressure
	## mul_div(ONE, ONE, 870_481) = floor(2^40 / 870_481) = 1_263_108, rows 1
	## and 2 at ONE: the parcel carries its pressure and the quantities of
	## every pair are unchanged. Break: move the parcel without the mix (row
	## 2 ends empty and row 0 at 2 ONE), or leave the field stale (pressure
	## read from the old steam cell).
	var p := H.make_props()
	var w := CellWorld.new(1, 3)
	_air_column(w, 2)
	_gas(w, 0, 2, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	w.energy[2] = E_STEAM_353
	var e0 := H.total_energy(w)
	var field := _refreshed(w, p)
	_run(w, p, field, H.all_active(w))
	var top := H.gas_of(w, 0, 0, H.STEAM) == ONE and w.count[0] == 1 and w.energy[0] == E_STEAM_353
	var mid := H.gas_of(w, 0, 1, H.AIR) == ONE and w.count[1] == 1 and w.energy[1] == E_AIR_293
	var low := H.gas_of(w, 0, 2, H.AIR) == ONE and w.count[2] == 1 and w.energy[2] == E_AIR_293
	var field_ok := (field.tau[0] == 870_481 and field.capacity[0] == 870_481 and field.pressure(0) == 1_263_108
		and field.pressure(1) == ONE and field.pressure(2) == ONE)
	var ok := e0 == 4487 and top and mid and low and field_ok and H.total_energy(w) == e0 and _no_carry(w)
	var msg := ("expected steam ONE alone at (0,0) at 1731, air ONE alone at 1378 in rows 1 and 2, energy 4487 "
		+ "conserved, field tau and capacity 870_481 with pressures 1_263_108 / ONE / ONE, no carry; got %s, energy "
		+ "%d -> %d, tau %d, capacity %d, pressures %d / %d / %d, carries %s") % [
			_cells_text(w), e0, H.total_energy(w), field.tau[0], field.capacity[0], field.pressure(0),
			field.pressure(1), field.pressure(2), _carries(w)]
	return H.result("advection_exchange_keeps_pressure_and_energy", ok, msg)


static func _test_hot_air_convects() -> Dictionary:
	## 1x2 of air ONE, the lower cell at 373 degrees: energy floor(301 * 373 /
	## 64) = 1754, tau mul_div(1378, ONE, 1754) = 823_795, weight (1258 *
	## 823_795) >> 20 = 988 against the cold air's 1258: f = mul_div(270, ONE,
	## 1258) = 225_052, increment floor(225_052 / 16) = 14_065. The carry
	## reaches 70_325 at substep 5: the hot air swaps with the cold whole,
	## each with its whole energy, 4_789 travelling to (0,0), where the parcel
	## has no target and rests at substep 6 with carry 0; the cold air now
	## below, weight 1258 against the hot cell's index 988, has none. After
	## the tick: (0,0) at 1754 and (0,1) at 1378, both ONE, no carry, the
	## chunk marked. A 1x2 of air at equal energy has no lift: no column is
	## visited, nothing moves and nothing is marked. Break: compare the
	## density against the index without tau (no convection).
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	_air_column(w, 2)
	w.reset_energy_ambient(p)
	w.energy[1] = E_AIR_373
	var sleep := H.awake(w)
	_run(w, p, _refreshed(w, p), sleep)
	var hot_ok := (w.energy[0] == E_AIR_373 and w.energy[1] == E_AIR_293 and w.gas_quantity(0) == ONE
		and w.gas_quantity(1) == ONE and _no_carry(w) and sleep.changed[0] == 1)
	var w2 := CellWorld.new(1, 2)
	_air_column(w2, 2)
	var sleep2 := H.awake(w2)
	var field2 := _ambient_field(w2, p)
	var before := w2.state_hash()
	var adv2 := _run(w2, p, field2, sleep2)
	var still := w2.state_hash() == before and adv2.visited_columns == 0 and sleep2.changed[0] == 0
	var msg := ("expected energies 1754 over 1378 at ONE / ONE, no carry, changed[0] 1; the equal case unchanged with "
		+ "0 columns visited and changed[0] 0; got energies %d / %d, quantities %d / %d, carries %s, changed[0] %d; "
		+ "equal case unchanged %s, visited %d, changed[0] %d") % [
			w.energy[0], w.energy[1], w.gas_quantity(0), w.gas_quantity(1), _carries(w), sleep.changed[0],
			str(w2.state_hash() == before), adv2.visited_columns, sleep2.changed[0]]
	return H.result("advection_hot_air_convects", hot_ok and still, msg)


static func _test_stops_at_wall_closed_and_sealed_pile() -> Dictionary:
	## Three 1x3 columns with air ONE at (0,1) and steam ONE at (0,2) at
	## ambient, whose steam swaps up at substep 2 and then meets (0,0): (a)
	## an iron wall; (b) sand 917_504 + water LIQ_MIN_Q, room 0 with liquid, a
	## closed cell; (c) sand ONE + air R_MIN_Q 52_428 with permeability_q[SAND]
	## 0, a pile whose perm is 0. A wall or closed target gives lift 0, and
	## so does a pair whose permeability min(perm[(0,1)], perm[(0,0)]) =
	## min(ONE, 0) is 0 (the Task 9 ruling: a sealed parcel is at rest),
	## although the pore's air reads an index of 1240 (mass (52_428 * 1258)
	## >> 20 = 62, mean mul_div(62, ONE, 52_428) = 1240 at tau ONE) that
	## would lift the steam at f = mul_div(1240 - 629, ONE, 1240) = 516_677:
	## in every column the parcel rests from substep 3 with carry 0. After
	## one tick each: steam ONE at (0,1), air ONE at (0,2), no steam at (0,0)
	## (the pile keeps its air 52_428), no carry. Break: let the parcel enter
	## a closed cell; leave the pair permeability out of the lift (c: the
	## carry grows by 32_292 a substep, the exchange's up (min(ONE, 52_428) *
	## 0) >> 20 = 0 is refused at substeps 5 and 8 and the tick ends with
	## 64_584 for steam at (0,1)); or drop perm from up (c: steam 52_428 in
	## the pile).
	var p := H.make_props()
	var sealed := H.make_props()
	sealed.permeability_q[H.SAND] = 0
	var ok := true
	var outcomes := PackedStringArray()
	for k in range(3):
		var w := CellWorld.new(1, 3)
		var top := w.idx(0, 0)
		if k == 0:
			w.mask[top] = CellWorld.MASK_WALL
			w.wall_substance[top] = H.IRON
		elif k == 1:
			w.add_portion(top, H.SAND, 7 * ONE / 8, POWDER)
			w.add_portion(top, H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
		else:
			w.add_portion(top, H.SAND, ONE, POWDER)
			_gas(w, 0, 0, H.AIR, CellWorld.R_MIN_Q)
		_gas(w, 0, 1, H.AIR, ONE)
		_gas(w, 0, 2, H.STEAM, ONE)
		var props := sealed if k == 2 else p
		_run(w, props, _ambient_field(w, props), H.all_active(w))
		var mid := H.gas_of(w, 0, 1, H.STEAM)
		var low := H.gas_of(w, 0, 2, H.AIR)
		var top_steam := H.gas_of(w, 0, 0, H.STEAM)
		var top_air := H.gas_of(w, 0, 0, H.AIR)
		ok = ok and mid == ONE and low == ONE and top_steam == 0 and _no_carry(w)
		if k == 2:
			ok = ok and top_air == CellWorld.R_MIN_Q
		outcomes.append("(0,1) steam %d, (0,2) air %d, (0,0) steam %d air %d, carries %s" % [
			mid, low, top_steam, top_air, _carries(w)])
	var msg := ("expected in each column steam ONE at (0,1), air ONE at (0,2), no steam at (0,0) and no carry (the "
		+ "sealed pile keeping air 52_428); got wall: %s; closed: %s; sealed pile: %s") % [
			outcomes[0], outcomes[1], outcomes[2]]
	return H.result("advection_stops_at_wall_closed_and_sealed_pile", ok, msg)


static func _test_sealed_pair_rests() -> Dictionary:
	## A pair whose permeability is 0 gives lift 0 (the Task 9 ruling), so a
	## parcel under or inside a sealed pile is at rest with carry 0 and its
	## chunk can sleep, as under a wall. make_props plus Seal (powder with
	## sand's density and heat capacity, permeability 0 ppm: permeability_q
	## 0) id 9. (a) 1x2 at ambient: (0,0) seal ONE + air R_MIN_Q, a pile whose
	## perm is mul_div((ONE * 0) >> 20, ONE, ONE) = 0 and whose pore air
	## reads index 1240; (0,1) steam ONE. The pair permeability min(ONE, 0)
	## is 0, so the lift is 0 before any carry grows: no column is listed,
	## and after a tick started from awake nothing moved (steam ONE at (0,1),
	## the pore's air 52_428, no steam in the pile), rise_carry 0 with
	## rise_carry_sub -1, changed[0] 0, the state hash unchanged. (b) the
	## parcel inside the sealed pile: (0,0) air ONE; (0,1) seal ONE + steam
	## R_MIN_Q, whose own perm is 0: the same rest. Break: leave the pair
	## permeability out of the lift (a: the carry grows to 64_584 by the
	## tick's end and the chunk is marked), or test only the target's perm
	## (b moves 52_428 of steam into (0,0)).
	var p := H.make_props()
	var seal := p.add_ppm("Seal", SubstanceDef.Phase.POWDER, 2_500_000, 200_000, 300_000, 10_000_000, Color.WHITE, 0)
	var w := CellWorld.new(1, 2)
	w.add_portion(0, seal, ONE, POWDER)
	_gas(w, 0, 0, H.AIR, CellWorld.R_MIN_Q)
	_gas(w, 0, 1, H.STEAM, ONE)
	var field := _ambient_field(w, p)
	var sleep := H.awake(w)
	var before := w.state_hash()
	var adv := _run(w, p, field, sleep)
	var under_ok := (seal == 9 and p.permeability_q[seal] == 0 and field.kind[0] == GasField.KIND_PILE
		and field.perm[0] == 0 and field.density[0] == 1240 and H.gas_of(w, 0, 1, H.STEAM) == ONE
		and H.gas_of(w, 0, 0, H.AIR) == CellWorld.R_MIN_Q and H.gas_of(w, 0, 0, H.STEAM) == 0
		and _carry_is(w, 1, -1, 0) and sleep.changed[0] == 0 and adv.visited_columns == 0
		and w.state_hash() == before)
	var under := "perm %d, index %d, (0,1) steam %d, (0,0) air %d steam %d, carries %s, changed[0] %d, visited %d, unchanged %s" % [
		field.perm[0], field.density[0], H.gas_of(w, 0, 1, H.STEAM), H.gas_of(w, 0, 0, H.AIR),
		H.gas_of(w, 0, 0, H.STEAM), _carries(w), sleep.changed[0], adv.visited_columns, str(w.state_hash() == before)]
	var w2 := CellWorld.new(1, 2)
	_gas(w2, 0, 0, H.AIR, ONE)
	w2.add_portion(1, seal, ONE, POWDER)
	_gas(w2, 0, 1, H.STEAM, CellWorld.R_MIN_Q)
	var field2 := _ambient_field(w2, p)
	var sleep2 := H.awake(w2)
	var before2 := w2.state_hash()
	var adv2 := _run(w2, p, field2, sleep2)
	var inside_ok := (field2.perm[1] == 0 and H.gas_of(w2, 0, 1, H.STEAM) == CellWorld.R_MIN_Q
		and H.gas_of(w2, 0, 0, H.STEAM) == 0 and _carry_is(w2, 1, -1, 0) and sleep2.changed[0] == 0
		and adv2.visited_columns == 0 and w2.state_hash() == before2)
	var inside := "perm %d, (0,1) steam %d, (0,0) steam %d, carries %s, changed[0] %d, visited %d, unchanged %s" % [
		field2.perm[1], H.gas_of(w2, 0, 1, H.STEAM), H.gas_of(w2, 0, 0, H.STEAM), _carries(w2), sleep2.changed[0],
		adv2.visited_columns, str(w2.state_hash() == before2)]
	var msg := ("expected seal id 9 at permeability_q 0, the pile at perm 0 and index 1240, and in both cases nothing "
		+ "moved, no carry, changed[0] 0, 0 columns visited and the hash unchanged; got id %d, permeability_q %d; "
		+ "under: %s; inside: %s") % [seal, p.permeability_q[seal], under, inside]
	return H.result("advection_sealed_pair_rests", under_ok and inside_ok, msg)


static func _test_splits_at_a_cell_with_less_gas() -> Dictionary:
	## A parcel larger than the upper cell's gas splits at that quantity. 1x2
	## at ambient: air 786_432 (3 ONE / 4) at (0,0), mass (786_432 * 1258) >>
	## 20 = 943, mean mul_div(943, ONE, 786_432) = 1257, thermal mass (943 *
	## 251_658) >> 20 = 226, energy floor(226 * 293 / 64) = 1034; steam ONE
	## at (0,1) at 1437. f = mul_div(1257 - 629, ONE, 1257) = 523_870,
	## increment 32_741: the carry is 65_482 at substep 2, one short, and the
	## parcel moves at substep 3. up = (min(ONE, 786_432) * ONE) >> 20 =
	## 786_432 of steam goes up with mul_div(1437, (786_432 * 629 * 524_288)
	## >> 30 = 241_536, 322_048) = floor(1077.75) = 1077, and the whole air
	## ((786_432 * 786_432) / 786_432) comes down with all of 1034. After the
	## tick: (0,0) steam 786_432 alone at 1077; (0,1) steam 262_144 + air
	## 786_432 at 1437 - 1077 + 1034 = 1394; the energy total 2471 conserved;
	## no carry: the moved part rests at row 0 with its remainder 32_687
	## cleared, and the rest of the parcel, a hair warm (tau 1_046_319 over
	## thermal mass 78 + 226 = 304 and e_ambient 1391), weighs (629 *
	## 1_046_319) >> 20 = 627 against the upper cell's index (628 * 1_046_628)
	## >> 20 = 626 (mean 628 of mass 471 at tau mul_div(1075, ONE, 1077)):
	## no lift, so it carries nothing. Break: cap the step at spare room
	## (nothing moves), or carry the air's energy by amount.
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	_gas(w, 0, 0, H.AIR, 3 * ONE / 4)
	_gas(w, 0, 1, H.STEAM, ONE)
	var field := _ambient_field(w, p)
	var e0 := H.total_energy(w)
	_run(w, p, field, H.all_active(w))
	var top_ok := H.gas_of(w, 0, 0, H.STEAM) == 3 * ONE / 4 and w.count[0] == 1 and w.energy[0] == 1077
	var low_ok := (H.gas_of(w, 0, 1, H.STEAM) == ONE / 4 and H.gas_of(w, 0, 1, H.AIR) == 3 * ONE / 4
		and w.count[1] == 2 and w.energy[1] == 1394)
	var ok := e0 == 2471 and top_ok and low_ok and H.total_energy(w) == e0 and _no_carry(w)
	var msg := ("expected energy 2471, (0,0) steam 786_432 alone at 1077, (0,1) steam 262_144 + air 786_432 at 1394, "
		+ "energy conserved, no carry; got energy %d -> %d, %s, carries %s") % [
			e0, H.total_energy(w), _cells_text(w), _carries(w)]
	return H.result("advection_splits_at_a_cell_with_less_gas", ok, msg)


static func _pile_column() -> CellWorld:
	## 1x5: (0,0) air ONE; (0,1), (0,2), (0,3) sand ONE + air R_MIN_Q each;
	## (0,4) steam ONE.
	var w := CellWorld.new(1, 5)
	_gas(w, 0, 0, H.AIR, ONE)
	for y in range(1, 4):
		w.add_portion(w.idx(0, y), H.SAND, ONE, POWDER)
		_gas(w, 0, y, H.AIR, CellWorld.R_MIN_Q)
	_gas(w, 0, 4, H.STEAM, ONE)
	return w


static func _test_pile_pore_per_step() -> Dictionary:
	## A parcel enters a pile one pore's worth per exchange, throttled by the
	## pair permeability. The pile column at ambient (pores at index 1240,
	## see the sealed case: f = 516_677, increment 32_292; a free air cell at
	## 1258: f = 524_288). Permeability ONE: the carry at (0,4) reaches
	## 96_876 at substep 3 and up = (min(ONE, 52_428) * ONE) >> 20 = 52_428 of
	## steam goes up with mul_div(1437, (52_428 * 629 * 524_288) >> 30 =
	## 16_102, 322_048) = 71, the pore's whole air coming down with
	## mul_div(2_400_315, (52_428 * 1258 * 251_658) >> 30 = 15_457,
	## 536_870_400 + 15_457) = 69 (the pore holds sand ONE at fine thermal
	## mass 536_870_400 and e_ambient(524_287 + 14) = 2_400_315); 31_340
	## travels with the parcel. The parcel climbs pore by pore at substeps 5
	## and 7, and into (0,0) at substep 9 (up 52_428 against the air ONE,
	## whose share (ONE * 52_428) / ONE = 52_428 comes down with mul_div(1378,
	## 15_457, 309_165) = 68), while (0,4), seeing air again at substep 5,
	## sends a second parcel of 52_428 at substep 7 which reaches (0,2) at
	## substep 9 and holds 63_313 at the end; (0,4) holds 64_900. After one
	## tick: (0,0) air 996_148 + steam 52_428 at 1378 - 68 + 71 = 1381; the
	## pores (0,1) and (0,3) air 52_428 and no steam, (0,2) steam 52_428 and
	## no air; (0,4) steam 943_720 + air 104_856 at 1437 - 71 + 69 - 71 + 69
	## = 1433; the steam total ONE, the air total ONE + 3 * 52_428 =
	## 1_205_860, the energy total conserved. Over ten ticks the totals hold
	## and more steam reaches (0,0). With permeability_q[SAND] 524_288 the
	## pair perm is 524_288 at every pile face: the first exchange moves
	## (52_428 * 524_288) >> 20 = 26_214 of steam, and the parcel halves at
	## each face, 13_107, 6_553 (floor of 6_553.5) and 3_276 into (0,0),
	## whose air gives the same 3_276 back: (0,0) air 1_045_300 + steam 3_276
	## after one tick, the totals unchanged. Break: use spare room (a pore at
	## pressure ONE has none), or drop perm from up (3_276 becomes 52_428).
	var p := H.make_props()
	var w := _pile_column()
	var field := _ambient_field(w, p)
	var e0 := H.total_energy(w)
	var sleep := H.all_active(w)
	var adv := _run(w, p, field, sleep)
	var top_ok := H.gas_of(w, 0, 0, H.AIR) == ONE - 52_428 and H.gas_of(w, 0, 0, H.STEAM) == 52_428 and w.energy[0] == 1381
	var pores_ok := (H.gas_of(w, 0, 1, H.AIR) == 52_428 and H.gas_of(w, 0, 1, H.STEAM) == 0
		and H.gas_of(w, 0, 2, H.STEAM) == 52_428 and H.gas_of(w, 0, 2, H.AIR) == 0
		and H.gas_of(w, 0, 3, H.AIR) == 52_428 and H.gas_of(w, 0, 3, H.STEAM) == 0)
	var low_ok := (H.gas_of(w, 0, 4, H.STEAM) == ONE - 2 * 52_428 and H.gas_of(w, 0, 4, H.AIR) == 2 * 52_428
		and w.energy[4] == 1433)
	var carries_ok := (_carry_is(w, w.idx(0, 2), H.STEAM, 63_313) and _carry_is(w, w.idx(0, 4), H.STEAM, 64_900)
		and _carry_is(w, 0, -1, 0) and _carry_is(w, 1, -1, 0) and _carry_is(w, 3, -1, 0))
	var totals_1 := H.total_amount(w, H.STEAM) == ONE and H.total_amount(w, H.AIR) == 1_205_860 and H.total_energy(w) == e0
	var first_ok := top_ok and pores_ok and low_ok and carries_ok and totals_1
	var first := "%s, carries %s, totals steam %d air %d energy %d -> %d" % [
		_cells_text(w), _carries(w), H.total_amount(w, H.STEAM), H.total_amount(w, H.AIR), e0, H.total_energy(w)]
	for _i in range(9):
		adv.run(w, p, field, sleep)
	var tenth_ok := (H.total_amount(w, H.STEAM) == ONE and H.total_amount(w, H.AIR) == 1_205_860
		and H.total_energy(w) == e0 and H.gas_of(w, 0, 0, H.STEAM) > 52_428)
	var tenth := "(0,0) steam %d, totals steam %d air %d energy %d" % [
		H.gas_of(w, 0, 0, H.STEAM), H.total_amount(w, H.STEAM), H.total_amount(w, H.AIR), H.total_energy(w)]
	var half := H.make_props()
	half.permeability_q[H.SAND] = ONE / 2
	var w2 := _pile_column()
	var field2 := _ambient_field(w2, half)
	var e2 := H.total_energy(w2)
	_run(w2, half, field2, H.all_active(w2))
	var half_ok := (H.gas_of(w2, 0, 0, H.STEAM) == 3_276 and H.gas_of(w2, 0, 0, H.AIR) == ONE - 3_276
		and H.total_amount(w2, H.STEAM) == ONE and H.total_amount(w2, H.AIR) == 1_205_860 and H.total_energy(w2) == e2)
	var halved := "(0,0) air %d + steam %d, totals steam %d air %d energy %d -> %d" % [
		H.gas_of(w2, 0, 0, H.AIR), H.gas_of(w2, 0, 0, H.STEAM), H.total_amount(w2, H.STEAM),
		H.total_amount(w2, H.AIR), e2, H.total_energy(w2)]
	var msg := ("expected after one tick (0,0) air 996_148 + steam 52_428 at 1381, pores air 52_428 / steam 52_428 / "
		+ "air 52_428, (0,4) steam 943_720 + air 104_856 at 1433, carries 63_313 at (0,2) and 64_900 at (0,4), totals "
		+ "ONE / 1_205_860 and energy conserved; after ten the totals held and more steam at (0,0); at permeability "
		+ "ONE / 2 (0,0) air 1_045_300 + steam 3_276 with the totals held; got %s; %s; %s") % [first, tenth, halved]
	return H.result("advection_pile_pore_per_step", first_ok and tenth_ok and half_ok, msg)


static func _heavy_light() -> CellProps:
	## Heavy (gas, density 1_000_000 ppm = ONE, heat capacity 500_000 ppm =
	## 524_288) id 1 and Light (gas, density 875_000 ppm = 917_504) id 2.
	var p := CellProps.new()
	p.add_ppm("Heavy", SubstanceDef.Phase.GAS, 1_000_000, 500_000, 20_000, 0, Color.WHITE, 1_000_000)
	p.add_ppm("Light", SubstanceDef.Phase.GAS, 875_000, 500_000, 20_000, 0, Color.WHITE, 1_000_000)
	return p


static func _heavy_light_column(p: CellProps) -> CellWorld:
	## 1x6: heavy ONE in rows 0 to 4, light ONE at (0,5).
	var w := CellWorld.new(1, 6)
	for y in range(5):
		_gas(w, 0, y, 1, ONE)
	_gas(w, 0, 5, 2, ONE)
	w.reset_energy_ambient(p)
	return w


static func _test_carry_accumulates() -> Dictionary:
	## The carry accumulates across ticks. Heavy / Light props: heavy ONE
	## reads index ONE at tau ONE and light weighs 917_504: f = mul_div(ONE -
	## 917_504, ONE, ONE) = 131_072, an eighth, increment 8_192 (exact: 131_072
	## * 2^16 / 2^20). Tick 1: the carry reaches 65_536 at substep 8, the
	## light swaps up whole (both at their whole energies, heavy 2_400_256 =
	## e_ambient(524_288), light 2_100_224 = e_ambient(458_752)), and the
	## remainder 0 plus two increments, 16_384, is held at row 4. Tick 2:
	## 16_384 + 6 * 8_192 = POS_ONE at substep 6, then 32_768 at row 3. Tick
	## 3: POS_ONE at substep 4, then 49_152 at row 2. Tick 4: POS_ONE at
	## substep 2, row 1 with 0, and again at substep 10: row 0 with 0, where
	## nothing is held. Rows after ticks 1 to 4: 4, 3, 2, 0; the carry after
	## ticks 1 to 3 at the parcel's row for substance 2: 16_384, 32_768,
	## 49_152, with none at the origin; after tick 4 no cell holds one. Break:
	## clear the carry at the end of a tick (one cell every tick: row 1 after
	## tick 4), or keep it at the origin.
	var p := _heavy_light()
	var w := _heavy_light_column(p)
	var field := _refreshed(w, p)
	var sleep := H.all_active(w)
	var adv := GasAdvection.new()
	var expected_rows := PackedInt32Array([4, 3, 2, 0])
	var expected_carry := PackedInt64Array([16_384, 32_768, 49_152])
	var ok := p.density_q[1] == ONE and p.density_q[2] == 917_504
	var origin := 5
	var seen := PackedStringArray()
	for run in range(4):
		adv.run(w, p, field, sleep)
		var rows := _rows_with(w, 2)
		var row := expected_rows[run]
		ok = ok and rows == PackedInt32Array([row]) and H.gas_of(w, 0, row, 2) == ONE
		if run < 3:
			ok = ok and _carry_is(w, row, 2, expected_carry[run]) and _carry_is(w, origin, -1, 0)
		else:
			ok = ok and _no_carry(w)
		seen.append("rows %s, carries %s" % [str(rows), _carries(w)])
		origin = row
	var msg := ("expected the light gas at rows 4, 3, 2, 0 after ticks 1 to 4, carries 16_384, 32_768, 49_152 for "
		+ "substance 2 at its row after ticks 1 to 3 with none at the origin, and none after tick 4; got %s") % [
			"; ".join(seen)]
	return H.result("advection_carry_accumulates", ok, msg)


static func _test_heavy_gas_sinks() -> Dictionary:
	## A heavy gas sinks because the lighter gas beneath it rises through it:
	## there is no downward sweep. make_props plus Fume (gas, 2400 ppm:
	## density_q floor(2516.58) = 2516, twice air's, heat capacity 524_288,
	## thermal mass (2516 * 524_288) >> 20 = 1258, e_ambient floor(1258 * 293
	## / 64) = 5759) id 9. 1x2 at ambient: fume ONE over air ONE. The air
	## weighs 1258 against the fume's index 2516: f = mul_div(1258, ONE, 2516)
	## = 524_288, half, and at substep 2 the air swaps up whole and the fume
	## comes down whole, each with its whole energy: air ONE at 1378 at (0,0),
	## fume ONE at 5759 at (0,1), no carry. Fume ONE over an empty cell: no
	## parcel below it rises, so no column is visited and nothing moves.
	## Break: drop the lift of a lighter gas under a heavier one.
	var p := H.make_props()
	var fume := p.add_ppm("Fume", SubstanceDef.Phase.GAS, 2400, 500_000, 20_000, 0, Color.WHITE, 1_000_000)
	var w := CellWorld.new(1, 2)
	_gas(w, 0, 0, fume, ONE)
	_gas(w, 0, 1, H.AIR, ONE)
	_run(w, p, _ambient_field(w, p), H.all_active(w))
	var swapped := (H.gas_of(w, 0, 0, H.AIR) == ONE and w.count[0] == 1 and w.energy[0] == E_AIR_293
		and H.gas_of(w, 0, 1, fume) == ONE and w.count[1] == 1 and w.energy[1] == 5759 and _no_carry(w))
	var w2 := CellWorld.new(1, 2)
	_gas(w2, 0, 0, fume, ONE)
	var field2 := _ambient_field(w2, p)
	var before := w2.state_hash()
	var adv2 := _run(w2, p, field2, H.all_active(w2))
	var alone := w2.state_hash() == before and adv2.visited_columns == 0
	var ok := fume == 9 and p.density_q[fume] == 2516 and swapped and alone
	var msg := ("expected fume id 9 at density_q 2516, air ONE at 1378 over fume ONE at 5759 after one tick with no "
		+ "carry, and fume over an empty cell unchanged with 0 columns visited; got id %d, density_q %d, %s, carries "
		+ "%s; alone unchanged %s, visited %d") % [
			fume, p.density_q[fume], _cells_text(w), _carries(w), str(w2.state_hash() == before), adv2.visited_columns]
	return H.result("advection_heavy_gas_sinks", ok, msg)


static func _test_enters_sky_and_stops() -> Dictionary:
	## Entering a sky cell ends the parcel's motion; the sky reset takes it.
	## 1x3: (0,0) mask SKY holding air ONE; air ONE at (0,1); steam ONE at 353
	## degrees at (0,2) (f = 613_475 under air, increment 38_342, as in
	## advection_exchange_keeps_pressure_and_energy). The sky cell is no
	## origin (its air is not walked) but a target like any other: the steam
	## swaps into (0,1) at substep 2 with 11_148 and at substep 4, carry
	## 87_832, into the sky cell, whose air comes down; the remainder 22_296
	## is not written to the sky cell and the origin's carry is cleared, so
	## no carry exists after the tick. The sky cell's steam is never walked
	## again, and the air below it, weight 1258 against the hot steam's index
	## 522, has no lift. After one tick: steam ONE alone at 1731 in the sky
	## cell with carry none, air ONE alone at 1378 in rows 1 and 2. Break:
	## treat sky as a wall (steam stops at (0,1)), or store the remainder in
	## the sky cell (carry 22_296 at (0,0)).
	var p := H.make_props()
	var w := CellWorld.new(1, 3)
	w.mask[w.idx(0, 0)] = CellWorld.MASK_SKY
	_air_column(w, 2)
	_gas(w, 0, 2, H.STEAM, ONE)
	w.reset_energy_ambient(p)
	w.energy[2] = E_STEAM_353
	_run(w, p, _refreshed(w, p), H.all_active(w))
	var ok := (H.gas_of(w, 0, 0, H.STEAM) == ONE and w.count[0] == 1 and w.energy[0] == E_STEAM_353
		and H.gas_of(w, 0, 1, H.AIR) == ONE and w.count[1] == 1 and w.energy[1] == E_AIR_293
		and H.gas_of(w, 0, 2, H.AIR) == ONE and w.count[2] == 1 and w.energy[2] == E_AIR_293 and _no_carry(w))
	var msg := "expected steam ONE alone at 1731 in the sky cell, air ONE alone at 1378 in rows 1 and 2, no carry; got %s, carries %s" % [
		_cells_text(w), _carries(w)]
	return H.result("advection_enters_sky_and_stops", ok, msg)


static func _test_crosses_into_sleeping_chunk() -> Dictionary:
	## A target's chunk is never checked; the marks wake it, and the walk
	## reads the marks live (the final review's ruling of 2026-11-01). 1x16
	## of ambient air with steam ONE alone at (0,9); two chunks of eight
	## rows, chunk 0 (rows 0 to 7) asleep and chunk 1 active, nothing
	## changed yet. The steam (half lift, INC_HALF per substep) swaps up at
	## substep 2 (row 8) and at substep 4 into row 7, a cell of the sleeping
	## chunk, which the exchange marks: from substep 5 the walk visits chunk
	## 0 (changed[0] is 1) and the parcel rises on at substeps 6, 8 and 10
	## to row 4, where an all-awake walk puts it, the carry after the last
	## exchange 2 * INC_HALF - POS = 0. After one tick: steam at row 4 only,
	## changed[0] == 1 and changed[1] == 1, no carry. After begin_tick both
	## chunks are active and a second tick moves it four cells to row 0 at
	## substeps 2, 4, 6 and 8, where it rests (no cell above). Break: skip
	## the marked chunk's rows for the rest of the tick (the parcel stalls
	## at row 7, the hole the final review found), or refuse targets whose
	## chunk sleeps (row 8).
	var p := H.make_props()
	var w := CellWorld.new(1, 16)
	_air_column(w, 9)
	_gas(w, 0, 9, H.STEAM, ONE)
	for y in range(10, 16):
		_gas(w, 0, y, H.AIR, ONE)
	var field := _ambient_field(w, p)
	var sleep := H.half_awake(w, 0, 1)
	var adv := _run(w, p, field, sleep)
	var rows_1 := _rows_with(w, H.STEAM)
	var first := (rows_1 == PackedInt32Array([4]) and sleep.changed[0] == 1 and sleep.changed[1] == 1
		and _no_carry(w))
	var changed := "[%d, %d]" % [sleep.changed[0], sleep.changed[1]]
	var carries_1 := _carries(w)
	sleep.begin_tick()
	adv.run(w, p, field, sleep)
	var rows_2 := _rows_with(w, H.STEAM)
	var ok := first and sleep.active[0] == 1 and rows_2 == PackedInt32Array([0]) and _no_carry(w)
	var msg := "expected steam at row 4 only with changed [1, 1] and no carry, then row 0 after a second tick with both chunks active and no carry; got rows %s, changed %s, carries %s, then rows %s with active[0] %d, carries %s" % [
		str(rows_1), changed, carries_1, str(rows_2), sleep.active[0], _carries(w)]
	return H.result("advection_crosses_into_sleeping_chunk", ok, msg)


static func _test_lists_marked_chunk() -> Dictionary:
	## The column list is taken from the chunks the walk visits: active, or
	## marked this tick by an earlier pass (the heat pass warming a cell, a
	## link's flux), as an all-awake run lists every column with a lifting
	## origin (the final review's ruling of 2026-11-01, the same predicate
	## as the substep walk's). 1x16 of ambient air with steam ONE alone at
	## (0,11): chunk 1 (rows 8 to 15) inactive but marked (changed[1] set as
	## a pass of this tick leaves it), chunk 0 active with nothing lifting
	## (air under air at equal tau). The column is listed (visited_columns
	## 1) and the steam rises five cells at the half lift, substeps 2, 4, 6,
	## 8 and 10, to row 6, crossing into chunk 0; both chunks end marked, no
	## carry. Break: list from the active chunks alone (visited 0, the steam
	## at row 11 until the next tick).
	var p := H.make_props()
	var w := CellWorld.new(1, 16)
	_air_column(w, 11)
	_gas(w, 0, 11, H.STEAM, ONE)
	for y in range(12, 16):
		_gas(w, 0, y, H.AIR, ONE)
	var field := _ambient_field(w, p)
	var sleep := H.half_awake(w, 1, 0)
	sleep.changed[1] = 1
	var adv := _run(w, p, field, sleep)
	var rows := _rows_with(w, H.STEAM)
	var ok := (adv.visited_columns == 1 and rows == PackedInt32Array([6]) and sleep.changed[0] == 1
		and sleep.changed[1] == 1 and _no_carry(w))
	var msg := "expected 1 column visited, steam at row 6 only, changed [1, 1], no carry; got %d, rows %s, changed [%d, %d], carries %s" % [
		adv.visited_columns, str(rows), sleep.changed[0], sleep.changed[1], _carries(w)]
	return H.result("advection_lists_marked_chunk", ok, msg)


static func _test_refused_by_full_cell() -> Dictionary:
	## Both slot checks run before anything moves, so a refusal has nothing
	## to roll back. (a) 1x2 at ambient: (0,0) air ONE plus five body
	## portions of iron ONE / 100 = 10_485 (owners OWNER_BODY_BASE + k;
	## coverage 52_425, a free cell with its six slots full); (0,1) steam
	## ONE. The lift is half and the carry reaches POS_ONE at substep 2, but
	## the parcel's substance has no slot above: the exchange is refused,
	## the carry becomes 0 and grows again, refused at every even substep.
	## (b) (0,0) air ONE; (0,1) steam ONE plus the five body portions: the
	## upper cell can take the steam, but its mix, air, has no slot below:
	## refused the same way, the air total still ONE. After one tick each:
	## amounts and counts unchanged, carry 0, and changed[0] 1, because the
	## carry is state (P5) and its change in the odd substeps marks the chunk
	## (the float pass kept the carry outside the world and marked nothing).
	## Break: skip the second check (case b removes the air from (0,0) and
	## fails to add it below: air total 0).
	var p := H.make_props()
	var w := CellWorld.new(1, 2)
	_gas(w, 0, 0, H.AIR, ONE)
	for k in range(5):
		w.add_portion(0, H.IRON, ONE / 100, BODY + k)
	_gas(w, 0, 1, H.STEAM, ONE)
	var sleep := H.awake(w)
	_run(w, p, _ambient_field(w, p), sleep)
	var a_ok := (H.gas_of(w, 0, 0, H.AIR) == ONE and w.count[0] == 6 and H.gas_of(w, 0, 1, H.STEAM) == ONE
		and w.count[1] == 1 and _no_carry(w) and sleep.changed[0] == 1)
	var a := "(0,0) air %d count %d, (0,1) steam %d count %d, carries %s, changed[0] %d" % [
		H.gas_of(w, 0, 0, H.AIR), w.count[0], H.gas_of(w, 0, 1, H.STEAM), w.count[1], _carries(w), sleep.changed[0]]
	var w2 := CellWorld.new(1, 2)
	_gas(w2, 0, 0, H.AIR, ONE)
	_gas(w2, 0, 1, H.STEAM, ONE)
	for k in range(5):
		w2.add_portion(1, H.IRON, ONE / 100, BODY + k)
	var sleep2 := H.awake(w2)
	_run(w2, p, _ambient_field(w2, p), sleep2)
	var air_total := H.total_amount(w2, H.AIR)
	var b_ok := (H.gas_of(w2, 0, 0, H.AIR) == ONE and w2.count[0] == 1 and H.gas_of(w2, 0, 1, H.STEAM) == ONE
		and w2.count[1] == 6 and air_total == ONE and _no_carry(w2) and sleep2.changed[0] == 1)
	var b := "(0,0) air %d count %d, (0,1) steam %d count %d, air total %d, carries %s, changed[0] %d" % [
		H.gas_of(w2, 0, 0, H.AIR), w2.count[0], H.gas_of(w2, 0, 1, H.STEAM), w2.count[1], air_total, _carries(w2),
		sleep2.changed[0]]
	var msg := ("expected both cases unchanged with no carry and changed[0] 1 (a: a full cell above, b: a full cell "
		+ "below, air total ONE); got a: %s; b: %s") % [a, b]
	return H.result("advection_refused_by_full_cell", a_ok and b_ok, msg)


static func _test_carry_erased_when_substance_gone() -> Dictionary:
	## The carry is cleared where no portion rises, and continued by whichever
	## portion feeds it. The Heavy / Light column run once: the light parcel is at (0,4)
	## with a carry of 16_384 (advection_carry_accumulates). Then the light
	## portion is removed from (0,4) directly (amount 0, compact, energy 0, as
	## pooling might) and the cell refreshed; a second tick lists no column
	## (heavy under an empty cell has index 0 for a lift of 0, heavy under
	## heavy none), finds (0,4) without a rising portion while listing and
	## clears its carry, marking the chunk: visited_columns 0, no carry,
	## nothing moved: heavy ONE alone in rows 0 to 3 and 5, (0,4) empty, no
	## light anywhere. And a carry of another substance is continued by the
	## new feeder (the Task 10 ruling: the carry is the cell's, whatever
	## portion fed it last): a fresh column with rise_carry_sub[(0,5)] set to
	## heavy (1) and rise_carry 16_384 planted before the first tick moves
	## the light at substep 6 (16_384 + 6 * 8_192 = POS_ONE), not 8, and four
	## more increments put 32_768 at row 4 for substance 2, the origin
	## cleared. Break: skip the clearing when listing (carry 16_384 survives
	## in an unlisted column), or start the carry from 0 when the feeder
	## differs (row 4 with 16_384 after the planted run).
	var p := _heavy_light()
	var w := _heavy_light_column(p)
	var field := _refreshed(w, p)
	var sleep := H.awake(w)
	var adv := _run(w, p, field, sleep)
	var landed := w.idx(0, 4)
	var stored := _carry_is(w, landed, 2, 16_384)
	var slot := w.find_portion(landed, 2, GAS)
	w.amount[landed * CellWorld.SLOTS + slot] = 0
	w.compact(landed)
	w.energy[landed] = 0
	field.refresh_cell(w, p, landed)
	sleep.begin_tick()
	adv.run(w, p, field, sleep)
	var heavy_ok := true
	for y in range(6):
		if y != 4:
			heavy_ok = heavy_ok and H.gas_of(w, 0, y, 1) == ONE and w.count[w.idx(0, y)] == 1
	var light_total := H.total_amount(w, 2)
	var erased := (stored and adv.visited_columns == 0 and _no_carry(w) and heavy_ok and w.count[landed] == 0
		and light_total == 0 and sleep.changed[0] == 1)
	var w2 := _heavy_light_column(p)
	w2.rise_carry_sub[w2.idx(0, 5)] = 1
	w2.rise_carry[w2.idx(0, 5)] = 16_384
	_run(w2, p, _refreshed(w2, p), H.all_active(w2))
	var continued := (_rows_with(w2, 2) == PackedInt32Array([4]) and _carry_is(w2, w2.idx(0, 4), 2, 32_768)
		and _carry_is(w2, w2.idx(0, 5), -1, 0))
	var msg := ("expected a light carry of 16_384 at (0,4) after the first tick, then 0 columns visited, no carry, "
		+ "nothing moved and the chunk marked once the light is gone; and the planted heavy carry continued by the "
		+ "light (row 4 with 32_768); got stored %s, visited %d, carries %s, heavy unchanged %s, (0,4) count %d, "
		+ "light total %d, changed[0] %d; planted: rows %s, carries %s") % [
			str(stored), adv.visited_columns, _carries(w), str(heavy_ok), w.count[landed], light_total,
			sleep.changed[0], str(_rows_with(w2, 2)), _carries(w2)]
	return H.result("advection_carry_erased_when_substance_gone", erased and continued, msg)


static func _test_greatest_lift_feeds() -> Dictionary:
	## The portion with the greatest lift feeds the cell's carry and moves,
	## ties to the lowest slot (the Task 10 ruling: the most buoyant gas
	## rises first, so steam does not wait behind warm air). 1x8 of ambient
	## air (1378 each) with (0,7) air 524_288 (slot 0) + steam 524_288 (slot
	## 1) at 323 degrees: coarse thermal mass 150 + 157 = 307, energy
	## floor(307 * 323 / 64) = 1549, e_ambient 1405, tau mul_div(1405, ONE,
	## 1549) = 951_097, fine thermal mass 154_582 + 161_024 = 315_606. Under
	## the ambient air's index 1258 the air weighs (1258 * 951_097) >> 20 =
	## 1141 and lifts at mul_div(117, ONE, 1258) = 97_522 (increment 6095),
	## the steam weighs (629 * 951_097) >> 20 = 570 and lifts at mul_div(688,
	## ONE, 1258) = 573_466 (increment 35_841): the steam feeds, the carry is
	## 35_841 after substep 1 and 71_682 at substep 2, when the whole steam
	## swaps up (up = min(524_288, ONE)) with mul_div(1549, 161_024, 315_606)
	## = 790 of energy and the ambient air comes down with mul_div(1378,
	## 154_582, 309_165) = 688, 6146 travelling with the parcel. The parcel
	## climbs again at substeps 4, 6, 8 and 10 (its cell a hair warm each
	## time: 755, 737, 728 and 723 go up, 688 comes down) and lands at (0,2)
	## with carry 13_018 for steam: (0,2) air 524_288 + steam 524_288 at
	## 1413, (0,3) 1383 and (0,4) 1387 at ONE of air, no carry. The warm air
	## left behind lifts above the band and holds carries for air: (0,5)
	## 1396 with 1257, (0,6) 1413 with 3960, (0,7) 1447 with 10_472 (the
	## origin's air: lift mul_div(1226 - 1198, ONE, 1226) = 23_947 under
	## (0,6) at substep 4, growing from there). The energy 7 * 1378 + 1549 =
	## 11_195 is conserved, one column visited, the chunk marked. A tie goes
	## to the lowest slot: Heavy (gas, density ONE, heat capacity 524_288)
	## ONE over LightA (950_000 ppm: density_q 996_147) 524_288 in slot 0 and
	## LightB (the same) 524_288 in slot 1 at ambient: both lift at
	## mul_div(ONE - 996_147, ONE, ONE) = 52_429, increment 3276, so after a
	## tick the carry is 32_760 for LightA (id 2), nothing moved, the chunk
	## marked; with the slots the other way round it is LightB's (id 3).
	## Break: feed by the first rising slot in slot order (the air at (0,7),
	## 6095 a substep, never reaches POS_ONE in the tick: the steam stays at
	## row 7 and the carry is 60_950 for air), or break ties upward.
	var p := H.make_props()
	var w := CellWorld.new(1, 8)
	_air_column(w, 7)
	_gas(w, 0, 7, H.AIR, ONE / 2)
	_gas(w, 0, 7, H.STEAM, ONE / 2)
	w.reset_energy_ambient(p)
	var origin := w.idx(0, 7)
	w.energy[origin] = w.energy_at(w.thermal_mass(origin, p), 323 << TEMP)
	var e0 := H.total_energy(w)
	var field := _refreshed(w, p)
	var lift_air := GasAdvection._lift(p, field, origin, H.AIR, origin - 1)
	var lift_steam := GasAdvection._lift(p, field, origin, H.STEAM, origin - 1)
	var sleep := H.awake(w)
	var adv := _run(w, p, field, sleep)
	var landed := w.idx(0, 2)
	var steam_ok := (e0 == 11_195 and w.energy[origin] == 1447 and field.tau[origin] != ONE
		and lift_air == 97_522 and lift_steam == 573_466 and _rows_with(w, H.STEAM) == PackedInt32Array([2])
		and H.gas_of(w, 0, 2, H.STEAM) == ONE / 2 and H.gas_of(w, 0, 2, H.AIR) == ONE / 2 and w.energy[landed] == 1413
		and _carry_is(w, landed, H.STEAM, 13_018) and w.energy[w.idx(0, 3)] == 1383 and w.energy[w.idx(0, 4)] == 1387
		and _carry_is(w, w.idx(0, 3), -1, 0) and _carry_is(w, w.idx(0, 4), -1, 0)
		and _carry_is(w, w.idx(0, 5), H.AIR, 1257) and _carry_is(w, w.idx(0, 6), H.AIR, 3960)
		and _carry_is(w, origin, H.AIR, 10_472) and w.energy[w.idx(0, 5)] == 1396 and w.energy[w.idx(0, 6)] == 1413
		and H.total_energy(w) == e0 and adv.visited_columns == 1 and sleep.changed[0] == 1)
	var steam := "energy %d (%d), lifts %d / %d, rows %s, %s, carries %s, visited %d, changed[0] %d" % [
		e0, w.energy[origin], lift_air, lift_steam, str(_rows_with(w, H.STEAM)), _cells_text(w), _carries(w),
		adv.visited_columns, sleep.changed[0]]
	var tie := CellProps.new()
	var heavy := tie.add_ppm("Heavy", SubstanceDef.Phase.GAS, 1_000_000, 500_000, 20_000, 0, Color.WHITE, 1_000_000)
	var light_a := tie.add_ppm("LightA", SubstanceDef.Phase.GAS, 950_000, 500_000, 20_000, 0, Color.WHITE, 1_000_000)
	var light_b := tie.add_ppm("LightB", SubstanceDef.Phase.GAS, 950_000, 500_000, 20_000, 0, Color.WHITE, 1_000_000)
	var outcomes := PackedStringArray()
	var tie_ok := tie.density_q[light_a] == 996_147 and tie.density_q[light_b] == 996_147
	for k in range(2):
		var w2 := CellWorld.new(1, 2)
		_gas(w2, 0, 0, heavy, ONE)
		_gas(w2, 0, 1, light_a if k == 0 else light_b, ONE / 2)
		_gas(w2, 0, 1, light_b if k == 0 else light_a, ONE / 2)
		var field2 := _ambient_field(w2, tie)
		var lift := GasAdvection._lift(tie, field2, 1, light_a, 0)
		var sleep2 := H.awake(w2)
		var before := w2.gas_quantity(0)
		_run(w2, tie, field2, sleep2)
		var feeder := light_a if k == 0 else light_b
		tie_ok = (tie_ok and lift == 52_429 and _carry_is(w2, 1, feeder, 32_760) and H.gas_of(w2, 0, 0, heavy) == ONE
			and w2.gas_quantity(0) == before and w2.count[1] == 2 and sleep2.changed[0] == 1)
		outcomes.append("lift %d, carries %s, heavy %d, count %d, changed[0] %d" % [
			lift, _carries(w2), H.gas_of(w2, 0, 0, heavy), w2.count[1], sleep2.changed[0]])
	var msg := ("expected energy 11_195, lifts 97_522 / 573_466, steam at row 2 with carry 13_018 for steam at 1413, "
		+ "rows 3 and 4 at 1383 / 1387 with no carry, air carries 1257 / 3960 / 10_472 at rows 5 to 7 (1396 / 1413 / "
		+ "1447), energy conserved, 1 column, marked; and the tie at lift 52_429 held by LightA (2) then LightB (3) at "
		+ "32_760 with nothing moved; got %s; tie: %s; %s") % [steam, outcomes[0], outcomes[1]]
	return H.result("advection_greatest_lift_feeds", steam_ok and tie_ok, msg)


static func _test_lift_floor() -> Dictionary:
	## A lift under LIFT_EPS_Q, the pressure band 5242, is 0 (the Task 10
	## ruling: a sleeping rule kept as integer quanta, design R5). Air ONE at
	## 1378 over air ONE one energy quantum warmer, 1379: tau mul_div(1378,
	## ONE, 1379) = 1_047_815, weight (1258 * 1_047_815) >> 20 = 1257 against
	## the index 1258, a raw lift of mul_div(1, ONE, 1258) = 833: under the
	## band, so the lift is 0, no column is listed, the carry stays 0 with
	## rise_carry_sub -1, nothing is marked and the state hash is unchanged.
	## Six quanta warmer, 1384 (1.3 degrees): tau 1_044_030, weight 1252, raw
	## lift mul_div(6, ONE, 1258) = 5001, still under the band and at rest.
	## Seven quanta warmer, 1385: tau 1_043_276, weight 1251, lift mul_div(7,
	## ONE, 1258) = 5834 at or above the band: the carry grows by (5834 *
	## POS_ONE) >> 20 = 364 a substep to 3640 for air after the tick, the
	## column visited, the chunk marked, nothing moved. Break: drop the floor
	## (1379 carries 520 and marks), or set it above 5834.
	var p := H.make_props()
	var outcomes := PackedStringArray()
	var ok := GasAdvection.LIFT_EPS_Q == GasField.PRESSURE_EPS_Q and GasAdvection.LIFT_EPS_Q == 5242
	var expected_carry := PackedInt64Array([0, 0, 3640])
	var expected_tau := PackedInt64Array([1_047_815, 1_044_030, 1_043_276])
	var expected_lift := PackedInt64Array([0, 0, 5834])
	var energies := PackedInt64Array([1379, 1384, 1385])
	for k in range(3):
		var w := CellWorld.new(1, 2)
		_air_column(w, 2)
		w.reset_energy_ambient(p)
		w.energy[1] = energies[k]
		var field := _refreshed(w, p)
		var lift := GasAdvection._lift(p, field, 1, H.AIR, 0)
		var sleep := H.awake(w)
		var before := w.state_hash()
		var adv := _run(w, p, field, sleep)
		var rests := expected_carry[k] == 0
		ok = (ok and field.tau[1] == expected_tau[k] and lift == expected_lift[k]
			and w.rise_carry[1] == expected_carry[k] and w.rise_carry_sub[1] == (-1 if rests else H.AIR)
			and sleep.changed[0] == (0 if rests else 1) and adv.visited_columns == (0 if rests else 1)
			and (w.state_hash() == before) == rests and w.gas_quantity(0) == ONE and w.gas_quantity(1) == ONE)
		outcomes.append("%d: tau %d, lift %d, carry %d/%d, changed[0] %d, visited %d, unchanged %s" % [
			energies[k], field.tau[1], lift, w.rise_carry_sub[1], w.rise_carry[1], sleep.changed[0],
			adv.visited_columns, str(w.state_hash() == before)])
	var msg := ("expected LIFT_EPS_Q 5242 (PRESSURE_EPS_Q), then at 1379 tau 1_047_815 and lift 0 (raw 833), at 1384 "
		+ "tau 1_044_030 and lift 0 (raw 5001), both at rest with no carry, unmarked, 0 columns and the hash "
		+ "unchanged; at 1385 tau 1_043_276, lift 5834, carry 3640 for air, marked, 1 column, nothing moved; got "
		+ "LIFT_EPS_Q %d; %s; %s; %s") % [GasAdvection.LIFT_EPS_Q, outcomes[0], outcomes[1], outcomes[2]]
	return H.result("advection_lift_floor", ok, msg)


static func _test_constants() -> Dictionary:
	## RISE_SUBSTEPS is 10, one cell per substep at full lift (100 cells per
	## second over TICK_HZ 10); a fresh pass walks the units forward and has
	## visited no column.
	var adv := GasAdvection.new()
	var ok := (GasAdvection.RISE_SUBSTEPS == 10 and GasAdvection.RISE_SUBSTEPS * FixedMath.TICK_HZ == 100
		and not adv.reverse_units and adv.visited_columns == 0)
	var msg := "expected RISE_SUBSTEPS 10 (100 cells per second), reverse_units false and visited_columns 0; got %d, %s, %d" % [
		GasAdvection.RISE_SUBSTEPS, str(adv.reverse_units), adv.visited_columns]
	return H.result("advection_constants", ok, msg)


static func _test_passed_segments_count() -> Dictionary:
	## Rule W2's count (design E3): the listed segments of listed columns
	## that the run's ten substeps passed by as not live. A 1x24 column of
	## air ONE at ambient (_air_column(w, 24): three chunk rows, so three
	## segments, rows 0 to 7, 8 to 15 and 16 to 23) with the energy of row 12
	## set to 1385, seven quanta above 1378: as advection_lift_floor derives,
	## tau 1_043_276, weight (1258 * 1_043_276) >> 20 = 1251 against row
	## 11's density index 1258, a lift mul_div(7, ONE, 1258) = 5834 toward
	## row 11, at or above the band 5242. No other row lifts: row 0 has no
	## cell above; rows 1 to 11 and 14 to 23 weigh 1258 against an index of
	## 1258 (w >= d_u); row 13 weighs 1258 against row 12's index 1251. The
	## field refreshed, every chunk awake (H.awake), one run. The listing
	## walks all three segments, finds row 12 feeding in segment 1 and no
	## feeding cell in segments 0 and 2: the column is listed, segment 1
	## live, segments 0 and 2 not. Each of the ten substeps passes by
	## segments 0 and 2 and walks segment 1, where row 12 feeds again: its
	## carry grows by (5834 * POS_ONE) >> 20 = 364 a substep to 10 * 364 =
	## 3640 < POS_ONE 65_536, so no carry reaches an exchange and no other
	## cell becomes live. passed_segments is 2 * 10 = 20 and the carry of
	## row 12 is 3640 for air. A fresh pass with pass_by_dead false on a copy
	## walks every segment and passes none by, 0; the cells it walks in
	## segments 0 and 2 have no feeding slot and a carry already 0, so
	## walking them writes nothing and the two worlds hash equal. Break:
	## _rise_column not calling _live(world, cell) for a feeding cell (segment 1
	## is walked at substep 1, where its flag from the listing is cleared and
	## the carry grows to 364, then passed by at substeps 2 to 10 with the
	## other two: carry 364, count 2 + 9 * 3 = 29).
	var p := H.make_props()
	var w := CellWorld.new(1, 24)
	_air_column(w, 24)
	w.reset_energy_ambient(p)
	w.energy[12] = 1385
	var w_off := CellWorld.new(w.width, w.height)
	w_off.copy_from(w)
	var adv := _run(w, p, _refreshed(w, p), H.awake(w))
	var adv_off := GasAdvection.new()
	adv_off.pass_by_dead = false
	adv_off.run(w_off, p, _refreshed(w_off, p), H.awake(w_off))
	var ok := (adv.passed_segments == 20 and w.rise_carry[12] == 3640 and w.rise_carry_sub[12] == H.AIR
		and adv_off.passed_segments == 0 and w.state_hash() == w_off.state_hash())
	var msg := ("expected 20 segments passed by with the rule on, the carry of row 12 3640 for air, 0 passed with "
		+ "the rule off and the worlds equal; got %d, %d for %d, %d, %s") % [adv.passed_segments, w.rise_carry[12],
			w.rise_carry_sub[12], adv_off.passed_segments, str(w.state_hash() == w_off.state_hash())]
	return H.result("advection_passed_segments_count", ok, msg)


static func _pass_by_scene(scene: int, p: CellProps) -> CellWorld:
	## The scenes of rule W2's tests, gas ONE in every cell and every cell's
	## energy at ambient for what it holds. 0: the suite's steam column two
	## columns wide, 2x40, air in rows 0 to 3 and steam in rows 4 to 39 of
	## both columns. 1: a 2x32 world of air with steam in place of the air of
	## (0,12) and of (1,14). 2: a 3x13 world of air with steam in place of
	## the air of rows 9 to 12 of column 1.
	var widths := PackedInt32Array([2, 2, 3])
	var heights := PackedInt32Array([40, 32, 13])
	var w := CellWorld.new(widths[scene], heights[scene])
	for cell in range(w.cell_count):
		var x := w.cell_x(cell)
		var y := w.cell_y(cell)
		var steam := false
		if scene == 0:
			steam = y >= 4
		elif scene == 1:
			steam = (x == 0 and y == 12) or (x == 1 and y == 14)
		else:
			steam = x == 1 and y >= 9
		w.add_portion(cell, H.STEAM if steam else H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	return w


static func _pass_by_run(scene: int, ticks: int, bits: int) -> Dictionary:
	## ticks ticks over a fresh copy of the scene with a fresh pass and
	## tracker, set by bits as in PASS_BY_SIX. Returns the hash after each
	## tick, the vacuity guard as _puffs forms it and passed_segments summed
	## over the ticks.
	var p := H.make_props()
	var w := _pass_by_scene(scene, p)
	var field := _refreshed(w, p)
	var sleep := ChunkSleep.new(w.width, w.height)
	var adv := GasAdvection.new()
	adv.pass_by_dead = (bits & 1) == 1
	adv.reverse_units = (bits & 4) == 4
	var hashes := PackedInt64Array()
	var guard := false
	var passed := 0
	var prev := w.state_hash()
	for _t in range(ticks):
		if (bits & 2) == 2:
			sleep.begin_tick()
		else:
			sleep.mark_all()
		adv.run(w, p, field, sleep)
		passed += adv.passed_segments
		var h := w.state_hash()
		hashes.append(h)
		guard = guard or H.slept_while_changing(sleep, prev, h)
		prev = h
	return {"hashes": hashes, "guard": guard, "passed": passed}


static func _pass_by_six(scene: int, ticks: int, name: String) -> Dictionary:
	## The six runs of PASS_BY_SIX over the scene: the hash after every tick
	## equal across the six, the sleeping runs meeting the vacuity guard and
	## the on runs' passed_segments summed above 0.
	var first := PackedInt64Array()
	var equal := PackedInt32Array()
	var guards := PackedInt32Array()
	var passed := 0
	for bits: int in PASS_BY_SIX:
		var r := _pass_by_run(scene, ticks, bits)
		var hashes: PackedInt64Array = r["hashes"]
		if first.is_empty():
			first = hashes
		equal.append(1 if hashes == first and hashes.size() == ticks else 0)
		if (bits & 2) == 2:
			guards.append(1 if r["guard"] else 0)
		if (bits & 1) == 1:
			passed += int(r["passed"])
	var ok := equal == PackedInt32Array([1, 1, 1, 1, 1, 1]) and guards == PackedInt32Array([1, 1, 1]) and passed > 0
	var msg := ("expected the hash after each of %d ticks equal across the six runs [1, 1, 1, 1, 1, 1], the sleeping "
		+ "runs' guards [1, 1, 1] and the on runs' passed segments above 0; got %s, %s, %d") % [ticks, str(equal),
			str(guards), passed]
	return H.result(name, ok, msg)


static func _test_pass_by_dead_sinking_front() -> Dictionary:
	## Rule W2 in the sinking direction (design E2): a segment passed by must
	## be walked again from the moment a cell of it can feed. The suite's
	## steam column made two columns wide (_pass_by_scene 0, 2x40, five chunk
	## rows): air ONE at ambient in rows 0 to 3 over steam ONE at ambient in
	## rows 4 to 39 of both columns. At the first listing only row 4 of each
	## column feeds (steam under air, the half lift 524_288; steam under steam
	## weighs (629 * ONE) >> 20 = 629 against the index 629, air under air
	## 1258 against 1258), so segment 0 of each column is live and segments 1
	## to 4 are not. Once the first exchange has happened the air front sinks
	## a row a substep (_steam_column), from segment 0 into segment 1 within
	## the first tick, so the cell below each exchanged origin must be made
	## live as the exchange happens. Six ticks in six runs (PASS_BY_SIX), each
	## on a fresh copy with a fresh pass and tracker: the rule on and off,
	## each sleeping (begin_tick a tick) and all awake (mark_all a tick), and
	## the rule on with reverse_units sleeping and all awake. The hash after
	## every tick is equal across the six; the three sleeping runs meet
	## H.slept_while_changing; the on runs' passed_segments summed is above 0
	## (the all-awake runs list segments 1 to 4 of both columns at the first
	## tick, none of them live). Break: the live flag of the cell below an
	## exchanged origin is not set (the all-awake run, whose segments are all
	## listed, stalls at the first chunk border).
	return _pass_by_six(0, 6, "advection_pass_by_dead_sinking_front")


static func _test_pass_by_dead_rising_across_border() -> Dictionary:
	## Rule W2 in the rising direction (design E2): a parcel that rises out
	## of its segment into one the substeps pass by makes that segment live.
	## A 2x32 world of air ONE at ambient with steam ONE at ambient in place
	## of the air of (0,12) and of (1,14) (_pass_by_scene 1); four chunk rows
	## high, because at 2x24 every chunk neighbours the middle one, so none
	## sleeps while the world changes and the sleeping runs could not meet
	## H.slept_while_changing (ledger ruling PS-R11). Steam under air lifts
	## at half, a carry of 32_768 a substep, so each parcel exchanges whole,
	## (min(ONE, ONE) * ONE) >> 20 = ONE, one row up at every even substep,
	## handing on a carry of POS_ONE - POS_ONE = 0: the parcel of column 0
	## rises from 12 to 7 in tick 1, entering row 7 of segment 0 at substep
	## 10; that of column 1 rises from 14 to 9 in tick 1 and crosses from row
	## 8 into row 7 at substep 4 of tick 2.
	## Segment 0 of a column holds ambient air alone at each listing before
	## its parcel crosses, so it is not live there. Four ticks, the same six
	## runs and the same equalities as advection_pass_by_dead_sinking_front.
	## Break: the live flag of the cell above is not set after an exchange
	## (the parcel stalls under row 8).
	return _pass_by_six(1, 4, "advection_pass_by_dead_rising_across_border")


static func _test_pass_by_dead_odd_size() -> Dictionary:
	## Rule W2 on a world whose height is not a multiple of the chunk size
	## (Review Focus 2): 3x13 (_pass_by_scene 2), one chunk column and two
	## chunk rows, the lower one short (rows 8 to 12, five cells), so the
	## lower segments are short. Air ONE at ambient with steam ONE at ambient
	## in place of the air of rows 9 to 12 of column 1: at the first listing
	## row 9 of column 1 feeds (steam under air) and no other cell does
	## (steam under steam, air under air), so column 1 alone is listed, its
	## segment 1 live and its segment 0 not. The parcel of row 9 rises into
	## row 8 at substep 2 and from row 8 into row 7, across the border, at
	## substep 4 of tick 1. Four ticks, all awake (mark_all a tick), each run
	## on a fresh copy with a fresh pass: the rule on and off, each with the
	## units forward and reversed; the hash after every tick is equal across
	## the four. Break: the live flag of the cell above is not set after an
	## exchange (the parcel that enters row 7 at substep 4 of tick 1 stalls
	## there for the rest of the tick).
	var first := PackedInt64Array()
	var equal := PackedInt32Array()
	for bits: int in [1, 5, 0, 4]:
		var r := _pass_by_run(2, 4, bits)
		var hashes: PackedInt64Array = r["hashes"]
		if first.is_empty():
			first = hashes
		equal.append(1 if hashes == first and hashes.size() == 4 else 0)
	var ok := equal == PackedInt32Array([1, 1, 1, 1])
	var msg := "expected the hash after each of 4 ticks equal across on and off, forward and reversed [1, 1, 1, 1]; got %s" % [
		str(equal)]
	return H.result("advection_pass_by_dead_odd_size", ok, msg)


static func _test_second_world_resizes() -> Dictionary:
	## A pass handed a second world of another size (Review Focus 3): its two
	## segment arrays are sized width * chunks_y where each listing begins,
	## whenever that differs from their size. One GasAdvection runs the first
	## tick of the 3x13 scene of advection_pass_by_dead_odd_size (3 * 2 = 6
	## segments), then the first tick of the 2x40 scene of
	## advection_pass_by_dead_sinking_front (2 * 5 = 10), then the first tick
	## of a new copy of the 3x13 scene (6 again), each with its own refreshed
	## field and every chunk awake (H.awake); after each, the world's hash
	## equals that of a fresh pass's first tick on a copy of the same scene.
	## Break: the two arrays sized at the object's first world alone (the
	## second run indexes past their end).
	var p := H.make_props()
	var adv := GasAdvection.new()
	var agree := PackedInt32Array()
	for scene: int in [2, 0, 2]:
		var w := _pass_by_scene(scene, p)
		var w_fresh := _pass_by_scene(scene, p)
		adv.run(w, p, _refreshed(w, p), H.awake(w))
		_run(w_fresh, p, _refreshed(w_fresh, p), H.awake(w_fresh))
		agree.append(1 if w.state_hash() == w_fresh.state_hash() else 0)
	var ok := agree == PackedInt32Array([1, 1, 1])
	var msg := "expected the worlds of the reused pass and of fresh passes equal after 3x13, 2x40 and 3x13 [1, 1, 1]; got %s" % [
		str(agree)]
	return H.result("advection_second_world_resizes", ok, msg)


static func _walks_props() -> CellProps:
	## make_props plus Seal, id 9 (powder with sand's density and heat
	## capacity and permeability 0 ppm, permeability_q 0, as
	## advection_sealed_pair_rests adds it), Vapour, id 10 (gas with
	## steam's density 600 ppm and heat capacity 500_000 ppm: density_q
	## floor(600 * 2^20 / 10^6) = 629, steam's, and steam's thermal mass)
	## and Mist, id 11 (gas with density 900 ppm and air's heat capacity
	## 240_000 ppm: density_q floor(900 * 2^20 / 10^6) = 943, heat_capacity_q
	## 251_658; ONE of it has mass 943, thermal mass (943 * 251_658) >> 20 =
	## 226 and e_ambient floor(226 * 293 / 64) = 1034), which only the
	## fourth world of advection_walks_are_the_reference_walks holds.
	var p := H.make_props()
	p.add_ppm("Seal", SubstanceDef.Phase.POWDER, 2_500_000, 200_000, 300_000, 10_000_000, Color.WHITE, 0)
	p.add_ppm("Vapour", SubstanceDef.Phase.GAS, 600, 500_000, 20_000, 0, Color.WHITE, 1_000_000)
	p.add_ppm("Mist", SubstanceDef.Phase.GAS, 900, 240_000, 20_000, 0, Color.WHITE, 1_000_000)
	return p


static func _walks_world(p: CellProps) -> CellWorld:
	## The scene of advection_walks_are_the_reference_walks, 20 by 13 (3 by
	## 2 chunks of 8: chunk columns x 0-7, 8-15 and 16-19, four wide; chunk
	## rows y 0-7 and 8-12, five high; chunk c = cy * 3 + cx), laid by hand
	## (props _walks_props; every cell at ambient for what it holds, then the
	## energies and carries below set):
	## walls (iron) at (3, 1), (12, 1), (16, 2) and (9, 10); sky cells (1, 0)
	## and (2, 0); the closed cell (4, 1), sand 917_504 + water LIQ_MIN_Q
	## (room 0 with liquid);
	## the piles (5, 2) [sand ONE, air R_MIN_Q], (6, 3) [sand ONE, steam
	## R_MIN_Q], (7, 3) [seal ONE, steam R_MIN_Q] and (8, 3) [seal ONE, air
	## R_MIN_Q];
	## steam ONE at (0, 5), (1, 1), (3, 2), (4, 2), (5, 3), (8, 4), (10, 4),
	## (12, 3), (15, 5), (15, 12), (18, 12), (19, 8) and in rows 6 to 9 of
	## column 9;
	## (11, 4) [steam of amount 0 (gas-owned, left uncompacted), air ONE];
	## (13, 5) [steam ONE / 2, vapour ONE / 2]; (14, 4) [air ONE, steam ONE / 4
	## owned by the liquid, a bubble]; (17, 4) [air ONE / 2, steam ONE / 2];
	## (10, 3) empty;
	## air ONE in every other open or sky cell;
	## energies: (2, 7) 1385, (3, 5) 1379, (16, 3) 1444, (16, 4) 1451 (air
	## ONE, ambient 1378) and (12, 3) E_STEAM_353 1731 (steam ONE, ambient
	## 1437);
	## carries (rise_carry, rise_carry_sub): (2, 10) 1234 for air, (3, 10) 0
	## for air, (4, 10) 500 for no substance, (9, 11) 700 for no substance,
	## (9, 12) 0 for air, (15, 10) 777 for air.
	var w := CellWorld.new(20, 13)
	for v: Vector2i in [Vector2i(3, 1), Vector2i(12, 1), Vector2i(16, 2), Vector2i(9, 10)]:
		var c := w.idx(v.x, v.y)
		w.mask[c] = CellWorld.MASK_WALL
		w.wall_substance[c] = H.IRON
	for x: int in [1, 2]:
		w.mask[w.idx(x, 0)] = CellWorld.MASK_SKY
	w.add_portion(w.idx(4, 1), H.SAND, 7 * ONE / 8, POWDER)
	w.add_portion(w.idx(4, 1), H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	for v: Vector2i in [Vector2i(5, 2), Vector2i(6, 3), Vector2i(7, 3), Vector2i(8, 3)]:
		w.add_portion(w.idx(v.x, v.y), H.SAND if v.x < 7 else SEAL, ONE, POWDER)
		_gas(w, v.x, v.y, H.STEAM if v.x == 6 or v.x == 7 else H.AIR, CellWorld.R_MIN_Q)
	for v: Vector2i in [Vector2i(0, 5), Vector2i(1, 1), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 3),
			Vector2i(8, 4), Vector2i(10, 4), Vector2i(12, 3), Vector2i(15, 5), Vector2i(15, 12), Vector2i(18, 12),
			Vector2i(19, 8), Vector2i(9, 6), Vector2i(9, 7), Vector2i(9, 8), Vector2i(9, 9)]:
		_gas(w, v.x, v.y, H.STEAM, ONE)
	_gas(w, 11, 4, H.STEAM, ONE)
	_gas(w, 11, 4, H.AIR, ONE)
	w.amount[w.idx(11, 4) * CellWorld.SLOTS] = 0
	_gas(w, 13, 5, H.STEAM, ONE / 2)
	_gas(w, 13, 5, VAPOUR, ONE / 2)
	_gas(w, 14, 4, H.AIR, ONE)
	w.add_portion(w.idx(14, 4), H.STEAM, ONE / 4, LIQUID)
	_gas(w, 17, 4, H.AIR, ONE / 2)
	_gas(w, 17, 4, H.STEAM, ONE / 2)
	var empty := w.idx(10, 3)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL and w.count[cell] == 0 and cell != empty:
			w.add_portion(cell, H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	w.energy[w.idx(2, 7)] = 1385
	w.energy[w.idx(3, 5)] = 1379
	w.energy[w.idx(16, 3)] = 1444
	w.energy[w.idx(16, 4)] = 1451
	w.energy[w.idx(12, 3)] = E_STEAM_353
	var carries := [[Vector2i(2, 10), 1234, H.AIR], [Vector2i(3, 10), 0, H.AIR], [Vector2i(4, 10), 500, -1],
		[Vector2i(9, 11), 700, -1], [Vector2i(9, 12), 0, H.AIR], [Vector2i(15, 10), 777, H.AIR]]
	for entry: Array in carries:
		var at: Vector2i = entry[0]
		var c := w.idx(at.x, at.y)
		w.rise_carry[c] = int(entry[1])
		w.rise_carry_sub[c] = int(entry[2])
	return w


static func _walk_sky(w: CellWorld) -> PackedInt32Array:
	## The sky cells of _walks_world, as the gas pass takes them.
	return PackedInt32Array([w.idx(1, 0), w.idx(2, 0)])


static func _third_world(p: CellProps) -> CellWorld:
	## The third world of advection_walks_are_the_reference_walks, 16 by 24
	## (chunk columns x 0-7 and 8-15, chunk rows y 0-7, 8-15 and 16-23;
	## chunk c = cy * 2 + cx): an iron wall in column 8, every row, and air
	## ONE at ambient in every other cell (H.fill_air), the air of (5, 8) at
	## energy 1541 and of (1, 15) at 1490, and at (12, 16) a carry of 99
	## for air.
	var w := CellWorld.new(16, 24)
	for y in range(w.height):
		var c := w.idx(8, y)
		w.mask[c] = CellWorld.MASK_WALL
		w.wall_substance[c] = H.IRON
	H.fill_air(w, p)
	w.energy[w.idx(5, 8)] = 1541
	w.energy[w.idx(1, 15)] = 1490
	w.rise_carry[w.idx(12, 16)] = 99
	w.rise_carry_sub[w.idx(12, 16)] = H.AIR
	return w


static func _fourth_world(p: CellProps) -> CellWorld:
	## The fourth world of advection_walks_are_the_reference_walks, 16 by
	## 16 (chunk columns x 0-7 and 8-15, chunk rows y 0-7 and 8-15; chunk c
	## = cy * 2 + cx), laid by hand (props _walks_props; every cell at
	## ambient for what it holds, then the energies and carries below set):
	## iron walls at (1, 1) and (6, 3); the closed cell (2, 1), sand 7/8 ONE
	## and water LIQ_MIN_Q (room 0 with liquid); the seal piles (3, 1)
	## [seal ONE, air R_MIN_Q] and (4, 2) [seal ONE, steam R_MIN_Q]; (5, 1)
	## empty;
	## steam ONE at (0, 0), (1, 2), (2, 2), (3, 2), (5, 2), (0, 8) and in
	## row 15 of the columns 1 to 6, 9 and 11;
	## (6, 1) mist ONE and (6, 2) air ONE;
	## (9, 9) [mist of amount 0 (gas-owned, left uncompacted), air ONE];
	## (11, 9) [air ONE, steam ONE / 4 owned by the liquid, a bubble];
	## (13, 9) [steam ONE / 2, mist ONE / 2]; (14, 9) [mist ONE / 3, air
	## ONE / 3, steam ONE / 3];
	## air ONE in every other open cell;
	## energies: (6, 1) 348 (mist ONE, ambient 1034) and (6, 2) 622 (air
	## ONE, ambient 1378);
	## carries (rise_carry, rise_carry_sub) of 1000: at (0, 0), (1, 2),
	## (2, 2), (3, 2), (4, 2) and (5, 2) for steam, at (6, 2) for air.
	var w := CellWorld.new(16, 16)
	for v: Vector2i in [Vector2i(1, 1), Vector2i(6, 3)]:
		var c := w.idx(v.x, v.y)
		w.mask[c] = CellWorld.MASK_WALL
		w.wall_substance[c] = H.IRON
	w.add_portion(w.idx(2, 1), H.SAND, 7 * ONE / 8, POWDER)
	w.add_portion(w.idx(2, 1), H.WATER, CellWorld.LIQ_MIN_Q, LIQUID)
	w.add_portion(w.idx(3, 1), SEAL, ONE, POWDER)
	_gas(w, 3, 1, H.AIR, CellWorld.R_MIN_Q)
	w.add_portion(w.idx(4, 2), SEAL, ONE, POWDER)
	_gas(w, 4, 2, H.STEAM, CellWorld.R_MIN_Q)
	for v: Vector2i in [Vector2i(0, 0), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(5, 2),
			Vector2i(0, 8), Vector2i(1, 15), Vector2i(2, 15), Vector2i(3, 15), Vector2i(4, 15), Vector2i(5, 15),
			Vector2i(6, 15), Vector2i(9, 15), Vector2i(11, 15)]:
		_gas(w, v.x, v.y, H.STEAM, ONE)
	_gas(w, 6, 1, MIST, ONE)
	_gas(w, 6, 2, H.AIR, ONE)
	_gas(w, 9, 9, MIST, ONE)
	_gas(w, 9, 9, H.AIR, ONE)
	w.amount[w.idx(9, 9) * CellWorld.SLOTS] = 0
	_gas(w, 11, 9, H.AIR, ONE)
	w.add_portion(w.idx(11, 9), H.STEAM, ONE / 4, LIQUID)
	_gas(w, 13, 9, H.STEAM, ONE / 2)
	_gas(w, 13, 9, MIST, ONE / 2)
	_gas(w, 14, 9, MIST, ONE / 3)
	_gas(w, 14, 9, H.AIR, ONE / 3)
	_gas(w, 14, 9, H.STEAM, ONE / 3)
	var empty := w.idx(5, 1)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL and w.count[cell] == 0 and cell != empty:
			w.add_portion(cell, H.AIR, ONE, GAS)
	w.reset_energy_ambient(p)
	w.energy[w.idx(6, 1)] = 348
	w.energy[w.idx(6, 2)] = 622
	for v: Vector2i in [Vector2i(0, 0), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2),
			Vector2i(5, 2), Vector2i(6, 2)]:
		var c := w.idx(v.x, v.y)
		w.rise_carry[c] = 1000
		w.rise_carry_sub[c] = H.AIR if v.x == 6 else H.STEAM
	return w


static func _open_lift(p: CellProps, field: GasField, cell: int, sub: int, u: int) -> int:
	## The clamped lift of a parcel of sub in cell toward u by _lift's chain
	## without its tests of the cell above's kind and of the pair
	## permeability, and without the band: 0 when u holds no gas or the
	## parcel weighs as much or more, else clamp(mul_div(d_u - w, FRAC_ONE,
	## d_u), 0, FRAC_ONE) with w = (density_q[sub] * tau[cell]) >> FRAC_SHIFT.
	var d_u := field.density[u]
	if d_u <= 0:
		return 0
	var wt := (p.density_q[sub] * field.tau[cell]) >> FixedMath.FRAC_SHIFT
	if wt >= d_u:
		return 0
	return clampi(FixedMath.mul_div(d_u - wt, ONE, d_u), 0, ONE)


static func _would_lift(w: CellWorld, p: CellProps, field: GasField, cell: int, u: int) -> bool:
	## Whether a gas portion of the cell of amount above 0 has an _open_lift
	## toward u at or above the band.
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if w.owner[i] == GAS and w.amount[i] > 0 and _open_lift(p, field, cell, w.substance[i], u) >= GasAdvection.LIFT_EPS_Q:
			return true
	return false


static func _see(seen: PackedInt32Array, where: PackedStringArray, n: int, at: String) -> void:
	## Sets witness n, keeping where it was first seen.
	if seen[n] == 0:
		seen[n] = 1
		where[n] = at


static func _slots_seen(w: CellWorld, p: CellProps, field: GasField, cell: int, u: int, feeds: bool, at: String,
		seen: PackedInt32Array, where: PackedStringArray) -> void:
	## The witnesses of a listed origin's slots, walked toward u (the tests
	## of the cell above passed): 9 a gas slot of amount 0, 10 a slot not
	## owned by the gas, each whose _open_lift is at or above the band, and
	## 11 a gas slot of amount above 0 whose _open_lift is above 0 and under
	## the band, each in a cell with no feeding slot; 12 a gas slot whose
	## _open_lift is the band itself; 13 a gas slot of amount above 0 whose
	## weight is at or above d_u before the first feeding slot.
	var band := GasAdvection.LIFT_EPS_Q
	var d_u := field.density[u]
	var first_feed := -1
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if first_feed < 0 and w.owner[i] == GAS and w.amount[i] > 0 and _open_lift(p, field, cell, w.substance[i], u) >= band:
			first_feed = s
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		var gas := w.owner[i] == GAS
		var lift := _open_lift(p, field, cell, w.substance[i], u)
		var wt := (p.density_q[w.substance[i]] * field.tau[cell]) >> FixedMath.FRAC_SHIFT
		if not feeds and gas and w.amount[i] == 0 and lift >= band:
			_see(seen, where, 9, at)
		if not feeds and not gas and lift >= band:
			_see(seen, where, 10, at)
		if not feeds and gas and w.amount[i] > 0 and lift > 0 and lift < band:
			_see(seen, where, 11, at)
		if gas and w.amount[i] > 0 and lift == band:
			_see(seen, where, 12, at)
		if gas and w.amount[i] > 0 and s < first_feed and wt >= d_u:
			_see(seen, where, 13, at)


static func _listing_seen(w: CellWorld, p: CellProps, field: GasField, s: ChunkSleep, chunk: int, cell: int, u: int,
		at: String, seen: PackedInt32Array, where: PackedStringArray) -> void:
	## The witnesses of advection_walks_are_the_reference_walks that an
	## origin of the listing shows on the state its listing meets (indices
	## as the test gives them): from the cell above, 0 none (row 0), 1 a
	## wall, 2 a closed cell, 3 a sky cell and the origin feeding, 4 a pile
	## of pair permeability above 0 and the origin feeding, 5 and 6 a pair
	## permeability of 0 by the origin's perm or by the upper cell's while
	## the origin would lift without it (_would_lift), 7 a density of 0;
	## 8 a pile origin feeding; the slots' (_slots_seen); with no feeding
	## slot, 14 a carry above 0 of a substance in a chunk not yet marked, 15
	## a carry of 0 of a substance, 16 a carry above 0 of no substance; 17
	## a chunk walked that is not active and marked, the origin feeding;
	## 28 a carry to clear (not 0 for no substance) at the top row of a
	## chunk row below the first, in a chunk not yet marked.
	var feeds := ReferenceGasAdvection._was_feeding_slot(w, p, field, cell, u) >= 0
	if u < 0:
		_see(seen, where, 0, at)
	else:
		var ku := field.kind[u]
		if ku == GasField.KIND_WALL:
			_see(seen, where, 1, at)
		elif ku == GasField.KIND_CLOSED:
			_see(seen, where, 2, at)
		elif mini(field.perm[cell], field.perm[u]) == 0:
			if _would_lift(w, p, field, cell, u):
				_see(seen, where, 5 if field.perm[cell] == 0 else 6, at)
		elif field.density[u] <= 0:
			_see(seen, where, 7, at)
		else:
			if ku == GasField.KIND_SKY and feeds:
				_see(seen, where, 3, at)
			if ku == GasField.KIND_PILE and feeds:
				_see(seen, where, 4, at)
			_slots_seen(w, p, field, cell, u, feeds, at, seen, where)
	if field.kind[cell] == GasField.KIND_PILE and feeds:
		_see(seen, where, 8, at)
	var carry := w.rise_carry[cell]
	var sub := w.rise_carry_sub[cell]
	if not feeds and carry != 0 and sub != -1 and s.changed[chunk] == 0:
		_see(seen, where, 14, at)
	if not feeds and carry == 0 and sub != -1:
		_see(seen, where, 15, at)
	if not feeds and carry != 0 and sub == -1:
		_see(seen, where, 16, at)
	if feeds and s.active[chunk] == 0 and s.changed[chunk] == 1:
		_see(seen, where, 17, at)
	var y := cell / w.width
	if not feeds and (carry != 0 or sub != -1) and s.changed[chunk] == 0 and y > 0 and y % CellWorld.CHUNK == 0:
		_see(seen, where, 28, at)


static func _rise_seen(w: CellWorld, p: CellProps, field: GasField, s: ChunkSleep, chunk: int,
		head_changed: PackedInt32Array, cell: int, u: int, at: String, seen: PackedInt32Array,
		where: PackedStringArray) -> void:
	## The witnesses an origin of a substep shows on the state its step
	## meets: 18 two gas slots of amount above 0 whose lift (_lift) is the
	## feeding slot's (a tie); with no feeding slot, 19 a carry above 0 of
	## a substance, 20 a carry of 0 of a substance, 21 a carry above 0 of no
	## substance; the origin feeding in a chunk not active, 22 marked at the
	## head of the column's call, 23 not marked there (marked within the
	## call).
	var slot := ReferenceGasAdvection._was_feeding_slot(w, p, field, cell, u)
	if slot >= 0:
		var best := GasAdvection._lift(p, field, cell, w.substance[cell * CellWorld.SLOTS + slot], u)
		var ties := 0
		for t in range(w.count[cell]):
			var i := cell * CellWorld.SLOTS + t
			if w.owner[i] == GAS and w.amount[i] > 0 and GasAdvection._lift(p, field, cell, w.substance[i], u) == best:
				ties += 1
		if ties >= 2:
			_see(seen, where, 18, at)
		if s.active[chunk] == 0 and head_changed[chunk] == 1:
			_see(seen, where, 22, at)
		if s.active[chunk] == 0 and head_changed[chunk] == 0:
			_see(seen, where, 23, at)
		return
	var carry := w.rise_carry[cell]
	var sub := w.rise_carry_sub[cell]
	if carry != 0 and sub != -1:
		_see(seen, where, 19, at)
	if carry == 0 and sub != -1:
		_see(seen, where, 20, at)
	if carry != 0 and sub == -1:
		_see(seen, where, 21, at)


static func _rise_copy_seen(w: CellWorld, p: CellProps, field: GasField, cell: int, u: int, at: String,
		seen: PackedInt32Array, where: PackedStringArray) -> void:
	## The witnesses of form F11 (the rise's feeding test in its own loop)
	## that an origin of a substep behind the first shows on the state its
	## step meets, where the listing's verdict no longer decides (indices as
	## the test gives them); the feeding slot and its lift by the reference
	## (_was_feeding_slot, _lift), a slot's lift ruled out still read by
	## _open_lift. Where the copy's slot would feed with a lift the law's
	## _lift gives as 0 (the step then adds 0 to the carry), the witness
	## asks a carry above 0, which the law clears and such a slot would
	## keep. From the cell above: 29 none (row 0), the origin holding a
	## carry and a gas slot of amount above 0 whose _open_lift toward the
	## world's last cell (the cell an index of -1 names) is at or above the
	## band, that cell neither a wall nor closed and its pair permeability
	## with the origin above 0; 30 a wall; 31 a closed cell; 32 a pair
	## permeability of 0 by the upper cell's alone, 33 by the origin's
	## alone, each with a carry while the origin would lift without it
	## (_would_lift); 34 no gas (density 0). The tests of the cell above
	## passed: 35 a gas slot of amount 0, 36 a slot not owned by the gas,
	## each whose _open_lift is at or above the band, and 41 a gas slot of
	## amount above 0 whose _open_lift is the band less one quantum with a
	## carry, each in a cell with no feeding slot; 37 a gas slot of amount
	## above 0 behind the feeding slot whose lift is at or above the band
	## and under the feeding slot's; 38 at least three gas slots of amount
	## above 0, one before the feeding slot whose lift is at or above the
	## band and under the feeding slot's; 39 two gas slots of amount above 0
	## whose lift is the feeding slot's (a tie); 40 a feeding slot whose
	## lift is the band itself; 42 a sky cell above and 43 a pile above, the
	## origin feeding.
	var band := GasAdvection.LIFT_EPS_Q
	var carry := w.rise_carry[cell]
	var base := cell * CellWorld.SLOTS
	if u < 0:
		var last := w.cell_count - 1
		var kl := field.kind[last]
		if (carry != 0 and kl != GasField.KIND_WALL and kl != GasField.KIND_CLOSED
				and mini(field.perm[cell], field.perm[last]) > 0 and _would_lift(w, p, field, cell, last)):
			_see(seen, where, 29, at)
		return
	var ku := field.kind[u]
	if ku == GasField.KIND_WALL:
		_see(seen, where, 30, at)
		return
	if ku == GasField.KIND_CLOSED:
		_see(seen, where, 31, at)
		return
	if mini(field.perm[cell], field.perm[u]) == 0:
		if carry != 0 and _would_lift(w, p, field, cell, u):
			if field.perm[cell] > 0:
				_see(seen, where, 32, at)
			elif field.perm[u] > 0:
				_see(seen, where, 33, at)
		return
	if field.density[u] <= 0:
		_see(seen, where, 34, at)
		return
	var slot := ReferenceGasAdvection._was_feeding_slot(w, p, field, cell, u)
	if slot < 0:
		for t in range(w.count[cell]):
			var i := base + t
			var lift := _open_lift(p, field, cell, w.substance[i], u)
			if w.owner[i] == GAS and w.amount[i] == 0 and lift >= band:
				_see(seen, where, 35, at)
			if w.owner[i] != GAS and lift >= band:
				_see(seen, where, 36, at)
			if w.owner[i] == GAS and w.amount[i] > 0 and lift == band - 1 and carry != 0:
				_see(seen, where, 41, at)
		return
	if ku == GasField.KIND_SKY:
		_see(seen, where, 42, at)
	if ku == GasField.KIND_PILE:
		_see(seen, where, 43, at)
	var best := GasAdvection._lift(p, field, cell, w.substance[base + slot], u)
	if best == band:
		_see(seen, where, 40, at)
	var gases := 0
	var ties := 0
	for t in range(w.count[cell]):
		var i := base + t
		if w.owner[i] != GAS or w.amount[i] <= 0:
			continue
		gases += 1
		var lift := GasAdvection._lift(p, field, cell, w.substance[i], u)
		if lift == best:
			ties += 1
		if t > slot and lift >= band and lift < best:
			_see(seen, where, 37, at)
	if ties >= 2:
		_see(seen, where, 39, at)
	if gases >= 3:
		for t in range(slot):
			var i := base + t
			if (w.owner[i] == GAS and w.amount[i] > 0
					and GasAdvection._lift(p, field, cell, w.substance[i], u) >= band):
				_see(seen, where, 38, at)


static func _observed_list(a: ReferenceGasAdvection, w: CellWorld, p: CellProps, field: GasField, s: ChunkSleep,
		tick: String, seen: PackedInt32Array, where: PackedStringArray, ever: PackedInt32Array) -> void:
	## ReferenceGasAdvection._list_columns' statements, each origin's
	## witnesses (_listing_seen) read before its listing. Before the flags
	## are cleared, the segments flagged listed by the last listing are
	## added into ever (one flag a segment of the world, sized by the
	## caller), and the live flags the last run left are kept: witness 26,
	## a segment the last run left live which this listing walks and finds
	## no feeding origin in, in a column it lists.
	a._columns_n = 0
	var segs := w.width * s.chunks_y
	var old_live := PackedInt32Array()
	if a._seg_listed.size() == segs:
		old_live = a._seg_live.duplicate()
		for seg in range(segs):
			if a._seg_listed[seg] == 1:
				ever[seg] = 1
	if a._seg_listed.size() != segs:
		a._seg_listed.resize(segs)
		a._seg_live.resize(segs)
	a._seg_listed.fill(0)
	a._seg_live.fill(0)
	for x in range(w.width):
		var listed := false
		var cx := x / CellWorld.CHUNK
		for cy in range(s.chunks_y):
			var chunk := cy * s.chunks_x + cx
			if not ReferenceGasAdvection._walks(s, chunk):
				continue
			var seg := cy * w.width + x
			a._seg_listed[seg] = 1
			var y1 := mini((cy + 1) * CellWorld.CHUNK, w.height)
			for y in range(cy * CellWorld.CHUNK, y1):
				var cell := y * w.width + x
				if not ReferenceGasAdvection._is_origin(field, cell):
					continue
				var u := cell - w.width if y > 0 else -1
				_listing_seen(w, p, field, s, chunk, cell, u, "%s listing (%d, %d)" % [tick, x, y], seen, where)
				if ReferenceGasAdvection._was_feeding_slot(w, p, field, cell, u) >= 0:
					listed = true
					a._seg_live[seg] = 1
				else:
					GasAdvection._set_carry(w, s, cell, -1, 0)
		if listed:
			a._columns[a._columns_n] = x
			a._columns_n += 1
	if old_live.size() == segs:
		for u in range(a._columns_n):
			var x := a._columns[u]
			for cy in range(s.chunks_y):
				var seg := cy * w.width + x
				if old_live[seg] == 1 and a._seg_listed[seg] == 1 and a._seg_live[seg] == 0:
					_see(seen, where, 26, "%s listing column %d chunk row %d" % [tick, x, cy])


static func _observed_rise(a: ReferenceGasAdvection, w: CellWorld, p: CellProps, field: GasField, s: ChunkSleep,
		x: int, k: int, when: String, seen: PackedInt32Array, where: PackedStringArray,
		ever: PackedInt32Array) -> void:
	## ReferenceGasAdvection._rise_column's statements for column x in
	## substep k, each origin's witnesses (_rise_seen, and from the second
	## substep on _rise_copy_seen) read before its step (a._process_cell),
	## the chunks' marks at the head of the call kept for them; witness 24
	## seen where a segment is passed by, and 27 where a segment walked was
	## flagged listed by an earlier listing (ever) and is flagged neither
	## listed nor live by this run.
	var head_changed := s.changed.duplicate()
	var cx := x / CellWorld.CHUNK
	for cy in range(s.chunks_y):
		var chunk := cy * s.chunks_x + cx
		if not ReferenceGasAdvection._walks(s, chunk):
			continue
		var seg := cy * w.width + x
		if a.pass_by_dead and a._seg_listed[seg] == 1 and a._seg_live[seg] == 0:
			a.passed_segments += 1
			_see(seen, where, 24, "%s column %d chunk row %d" % [when, x, cy])
			continue
		if a._seg_listed[seg] == 0 and a._seg_live[seg] == 0 and ever[seg] == 1:
			_see(seen, where, 27, "%s column %d chunk row %d" % [when, x, cy])
		a._seg_live[seg] = 0
		var y1 := mini((cy + 1) * CellWorld.CHUNK, w.height)
		for y in range(cy * CellWorld.CHUNK, y1):
			var cell := y * w.width + x
			if ReferenceGasAdvection._is_origin(field, cell):
				var u := cell - w.width if y > 0 else -1
				var at := "%s (%d, %d)" % [when, x, y]
				_rise_seen(w, p, field, s, chunk, head_changed, cell, u, at, seen, where)
				if k >= 1:
					_rise_copy_seen(w, p, field, cell, u, at, seen, where)
				a._process_cell(w, p, field, s, cell, u)


static func _observed_pass(o: ReferenceGasPass, w: CellWorld, p: CellProps, sky: PackedInt32Array, s: ChunkSleep,
		tick: String, seen: PackedInt32Array, where: PackedStringArray, ever: PackedInt32Array) -> void:
	## GasPass.run's statements, with ReferenceGasPass.run's making of the
	## helpers and GasAdvection.run's statements written out (its count
	## aside, which a reference never increments) over the reference's walks
	## (_observed_list, _observed_rise; ever, their record of the segments
	## listed, one flag a segment of w).
	o.ledger.clear()
	o.same_sole_pairs = 0
	o.link_calls = 0
	o.diffusion_calls = 0
	if w != o._world:
		o.field = ReferenceGasField.new(w)
		o.advection = ReferenceGasAdvection.new()
		o.pooling = ReferenceGasPooling.new()
		o.field.refresh_all(w, p)
		o._world = w
	if o._active_cells.size() < w.cell_count:
		o._active_cells.resize(w.cell_count)
	if o._tab_sub.size() < 2 * CellWorld.SLOTS:
		o._tab_sub.resize(2 * CellWorld.SLOTS)
		o._tab_amt.resize(2 * CellWorld.SLOTS)
		o._tab_solv.resize(2 * CellWorld.SLOTS)
		o._union.resize(2 * CellWorld.SLOTS)
	if s.active_count() == 0:
		return
	o._snapshot(w, p, s)
	o._links(w, p, s)
	var a := o.advection as ReferenceGasAdvection
	a.pass_by_dead = o.pass_by_dead
	a.passed_segments = 0
	a._size_scratch(w.width)
	_observed_list(a, w, p, o.field, s, tick, seen, where, ever)
	a.visited_columns = a._columns_n
	for k in range(GasAdvection.RISE_SUBSTEPS):
		for u in range(a._columns_n):
			var x := a._columns[(a._columns_n - 1 - u) if a.reverse_units else u]
			_observed_rise(a, w, p, o.field, s, x, k, "%s k %d" % [tick, k], seen, where, ever)
	o._diffusion(w, p, s)
	o._trap_closed(w, p, s)
	o.field.refresh_touched(w, p)
	o.pooling.run(w, p, o.field, s, o.ledger)
	o._reset_sky(w, p, sky, s)
	o.field.refresh_touched(w, p)
	w.sort_spawn_requests()


static func _primed(gp: GasPass, adv: GasAdvection, w: CellWorld, p: CellProps) -> GasPass:
	## The five statements of GasPass.run that make a pass's helpers for a
	## new world, with adv as its advection (so a test can set the
	## advection's reverse_units before the first run) and the field and
	## the pooling its run would make (ReferenceGasPass.run's for a
	## ReferenceGasPass, else GasPass.run's); returns gp.
	if gp is ReferenceGasPass:
		gp.field = ReferenceGasField.new(w)
	else:
		gp.field = GasField.new(w)
	gp.advection = adv
	if gp is ReferenceGasPass:
		gp.pooling = ReferenceGasPooling.new()
	else:
		gp.pooling = GasPooling.new()
	gp.field.refresh_all(w, p)
	gp._world = w
	return gp


static func _gas_runs_differ(ga: GasPass, gb: GasPass, wa: CellWorld, wb: CellWorld, sa: ChunkSleep,
		sb: ChunkSleep) -> String:
	## "" when two gas runs left the same: the worlds and sleepers
	## (PassSpeedHelpers.worlds_differ), the fields (fields_differ), the
	## carries' substances, the spawn requests and the advections'
	## visited_columns and passed_segments; else what differs.
	var what := P.worlds_differ(wa, wb, sa, sb)
	if what != "":
		return what
	what = P.fields_differ(ga.field, gb.field)
	if what != "":
		return "field " + what
	if wa.rise_carry_sub != wb.rise_carry_sub:
		return "rise_carry_sub"
	if wa.spawn_requests != wb.spawn_requests:
		return "spawn_requests %s against %s" % [str(wa.spawn_requests), str(wb.spawn_requests)]
	if ga.advection.visited_columns != gb.advection.visited_columns:
		return "visited_columns %d against %d" % [ga.advection.visited_columns, gb.advection.visited_columns]
	if ga.advection.passed_segments != gb.advection.passed_segments:
		return "passed_segments %d against %d" % [ga.advection.passed_segments, gb.advection.passed_segments]
	return ""


static func _feeding_slots(w: CellWorld, p: CellProps, field: GasField) -> Array[PackedInt32Array]:
	## Over every cell, u its upper neighbour (-1 on row 0): [the product's
	## GasAdvection._feeding_slot, the reference's _was_feeding_slot, 1 where
	## _feeding_slot's early return's test holds (u < 0, the upper cell a
	## wall or closed, a pair permeability of 0 or no gas above), else 0].
	var got := PackedInt32Array()
	var was := PackedInt32Array()
	var early := PackedInt32Array()
	for cell in range(w.cell_count):
		var u := cell - w.width if cell >= w.width else -1
		got.append(GasAdvection._feeding_slot(w, p, field, cell, u))
		was.append(ReferenceGasAdvection._was_feeding_slot(w, p, field, cell, u))
		var out := u < 0
		if not out:
			var ku := field.kind[u]
			out = (ku == GasField.KIND_WALL or ku == GasField.KIND_CLOSED or mini(field.perm[cell], field.perm[u]) == 0
				or field.density[u] <= 0)
		early.append(1 if out else 0)
	return [got, was, early]


static func _test_feeding_slot_is_as_it_was() -> Dictionary:
	## GasAdvection._feeding_slot with its early return (form F2) against
	## the round's-start text (ReferenceGasAdvection._was_feeding_slot)
	## over every cell of _walks_world, u its upper neighbour (-1 on row
	## 0), with a refreshed field: first on the scene as laid, then on the
	## world twenty ticks of a GasPass (H.awake's sleeper each tick) left.
	## The early return gives -1 where _lift gives 0 for every slot alike
	## (no cell above, a wall or closed cell above, a pair permeability of
	## 0, no gas above), so the two agree at every cell. On the scene as
	## laid the early return's test holds at 35 cells: the 20 of row 0; 7
	## whose own perm is 0 (the walls (3, 1), (12, 1), (16, 2), (9, 10), the
	## closed (4, 1), the seal piles (7, 3), (8, 3)); 4 under a wall ((3, 2),
	## (12, 2), (16, 3), (9, 11)); (4, 2) under the closed cell; (7, 4) and
	## (8, 4) under a seal pile; (10, 4) under the empty (10, 3). The
	## feeding cells (a slot at or above 0) are 14: steam under air, (0, 5),
	## (1, 1), (5, 3), (6, 3) (its steam in the pile), (9, 6), (12, 3),
	## (13, 5), (15, 5), (15, 12), (17, 4) (its steam), (18, 12), (19, 8)
	## (lifts 524_288, 516_677 under the pile (5, 2), 613_475 hot), and
	## warm air under air at ambient, (2, 7) at 1385 (lift 5834) and (16, 4)
	## at the band (advection_walks_are_the_reference_walks, witness 12);
	## every other cell holds a gas that weighs
	## at least the upper cell's index (air under air, steam under steam,
	## air under a lighter cell), a lift under the band ((3, 5): 833), no gas
	## slot of amount above 0 that lifts ((11, 4), (14, 4)), or no slot
	## ((10, 3)).
	## Last, a 1 by 2 world: (0, 0) air ONE at ambient, (0, 1) steam ONE at
	## energy 2_000_000, far above its ambient 1437: tau mul_div(1437, ONE,
	## 2_000_000) = 753, so the steam's own density index is (629 * 753) >>
	## 20 = 0 while it holds gas, and its weight is 0 against the air's
	## 1258: lift mul_div(1258, ONE, 1258) = ONE, slot 0 feeds in both texts
	## (the early return asks the density of the cell above, not of the
	## cell's own).
	## Break: _feeding_slot returning -1 under a pile as well ((5, 3), slot
	## 0 in the reference).
	var p := _walks_props()
	var w := _walks_world(p)
	var r0 := _feeding_slots(w, p, _refreshed(w, p))
	var gp := GasPass.new()
	for _t in range(20):
		gp.run(w, p, _walk_sky(w), H.awake(w))
	var r1 := _feeding_slots(w, p, _refreshed(w, p))
	var exits := 0
	var feeding := 0
	for cell in range(w.cell_count):
		exits += r0[2][cell]
		if r0[1][cell] >= 0:
			feeding += 1
	var hot := CellWorld.new(1, 2)
	_gas(hot, 0, 0, H.AIR, ONE)
	_gas(hot, 0, 1, H.STEAM, ONE)
	hot.reset_energy_ambient(p)
	hot.energy[1] = 2_000_000
	var hot_field := _refreshed(hot, p)
	var hot_got := [hot_field.tau[1], hot_field.density[1], GasAdvection._feeding_slot(hot, p, hot_field, 1, 0),
		ReferenceGasAdvection._was_feeding_slot(hot, p, hot_field, 1, 0)]
	var ok := (r0[0] == r0[1] and r1[0] == r1[1] and exits == 35 and feeding == 14
		and hot_got == [753, 0, 0, 0])
	var differs := PackedStringArray()
	for r: Array in [r0, r1]:
		var got: PackedInt32Array = r[0]
		var was: PackedInt32Array = r[1]
		var first := -1
		for cell in range(w.cell_count):
			if first < 0 and got[cell] != was[cell]:
				first = cell
		differs.append("none" if first < 0 else "(%d, %d) %d against %d" % [w.cell_x(first), w.cell_y(first),
			got[first], was[first]])
	var msg := ("expected _feeding_slot equal to _was_feeding_slot at every cell as laid and after 20 ticks, the early "
		+ "return's test holding at 35 cells and 14 feeding cells as laid, and the hot steam [tau 753, density 0, "
		+ "slot 0, slot 0]; got first differences %s, %d, %d, the hot steam %s") % [
			str(differs), exits, feeding, str(hot_got)]
	return H.result("advection_feeding_slot_is_as_it_was", ok, msg)


static func _test_walks_are_the_reference_walks() -> Dictionary:
	## Form F2 (round 2): the listing and the rise written in their loops
	## (GasAdvection._list_columns, _rise_column, _feeding_slot's early
	## return), and form F11 (round 3: the rise's feeding slot found in its
	## own loop, _rise_column calling no _feeding_slot), against the round
	## 2 start (ReferenceGasAdvection: the two walks, _process_cell, _walks,
	## _is_origin and _was_feeding_slot as they stood), made by a GasPass and
	## a ReferenceGasPass. Four sequences: pass_by_dead true and false, each
	## with the units forward and reversed (for reversed, each pass's
	## helpers made before its first run by _primed, its advection's
	## reverse_units set). In each, three passes run side by side, each on
	## its own copy of a scene with its own sleeper: the product GasPass, the
	## ReferenceGasPass, and an observer, a ReferenceGasPass run by
	## _observed_pass, which repeats GasPass.run and the reference
	## advection's statements and reads the witnesses on the state each
	## origin meets (_listing_seen, _slots_seen, _rise_seen, _rise_copy_seen;
	## the lifts by _open_lift, _lift's chain without its tests of the cell
	## above, so a lift ruled out is still read). After every run the
	## product is compared with the reference and the reference with the
	## observer (_gas_runs_differ): worlds and sleepers
	## (PassSpeedHelpers.worlds_differ), fields (fields_differ),
	## rise_carry_sub, spawn_requests and the advections' visited_columns
	## and passed_segments. The scenes, in order:
	## _walks_world (20 by 13), WALK_TICKS (20) ticks: before each,
	## begin_tick on the world and on the sleeper, and for the first
	## WALK_FORCED (10) chunks 4 and 5 set not active and chunk 5 marked
	## (changed) behind begin_tick, so chunk 5 is walked as marked and
	## chunk 4 only when a mark wakes it;
	## the second world, 24 by 8 (air at ambient, steam ONE at (4, 6) and
	## (20, 7), H.awake's sleeper), one run of the product and the
	## reference passes, which make their helpers anew, beside a fresh
	## GasPass on a copy: compared both ways, the world changed by the run;
	## _third_world (16 by 24, six chunks, c = cy * 2 + cx; the wall of
	## column 8 parts its two chunk columns: in x 9-15 every cell holds air
	## ONE at ambient alone, which weighs 1258 against 1258 and lifts
	## nothing, stands in pairs of one sole gas and diffuses nothing, and is
	## at its pooling target (quantity ONE at capacity ONE), so in chunks 1,
	## 3 and 5 nothing writes but the listing's clearing of (12, 16)),
	## THIRD_TICKS (4) ticks of the three passes
	## (a new sleeper's begin_tick: every chunk active, none marked), from
	## tick 1 chunk 4 (x 0-7, y 16-23) set neither active nor marked behind
	## begin_tick;
	## _fourth_world (16 by 16, four chunks, c = cy * 2 + cx), one run of
	## the three passes, which make their helpers anew (the units forward),
	## a new sleeper's begin_tick and then chunks 0 and 1 (chunk row 0) set
	## neither active nor marked: the listing walks chunk row 1 alone, so
	## the carries laid in chunk row 0 are first met by the rise. The steam
	## of (0, 8), under air, exchanges at k 1 (2 * 32_768 = POS_ONE) into
	## (0, 7) and marks chunk 0, so the columns 1 to 6 (each listed by its
	## steam on row 15, under air) walk chunk row 0 from k 1, behind column
	## 0's call, and column 0 from k 2.
	## 4 * (20 + 1 + 4 + 1) = 104 runs compared; behind each, the
	## reference's advection a ReferenceGasAdvection and the product's not.
	## Beside each sequence's first difference the message prints the fourth
	## world's own comparison: its scene is laid anew and its passes make
	## their helpers anew, so a difference in an earlier scene does not
	## reach it, and a change it alone sees is named there.
	## Figures on _walks_world as laid (the field refreshed; FRAC lifts):
	## air ONE at ambient has density index 1258 and tau ONE; steam ONE at
	## ambient weighs (629 * ONE) >> 20 = 629, its lift under air
	## mul_div(1258 - 629, ONE, 1258) = 524_288, inc (524_288 * POS_ONE) >>
	## 20 = 32_768: a carry of POS_ONE in two substeps.
	## Witnesses (index: what; where the on, forward sequence first sees it,
	## the substep k counted from 0), each held by the assertion that it is
	## seen:
	##   0 an origin on row 0, no cell above: (0, 0).
	##   1 a wall above: (3, 2), steam under the wall (3, 1).
	##   2 a closed cell above: (4, 2), steam under (4, 1), 7/8 ONE of sand
	##     and LIQ_MIN_Q of water, no room for gas.
	##   3 a sky cell above, the origin feeding: (1, 1), steam under the
	##     sky cell (1, 0) of air ONE, lift 524_288.
	##   4 a pile above of pair permeability above 0, the origin feeding:
	##     (5, 3), steam under the pile (5, 2) [sand ONE, air R_MIN_Q]
	##     (density index: the pore air's mass (52_428 * 1258) >> 20 = 62,
	##     mul_div(62, ONE, 52_428) = 1240 at tau ONE): lift
	##     mul_div(1240 - 629, ONE, 1240) = 516_677.
	##   5 the origin's own permeability 0 while its gas would lift: the
	##     seal pile (7, 3) [seal ONE, steam R_MIN_Q] under air.
	##   6 the upper cell's permeability 0 while the origin would lift:
	##     (8, 4), steam under the seal pile (8, 3) [seal ONE, air R_MIN_Q].
	##   7 no gas above (density 0): (10, 4), steam under the empty (10, 3).
	##   8 a pile origin feeding: (6, 3) [sand ONE, steam R_MIN_Q] under air.
	##   9 a gas slot of amount 0 that would lift, in a cell with no
	##     feeding slot: (11, 4) [steam of amount 0, air ONE] under air.
	##  10 a slot not owned by the gas that would lift, in a cell with no
	##     feeding slot: (14, 4) [air ONE, steam ONE / 4 owned by the
	##     liquid] under air.
	##  11 a lift above 0 under the band, no feeding slot: (3, 5), air at
	##     1379 under air at ambient: tau just under ONE, weight 1257, lift
	##     mul_div(1, ONE, 1258) = 833.
	##  12 a lift of the band itself: (16, 4), air at 1451 under air at 1444
	##     (tau 1_000_649, density index 1200): weight 1194, lift
	##     mul_div(6, ONE, 1200) = 5242 = LIFT_EPS_Q.
	##  13 a slot that weighs at least the cell above's index, before the
	##     feeding slot: (17, 4), air ONE / 2 (slot 0, weight 1258 against
	##     1258) and steam ONE / 2 (slot 1, feeding).
	##  14, 15, 16 the listing clearing a carry above 0 of a substance in a
	##     chunk not yet marked, one of 0 of a substance, one above 0 of no
	##     substance: (2, 10) 1234 for air, (3, 10) 0 for air, (4, 10) 500
	##     for none, origins of air under air in chunk 3 (active, no mark).
	##  17 a chunk walked by the listing that is marked and not active, the
	##     origin feeding: (18, 12), steam under air in chunk 5.
	##  18 a tie of lifts: (13, 5) [steam ONE / 2, vapour ONE / 2], two gases
	##     of one density_q (629) at one tau: slot 0, the steam, feeds, k 0.
	##  19 the rise clearing a carry above 0 of a substance: (12, 2), handed
	##     11_148 for steam by the exchange of (12, 3) at k 1 ((12, 3), steam
	##     at E_STEAM_353: lift 613_475, inc 38_342, a carry of 76_684 at k
	##     1), and under the wall (12, 1): cleared at k 2.
	##  20, 21 the rise clearing a carry of 0 of a substance and one above 0
	##     of no substance: (9, 12) and (9, 11), in chunk 4, walked from k 2
	##     (below).
	##  22 the origin feeding in a chunk not active and marked at the head
	##     of the column's call: (18, 12), chunk 5, k 0.
	##  23 the origin feeding in a chunk not active and not marked at the
	##     head of the call, marked within it: chunk 4, which the steam of
	##     column 9 (rows 6 to 9) reaches through the marks of its exchanges
	##     (an exchange marks the cell below its origin; the steam (9, 6)
	##     under air exchanges at k 1, after two steps of 32_768); first seen
	##     at (9, 8), k 2 (the place the test prints).
	##  24 a listed segment passed by (rule W2, on only): column 0's chunk
	##     row 1 at k 0, listed by (0, 5) in chunk row 0 and holding no
	##     feeding origin.
	##  25 the second world: the comparisons there all equal, the world
	##     changed by the run.
	##  26 a segment the last run left live which the listing walks, finds
	##     no feeding origin in and lists the column of (as _observed_list
	##     reads it): the air of (5, 8), at 1541 under ambient air (tau
	##     937_662, weight 1124, lift 111_692, inc 6980: 9 * 6980 < POS_ONE
	##     <= 10 * 6980), exchanges at k 9 of tick 0, the last substep,
	##     which flags its segment live behind its walk; first seen at the
	##     third world's column 5, chunk row 1, in its tick 1 listing (the
	##     place the test prints).
	##  27 a segment walked by the rise that an earlier listing flagged
	##     listed and that is flagged neither listed nor live in this run:
	##     in the third world chunk 4 is listed at tick 0 and not walked by
	##     the listings from tick 1;
	##     the air of (1, 15), at 1490 (density index 1163, lift 79_184, inc
	##     4949), exchanges at its fourteenth step, k 3 of tick 1 (13 * 4949
	##     < POS_ONE <= 14 * 4949), and marks (1, 16) in chunk 4; first seen
	##     where the walk of column 5 enters chunk 4, at k 3 of its tick 1
	##     (the place the test prints).
	##  28 the listing clearing a carry at the top row of a chunk row below
	##     the first, in a chunk not yet marked: the third world's (12, 16),
	##     99 for air, at tick 0, in chunk 5, which nothing else marks.
	## Form F11's witnesses (29 to 43, _rise_copy_seen), read in the rise
	## at a substep behind the first, each a branch of the rise's own
	## feeding test; where a slot the copy would wrongly take has a lift
	## the law's _lift gives as 0 (the step then adds 0 to the carry), the
	## origin holds a carry, which the law clears and that slot would keep:
	##  29 an origin on row 0 holding a carry and a gas slot whose
	##     _open_lift toward the world's last cell (the cell an index of -1
	##     names, which a copy without its row-0 test reads) is at or above
	##     the band: first seen at (6, 0), k 6 of tick 0 (the place the test
	##     prints); the fourth world's (0, 0), steam ONE with a carry of 1000
	##     against (15, 15), air ONE at ambient (index 1258): 524_288, at k 2.
	##  30 a wall above: (12, 2) at k 1 of tick 0, air ONE under the wall
	##     (12, 1) in the column (12, 3) lists; the fourth world's (1, 2).
	##  31 a closed cell above: first seen at (4, 2), k 1 of tick 1 (the
	##     place the test prints); the fourth world's (2, 2), steam under
	##     the closed (2, 1), at k 1.
	##  32 the upper cell's permeability 0, a carry, the origin's gas
	##     lifting without it: first seen at (8, 4), k 1 of tick 5 (the
	##     place the test prints); the fourth world's (3, 2), steam (carry
	##     1000) under the seal pile (3, 1), whose index is witness 4's pile's
	##     1240: _open_lift mul_div(1240 - 629, ONE, 1240) = 516_677, at k 1.
	##  33 the origin's own permeability 0, a carry, its gas lifting without
	##     it: the fourth world's (4, 2), the seal pile [seal ONE, steam
	##     R_MIN_Q] (carry 1000) under air: _open_lift 524_288, at k 1.
	##  34 no gas above (density 0): the fourth world's (5, 2), steam under
	##     the empty (5, 1), at k 1.
	##  35 a gas slot of amount 0 that would lift, no feeding slot: the
	##     fourth world's (9, 9) [mist of amount 0, air ONE] under air ONE:
	##     the mist's _open_lift mul_div(1258 - 943, ONE, 1258) = 262_560, the
	##     air weighing 1258; at k 1.
	##  36 a slot not owned by the gas that would lift, no feeding slot:
	##     first seen at (14, 4), k 1 of tick 1 (the place the test prints);
	##     the fourth world's (11, 9) [air ONE, steam ONE / 4 owned by the
	##     liquid] under air, at k 1.
	##  37 a gas slot behind the feeding slot lifting at or above the band
	##     and less: the fourth world's (13, 9) [steam ONE / 2, mist ONE / 2]
	##     under air, lifts 524_288 and 262_560, at k 1 (before its exchange,
	##     made in this step).
	##  38 three gas slots, one before the feeding slot lifting at or above
	##     the band and less: first seen at (11, 2), k 1 of tick 2 (the place
	##     the test prints); the fourth world's (14, 9) [mist, air, steam,
	##     ONE / 3 each] under air, lifts 262_560, 0 and 524_288, at k 1.
	##  39 a tie: (13, 5) at k 1 of tick 0 (witness 18's cell, before its
	##     exchange, made in this step).
	##  40 a feeding slot whose lift is the band: (16, 4) at k 1 of tick 0
	##     (witness 12's cell, feeding since k 0, its carry growing by
	##     (5242 * POS_ONE) >> 20 = 327 a substep).
	##  41 a gas slot whose lift is the band less one quantum, a carry, no
	##     feeding slot: the fourth world's (6, 2), air ONE at 622 (tau
	##     mul_div(1378, ONE, 622) = 2_323_051, weight (1258 * 2_323_051) >>
	##     20 = 2787, carry 1000 for air) under (6, 1), mist ONE at 348 (tau
	##     mul_div(1034, ONE, 348) = 3_115_596, index (943 * 3_115_596) >> 20
	##     = 2801, its own weight 2801 against the air above it): lift
	##     mul_div(14, ONE, 2801) = 5241, at k 1. The wall (6, 3) stands
	##     where the air below, lifting 575_268 under the index 2787, would
	##     exchange into (6, 2) and hand it a carry.
	##  42 a sky cell above, the origin feeding: (1, 1) at k 1 of tick 0
	##     (witness 3's cell).
	##  43 a pile above, the origin feeding: (5, 3) at k 1 of tick 0
	##     (witness 4's cell).
	## Expected: every witness 1 in the sequences with the rule on, and
	## every one but 24 in those with it off.
	## Break: the listing's floor read as f > 0; or the rise's tie taken by
	## the last slot (its test of the best lift read as f >= best_f): the
	## mixture (13, 5) feeds its vapour, and the first sequence parts at
	## tick 0.
	var p := _walks_props()
	var lists: Array[PackedInt32Array] = []
	var firsts := PackedStringArray()
	var fourths := PackedStringArray()
	var where0 := PackedStringArray()
	var compared := 0
	var second_ok := 0
	var made_ok := 0
	for on: bool in [true, false]:
		for reverse: bool in [false, true]:
			var wa := _walks_world(p)
			var wb := _walks_world(p)
			var wc := _walks_world(p)
			var sky := _walk_sky(wa)
			var sa := ChunkSleep.new(wa.width, wa.height)
			var sb := ChunkSleep.new(wb.width, wb.height)
			var sc := ChunkSleep.new(wc.width, wc.height)
			var gp := GasPass.new()
			var rp := ReferenceGasPass.new()
			var op := ReferenceGasPass.new()
			if reverse:
				var adv_a := GasAdvection.new()
				var adv_b := ReferenceGasAdvection.new()
				var adv_c := ReferenceGasAdvection.new()
				for adv: GasAdvection in [adv_a, adv_b, adv_c]:
					adv.reverse_units = true
				_primed(gp, adv_a, wa, p)
				_primed(rp, adv_b, wb, p)
				_primed(op, adv_c, wc, p)
			for each: GasPass in [gp, rp, op]:
				each.pass_by_dead = on
			var seen := PackedInt32Array()
			seen.resize(W_COUNT)
			seen.fill(0)
			var where := PackedStringArray()
			where.resize(W_COUNT)
			var first := ""
			var made := true
			var ever := PackedInt32Array()
			ever.resize(wa.width * sa.chunks_y)
			ever.fill(0)
			for tick in range(WALK_TICKS):
				for w: CellWorld in [wa, wb, wc]:
					w.begin_tick()
				for s: ChunkSleep in [sa, sb, sc]:
					s.begin_tick()
					if tick < WALK_FORCED:
						s.active[4] = 0
						s.active[5] = 0
						s.changed[5] = 1
				gp.run(wa, p, sky, sa)
				rp.run(wb, p, sky, sb)
				_observed_pass(op, wc, p, sky, sc, "tick %d" % tick, seen, where, ever)
				made = made and rp.advection is ReferenceGasAdvection and not (gp.advection is ReferenceGasAdvection)
				compared += 1
				var what := _gas_runs_differ(gp, rp, wa, wb, sa, sb)
				if what == "":
					what = _gas_runs_differ(rp, op, wb, wc, sb, sc)
					if what != "":
						what = "the observed reference: " + what
				if what != "" and first == "":
					first = "tick %d: %s" % [tick, what]
			var w2a := CellWorld.new(24, 8)
			_gas(w2a, 4, 6, H.STEAM, ONE)
			_gas(w2a, 20, 7, H.STEAM, ONE)
			H.fill_air(w2a, p)
			var w2b := CellWorld.new(24, 8)
			w2b.copy_from(w2a)
			var w2c := CellWorld.new(24, 8)
			w2c.copy_from(w2a)
			var h0 := w2a.state_hash()
			var fresh := GasPass.new()
			fresh.pass_by_dead = on
			var s2a := H.awake(w2a)
			var s2b := H.awake(w2b)
			var s2c := H.awake(w2c)
			var none := PackedInt32Array()
			gp.run(w2a, p, none, s2a)
			rp.run(w2b, p, none, s2b)
			fresh.run(w2c, p, none, s2c)
			made = made and rp.advection is ReferenceGasAdvection and not (gp.advection is ReferenceGasAdvection)
			compared += 1
			var what2 := _gas_runs_differ(gp, rp, w2a, w2b, s2a, s2b)
			if what2 != "" and first == "":
				first = "the second world: %s" % what2
			if what2 == "" and _gas_runs_differ(gp, fresh, w2a, w2c, s2a, s2c) == "" and w2a.state_hash() != h0:
				second_ok += 1
				_see(seen, where, 25, "the second world")
			var w3a := _third_world(p)
			var w3b := _third_world(p)
			var w3c := _third_world(p)
			var s3a := ChunkSleep.new(w3a.width, w3a.height)
			var s3b := ChunkSleep.new(w3b.width, w3b.height)
			var s3c := ChunkSleep.new(w3c.width, w3c.height)
			var ever3 := PackedInt32Array()
			ever3.resize(w3a.width * s3a.chunks_y)
			ever3.fill(0)
			for tick in range(THIRD_TICKS):
				for w: CellWorld in [w3a, w3b, w3c]:
					w.begin_tick()
				for s: ChunkSleep in [s3a, s3b, s3c]:
					s.begin_tick()
					if tick >= 1:
						s.active[4] = 0
						s.changed[4] = 0
				gp.run(w3a, p, none, s3a)
				rp.run(w3b, p, none, s3b)
				_observed_pass(op, w3c, p, none, s3c, "the third world's tick %d" % tick, seen, where, ever3)
				made = made and rp.advection is ReferenceGasAdvection and not (gp.advection is ReferenceGasAdvection)
				compared += 1
				var what3 := _gas_runs_differ(gp, rp, w3a, w3b, s3a, s3b)
				if what3 == "":
					what3 = _gas_runs_differ(rp, op, w3b, w3c, s3b, s3c)
					if what3 != "":
						what3 = "the observed reference: " + what3
				if what3 != "" and first == "":
					first = "the third world, tick %d: %s" % [tick, what3]
			var w4a := _fourth_world(p)
			var w4b := _fourth_world(p)
			var w4c := _fourth_world(p)
			var s4a := ChunkSleep.new(w4a.width, w4a.height)
			var s4b := ChunkSleep.new(w4b.width, w4b.height)
			var s4c := ChunkSleep.new(w4c.width, w4c.height)
			var ever4 := PackedInt32Array()
			ever4.resize(w4a.width * s4a.chunks_y)
			ever4.fill(0)
			for w: CellWorld in [w4a, w4b, w4c]:
				w.begin_tick()
			for s: ChunkSleep in [s4a, s4b, s4c]:
				s.begin_tick()
				for chunk: int in [0, 1]:
					s.active[chunk] = 0
					s.changed[chunk] = 0
			gp.run(w4a, p, none, s4a)
			rp.run(w4b, p, none, s4b)
			_observed_pass(op, w4c, p, none, s4c, "the fourth world", seen, where, ever4)
			made = made and rp.advection is ReferenceGasAdvection and not (gp.advection is ReferenceGasAdvection)
			compared += 1
			var what4 := _gas_runs_differ(gp, rp, w4a, w4b, s4a, s4b)
			if what4 == "":
				what4 = _gas_runs_differ(rp, op, w4b, w4c, s4b, s4c)
				if what4 != "":
					what4 = "the observed reference: " + what4
			if what4 != "" and first == "":
				first = "the fourth world: %s" % what4
			fourths.append(what4 if what4 != "" else "none")
			if made:
				made_ok += 1
			lists.append(seen)
			firsts.append(first if first != "" else "none")
			if where0.is_empty():
				where0 = where
	var all_on := PackedInt32Array()
	all_on.resize(W_COUNT)
	all_on.fill(1)
	var all_off := all_on.duplicate()
	all_off[24] = 0
	var no_diff := firsts == PackedStringArray(["none", "none", "none", "none"])
	var ok := (no_diff and compared == 104 and second_ok == 4 and made_ok == 4 and lists[0] == all_on
		and lists[1] == all_on and lists[2] == all_off and lists[3] == all_off)
	var msg := ("expected 104 runs compared with no difference, the second world [4 of 4], the references made [4 of 4] "
		+ "and the witnesses %s (on), %s (off); got %d runs, differences (on, on reversed, off, off reversed) %s, "
		+ "second world %d of 4, references made %d of 4, witnesses %s, %s, %s, %s; first seen (on): %s; the fourth "
		+ "world's own comparison in each sequence: %s") % [
			str(all_on), str(all_off), compared, str(firsts), second_ok, made_ok, str(lists[0]), str(lists[1]),
			str(lists[2]), str(lists[3]), str(where0), str(fourths)]
	return H.result("advection_walks_are_the_reference_walks", ok, msg)


static func _count_world(kind: int) -> CellWorld:
	## The worlds of advection_unwalked_origins_count, 8 by 8 (one chunk),
	## air ONE at ambient in every open cell: 0 nothing else; 1 an iron wall
	## at (3, 3); 2 the cell (3, 3) left empty (no slot, energy 0); 3 the
	## cell (3, 7) left empty.
	var w := CellWorld.new(8, 8)
	var c := w.idx(3, 7 if kind == 3 else 3)
	if kind == 1:
		w.mask[c] = CellWorld.MASK_WALL
		w.wall_substance[c] = H.IRON
	H.fill_air(w, H.make_props())
	if kind == 2 or kind == 3:
		w.amount[c * CellWorld.SLOTS] = 0
		w.compact(c)
		w.energy[c] = 0
	return w


static func _unwalked(gp: GasPass, w: CellWorld, runs: int) -> PackedInt32Array:
	## runs runs of the pass over w (make_props, no sky cell), each with a
	## new sleeper of every chunk awake (H.awake); unwalked_origins behind
	## each.
	var p := H.make_props()
	var counts := PackedInt32Array()
	for _n in range(runs):
		gp.run(w, p, PackedInt32Array(), H.awake(w))
		counts.append(gp.advection.unwalked_origins)
	return counts


static func _test_unwalked_origins_count() -> Dictionary:
	## Form F2's count (round 2, R2-L5): unwalked_origins, the origins the
	## listing put out before walking their slots (no cell above, or one
	## that rules a lift out for every slot alike: a wall or closed cell, a
	## pair permeability of 0, no gas), set to 0 at the head of every run.
	## The worlds of _count_world, each run by a fresh GasPass with a new
	## sleeper of every chunk awake (H.awake: every chunk active, none
	## marked), so the listing walks the one chunk whole. Air: all 64 cells
	## are free origins; the 8 of row 0 have no cell above and are out
	## before their slots; each of the other 56 has a free cell of air ONE
	## above, pair permeability min(ONE, ONE) = ONE and density index 1258,
	## so its slots are walked: 8. Nothing moves in the run (air under air
	## at ambient weighs 1258 against 1258 and lifts nothing; diffusion
	## passes pairs of one gas by; pooling finds every cell at its target,
	## quantity ONE at capacity ONE; no sky cell), so a second run on the
	## same world meets the same cells and reads 8 again. The wall: (3, 3)
	## is no origin; (3, 4) has the wall above, out before its slots: 8 + 1
	## = 9, twice. The empty cell: (3, 3) is a free origin (no slot, room
	## ONE) under the air of (3, 2), walked; (3, 4) has above it a free cell
	## of pair permeability ONE and density index 0 (no gas), out before its
	## slots: 8 + 1 = 9; one run (pooling fills (3, 3) behind the listing).
	## The empty bottom cell: (3, 7) is a free origin of density index 0
	## (no gas) under the air of (3, 6), and its own lack of gas does not
	## put it out: walked, no slot, 8; one run.
	## A ReferenceGasPass on copies of the four worlds makes a
	## ReferenceGasAdvection, whose listing is the round's-start text and
	## counts nothing: 0 behind every run.
	## Break: the count added for every origin (64 and 63, 64, 64).
	var got := [_unwalked(GasPass.new(), _count_world(0), 2), _unwalked(GasPass.new(), _count_world(1), 2),
		_unwalked(GasPass.new(), _count_world(2), 1), _unwalked(GasPass.new(), _count_world(3), 1)]
	var ref := [_unwalked(ReferenceGasPass.new(), _count_world(0), 2),
		_unwalked(ReferenceGasPass.new(), _count_world(1), 2), _unwalked(ReferenceGasPass.new(), _count_world(2), 1),
		_unwalked(ReferenceGasPass.new(), _count_world(3), 1)]
	var want := [PackedInt32Array([8, 8]), PackedInt32Array([9, 9]), PackedInt32Array([9]), PackedInt32Array([8])]
	var want_ref := [PackedInt32Array([0, 0]), PackedInt32Array([0, 0]), PackedInt32Array([0]), PackedInt32Array([0])]
	var ok := got == want and ref == want_ref
	var msg := ("expected unwalked_origins behind each run %s (air twice, the wall twice, the empty cell once, the empty bottom cell once) and %s "
		+ "for the reference; got %s and %s") % [str(want), str(want_ref), str(got), str(ref)]
	return H.result("advection_unwalked_origins_count", ok, msg)


static func _rise_counted(gp: GasPass, w: CellWorld) -> int:
	## One run of the pass over w (make_props, no sky cell) with
	## pass_by_dead false and a new sleeper of every chunk awake (H.awake);
	## rise_origins behind it.
	gp.pass_by_dead = false
	gp.run(w, H.make_props(), PackedInt32Array(), H.awake(w))
	return gp.advection.rise_origins


static func _test_rise_origins_count() -> Dictionary:
	## Form F11's count (R3-L3): rise_origins, the origin cells whose
	## feeding slot the rise found by its own loop, each origin a substep
	## stepped counted once, set to 0 at the head of every run. Each world
	## is run once by a fresh GasPass with pass_by_dead false and a new
	## sleeper of every chunk awake (H.awake: every chunk active, none
	## marked). Air: _count_world(0), 8 by 8 (one chunk), air ONE at
	## ambient in every cell; no gas lifts (air weighs 1258 against the
	## index 1258 above), so the listing lists no column, the rise walks
	## none and the count stays at 0. Steam: the same world with steam ONE
	## added at (3, 7) beside its air (slot 0 air, slot 1 steam) and the
	## cell's energy set at ambient for what it holds (set_ambient: tau
	## exactly ONE). The steam weighs 629 against the air of (3, 6): lift
	## mul_div(1258 - 629, ONE, 1258) = 524_288; the cell's air weighs 1258:
	## none; every other cell holds air under air: none. So the listing
	## lists column 3 alone, and with pass_by_dead false each of the ten
	## substeps walks its one segment whole, all eight cells origins at
	## every substep (free cells of gas alone; an exchange moves gas between
	## free cells and leaves both free): 10 * 8 = 80. (The steam's carry
	## grows by 32_768 a substep and reaches POS_ONE at k 1, where it
	## exchanges up = (min(ONE, ONE) * ONE) >> 20 = ONE: the whole air of
	## (3, 6) comes down into (3, 7), whose steam slot is emptied and
	## compacted, leaving air 2 * ONE; the steam goes on rising at k 3, 5, 7
	## and 9.) A ReferenceGasPass on a copy makes a ReferenceGasAdvection,
	## whose rise is the round's-start text and counts nothing: 0.
	## Break: the count adding the origin's slots (count[cell]) where it
	## adds 1: (3, 7) holds two slots at k 0 and 1 (its exchange is made in
	## its own step, behind the count) and one from k 2 on, every other
	## cell one: 2 * 9 + 8 * 8 = 82.
	var p := H.make_props()
	var steam := _count_world(0)
	var c := steam.idx(3, 7)
	steam.add_portion(c, H.STEAM, ONE, GAS)
	steam.set_ambient(c, p)
	var steam_ref := CellWorld.new(8, 8)
	steam_ref.copy_from(steam)
	var got := [_rise_counted(GasPass.new(), _count_world(0)), _rise_counted(GasPass.new(), steam),
		_rise_counted(ReferenceGasPass.new(), steam_ref)]
	var want := [0, 80, 0]
	var ok := got == want
	var msg := "expected rise_origins %s (air, the steam, the steam on the reference); got %s" % [str(want), str(got)]
	return H.result("advection_rise_origins_count", ok, msg)
