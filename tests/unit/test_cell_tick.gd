class_name TestCellTick
extends RefCounted
## Unit tests for the integer tick (CellTick): the run order with its
## timings and messages, the boundary inputs of the exact arithmetic design's
## P1, the determinism promises of T4 (a repeated run, sleeping on and off
## by P5, a save and load by P6, golden hashes by P7), the conservation
## ledgers of T2, the sleep gates of the gas design's section 6 ported
## from the float suite, the boundary's order and hash with a liquid
## solver attached (liquids design 2026-11-02, section 3; plan Task 13),
## the light powder scenes of the handoff laws run through whole ticks
## to their rest (rulings R56 and R61 to R63; plan Task 14), and the
## rest and the lift of one cell met in one batch of the apply.
## Every assertion is an exact integer equality or inequality; the golden
## hashes are pinned by replay and detect change rather than prove the
## number.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const DEG := FixedMath.TEMP_ONE
## Ticks after the settled pile's rest, after the thin pour's rest or after
## the steam puff has left within which every chunk must be asleep (gas
## design section 6: both probes asleep within 30 ticks).
const SLEEP_WINDOW := 30
## Ticks after which a sleep scenario that never rests or sleeps is cut off,
## enough to show a gate held or failed with its numbers.
const MAX_TICKS := 300
## floor(FRAC_ONE / 1000), a thousandth of a cell: the steam total at or
## below which the puff counts as gone (the float suite's 1e-3).
const STEAM_GONE_Q := 1048
## The four-column pour: two sand grains at x = 10, 13, 19 and 22 in rows 10
## and 11 of the 32x16 iron vessel, over its flat floor row 13 (open from
## x = 9 to 23) and clear of the floor notch at (16, 14).
const POUR_COLUMNS: PackedInt32Array = [10, 13, 19, 22]
## Pinned by replay: the state_hash() values the 32x16 vessel full of air
## gives as of 367f2db under the tick and input law of this commit, first
## run on 2026-10-27, after the four-column pour queued for tick 0 and 100
## ticks (tick_golden_pour) and after one FRAC_ONE steam puff at the centre
## (16, 8) queued for tick 0 and 60 ticks (tick_golden_puff). A change
## means a law changed; the commit that changes a pin says which rule and
## why (T4).
const GOLDEN_POUR := -9110240023428160890
const GOLDEN_PUFF := -4113369301457242981
## Whole ticks (run_tick and its substeps) after which a scene is at rest,
## pinned by replay (rulings R61 to R63; the bed's again in Task 14b, with
## the displacement law's remainder; the rise's, the bed's and the onto
## scenes' again in the settling plan's amendment Task A7, under the
## settle stage, amendment 1's 8.6): the level scenes (_film_scene,
## _pool_scene), whose state last changes in tick 0, when the first build
## enters the laid water; the rise scene (_rise_scene), in tick 15 (in
## tick 12 under the settle stage's first law, in the substeps of tick
## 29 before the settle stage); the bed of three piles under a pool
## (_bed_scene), in tick 15 (in tick 10 under the stage's first law, in
## tick 111 before the stage, in tick 81 before ruling R91's split, plan
## Task 16b); ash onto the full pool (_onto_scene), in tick 3, and onto
## the pool with room, in tick 6 (in tick 5 before the settle stage).
## The rise's and the bed's were taken again by replay under the flat
## settle law of amendment 3 (Task F6, 2026-12-26), the replay run twice.
const LEVEL_REST_TICKS := 1
const RISE_REST_TICKS := 16
const BED_REST_TICKS := 16
const ONTO_REST_TICKS: Array[int] = [4, 7]
## The rise scene's end (amendment 1's 8.6), pinned by replay under the
## flat settle law of amendment 3 (Task F6): per cell [x, y, ash at rest
## as powder, ash liquid-owned (afloat), water], every other cell holding
## neither; the ledges (3, 5) and (5, 5), the cell over the well (4, 5)
## and the well (4, 6), and (2, 4) and (3, 4), the two cells of the row
## over the left ledge that the water's film lies in. Under the stage's
## first law (the settling plan's amendment Task A7): [3, 4, 0, 0,
## 26_668], [3, 5, 609_693, 0, 0], [4, 5, 0, 93_372, 0], [5, 5, 239_586,
## 0, 14_745] and [4, 6, 64_512, 41_413, 1_007_163], no water in (2, 4).
const RISE_END: Array = [[2, 4, 0, 0, 27_301], [3, 4, 0, 0, 28_327], [3, 5, 551_615, 0, 0], [4, 5, 0, 114_014, 0],
	[5, 5, 205_070, 0, 30_854], [4, 6, 91_395, 86_482, 962_094]]
## The rise scene's rests, pinned by replay: [tick, cell, amount] of each
## REMOVE of ash sediment the applies sent, a rest on a dry ledge (under
## the stage's first law [4, 43, 149_917], [4, 45, 152_751] and [5, 45,
## 86_835] after the first).
const RISE_RESTS: Array = [[1, 43, 524_288], [5, 43, 118_722], [5, 45, 121_911], [7, 45, 83_159]]
## The rise scene's one gas request, pinned by replay: [tick, cell,
## substance, kind, amount, energy], the air the water closes into the
## well as it comes down (the test's comment; none under the stage's
## first law).
const RISE_POCKET: Array = [2, 52, H.AIR, LiquidConstants.KIND_GAS, 30_075, 39]
## Ticks a scene is watched for after its rest.
const QUIET_TICKS := 100
## A gas request under this many quanta is a crumb, the remainder of a
## share: at most three quanta among four exits, where a pocket, the whole
## gas of a closing cell with no way out, holds thousands (Task 14b's
## probes found no request between ten quanta and a thousand).
const CRUMB_Q := 10
## Whole ticks the meeting scene (_meet_scene) is run for: the rest and
## the lift meet in the batch of tick 1, and the build of tick 2 returns
## what was lifted.
const MEET_TICKS := 4
## The most ticks tick_lone_film_beside_pile_spreads_and_sleeps runs the
## film scene for.
const LONE_FILM_CAP := 400
## The replay pin of tick_lone_film_beside_pile_spreads_and_sleeps: [the
## tick whose twelve substeps were all skipped, the twin's live
## particles, the world's liquid-owned water in (12 to 18, 9)]. Not
## derived by hand: made by replay in Task F6's Part 2b (amendment 3,
## 2026-12-26), the replay run twice. The film that sleeps is a slope
## and not a level: each cell holds 1239 to 1958 less than the cell on
## its left, under the level law's step of 2 * SHARE_MIN_Q - 1 = 2047,
## at which the flat law passes no share.
const LONE_FILM_END: Array[int] = [6, 22, 61_737, 59_870, 57_931, 55_973, 54_246, 52_349, 51_110]


static func run_tests() -> Array:
	return [
		_test_runs_and_reports(),
		_test_deterministic(),
		_test_reports_spawn_requests(),
		_test_seed_inert(),
		_test_run_seed_kept(),
		_test_order(),
		_test_timings_keys(),
		_test_reports_overflow(),
		_test_conserves_matter_and_energy(),
		_test_settled_pile_sleeps(),
		_test_conserves_through_sky(),
		_test_thin_pour_sleeps(),
		_test_steam_puff_sleeps(),
		_test_hash_repeats(),
		_test_sleep_exact(),
		_test_save_load_mid_run(),
		_test_save_load_substeps(),
		_test_golden_pour(),
		_test_golden_puff(),
		_test_inputs_at_boundary(),
		_test_burner_input_law(),
		_test_powder_input_law(),
		_test_gas_input_law(),
		_test_input_log_complete(),
		_test_input_log_refused_add(),
		_test_conserves_exactly(),
		_test_scratch_sized_once(),
		_test_order_with_solver(),
		_test_state_hash_covers_solver(),
		_test_light_pile_beside_liquid_stays_dry(),
		_test_light_pile_beside_lone_film_stays_dry(),
		_test_lone_film_beside_pile_spreads_and_sleeps(),
		_test_light_pile_under_water_rises(),
		_test_light_bed_under_pool_comes_to_rest(),
		_test_ash_onto_pool_lies_as_powder(),
		_test_rest_and_lift_meet_in_one_apply(),
	]


static func _first_diff_i32(a: PackedInt32Array, b: PackedInt32Array) -> String:
	## "equal", or the sizes or the first index where two int arrays differ.
	if a.size() != b.size():
		return "sizes %d vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i] != b[i]:
			return "differs at %d (%d vs %d)" % [i, a[i], b[i]]
	return "equal"


static func _first_diff_i64(a: PackedInt64Array, b: PackedInt64Array) -> String:
	## "equal", or the sizes or the first index where two int arrays differ.
	if a.size() != b.size():
		return "sizes %d vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i] != b[i]:
			return "differs at %d (%d vs %d)" % [i, a[i], b[i]]
	return "equal"


static func _count_diff_i64(a: PackedInt64Array, b: PackedInt64Array) -> int:
	## Number of indices where two int arrays differ, -1 when their sizes do.
	if a.size() != b.size():
		return -1
	var n := 0
	for i in range(a.size()):
		if a[i] != b[i]:
			n += 1
	return n


static func _world_diff(a: CellWorld, b: CellWorld) -> String:
	## "equal", or the first of the state arrays substance, amount, owner,
	## count, energy, settled, fall_carry, rise_carry that differs, and where.
	var names := PackedStringArray(["substance", "amount", "owner", "count", "energy", "settled", "fall_carry", "rise_carry"])
	var diffs := PackedStringArray([
		_first_diff_i32(a.substance, b.substance),
		_first_diff_i64(a.amount, b.amount),
		_first_diff_i32(a.owner, b.owner),
		_first_diff_i32(a.count, b.count),
		_first_diff_i64(a.energy, b.energy),
		_first_diff_i32(a.settled, b.settled),
		_first_diff_i64(a.fall_carry, b.fall_carry),
		_first_diff_i64(a.rise_carry, b.rise_carry),
	])
	for k in range(names.size()):
		if diffs[k] != "equal":
			return "%s %s" % [names[k], diffs[k]]
	return "equal"


static func _heat_to(w: CellWorld, p: CellProps, cell: int, t_k: int) -> void:
	## Sets the cell's energy to what its thermal mass holds at t_k absolute
	## degrees: energy_at(thermal_mass, t_k << 16).
	w.energy[cell] = w.energy_at(w.thermal_mass(cell, p), t_k * DEG)


static func _event(tick: int, cell: int, sub: int, amount: int, own: int) -> Dictionary:
	## One paint event as apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": own}


static func _burner_event(tick: int, on: bool) -> Dictionary:
	## One burner event as apply_inputs takes it.
	return {"tick": tick, "type": "burner", "on": on}


static func _run_partly_asleep(t: CellTick, ticks: int) -> bool:
	## Runs ticks and reports whether on some tick the state hash changed
	## while fewer than all chunks were active (H.slept_while_changing): the
	## run slept somewhere with work still going on, so a comparison against
	## it is not vacuous. The hash is taken each tick only until that is seen.
	var seen := false
	var prev := t.world.state_hash()
	for _i in range(ticks):
		t.run_tick()
		if seen:
			continue
		var h := t.world.state_hash()
		seen = H.slept_while_changing(t.sleep, prev, h)
		prev = h
	return seen


static func _wide_scene() -> CellTick:
	## The 64x48 vessel (8x6 chunks) full of air with the four-column pour
	## queued for tick 0: the grains fall some 25 rows to the oval's floor
	## while the chunks away from them sleep, so a comparison of a sleeping
	## run against an all-awake one covers ticks where sleeping and change
	## overlap (on the 32x16 vessel's eight chunks every chunk is awake
	## whenever anything changes, measured).
	var t := _vessel_scene(64, 48)
	t.apply_inputs(_pour_events(t.world, 0))
	return t


static func _wide_burner_scene() -> CellTick:
	## The wide pour with a burner event at tick 0: the burner switches on as
	## the grains start to fall and the vessel warms from its floor.
	var t := _wide_scene()
	t.apply_inputs([_burner_event(0, true)])
	return t


static func _wide_puff_scene() -> CellTick:
	## The 64x48 vessel full of air with one FRAC_ONE steam puff at the
	## centre (32, 24) queued for tick 0; it rises and has left by tick 8.
	var t := _vessel_scene(64, 48)
	t.apply_inputs([_event(0, t.world.idx(32, 24), H.STEAM, ONE, CellWorld.OWNER_GAS)])
	return t


static func _vessel_scene(width: int, height: int) -> CellTick:
	## An iron vessel of the given size full of air at ambient (the sandbox's
	## starting world at that size), the burner off.
	var w := CellWorld.new(width, height)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	return CellTick.new(w, p, v)


static func _pour_events(w: CellWorld, tick: int) -> Array:
	## The four-column pour as powder events for one tick: sand up to ONE
	## (the room, once the pore gas is displaced) in each of the eight cells.
	var events: Array = []
	for x in POUR_COLUMNS:
		for y in range(10, 12):
			events.append(_event(tick, w.idx(x, y), H.SAND, ONE, CellWorld.OWNER_POWDER))
	return events


static func _pairs_scene() -> CellTick:
	## The 32x16 vessel full of air with the four-column pour queued for tick
	## 0. Each column's second grain lands on its first and is blocked
	## straight down with both diagonals free; the side it takes is the pair
	## parity of the substep (S1), not a draw.
	var t := _vessel_scene(32, 16)
	t.apply_inputs(_pour_events(t.world, 0))
	return t


static func _puff_scene() -> CellTick:
	## The 32x16 vessel full of air with one FRAC_ONE steam puff at the
	## centre (16, 8) queued for tick 0.
	var t := _vessel_scene(32, 16)
	t.apply_inputs([_event(0, t.world.idx(16, 8), H.STEAM, ONE, CellWorld.OWNER_GAS)])
	return t


static func _scene() -> CellTick:
	## A 16x16 iron vessel full of air, a row of sand over a row of ash (each
	## cell keeping its air, as the float fixture did), one steam portion at
	## 373 K and the burner on.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	for x in range(5, 11):
		w.add_portion(w.idx(x, 3), H.SAND, ONE, CellWorld.OWNER_POWDER)
		w.add_portion(w.idx(x, 4), H.ASH, ONE, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(8, 9), H.STEAM, ONE, CellWorld.OWNER_GAS)
	w.reset_energy_ambient(p)
	_heat_to(w, p, w.idx(8, 9), 373)
	var t := CellTick.new(w, p, v)
	t.heat.burner_on = true
	return t


static func _test_runs_and_reports() -> Dictionary:
	## One tick moves sand and reports timings: tick_index 1, the keys total
	## and powder present, and the sand at (8, 3) gone from its cell (the ash
	## below it falls first within the substep's bottom-up walk, so the sand
	## follows at full speed). Break: skip the powder pass in run_tick.
	var t := _scene()
	t.run_tick()
	var sand_slot := t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorld.OWNER_POWDER)
	var ok := t.tick_index == 1 and t.timings_us.has("total") and t.timings_us.has("powder")
	ok = ok and int(t.timings_us["total"]) >= 0 and sand_slot == -1
	var msg := ("expected tick_index 1, timing keys total and powder, total at least 0 us and no sand "
		+ "portion left at (8,3) after one tick; got tick_index %d, timings %s, sand slot at (8,3) %d") % [
			t.tick_index, str(t.timings_us), sand_slot]
	return H.result("tick_runs", ok, msg)


static func _test_deterministic() -> Dictionary:
	## The same scene twice gives identical state arrays and hashes after 100
	## ticks (T4): nothing in the tick reads anything but the state.
	var a := _scene()
	var b := _scene()
	for _i in range(100):
		a.run_tick()
		b.run_tick()
	var diff := _world_diff(a.world, b.world)
	var ok := diff == "equal" and a.world.state_hash() == b.world.state_hash()
	var msg := "expected identical arrays and equal hashes after 100 ticks; got %s, hashes %d and %d" % [
		diff, a.world.state_hash(), b.world.state_hash()]
	return H.result("tick_deterministic", ok, msg)


static func _test_reports_spawn_requests() -> Dictionary:
	## Powder reaching water is handed to the solver and the tick says so: a
	## message containing "spawn request" from the tick in which the ash at
	## (8, 4) reaches the water at (8, 6). Break: drop the message.
	var t := _scene()
	t.world.add_portion(t.world.idx(8, 6), H.WATER, ONE, CellWorld.OWNER_LIQUID)
	t.world.set_ambient(t.world.idx(8, 6), t.props)
	t.run_tick()
	var ok := false
	for m in t.messages:
		if m.contains("spawn request"):
			ok = true
	var msg := ("expected a message containing \"spawn request\" from the tick in which the ash reaches "
		+ "the water; got messages %s (%d spawn request(s) in the world after that tick)") % [
			str(t.messages), t.world.spawn_requests.size()]
	return H.result("tick_messages", ok, msg)


static func _test_seed_inert() -> Dictionary:
	## Nothing in this plan's passes draws from run_seed (S1 amended: the
	## powder diagonal is the pair parity), so seeds 5 and 6 give equal
	## hashes after 100 ticks of the four-column pour, where the float
	## suite's seeds differed at the x = 13 pair. The hash differs from the
	## fresh world's, so the run did move the grains. Break: draw a side
	## from FixedMath.hash32(run_seed, tick, cell, draw) in the powder pass
	## before the design that needs it lands.
	var a := _pairs_scene()
	var b := _pairs_scene()
	var fresh := a.world.state_hash()
	a.run_seed = 5
	b.run_seed = 6
	for _i in range(100):
		a.run_tick()
		b.run_tick()
	var ha := a.world.state_hash()
	var hb := b.world.state_hash()
	var ok := ha == hb and ha != fresh
	var msg := "expected equal hashes for seeds 5 and 6 after 100 ticks, both unlike the fresh world's %d; got %d and %d" % [
		fresh, ha, hb]
	return H.result("tick_seed_inert", ok, msg)


static func _test_run_seed_kept() -> Dictionary:
	## run_seed is a member kept for the designs that will draw from
	## FixedMath.hash32: it defaults to 42, keeps a value set on it through
	## ticks, and the powder pass holds no RandomNumberGenerator (the float
	## tick's rng is gone). Break: reseed from the tick, or restore an rng.
	var t := _vessel_scene(16, 16)
	var default_seed := t.run_seed
	t.run_seed = 7
	t.run_tick()
	t.run_tick()
	var no_rng: bool = t.powder.get("rng") == null
	var ok := default_seed == 42 and t.run_seed == 7 and no_rng
	var msg := "expected run_seed 42 by default, 7 kept through two ticks, no rng on the powder pass; got %d, %d, no rng %s" % [
		default_seed, t.run_seed, str(no_rng)]
	return H.result("tick_run_seed_kept", ok, msg)


static func _order_scene() -> CellTick:
	## A 16x16 iron vessel full of air with one sand grain at (8, 3) at 373
	## K and the burner on: heat, powder and gas each leave a different mark
	## in it.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	w.add_portion(w.idx(8, 3), H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.set_ambient(w.idx(8, 3), p)
	_heat_to(w, p, w.idx(8, 3), 373)
	var t := CellTick.new(w, p, v)
	t.heat.burner_on = true
	return t


static func _manual_tick(t: CellTick, order: PackedStringArray) -> void:
	## The tick by hand with the tick's own passes: the world's begin, the
	## sleep flags, then the named passes in the given order.
	t.world.begin_tick()
	t.sleep.begin_tick()
	for pass_name in order:
		match pass_name:
			"heat":
				t.heat.run(t.world, t.props, t.vessel.burner_cells, t.vessel.boundary_cells, t.sleep)
			"powder":
				t.powder.run(t.world, t.props, t.sleep, t.tick_index)
			"gas":
				t.gas.run(t.world, t.props, t.vessel.sky_cells, t.sleep)


static func _test_order() -> Dictionary:
	## run_tick is begin_tick, inputs, sleep flags, heat, powder, gas: the
	## same sequence by hand reproduces its arrays exactly, while gas before
	## powder changes the amounts (the gas pass sees the grain's pore air
	## before the grain displaces it) and powder before heat changes the
	## energies (the grain conducts from its new cell). Break: swap two
	## passes in run_tick.
	var a := _order_scene()
	a.run_tick()
	var b := _order_scene()
	_manual_tick(b, PackedStringArray(["heat", "powder", "gas"]))
	var c := _order_scene()
	_manual_tick(c, PackedStringArray(["heat", "gas", "powder"]))
	var d := _order_scene()
	_manual_tick(d, PackedStringArray(["powder", "heat", "gas"]))
	var same := _world_diff(a.world, b.world)
	var gas_first := _count_diff_i64(a.world.amount, c.world.amount)
	var powder_first := _count_diff_i64(a.world.energy, d.world.energy)
	var ok := same == "equal" and gas_first > 0 and powder_first > 0
	var msg := ("expected the manual heat-powder-gas tick equal to run_tick in every array, gas-before-powder "
		+ "to differ in amount and powder-before-heat to differ in energy; got %s, %d amount elements differ, "
		+ "%d energy elements differ") % [same, gas_first, powder_first]
	return H.result("tick_order", ok, msg)


static func _test_timings_keys() -> Dictionary:
	## timings_us carries sleep, heat, powder, gas and total as integer
	## microseconds, none negative, the total at least the sum of the three
	## passes. Break: drop a key, or report one pass in milliseconds.
	var t := _scene()
	t.run_tick()
	var keys := PackedStringArray(["sleep", "heat", "powder", "gas", "total"])
	var ok := t.timings_us.size() == 5
	var sum := 0
	for key in keys:
		ok = ok and t.timings_us.has(key) and int(t.timings_us[key]) >= 0
		if key != "total" and key != "sleep" and t.timings_us.has(key):
			sum += int(t.timings_us[key])
	ok = ok and t.timings_us.has("total") and int(t.timings_us["total"]) >= sum
	var msg := "expected the five keys sleep, heat, powder, gas, total, all at least 0, total at least heat + powder + gas (%d); got %s" % [
		sum, str(t.timings_us)]
	return H.result("tick_timings_keys", ok, msg)


static func _test_reports_overflow() -> Dictionary:
	## A tick in which a cell cannot take what the gas pass offers reports
	## it: (8, 8) holds six body portions and no gas, a free cell of the sky
	## body with a deficit, and pooling finds it has no slot for the pool's
	## air: one overflow (gas design 4.2, one count per ineligible deficit
	## cell) and the message "tick 0: 1 portion overflows"; nothing is added
	## to the cell, which keeps its six slots. Break: drop the message.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	var full := w.idx(8, 8)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL and cell != full:
			w.add_portion(cell, H.AIR, ONE, CellWorld.OWNER_GAS)
	for k in range(CellWorld.SLOTS):
		w.add_portion(full, H.IRON, ONE / 100, CellWorld.OWNER_BODY_BASE + k)
	w.reset_energy_ambient(p)
	var t := CellTick.new(w, p, v)
	t.run_tick()
	var ok := w.overflow_count == 1 and t.messages.has("tick 0: 1 portion overflows") and w.count[full] == CellWorld.SLOTS
	var msg := "expected overflow 1, the message \"tick 0: 1 portion overflows\" and (8,8) still at six slots; got overflow %d, messages %s, count %d" % [
		w.overflow_count, str(t.messages), w.count[full]]
	return H.result("tick_reports_overflow", ok, msg)


static func _subs() -> PackedInt32Array:
	## Every substance of the fixture props, for the conservation sums.
	return PackedInt32Array([H.AIR, H.SAND, H.ASH, H.WATER, H.STEAM, H.IRON, H.GRAVEL])


static func _run_booked(t: CellTick, ticks: int) -> Dictionary:
	## Runs ticks and books, per substance of the fixture, what the inputs
	## added (from the tick's log), what the gas ledger says left through
	## the sky (net, and the gross left on its own) and what the spawn
	## requests carried out of the world (begin_tick clears them, so each
	## tick's are counted as they appear);
	## for the energy the same three plus the heat pass's four ledgers. The
	## identities (T2), exact to the quantum:
	##   amount(after) == amount(before) + inputs - net - spawned
	##   energy(after) == energy(before) + inputs + burner_in - burner_out
	##                    + boundary_in - boundary_out - energy_net - spawned
	## Returns both sides per substance and for the energy, with the request
	## and overflow counts and the booked totals.
	var w := t.world
	var subs := _subs()
	var before := {}
	var inputs := {}
	var net := {}
	var left := {}
	var spawned := {}
	for s in subs:
		before[s] = H.total_amount(w, s)
		inputs[s] = 0
		net[s] = 0
		left[s] = 0
		spawned[s] = 0
	var e_before := H.total_energy(w)
	var e_inputs := 0
	var e_net := 0
	var e_spawned := 0
	var e_heat := 0
	var requests := 0
	var overflows := 0
	var logged := t.inputs.size()
	for _i in range(ticks):
		t.run_tick()
		overflows += w.overflow_count
		for r in w.spawn_requests:
			var s: int = r["substance"]
			spawned[s] = int(spawned[s]) + int(r["amount"])
			e_spawned += int(r["energy"])
			requests += 1
		for s in subs:
			net[s] = int(net[s]) + t.gas.ledger.net(s)
			left[s] = int(left[s]) + int(t.gas.ledger.left.get(s, 0))
		e_net += t.gas.ledger.energy_net()
		e_heat += t.heat.burner_energy_in - t.heat.burner_energy_out + t.heat.boundary_energy_in - t.heat.boundary_energy_out
	for k in range(logged, t.inputs.size()):
		var e: Dictionary = t.inputs[k]
		if String(e.get("type", "paint")) != "paint":
			continue
		var s: int = e["substance"]
		inputs[s] = int(inputs[s]) + int(e["amount"])
		e_inputs += int(e["energy"])
	var expected := {}
	var got := {}
	for s in subs:
		expected[s] = int(before[s]) + int(inputs[s]) - int(net[s]) - int(spawned[s])
		got[s] = H.total_amount(w, s)
	return {
		"expected": expected, "got": got,
		"e_expected": e_before + e_inputs + e_heat - e_net - e_spawned, "e_got": H.total_energy(w),
		"requests": requests, "overflows": overflows, "inputs": inputs, "net": net, "left": left, "spawned": spawned,
		"e_inputs": e_inputs, "e_heat": e_heat, "e_net": e_net, "e_spawned": e_spawned,
	}


static func _books_hold(books: Dictionary) -> bool:
	## Whether every identity of _run_booked holds.
	for s in _subs():
		if int(books["expected"][s]) != int(books["got"][s]):
			return false
	return int(books["e_expected"]) == int(books["e_got"])


static func _books_text(books: Dictionary) -> String:
	## The identities' two sides, for a result message: every substance that
	## is off, or "amounts exact", then the energy.
	var parts := PackedStringArray()
	for s in _subs():
		var e: int = books["expected"][s]
		var g: int = books["got"][s]
		if e != g:
			parts.append("substance %d expected %d got %d" % [s, e, g])
	if parts.is_empty():
		parts.append("amounts exact")
	parts.append("energy expected %d got %d (inputs %d, heat %d, sky net %d, spawned %d), %d requests, %d overflows" % [
		int(books["e_expected"]), int(books["e_got"]), int(books["e_inputs"]), int(books["e_heat"]),
		int(books["e_net"]), int(books["e_spawned"]), int(books["requests"]), int(books["overflows"])])
	return "; ".join(parts)


static func _sealed_mixed_scene(burner: bool) -> CellTick:
	## A 16x16 iron vessel with its former sky cells opened (the gas field
	## reads kinds from the mask, so the air is one sealed body with no sky,
	## pooled to its mean) and its sky and boundary lists emptied, so nothing
	## leaves but through spawn requests and nothing enters but through the
	## burner: full of air, a sand slab at 573 K over ash, a gravel column, a
	## half-water cell (handoff with room), a closed water cell holding steam
	## (trap) and a steam puff at 423 K.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in v.sky_cells:
		w.mask[cell] = CellWorld.MASK_OPEN
	v.sky_cells = PackedInt32Array()
	v.boundary_cells = PackedInt32Array()
	H.fill_air(w, p)
	for x in range(4, 12):
		w.add_portion(w.idx(x, 2), H.SAND, ONE, CellWorld.OWNER_POWDER)
		w.add_portion(w.idx(x, 3), H.ASH, ONE * 7 / 10, CellWorld.OWNER_POWDER)
	for y in range(4, 8):
		w.add_portion(w.idx(8, y), H.GRAVEL, ONE, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(6, 12), H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.add_portion(w.idx(9, 12), H.WATER, ONE, CellWorld.OWNER_LIQUID)
	w.add_portion(w.idx(9, 12), H.STEAM, ONE * 3 / 10, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(5, 9), H.STEAM, ONE, CellWorld.OWNER_GAS)
	w.reset_energy_ambient(p)
	for x in range(4, 12):
		_heat_to(w, p, w.idx(x, 2), 573)
	_heat_to(w, p, w.idx(5, 9), 423)
	var t := CellTick.new(w, p, v)
	t.heat.burner_on = burner
	return t


static func _test_conserves_matter_and_energy() -> Dictionary:
	## T2 at unit scale: over 300 ticks of the sealed mixed scene (one body
	## of air with no sky, pooled to its mean every tick it is out of band)
	## every substance's amount and the total energy change only through the
	## spawn requests, and in a second 100-tick run also through the burner's
	## ledger; both identities of _run_booked hold to the quantum, and at
	## least one spawn request is credited back. Break: drop the energy from
	## a hand-off, move a spawn request's amount twice, or book the burner
	## without writing the cell.
	var cold := _run_booked(_sealed_mixed_scene(false), 300)
	var hot := _run_booked(_sealed_mixed_scene(true), 100)
	var ok := _books_hold(cold) and _books_hold(hot) and int(cold["requests"]) > 0
	var msg := ("expected the amount and energy identities exact over 300 ticks with the burner off and 100 "
		+ "with it on, and at least one spawn request credited back; got burner off: %s; burner on: %s") % [
			_books_text(cold), _books_text(hot)]
	return H.result("tick_conserves_matter_and_energy", ok, msg)


static func _sealed_air_world(size: int, p: CellProps) -> CellWorld:
	## A size x size world walled on the left, right and bottom (iron), the
	## top row the grid edge, air ONE at ambient in every open cell; used
	## with an empty Vessel, so no sky and no boundary relaxation.
	var w := CellWorld.new(size, size)
	for y in range(size):
		for x: int in [0, size - 1]:
			w.mask[w.idx(x, y)] = CellWorld.MASK_WALL
			w.wall_substance[w.idx(x, y)] = H.IRON
	for x in range(size):
		w.mask[w.idx(x, size - 1)] = CellWorld.MASK_WALL
		w.wall_substance[w.idx(x, size - 1)] = H.IRON
	H.fill_air(w, p)
	return w


static func _powder_vector(w: CellWorld) -> PackedInt64Array:
	## Powder amount per cell, for the rest check.
	var v := PackedInt64Array()
	for c in range(w.cell_count):
		v.append(w.powder_amount(c))
	return v


static func _test_settled_pile_sleeps() -> Dictionary:
	## A settled scene sleeps (P5 at scenario scale). A 4x4 sand block (its
	## cells without air) dropped from (14..17, 10..13) in a sealed 32x32 air
	## world lands on the floor and slides into a pile; it is at rest from
	## the first tick in which no powder amount changed. Within SLEEP_WINDOW
	## ticks of that rest every chunk is asleep (active_count 0 after the
	## tick's begin_tick), it stays asleep to rest + SLEEP_WINDOW + 50 and
	## the sand total is 16 * ONE exactly. Break: mark a cell a pass did not
	## change, or let a floored remainder move every tick.
	var p := H.make_props()
	var w := _sealed_air_world(32, p)
	for x in range(14, 18):
		for y in range(10, 14):
			var c := w.idx(x, y)
			var a := w.find_portion(c, H.AIR, CellWorld.OWNER_GAS)
			w.amount[c * CellWorld.SLOTS + a] = 0
			w.compact(c)
			w.add_portion(c, H.SAND, ONE, CellWorld.OWNER_POWDER)
			w.set_ambient(c, p)
	var t := CellTick.new(w, p, Vessel.new())
	var prev := _powder_vector(w)
	var rest_tick := -1
	var asleep_tick := -1
	var woke_after := -1
	var tick := 0
	while rest_tick < 0 or tick <= rest_tick + SLEEP_WINDOW + 50:
		t.run_tick()
		var cur := _powder_vector(w)
		if rest_tick < 0 and cur == prev:
			rest_tick = tick
		prev = cur
		if rest_tick >= 0:
			if t.sleep.active_count() == 0:
				if asleep_tick < 0:
					asleep_tick = tick
			elif asleep_tick >= 0 and woke_after < 0:
				woke_after = tick
		tick += 1
		if tick >= MAX_TICKS:
			break
	var sand := H.total_amount(w, H.SAND)
	var ok := (rest_tick >= 0 and asleep_tick >= 0 and asleep_tick - rest_tick <= SLEEP_WINDOW and woke_after < 0
		and sand == 16 * ONE)
	var msg := ("expected the block at rest and every chunk asleep within %d ticks of rest, staying asleep to rest + %d, "
		+ "sand %d; got rest at tick %d, asleep at tick %d (%d after rest), woke again at %d, active %d/%d at tick %d, "
		+ "sand %d") % [
			SLEEP_WINDOW, SLEEP_WINDOW + 50, 16 * ONE, rest_tick, asleep_tick, asleep_tick - rest_tick, woke_after,
			t.sleep.active_count(), t.sleep.chunk_count, tick, sand]
	return H.result("tick_settled_pile_sleeps", ok, msg)


static func _paint_sand_blob(t: CellTick, cx: int, cy: int) -> void:
	## The thin pour's paint, the sandbox's 3x3 blob without the flow out:
	## every in-bounds non-wall cell within one of (cx, cy) is filled by
	## _fill_sand and marked.
	var w := t.world
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var x := cx + dx
			var y := cy + dy
			if not w.in_bounds(x, y):
				continue
			var cell := w.idx(x, y)
			if w.mask[cell] == CellWorld.MASK_WALL:
				continue
			_fill_sand(w, t.props, cell)
			t.sleep.mark_cell(cell)


static func _fill_sand(w: CellWorld, p: CellProps, cell: int) -> void:
	## Fills one open cell with sand as the paint fixture does: every gas
	## portion keeps
	##   keep = mul_div(R_MIN_Q, tau, C)   FRAC (52_428 for air ONE at ambient)
	## of itself, (amount * keep) >> 20, the pore gas a filled cell holds at
	## its pressure (ruling R23), and the rest is discarded (the fixture need
	## not conserve during painting: the sandbox pushes that share into the
	## cells around); then the cell is compacted, takes sand equal to its
	## room and is set to ambient for what it then holds.
	var keep := FixedMath.mul_div(CellWorld.R_MIN_Q, GasField.tau_of(w, cell, p), GasField.capacity_of(w, cell, p))
	var base := cell * CellWorld.SLOTS
	for s in range(w.count[cell]):
		if w.owner[base + s] == CellWorld.OWNER_GAS:
			w.amount[base + s] = (w.amount[base + s] * keep) >> FixedMath.FRAC_SHIFT
	w.compact(cell)
	var r := w.room(cell)
	if r > 0:
		w.add_portion(cell, H.SAND, r, CellWorld.OWNER_POWDER)
	w.set_ambient(cell, p)


static func _test_conserves_through_sky() -> Dictionary:
	## Gas design 4.2 at tick level: with the sky open, what the world loses
	## is exactly what the ledger books. The 96x72 vessel full of air with a
	## steam puff of ONE at 423 K at (48, 50), the vessel's boundary list
	## emptied (the heat pass relaxes nothing toward ambient) and its sky
	## list kept, the burner off. Over 100 ticks the identities of
	## _run_booked hold to the quantum for every substance and the energy,
	## and at least nine tenths of the steam is booked as left through the
	## sky (steam_left * 10 >= 9 * steam0). Break: skip the ledger on the
	## exit path of pooling, or on the sky reset.
	var t := _vessel_scene(96, 72)
	var w := t.world
	var puff := w.idx(48, 50)
	w.add_portion(puff, H.STEAM, ONE, CellWorld.OWNER_GAS)
	w.set_ambient(puff, t.props)
	_heat_to(w, t.props, puff, 423)
	t.vessel.boundary_cells = PackedInt32Array()
	var steam0 := H.total_amount(w, H.STEAM)
	var books := _run_booked(t, 100)
	var steam_left: int = books["left"][H.STEAM]
	var ok := _books_hold(books) and steam_left * 10 >= 9 * steam0
	var msg := ("expected the amount and energy identities exact over 100 ticks and at least nine tenths of the "
		+ "steam %d booked as left through the sky; got %s; steam left %d, steam still in the world %d") % [
			steam0, _books_text(books), steam_left, H.total_amount(w, H.STEAM)]
	return H.result("tick_conserves_through_sky", ok, msg)


static func _test_thin_pour_sleeps() -> Dictionary:
	## Gas design section 6's thin-pour gate: the vessel full of air with 3x3
	## sand blobs painted at the centres x in 20, 23, ..., 74 and y in 60,
	## 63, 66 (a slab 57 wide and 9 tall over the oval's floor, cut by its
	## walls: 475 cells), each blob cell full of sand with its pore gas. The
	## slab's middle falls into the three rows of room beneath it; it is at
	## rest from the first tick in which no powder amount changed. Within
	## SLEEP_WINDOW ticks of rest every chunk is asleep (active_count 0 after
	## the tick's begin_tick), it stays asleep to rest + SLEEP_WINDOW + 50
	## and the sand total is unchanged. The gas pass's microseconds are
	## recorded in the message (the maximum of every tick, the first with
	## its field build included, and the maximum over the ticks after it)
	## and not asserted: the perf probe tests/perf/gas_probe.gd is the gate
	## of record for them (ruling R26). Break: let a filled cell keep no
	## pore gas and drop the links' PRESSURE_EPS_Q check.
	var t := _vessel_scene(96, 72)
	for cx in range(20, 76, 3):
		for cy in range(60, 67, 3):
			_paint_sand_blob(t, cx, cy)
	var w := t.world
	var sand0 := H.total_amount(w, H.SAND)
	var prev := _powder_vector(w)
	var rest_tick := -1
	var asleep_tick := -1
	var woke_after := -1
	var max_gas_us := 0
	var max_gas_tick := -1
	var later_gas_us := 0
	var later_gas_tick := -1
	var tick := 0
	while rest_tick < 0 or tick <= rest_tick + SLEEP_WINDOW + 50:
		t.run_tick()
		var gas_us: int = t.timings_us["gas"]
		if gas_us > max_gas_us:
			max_gas_us = gas_us
			max_gas_tick = tick
		if tick > 0 and gas_us > later_gas_us:
			later_gas_us = gas_us
			later_gas_tick = tick
		var cur := _powder_vector(w)
		if rest_tick < 0 and cur == prev:
			rest_tick = tick
		prev = cur
		if rest_tick >= 0:
			if t.sleep.active_count() == 0:
				if asleep_tick < 0:
					asleep_tick = tick
			elif asleep_tick >= 0 and woke_after < 0:
				woke_after = tick
		tick += 1
		if tick >= MAX_TICKS:
			break
	var sand1 := H.total_amount(w, H.SAND)
	var ok := (rest_tick >= 0 and asleep_tick >= 0 and asleep_tick - rest_tick <= SLEEP_WINDOW
		and woke_after < 0 and sand1 == sand0)
	var msg := ("expected the slab at rest and every chunk asleep within %d ticks of rest, staying asleep to rest + %d "
		+ "and sand %d unchanged (gas microseconds recorded, not asserted: the perf probe is their gate); got rest at "
		+ "tick %d, asleep at tick %d (%d after rest), woke again at %d, active %d/%d at tick %d, sand %d, max gas %d us "
		+ "at tick %d (after the first tick %d us at tick %d)") % [
			SLEEP_WINDOW, SLEEP_WINDOW + 50, sand0, rest_tick, asleep_tick, asleep_tick - rest_tick,
			woke_after, t.sleep.active_count(), t.sleep.chunk_count, tick, sand1, max_gas_us, max_gas_tick,
			later_gas_us, later_gas_tick]
	return H.result("tick_thin_pour_sleeps", ok, msg)


static func _test_steam_puff_sleeps() -> Dictionary:
	## Gas design section 6's steam-puff gate: the vessel full of air with
	## steam ONE queued as a gas event for tick 0 at (48, 50), at ambient.
	## The puff rises in whole-cell steps and leaves through the sky; the
	## world's steam total is at or below STEAM_GONE_Q from the leave tick,
	## under 60. Within SLEEP_WINDOW ticks of leaving every chunk is asleep,
	## and it stays asleep to leave + SLEEP_WINDOW + 50. The gas pass's
	## microseconds are recorded in the message and not asserted (ruling
	## R26). Break: drop the sky reset's mark condition (the top chunks never
	## sleep), or revisit risen parcels in the sweep.
	var t := _vessel_scene(96, 72)
	var w := t.world
	t.apply_inputs([_event(0, w.idx(48, 50), H.STEAM, ONE, CellWorld.OWNER_GAS)])
	var leave_tick := -1
	var asleep_tick := -1
	var woke_after := -1
	var max_gas_us := 0
	var max_gas_tick := -1
	var later_gas_us := 0
	var later_gas_tick := -1
	var tick := 0
	while leave_tick < 0 or tick <= leave_tick + SLEEP_WINDOW + 50:
		t.run_tick()
		var gas_us: int = t.timings_us["gas"]
		if gas_us > max_gas_us:
			max_gas_us = gas_us
			max_gas_tick = tick
		if tick > 0 and gas_us > later_gas_us:
			later_gas_us = gas_us
			later_gas_tick = tick
		if leave_tick < 0 and H.total_amount(w, H.STEAM) <= STEAM_GONE_Q:
			leave_tick = tick
		if leave_tick >= 0:
			if t.sleep.active_count() == 0:
				if asleep_tick < 0:
					asleep_tick = tick
			elif asleep_tick >= 0 and woke_after < 0:
				woke_after = tick
		tick += 1
		if tick >= MAX_TICKS:
			break
	var ok := (leave_tick >= 0 and leave_tick < 60 and asleep_tick >= 0 and asleep_tick - leave_tick <= SLEEP_WINDOW
		and woke_after < 0)
	var msg := ("expected the steam gone (total at most %d) before tick 60, every chunk asleep within %d ticks of that, "
		+ "staying asleep to leave + %d (gas microseconds recorded, not asserted: the perf probe is their gate); got "
		+ "steam gone at tick %d, asleep at tick %d (%d after leaving), woke again at %d, active %d/%d at tick %d, steam "
		+ "left in the world %d, max gas %d us at tick %d (after the first tick %d us at tick %d)") % [
			STEAM_GONE_Q, SLEEP_WINDOW, SLEEP_WINDOW + 50, leave_tick, asleep_tick, asleep_tick - leave_tick, woke_after,
			t.sleep.active_count(), t.sleep.chunk_count, tick, H.total_amount(w, H.STEAM),
			max_gas_us, max_gas_tick, later_gas_us, later_gas_tick]
	return H.result("tick_steam_puff_sleeps", ok, msg)


static func _test_hash_repeats() -> Dictionary:
	## T4: two fresh vessels with fill_air and the same four-column pour
	## inputs give equal state_hash after 50 ticks, and the hash is not the
	## fresh world's (the run moved the grains). Break: read wall time or an
	## engine RNG in a pass.
	var a := _pairs_scene()
	var b := _pairs_scene()
	var fresh := a.world.state_hash()
	for _i in range(50):
		a.run_tick()
		b.run_tick()
	var ha := a.world.state_hash()
	var hb := b.world.state_hash()
	var ok := ha == hb and ha != fresh
	var msg := "expected equal hashes after 50 ticks, unlike the fresh world's %d; got %d and %d (%s)" % [
		fresh, ha, hb, _world_diff(a.world, b.world)]
	return H.result("tick_hash_repeats", ok, msg)


static func _sleep_exact_case(burner: bool, ticks: int) -> Dictionary:
	## The wide pour, with a burner event at tick 0 when burner is set, run
	## ticks ticks as a (sleeping) and as b (sleep.mark_all() before every
	## tick); returns both hashes and whether a had a tick where the hash
	## changed while fewer than all chunks were active (hashed only until
	## seen).
	var a := _wide_burner_scene() if burner else _wide_scene()
	var b := _wide_burner_scene() if burner else _wide_scene()
	var guard := false
	var prev := a.world.state_hash()
	for _i in range(ticks):
		a.run_tick()
		b.sleep.mark_all()
		b.run_tick()
		if guard:
			continue
		var h := a.world.state_hash()
		guard = H.slept_while_changing(a.sleep, prev, h)
		prev = h
	return {"a": a.world.state_hash(), "b": b.world.state_hash(), "guard": guard, "diff": _world_diff(a.world, b.world)}


static func _test_sleep_exact() -> Dictionary:
	## P5: the wide pour run with sleep.mark_all() before every tick (every
	## chunk visited by every pass) gives the same state_hash as the run
	## that lets chunks sleep, with the burner off over 50 ticks and with a
	## burner event at tick 0 over 20 ticks (the burner's heat reaches
	## every chunk within about ten ticks, measured, so the overlap of
	## sleeping and change is in the first ticks and 20 cover it): a chunk
	## asleep is a chunk whose visit would have changed nothing. Vacuity
	## guard: each sleeping run had a tick where the hash changed while
	## fewer than all chunks were active. Break: let a pass move a quantum
	## in a visited chunk without marking it.
	var off := _sleep_exact_case(false, 50)
	var on := _sleep_exact_case(true, 20)
	var ok := (int(off["a"]) == int(off["b"]) and bool(off["guard"])
		and int(on["a"]) == int(on["b"]) and bool(on["guard"]))
	var msg := ("expected equal hashes sleeping and all-awake after 50 ticks with the burner off and 20 with it on, each "
		+ "sleeping run partly asleep while still changing; got burner off %d and %d (%s, guard %s), burner on %d and "
		+ "%d (%s, guard %s)") % [
			int(off["a"]), int(off["b"]), str(off["diff"]), str(off["guard"]), int(on["a"]), int(on["b"]),
			str(on["diff"]), str(on["guard"])]
	return H.result("tick_sleep_exact", ok, msg)


static func _loaded_continuation(part: CellTick, save_tick: int, end_tick: int, leave_out: String = "") -> Dictionary:
	## Runs part to save_tick, loads its save by the suites' one loader
	## (LiquidTestHelpers.loaded: the world copied by copy_from into a new
	## world under a new CellTick, a fresh sleep tracker and fresh passes,
	## the vessel rebuilt from the copied mask, given the save's scalars,
	## tick_index and run_seed, the heat pass's dials, burner_on,
	## burner_temperature_q and substeps, and, as that loader carries
	## them for every suite, pending_spigot and the events not yet due
	## (none stands in these scenes); the save as P6 has it as built:
	## the arrays plus the tick's scalar state; the final review's ruling of
	## 2026-11-01 and its minor closed 2026-11-02), and runs that to
	## end_tick. leave_out names a dial left at the fresh tick's default
	## instead, a case's Break: "burner" leaves the burner off, "substeps"
	## leaves substeps at 1. Returns the hashes of the save, the load and the end, whether
	## the continuation had a tick where the hash changed while fewer than
	## all chunks were active, its tick_index and the loaded world.
	for _i in range(save_tick):
		part.run_tick()
	var saved := part.world.state_hash()
	var c := L.loaded(part, leave_out)
	var loaded := c.world
	var load_hash := loaded.state_hash()
	var loaded_guard := _run_partly_asleep(c, end_tick - save_tick)
	return {"saved": saved, "load": load_hash, "end": loaded.state_hash(), "loaded_guard": loaded_guard,
		"tick_index": c.tick_index, "world": loaded}


static func _save_load_case(whole: CellTick, part: CellTick, save_tick: int, end_tick: int) -> Dictionary:
	## Runs whole to end_tick and part as a _loaded_continuation from
	## save_tick with every dial restored. Returns the hashes of the
	## save, the load and both ends, whether each run had a tick where the
	## hash changed while fewer than all chunks were active, and where the
	## ends differ.
	var whole_guard := _run_partly_asleep(whole, end_tick)
	var r := _loaded_continuation(part, save_tick, end_tick)
	return {"whole": whole.world.state_hash(), "saved": r["saved"], "load": r["load"], "end": r["end"],
		"whole_guard": whole_guard, "loaded_guard": r["loaded_guard"], "tick_index": r["tick_index"],
		"diff": _world_diff(whole.world, r["world"])}


static func _case_holds(r: Dictionary, end_tick: int) -> bool:
	## Whether a _save_load_case loaded as saved, ended as the whole run,
	## ran to end_tick and both runs were partly asleep while changing.
	return (int(r["load"]) == int(r["saved"]) and int(r["end"]) == int(r["whole"])
		and int(r["tick_index"]) == end_tick and bool(r["whole_guard"]) and bool(r["loaded_guard"]))


static func _case_text(r: Dictionary) -> String:
	## A _save_load_case for a result message.
	return "saved %d loaded %d, end %d against whole %d (%s), tick_index %d, guards whole %s loaded %s" % [
		int(r["saved"]), int(r["load"]), int(r["end"]), int(r["whole"]), str(r["diff"]),
		int(r["tick_index"]), str(r["whole_guard"]), str(r["loaded_guard"])]


static func _test_save_load_mid_run() -> Dictionary:
	## P6 mid-flight: the wide pour saved at tick 2 (grains falling, carries
	## set), the same pour with a burner event at tick 0 saved at tick 2
	## (the burner on, the floor warming) and the wide puff saved at tick 3
	## (gas in flight), each copied into a new world under a new CellTick
	## with the save's scalars (tick_index, run_seed, the heat pass's
	## burner_on, burner_temperature_q and substeps: the tick's state outside
	## the arrays, P6 as built, the final review's ruling of 2026-11-01) and
	## run to tick 60 (shortened from 100 for the pours on 2026-11-02, the
	## suite's wall time: the grains have landed and the puff has left well
	## before, so 60 covers the settling with the vacuity guard met), hash
	## equal to the uninterrupted run; the load hashes as the
	## save. Vacuity guard: the uninterrupted run and the loaded
	## continuation each had a tick where the hash changed while fewer than
	## all chunks were active. The burner case's Break is pinned as well:
	## the same save continued with the loaded tick's burner left off (a
	## fresh heat pass) cools from tick 2 and ends at another hash. Break:
	## keep a carry in a pass instead of the world, or drop the burner from
	## the save (the cold end becomes the pinned end).
	var pour := _save_load_case(_wide_scene(), _wide_scene(), 2, 60)
	var hot := _save_load_case(_wide_burner_scene(), _wide_burner_scene(), 2, 60)
	var cold := _loaded_continuation(_wide_burner_scene(), 2, 60, "burner")
	var puff := _save_load_case(_wide_puff_scene(), _wide_puff_scene(), 3, 60)
	var cold_differs := int(cold["saved"]) == int(hot["saved"]) and int(cold["end"]) != int(hot["whole"])
	var ok := _case_holds(pour, 60) and _case_holds(hot, 60) and cold_differs and _case_holds(puff, 60)
	var msg := ("expected the three scenes loaded as saved, ending as their whole runs, partly asleep while changing, "
		+ "and the burner scene continued cold ending elsewhere; got pour: %s; burner: %s; cold saved %d end %d; "
		+ "puff: %s") % [_case_text(pour), _case_text(hot), int(cold["saved"]), int(cold["end"]), _case_text(puff)]
	return H.result("tick_save_load_mid_run", ok, msg)


static func _burner_substeps_scene() -> CellTick:
	## The 32x16 vessel with the four-column pour and a burner event at
	## tick 0, the heat pass's substeps dial at 2.
	var t := _vessel_scene(32, 16)
	t.apply_inputs(_pour_events(t.world, 0))
	t.apply_inputs([_burner_event(0, true)])
	t.heat.substeps = 2
	return t


static func _test_save_load_substeps() -> Dictionary:
	## P6: the heat pass's substeps is a dial of the tick's scalar state and
	## the save carries it with burner_on and burner_temperature_q (the
	## final review's minor of 2026-11-01, closed 2026-11-02). The 32x16
	## pour with the burner on and substeps 2, saved at tick 2 and continued
	## to tick 20 with the save's scalars, loads as it saved and hashes as
	## the uninterrupted run; the same save continued by a tick whose heat
	## pass kept the default substeps 1 ends elsewhere, which is the Break:
	## drop substeps from the save (the fresh end becomes the pinned end).
	var whole := _burner_substeps_scene()
	for _i in range(20):
		whole.run_tick()
	var kept := _loaded_continuation(_burner_substeps_scene(), 2, 20)
	var fresh := _loaded_continuation(_burner_substeps_scene(), 2, 20, "substeps")
	var whole_hash := whole.world.state_hash()
	var ok := (int(kept["load"]) == int(kept["saved"]) and int(kept["end"]) == whole_hash
		and int(kept["tick_index"]) == 20 and int(fresh["saved"]) == int(kept["saved"])
		and int(fresh["end"]) != whole_hash)
	var msg := ("expected the save at tick 2 loaded as saved and ending at the whole run's %d with substeps restored, "
		+ "tick_index 20, and ending elsewhere with substeps left at 1; got saved %d loaded %d end %d tick_index %d, "
		+ "fresh saved %d end %d") % [whole_hash, int(kept["saved"]), int(kept["load"]), int(kept["end"]),
			int(kept["tick_index"]), int(fresh["saved"]), int(fresh["end"])]
	return H.result("tick_save_load_substeps", ok, msg)


static func _test_golden_pour() -> Dictionary:
	## T4's golden scenario: the four-column pour on the 32x16 vessel, 100
	## ticks, state_hash == GOLDEN_POUR (pinned by replay, see the
	## constant). A failure here says a law changed; re-pin only with the
	## rule and the reason in the commit.
	var t := _pairs_scene()
	for _i in range(100):
		t.run_tick()
	var h := t.world.state_hash()
	var ok := h == GOLDEN_POUR
	var msg := "expected the pinned hash %d after 100 ticks of the four-column pour; got %d" % [GOLDEN_POUR, h]
	return H.result("tick_golden_pour", ok, msg)


static func _test_golden_puff() -> Dictionary:
	## T4's golden scenario: one FRAC_ONE steam puff at the 32x16 vessel's
	## centre, 60 ticks, state_hash == GOLDEN_PUFF (pinned by replay, see the
	## constant).
	var t := _puff_scene()
	for _i in range(60):
		t.run_tick()
	var h := t.world.state_hash()
	var ok := h == GOLDEN_PUFF
	var msg := "expected the pinned hash %d after 60 ticks of the centre puff; got %d" % [GOLDEN_PUFF, h]
	return H.result("tick_golden_puff", ok, msg)


static func _test_inputs_at_boundary() -> Dictionary:
	## P1: an event queued for tick 3 changes nothing before it. Two 16x16
	## vessels full of air; b gets a powder event (sand ONE at (8, 8)) for
	## tick 3 before any tick runs. Through tick 2 the hashes agree and b's
	## log is empty; at tick 3 the event applies: the hashes differ, the log
	## holds the one event stamped 3 and the world holds ONE of sand (the
	## powder pass of that tick has moved it below (8, 8)). An event for a
	## tick already run (tick 1, queued after tick 3) is dropped with a
	## message and never logged. Break: apply events as they arrive.
	var a := _vessel_scene(16, 16)
	var b := _vessel_scene(16, 16)
	var cell := b.world.idx(8, 8)
	b.apply_inputs([_event(3, cell, H.SAND, ONE, CellWorld.OWNER_POWDER)])
	for _i in range(3):
		a.run_tick()
		b.run_tick()
	var same_through_2 := a.world.state_hash() == b.world.state_hash()
	var log_empty := b.inputs.is_empty()
	a.run_tick()
	b.run_tick()
	var differs_at_3 := a.world.state_hash() != b.world.state_hash()
	var logged := b.inputs.size() == 1 and int(b.inputs[0]["tick"]) == 3 and int(b.inputs[0]["cell"]) == cell
	var sand_there := H.total_amount(b.world, H.SAND) == ONE and H.total_amount(a.world, H.SAND) == 0
	b.apply_inputs([_event(1, cell, H.STEAM, ONE, CellWorld.OWNER_GAS)])
	b.run_tick()
	var dropped := false
	for m in b.messages:
		if m.contains("dropped"):
			dropped = true
	var not_logged := b.inputs.size() == 1
	var ok := same_through_2 and log_empty and differs_at_3 and logged and sand_there and dropped and not_logged
	var msg := ("expected equal hashes through tick 2 with an empty log, different hashes after tick 3 with the one "
		+ "event logged at tick 3 and ONE of sand in b's world alone, then a late event dropped with a message and not logged; got "
		+ "equal through 2 %s, log empty %s, differs at 3 %s, logged %s (log %s), sand %s, dropped %s (messages %s), "
		+ "log still one %s") % [
			str(same_through_2), str(log_empty), str(differs_at_3), str(logged), str(b.inputs), str(sand_there),
			str(dropped), str(b.messages), str(not_logged)]
	return H.result("tick_inputs_at_boundary", ok, msg)


static func _test_powder_input_law() -> Dictionary:
	## The sandbox's displacement law in quanta (ruling R23, R1): a powder
	## event on an open cell of air ONE at ambient, applied through
	## _apply_due so no pass runs after it, keeps
	##   keep   = mul_div(R_MIN_Q, tau, C) = mul_div(52_428, ONE, ONE) = 52_428   FRAC (tau and C are ONE at ambient with room ONE)
	##   leaves = ONE - keep = 996_148                                          FRAC
	##   share  = ((ONE * leaves) >> 20) / 4 targets = 249_037, no remainder    FRAC
	## so each 4-neighbour's air becomes ONE + 249_037 = 1_297_613 and the
	## cell keeps 52_428, then takes sand min(amount, room) = ONE with
	## ambient_energy_of(ONE, sand) = 2_400_251 (the full-cell creation
	## figure). Energy follows the moved air by the fine chain, so the five
	## cells' energy sums to 5 * 1378 + 2_400_251 = 2_407_141 exactly, each
	## neighbour's energy above its 1378; the log holds the applied event
	## with that energy; the cell and its neighbours are marked. Break: add
	## the sand before displacing, or skip the keep.
	var t := _vessel_scene(16, 16)
	var w := t.world
	var c := w.idx(8, 8)
	var around: Array[int] = [w.idx(8, 7), w.idx(8, 9), w.idx(7, 8), w.idx(9, 8)]
	t.apply_inputs([_event(0, c, H.SAND, ONE, CellWorld.OWNER_POWDER)])
	t._apply_due()
	var air_kept := H.gas_of(w, 8, 8, H.AIR)
	var sand := w.find_portion(c, H.SAND, CellWorld.OWNER_POWDER)
	var sand_amount := 0 if sand < 0 else w.amount[c * CellWorld.SLOTS + sand]
	var neighbours_ok := true
	var energy_sum := w.energy[c]
	var marked := t.sleep.changed[t.sleep.chunk_of(c)] == 1
	var got_air := PackedInt64Array()
	for nb in around:
		var q := H.gas_of(w, w.cell_x(nb), w.cell_y(nb), H.AIR)
		got_air.append(q)
		neighbours_ok = neighbours_ok and q == ONE + 249_037 and w.energy[nb] > 1378
		energy_sum += w.energy[nb]
		marked = marked and t.sleep.changed[t.sleep.chunk_of(nb)] == 1
	var logged := (t.inputs.size() == 1 and int(t.inputs[0]["amount"]) == ONE
		and int(t.inputs[0]["energy"]) == 2_400_251 and int(t.inputs[0]["tick"]) == 0)
	var ok := (air_kept == 52_428 and sand_amount == ONE and neighbours_ok and energy_sum == 2_407_141
		and logged and marked)
	var msg := ("expected air 52_428 kept, sand %d, each neighbour air 1_297_613 above 1378 energy, the five cells' "
		+ "energy 2_407_141, the event logged with energy 2_400_251 at tick 0, all marked; got air %d, sand %d, "
		+ "neighbours air %s (ok %s), energy sum %d, log %s, marked %s") % [
			ONE, air_kept, sand_amount, str(got_air), str(neighbours_ok), energy_sum, str(t.inputs), str(marked)]
	return H.result("tick_powder_input_law", ok, msg)


static func _test_gas_input_law() -> Dictionary:
	## A gas event adds its quantity with add_with_energy at
	## ambient_energy_of(amount, sub), applied through _apply_due: steam ONE
	## on a cell of air ONE at ambient has thermal_mass_of(ONE, steam) =
	## (mass 629 * 524_288) >> 20 = 314 and e_full = e_ambient(314) =
	## floor(314 * 293 / 64) = 1437, so the cell's energy is 1378 + 1437 =
	## 2815 with air ONE and steam ONE, the log holds the event with energy
	## 1437 and the chunk is marked. Break: add the quantity without its
	## energy.
	var t := _vessel_scene(16, 16)
	var w := t.world
	var c := w.idx(8, 8)
	t.apply_inputs([_event(0, c, H.STEAM, ONE, CellWorld.OWNER_GAS)])
	t._apply_due()
	var steam := H.gas_of(w, 8, 8, H.STEAM)
	var air := H.gas_of(w, 8, 8, H.AIR)
	var logged := t.inputs.size() == 1 and int(t.inputs[0]["energy"]) == 1437 and int(t.inputs[0]["amount"]) == ONE
	var marked := t.sleep.changed[t.sleep.chunk_of(c)] == 1
	var ok := steam == ONE and air == ONE and w.energy[c] == 2815 and logged and marked
	var msg := "expected steam %d, air %d, energy 2815, the event logged with energy 1437, the chunk marked; got steam %d, air %d, energy %d, log %s, marked %s" % [
		ONE, ONE, steam, air, w.energy[c], str(t.inputs), str(marked)]
	return H.result("tick_gas_input_law", ok, msg)


static func _test_burner_input_law() -> Dictionary:
	## P1 for the burner: a burner event (type burner, on true) queued for
	## tick 3 on the 16x16 vessel full of air changes nothing at ticks 0 to
	## 2 (hash equal to the input-free run, burner_on false, nothing booked
	## as burner_energy_in, an empty log); from tick 3 burner_on is true,
	## the heat ledger books burner_energy_in > 0 (the iron burner cells
	## rise toward 800 K), the hash differs and the log holds the one event
	## stamped 3 with type burner and on true. Break: flip heat.burner_on
	## from the sandbox key instead of queueing the event.
	var a := _vessel_scene(16, 16)
	var b := _vessel_scene(16, 16)
	b.apply_inputs([_burner_event(3, true)])
	var booked_early := 0
	for _i in range(3):
		a.run_tick()
		b.run_tick()
		booked_early += b.heat.burner_energy_in
	var same_through_2 := a.world.state_hash() == b.world.state_hash()
	var off_through_2 := not b.heat.burner_on and booked_early == 0 and b.inputs.is_empty()
	a.run_tick()
	b.run_tick()
	var booked_at_3 := b.heat.burner_energy_in
	var on_at_3 := b.heat.burner_on and booked_at_3 > 0 and a.world.state_hash() != b.world.state_hash()
	var logged := (b.inputs.size() == 1 and String(b.inputs[0]["type"]) == "burner" and bool(b.inputs[0]["on"])
		and int(b.inputs[0]["tick"]) == 3)
	var ok := same_through_2 and off_through_2 and on_at_3 and logged
	var msg := ("expected equal hashes, burner off, nothing booked and an empty log through tick 2, then burner on with "
		+ "energy booked and a different hash at tick 3 with the event logged; got equal through 2 %s, off through 2 %s "
		+ "(booked %d), on at 3 %s (booked %d), log %s") % [
			str(same_through_2), str(off_through_2), booked_early, str(on_at_3), booked_at_3, str(b.inputs)]
	return H.result("tick_burner_input_law", ok, msg)


static func _full_blob_scene() -> CellTick:
	## The 16x16 vessel full of air with six of the nine cells of the 3x3
	## blob around (8, 8) already full of sand (x 7 to 9, rows 7 and 8),
	## filled as the paint fixture fills them; the bottom row (7 to 9, 9)
	## holds air alone.
	var t := _vessel_scene(16, 16)
	for y in range(7, 9):
		for x in range(7, 10):
			_fill_sand(t.world, t.props, t.world.idx(x, y))
	return t


static func _test_input_log_complete() -> Dictionary:
	## The replay record is complete (P1): a drag of nine powder events for
	## tick 0 over the 3x3 blob of _full_blob_scene logs all nine, six with
	## amount 0 (no room: they add nothing and do not shape the blob) and
	## three with amount ONE; a second world built the same way that
	## replays that log as its events hashes equal to the first after 5
	## ticks, both unlike the fresh world's hash. The same promise with a
	## solver attached, for a log holding every event type the tick then
	## accepts (liquid paint and spigot events beside these), is
	## inputs_log_complete_with_liquids in test_liquid_inputs.gd (plan Task
	## 15). Break: skip the log for an event that added nothing, or let a
	## full cell shape the blob.
	var a := _full_blob_scene()
	var fresh := a.world.state_hash()
	var drag: Array = []
	for y in range(7, 10):
		for x in range(7, 10):
			drag.append(_event(0, a.world.idx(x, y), H.SAND, ONE, CellWorld.OWNER_POWDER))
	a.apply_inputs(drag)
	for _i in range(5):
		a.run_tick()
	var zeros := 0
	var ones := 0
	var stamped := 0
	for e in a.inputs:
		if int(e["amount"]) == 0:
			zeros += 1
		elif int(e["amount"]) == ONE:
			ones += 1
		if int(e["tick"]) == 0:
			stamped += 1
	var b := _full_blob_scene()
	b.apply_inputs(a.inputs.duplicate(true))
	for _i in range(5):
		b.run_tick()
	var ha := a.world.state_hash()
	var hb := b.world.state_hash()
	var ok := (a.inputs.size() == 9 and zeros == 6 and ones == 3 and stamped == 9 and ha == hb and ha != fresh
		and b.inputs.size() == 9)
	var msg := ("expected nine logged events at tick 0, six with amount 0 and three with ONE, the replay's hash equal "
		+ "to the run's and unlike the fresh %d; got %d logged (%d zeros, %d ones, %d at tick 0), hashes %d and %d "
		+ "(%s), replay logged %d") % [
			fresh, a.inputs.size(), zeros, ones, stamped, ha, hb, _world_diff(a.world, b.world), b.inputs.size()]
	return H.result("tick_input_log_complete", ok, msg)


static func _refused_scene() -> Dictionary:
	## The 16x16 vessel full of air with two more powders authored after the
	## fixture's seven (chalk and salt, sand's figures) and the cell (8, 8)
	## holding six portions, every slot taken: air ONE and steam ONE / 16
	## (gas, no room taken) and sand, ash, gravel and chalk at ONE / 16 each
	## (room 3 * ONE / 4 = 786_432), each entered at ambient_energy_of.
	## Returns the tick, the cell and salt's id.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var chalk := p.add_ppm("Chalk", SubstanceDef.Phase.POWDER, 2_500_000, 200_000, 300_000, 10_000_000,
		Color(0.9, 0.9, 0.85), 1_000_000)
	var salt := p.add_ppm("Salt", SubstanceDef.Phase.POWDER, 2_500_000, 200_000, 300_000, 10_000_000,
		Color(0.95, 0.95, 0.95), 1_000_000)
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	var cell := w.idx(8, 8)
	var sixteenth := ONE / 16
	w.add_with_energy(cell, H.STEAM, sixteenth, CellWorld.OWNER_GAS, w.ambient_energy_of(sixteenth, H.STEAM, p))
	var powders: Array[int] = [H.SAND, H.ASH, H.GRAVEL, chalk]
	for sub in powders:
		w.add_with_energy(cell, sub, sixteenth, CellWorld.OWNER_POWDER, w.ambient_energy_of(sixteenth, sub, p))
	return {"tick": CellTick.new(w, p, v), "cell": cell, "salt": salt}


static func _test_input_log_refused_add() -> Dictionary:
	## The P1 edge (the final review of 2026-11-01): a paint event refused
	## by a cell with no free slot enters nothing, and its log entry carries
	## both figures: amount 0 and energy 0, what entered, and applied_for,
	## the figure _paint_applies formed before the add (min(amount, room)),
	## which shaped the blob: the cell's gas was displaced for a fill that
	## never came. A salt event of ONE for tick 0 on the full cell of
	## _refused_scene logs amount 0, energy 0 and applied_for 786_432, and
	## the tick reports "tick 0: 1 portion overflows". The replay reading: a second
	## scene fed the log with applied_for as the event's amount hashes equal
	## to the run after 3 ticks; a third fed the log as it is (amount 0
	## shapes no blob) hashes elsewhere, which is why the log keeps both
	## figures for the recorder. Break: log the amount for applied_for, or
	## decide the blob's membership after the add.
	var run := _refused_scene()
	var a: CellTick = run["tick"]
	var cell: int = run["cell"]
	var salt: int = run["salt"]
	var fresh := a.world.state_hash()
	a.apply_inputs([_event(0, cell, salt, ONE, CellWorld.OWNER_POWDER)])
	a.run_tick()
	var overflow_reported := a.messages.has("tick 0: 1 portion overflows")
	var e: Dictionary = a.inputs[0] if a.inputs.size() == 1 else {}
	var amount := int(e.get("amount", -1))
	var energy := int(e.get("energy", -1))
	var applied_for := int(e.get("applied_for", -1))
	for _i in range(2):
		a.run_tick()
	var ha := a.world.state_hash()
	var by_figure := _refused_scene()
	var b: CellTick = by_figure["tick"]
	b.apply_inputs([_event(0, cell, salt, applied_for, CellWorld.OWNER_POWDER)])
	for _i in range(3):
		b.run_tick()
	var hb := b.world.state_hash()
	var as_logged := _refused_scene()
	var c: CellTick = as_logged["tick"]
	c.apply_inputs(a.inputs.duplicate(true))
	for _i in range(3):
		c.run_tick()
	var hc := c.world.state_hash()
	var ok := (a.inputs.size() == 1 and amount == 0 and energy == 0 and applied_for == 786_432 and overflow_reported
		and hb == ha and hc != ha and ha != fresh)
	var msg := ("expected one logged event with amount 0, energy 0 and applied_for 786_432, the message \"tick 0: 1 "
		+ "portion overflows\", the replay by applied_for hashing as the run and the replay as logged elsewhere, the "
		+ "run unlike the fresh %d; got %d logged (amount %d, energy %d, applied_for %d), messages %s, hashes run %d, "
		+ "by figure %d, as logged %d") % [fresh, a.inputs.size(), amount, energy, applied_for, str(a.messages), ha, hb, hc]
	return H.result("tick_input_log_refused_add", ok, msg)


static func _test_scratch_sized_once() -> Dictionary:
	## S5: no per-cell allocation in a pass; the scratch is sized once to the
	## world. After one tick of the 16x16 scene (256 cells, 4 chunks) the
	## heat pass's per-cell scratch (cap, energy, temp, cond, delta, stamp,
	## touched) and its next-active list, the powder pass's moved and fed
	## flags, pooling's delta and advection's column list are sized to the
	## cell count, the chunk count and the width; the gas pass's active list
	## holds the cell count and its flux list, grown once by doubling, has a
	## capacity; a second tick leaves every size the same and the flux
	## capacity at least what it was. The private members are read directly:
	## no accessor exists and the rule is about them. Break: resize a
	## scratch array at the start of every run, or shrink the flux list.
	var t := _scene()
	var w := t.world
	t.run_tick()
	var cells := w.cell_count
	var flux_capacity: int = t.gas._src.size()
	var first: Array[int] = [t.heat._cap.size(), t.heat._energy.size(), t.heat._temp.size(), t.heat._cond.size(),
		t.heat._delta.size(), t.heat._stamp.size(), t.heat._touched.size(), t.heat._next_active.size(),
		t.powder._moved.size(), t.powder._fed.size(), t.gas.pooling._delta.size(), t.gas.advection._columns.size(),
		t.gas._active_cells.size()]
	var expected: Array[int] = [cells, cells, cells, cells, cells, cells, cells, t.sleep.chunk_count, cells, cells,
		cells, w.width, cells]
	t.run_tick()
	var second: Array[int] = [t.heat._cap.size(), t.heat._energy.size(), t.heat._temp.size(), t.heat._cond.size(),
		t.heat._delta.size(), t.heat._stamp.size(), t.heat._touched.size(), t.heat._next_active.size(),
		t.powder._moved.size(), t.powder._fed.size(), t.gas.pooling._delta.size(), t.gas.advection._columns.size(),
		t.gas._active_cells.size()]
	var flux_after: int = t.gas._src.size()
	var ok := first == expected and second == expected and flux_capacity > 0 and flux_after >= flux_capacity
	var msg := ("expected the scratch sizes %s after the first and the second tick and a flux capacity above 0 kept; "
		+ "got %s then %s, flux capacity %d then %d") % [str(expected), str(first), str(second), flux_capacity, flux_after]
	return H.result("tick_scratch_sized_once", ok, msg)


static func _test_conserves_exactly() -> Dictionary:
	## T2 over the full tick with inputs: the 32x16 vessel with the burner
	## on, the four-column pour queued for ticks 0 and 30 and the centre
	## puff for ticks 0 and 50, 100 ticks. Per substance
	##   total(after) == total(before) + Σ inputs - Σ gas.ledger.net(sub) - Σ spawned
	## and the energy likewise with the inputs' energies, the heat pass's
	## four ledgers and the gas ledger, to the quantum. Break: let the sky
	## reset drop a residual, or apply an input without logging it.
	var t := _vessel_scene(32, 16)
	t.heat.burner_on = true
	t.apply_inputs(_pour_events(t.world, 0))
	t.apply_inputs(_pour_events(t.world, 30))
	t.apply_inputs([_event(0, t.world.idx(16, 8), H.STEAM, ONE, CellWorld.OWNER_GAS)])
	t.apply_inputs([_event(50, t.world.idx(16, 8), H.STEAM, ONE, CellWorld.OWNER_GAS)])
	var books := _run_booked(t, 100)
	var ok := _books_hold(books) and t.inputs.size() == 18
	var msg := "expected every amount identity and the energy identity exact over 100 ticks with 18 inputs applied; got %s, %d inputs" % [
		_books_text(books), t.inputs.size()]
	return H.result("tick_conserves_exactly", ok, msg)


static func _hot_cauldron() -> CellTick:
	## The 8x8 cauldron (LiquidTestHelpers.cauldron: the iron vessel full
	## of air at ambient with a twin attached) whose twin holds a cell of
	## hot water: eight particles of ONE / 8 at the centre of (4, 3), each
	## at 763_904, an eighth of water ONE at 373 K (energy_at(1_048_576, 373
	## * DEG) = (1_048_576 * 24_444_928) >> 22 = 6_111_232), so the build
	## closes the cell (its air is displaced), the heat pass conducts from
	## it and the apply has an edit to send; and one grain of sediment, a
	## sand particle of ONE / 8 with its ambient energy at the centre of
	## the well's floor cell (4, 6) = 52, over the floor wall (4, 7), for
	## the handoff pass to rest once an apply has uploaded the obstacle
	## mask (liquids design 7.5).
	var t := L.cauldron(8, 8)
	var twin := t.solver as LiquidTwinSolver
	var cell := t.world.idx(4, 3)
	for _i in range(8):
		L.add(twin.state, t.world.cell_x(cell) * FixedMath.POS_ONE + FixedMath.POS_ONE / 2,
			t.world.cell_y(cell) * FixedMath.POS_ONE + FixedMath.POS_ONE / 2, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 8, 763_904)
	L.add(twin.state, 4 * FixedMath.POS_ONE + FixedMath.POS_ONE / 2, 6 * FixedMath.POS_ONE + FixedMath.POS_ONE / 2, 0, 0,
		H.SAND, LiquidConstants.KIND_SEDIMENT, ONE / 8, t.world.ambient_energy_of(ONE / 8, H.SAND, t.props))
	return t


static func _hand_tick(t: CellTick, order: PackedStringArray) -> void:
	## The tick by hand with the tick's own parts in the given order after
	## the messages' clear, the world's begin and the bridge ledger's clear:
	## "build" (the bridge's build), "inputs" (the tick's input events,
	## _apply_due; left out of an order when none is queued), "sleep" (the
	## sleep flags), "heat", "powder", "gas", "handoffs" and "apply" (the
	## bridge's apply with the spigot event of the tick, formed as run_tick
	## forms it, _spigot_of_tick); tick_index advances at the end as
	## run_tick's does.
	t.messages.clear()
	t.world.begin_tick()
	t.bridge.ledger.clear()
	for part in order:
		match part:
			"build":
				t.bridge.take_readback(t.solver)
				t.bridge.build(t.sleep, t.messages)
			"inputs":
				t._apply_due()
			"sleep":
				t.sleep.begin_tick()
			"heat":
				t.heat.run(t.world, t.props, t.vessel.burner_cells, t.vessel.boundary_cells, t.sleep)
			"powder":
				t.powder.run(t.world, t.props, t.sleep, t.tick_index)
			"gas":
				t.gas.run(t.world, t.props, t.vessel.sky_cells, t.sleep)
			"handoffs":
				t.handoffs.run(t.world, t.props, t.bridge, t.sleep)
			"apply":
				t.bridge.apply(t.solver, t.tick_index, t._spigot_of_tick())
	t.tick_index += 1


static func _second_tick(order: PackedStringArray) -> CellTick:
	## The hot cauldron after tick 0 run whole with its substeps (its apply
	## uploads the obstacle mask the handoff pass reads from tick 1 on) and
	## tick 1 by hand in the given order (_hand_tick), or through run_tick
	## when the order is empty.
	var t := _hot_cauldron()
	t.run_tick()
	t.run_substeps()
	if order.is_empty():
		t.run_tick()
	else:
		_hand_tick(t, order)
	return t


static func _steamed_tick(order: PackedStringArray) -> CellTick:
	## The hot cauldron with one input queued for tick 1, steam ONE painted
	## as gas on the water's cell (4, 3) = 28: tick 0 run whole with its
	## substeps, then tick 1 by hand in the given order (_hand_tick), or
	## through run_tick when the order is empty. The water is still in cell
	## 28 at tick 1: its eight particles start at the cell's centre and fall
	## about a third of a cell in a tick's substeps (gravity 3276 a substep
	## gives 3276 * (1 + 2 + ... + 12) / 12 = 21_294 of 65_536), so the steam
	## enters a cell that holds liquid in either order.
	var t := _hot_cauldron()
	t.apply_inputs([_event(1, t.world.idx(4, 3), H.STEAM, ONE, CellWorld.OWNER_GAS)])
	t.run_tick()
	t.run_substeps()
	if order.is_empty():
		t.run_tick()
	else:
		_hand_tick(t, order)
	return t


static func _ash_well() -> CellTick:
	## The 8x8 cauldron (LiquidTestHelpers.cauldron) with a pile of ash
	## under half a cell of water, which lifts it whole at once (the lift
	## law, rulings R56 and R62: ash, density_q 524_288, is no denser than
	## the water above it, 1_048_576, and half a cell of that water
	## carries a cell of ash: 524_288 * 2^20 = 2^39 = 1_048_576 * 2^19).
	## The well's floor cell (4, 6) = 52, walls on its other three sides,
	## holds ash ONE as powder and the pore gas of a filled cell, air
	## R_MIN_Q = 52_428, at ambient: the air's mass_of is (52_428 * 1258)
	## >> 20 = 62 and its thermal mass (62 * 251_658) >> 20 = 14, the
	## ash's mass_of 524_288 and its thermal mass (524_288 * 209_715) >>
	## 20 = 104_857, and the energy (104_871 * 19_202_048) >> 22 =
	## 480_112. The gas pass reads the cell as a pile without room, of
	## capacity (R_MIN_Q * tau) >> 20 = 52_428 at tau FRAC_ONE, so its
	## air is at pressure FRAC_ONE. The cell above, (4, 5) = 44, holds
	## air ONE / 2 at ambient (mass_of (524_288 * 1258) >> 20 = 629,
	## thermal mass (629 * 251_658) >> 20 = 150, energy (150 *
	## 19_202_048) >> 22 = 686), and the twin holds at its centre four
	## water particles of ONE / 8 at rest, each with its ambient energy,
	## (131_072 * 19_202_048) >> 22 = 600_064. The build enters them as
	## water ONE / 2, which leaves the cell free for the gas (its room,
	## ONE / 2, holds its air at pressure FRAC_ONE: tau is FRAC_ONE, the
	## cell's 686 + 4 * 600_064 = 2_400_942 being the ambient energy of
	## its thermal mass, (524_438 * 19_202_048) >> 22) and makes it the
	## liquid above the pile, one that counts (R57: carrier_amount ONE / 2,
	## liquid_density 1_048_576). Every other cell is the cauldron's, air
	## ONE at ambient.
	var t := L.cauldron(8, 8)
	var twin := t.solver as LiquidTwinSolver
	var pile := t.world.idx(4, 6)
	var pool := t.world.idx(4, 5)
	t.world.amount[pile * CellWorld.SLOTS] = CellWorld.R_MIN_Q
	t.world.add_portion(pile, H.ASH, ONE, CellWorld.OWNER_POWDER)
	t.world.set_ambient(pile, t.props)
	t.world.amount[pool * CellWorld.SLOTS] = ONE / 2
	t.world.set_ambient(pool, t.props)
	for _i in range(4):
		L.add(twin.state, t.world.cell_x(pool) * FixedMath.POS_ONE + FixedMath.POS_ONE / 2,
			t.world.cell_y(pool) * FixedMath.POS_ONE + FixedMath.POS_ONE / 2, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 8,
			t.world.ambient_energy_of(ONE / 8, H.WATER, t.props))
	return t


static func _first_tick(order: PackedStringArray) -> CellTick:
	## The ash well's tick 0 by hand in the given order (_hand_tick), or
	## through run_tick when the order is empty: erosion reads no obstacle
	## mask, so the first tick shows it.
	var t := _ash_well()
	if order.is_empty():
		t.run_tick()
	else:
		_hand_tick(t, order)
	return t


static func _sole_request(w: CellWorld) -> Array:
	## [cell, substance, kind, amount, energy] of the world's only spawn
	## request; empty when it holds none or several.
	if w.spawn_requests.size() != 1:
		return []
	var r: Dictionary = w.spawn_requests[0]
	return [int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])]


static func _test_order_with_solver() -> Dictionary:
	## Liquids design 3 (steps 1 to 4, as amended by ruling R71): with a
	## solver attached run_tick is the world's begin, the ledger's clear,
	## the bridge's build, the inputs, the sleep flags, heat, powder, gas,
	## the handoffs, the bridge's apply.
	## The hot cauldron with its grain of sediment, tick 0 run whole and
	## tick 1 compared, the tick in which the handoff pass rests the grain:
	## the same sequence by hand reproduces the tick's state hash (the
	## world's folded with the solver's), and each misplaced part gives
	## another: the apply before the passes (the solver keeps the water's
	## energy where conduction lowered the cell's), the build after the
	## passes (they ran on the liquid of the tick before), the handoffs
	## after the apply (the rest's remove stays queued and the solver keeps
	## the grain's particle) and the handoffs before the powder pass (the
	## powder pass finds the rested grain in the same tick and settles it,
	## where ruling R39 has the new powder unsettled until the next tick).
	## The handoffs' place after the gas pass does not show there (the
	## grain's rest changes nothing the gas pass reads: the portion takes
	## the same room under either owner), so it is told on the ash well
	## (_ash_well) at tick 0: run_tick, the same sequence by hand, which
	## reproduces its hash, and the handoffs before the gas pass, which
	## gives another. The water of cell 44 lifts the ash of cell 52 under
	## it in each (R62), the one request [44, ash, KIND_SEDIMENT, ONE,
	## 480_042]: the pile's 480_112 by the ash's fine thermal mass, (ONE *
	## 524_288 * 209_715) >> 30 = 107_374_080, over the cell's, that plus
	## the air's (52_428 * 1258 * 251_658) >> 30 = 15_458, mul_div(480_112,
	## 107_374_080, 107_389_538) = 480_042, which leaves 70. The cell the
	## hash differs by is 52. In the tick's order the gas pass has read it
	## before erosion, a pile at pressure FRAC_ONE, and left it alone: the
	## tick ends with the pore air, 52_428, in the emptied cell. With the
	## handoffs first the gas pass reads the emptied cell: free, a whole
	## cell of room, tau = mul_div(64, FRAC_ONE, 70) = 958_698 (64 is the
	## ambient energy of the air's thermal mass 14, (14 * 19_202_048) >>
	## 22), capacity (FRAC_ONE * 958_698) >> 20 = 958_698, so far out of
	## band, and its body touches the sky: pooling levels it to pressure
	## FRAC_ONE in the same tick, 958_698 of air in the cell, the 906_270
	## it lacked entering as ambient air.
	## The inputs' place after the build (ruling R71) does not show without
	## an input either, so it is told on the hot cauldron with steam ONE
	## painted as gas on the water's cell 28 for tick 1 (_steamed_tick):
	## run_tick, the same sequence by hand with the inputs after the build,
	## which reproduces its hash with the one event logged, and the inputs
	## before the build, the order before the ruling, which gives another.
	## There the steam and its energy enter the cell first, so the build
	## drops the liquid's share of a cell that is no longer the one the last
	## apply formed the solver's energy on, and the merge puts the solver's
	## figure back: energy enters that no ledger books. Pinned by replay
	## (re-taken in the settling plan's amendment Task A7 under stage 14b,
	## where the water no longer stands whole in cell 28; the figures were
	## 6_110_105, 6_110_505, 400 and 548 before it) and asserted: cell 28
	## ends the tick at 1_527_963 in the tick's order, through run_tick and
	## by hand, and at 1_528_315 with the inputs first, 352 quanta more;
	## the world's energy total is 394 more, of which the cell holds those
	## 352 at the tick's end.
	## The handoff pass did work in the tick: the batch the apply sent
	## holds the grain's remove, [52, REMOVE, sand, KIND_SEDIMENT, 131_072,
	## 131_072], beside the water cell's set_energy. The timings carry
	## "bridge" and "handoffs" and no message says the requests have no
	## solver. Break: swap the build and the passes, the passes and the
	## apply, the handoffs and the apply, the powder pass and the
	## handoffs, the gas pass and the handoffs, or the build and the
	## inputs, in run_tick.
	var a := _second_tick(PackedStringArray())
	var b := _second_tick(PackedStringArray(["build", "sleep", "heat", "powder", "gas", "handoffs", "apply"]))
	var c := _second_tick(PackedStringArray(["build", "sleep", "apply", "heat", "powder", "gas", "handoffs"]))
	var d := _second_tick(PackedStringArray(["sleep", "heat", "powder", "gas", "build", "handoffs", "apply"]))
	var e := _second_tick(PackedStringArray(["build", "sleep", "heat", "powder", "gas", "apply", "handoffs"]))
	var f := _second_tick(PackedStringArray(["build", "sleep", "heat", "handoffs", "powder", "gas", "apply"]))
	var g := _first_tick(PackedStringArray())
	var h := _first_tick(PackedStringArray(["build", "sleep", "heat", "powder", "gas", "handoffs", "apply"]))
	var k := _first_tick(PackedStringArray(["build", "sleep", "heat", "powder", "handoffs", "gas", "apply"]))
	var m := _steamed_tick(PackedStringArray())
	var n := _steamed_tick(PackedStringArray(["build", "inputs", "sleep", "heat", "powder", "gas", "handoffs", "apply"]))
	var o := _steamed_tick(PackedStringArray(["inputs", "build", "sleep", "heat", "powder", "gas", "handoffs", "apply"]))
	var inputs_same := m.state_hash() == n.state_hash() and m.inputs.size() == 1 and n.inputs.size() == 1
	var inputs_first := m.state_hash() != o.state_hash() and o.inputs.size() == 1
	var steamed: Array[int] = [m.world.energy[28], n.world.energy[28], o.world.energy[28],
		H.total_energy(o.world) - H.total_energy(m.world)]
	var same := a.state_hash() == b.state_hash()
	var apply_first := a.state_hash() != c.state_hash()
	var build_last := a.state_hash() != d.state_hash()
	var handoffs_last := a.state_hash() != e.state_hash()
	var handoffs_early := a.state_hash() != f.state_hash()
	var well_same := g.state_hash() == h.state_hash()
	var handoffs_before_gas := g.state_hash() != k.state_hash()
	var floated := [44, H.ASH, LiquidConstants.KIND_SEDIMENT, ONE, 480_042]
	var well := [_sole_request(g.world), g.world.gas_quantity(52), _sole_request(k.world), k.world.gas_quantity(52)]
	var sent := a.bridge.sent
	var removes := 0
	for i in range(sent.size()):
		if (sent.cell[i] == 52 and sent.kind[i] == LiquidEdits.REMOVE and sent.a[i] == H.SAND
				and sent.b[i] == LiquidConstants.KIND_SEDIMENT and sent.c[i] == ONE / 8 and sent.d[i] == ONE / 8):
			removes += 1
	var ok := (same and apply_first and build_last and handoffs_last and handoffs_early and removes == 1
		and sent.size() > removes and a.timings_us.has("bridge") and int(a.timings_us["bridge"]) >= 0
		and a.timings_us.has("handoffs") and int(a.timings_us["handoffs"]) >= 0 and a.messages.is_empty() and a.tick_index == 2
		and well_same and handoffs_before_gas and well == [floated, 52_428, floated, 958_698]
		and inputs_same and inputs_first and steamed == [1_527_963, 1_527_963, 1_528_315, 394])
	var msg := ("expected the hand sequence build-sleep-heat-powder-gas-handoffs-apply to hash as run_tick at tick 1, and "
		+ "the apply before the passes, the build after them, the handoffs after the apply and the handoffs before the "
		+ "powder pass each to differ, the grain's remove sent once beside another edit, the timing keys bridge and "
		+ "handoffs, no message and tick_index 2; on the ash well at tick 0 the hand sequence to hash as run_tick and "
		+ "the handoffs before the gas pass to differ, [the request, the air of cell 52] being [[44, 3, 2, 1048576, "
		+ "480042], 52428] in the tick's order and [[44, 3, 2, 1048576, 480042], 958698] with the handoffs first; on the "
		+ "hot cauldron given steam at tick 1 the hand sequence with the inputs after the build to hash as run_tick and "
		+ "the inputs before the build to differ, the event logged in each, [cell 28's energy through run_tick, by hand "
		+ "in the tick's order, with the inputs first; the world's energy total with the inputs first less the tick's "
		+ "order's] = [1527963, 1527963, 1528315, 394]; got "
		+ "same %s, apply-first differs %s, build-last differs %s, handoffs-last differs %s, handoffs-early differs %s, "
		+ "%d removes of %d edits, timings %s, messages %s, tick_index %d; the well same %s, handoffs-before-gas "
		+ "differs %s, %s; inputs-after-build same %s, inputs-before-build differs %s (hashes %d, %d, %d), steamed %s") % [
			str(same), str(apply_first), str(build_last), str(handoffs_last), str(handoffs_early), removes, sent.size(),
			str(a.timings_us), str(a.messages), a.tick_index, str(well_same), str(handoffs_before_gas), str(well),
			str(inputs_same), str(inputs_first), m.state_hash(), n.state_hash(), o.state_hash(), str(steamed)]
	return H.result("tick_order_with_solver", ok, msg)


static func _test_state_hash_covers_solver() -> Dictionary:
	## Liquids design 8 (P7): with a solver attached state_hash() is
	## FixedMath.fnv1a64(world.state_hash(), solver.state_hash()), the
	## world's hash folded with the solver's, so two runs whose solvers
	## differ hash differently while their worlds agree; without a solver
	## it is the world's hash. Two 8x8 cauldrons, one holding a water
	## particle in its twin: equal world hashes, unequal tick hashes, each
	## the fold of its two; the empty one with its solver detached hashes
	## as its world. Break: hash the world alone (the two agree).
	var empty := L.cauldron(8, 8)
	var filled := L.cauldron(8, 8)
	var twin := filled.solver as LiquidTwinSolver
	L.add(twin.state, 4 * FixedMath.POS_ONE, 3 * FixedMath.POS_ONE, 0, 0, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 8, 600_064)
	var worlds_agree := empty.world.state_hash() == filled.world.state_hash()
	var ticks_differ := empty.state_hash() != filled.state_hash()
	var folded := (empty.state_hash() == FixedMath.fnv1a64(empty.world.state_hash(), empty.solver.state_hash())
		and filled.state_hash() == FixedMath.fnv1a64(filled.world.state_hash(), filled.solver.state_hash()))
	empty.solver = null
	var alone := empty.state_hash() == empty.world.state_hash()
	var ok := worlds_agree and ticks_differ and folded and alone
	var msg := ("expected equal world hashes, unequal tick hashes, each the fold of the world's and the solver's, and the "
		+ "world's hash alone without a solver; got worlds agree %s, ticks differ %s, folded %s, alone %s") % [
			str(worlds_agree), str(ticks_differ), str(folded), str(alone)]
	return H.result("tick_state_hash_covers_solver", ok, msg)


static func _lay_ash(t: CellTick, x: int, y: int) -> void:
	## A pile cell at (x, y) of a cauldron: ash ONE as powder with the pore
	## gas of a filled cell, air R_MIN_Q, at ambient, the pile of _ash_well
	## (energy 480_112).
	var cell := t.world.idx(x, y)
	t.world.amount[cell * CellWorld.SLOTS] = CellWorld.R_MIN_Q
	t.world.add_portion(cell, H.ASH, ONE, CellWorld.OWNER_POWDER)
	t.world.set_ambient(cell, t.props)


static func _lay_water(t: CellTick, x: int, y: int, particles: int) -> void:
	## Water for the cell (x, y) of a cauldron, laid in its twin:
	## `particles` particles of ONE / 8 at rest, each with its ambient
	## energy 600_064 (_ash_well), on the cell's grid of four columns and
	## two rows (particle k at the cell's corner plus (2 * (k % 4) + 1) / 8
	## of a cell across and (2 * (k / 4) + 1) / 4 of a cell down), and the
	## cell's air cut to the room they leave, ONE - particles * ONE / 8 at
	## ambient, none under the eight particles of a full cell. The build of
	## the first tick enters the water into the world.
	var twin := t.solver as LiquidTwinSolver
	var cell := t.world.idx(x, y)
	t.world.amount[cell * CellWorld.SLOTS] = ONE - particles * (ONE / 8)
	if particles == 8:
		t.world.compact(cell)
	t.world.set_ambient(cell, t.props)
	for k in range(particles):
		L.add(twin.state, x * FixedMath.POS_ONE + FixedMath.POS_ONE * (2 * (k % 4) + 1) / 8,
			y * FixedMath.POS_ONE + FixedMath.POS_ONE * (2 * (k / 4) + 1) / 4, 0, 0, H.WATER,
			LiquidConstants.KIND_LIQUID, ONE / 8, t.world.ambient_energy_of(ONE / 8, H.WATER, t.props))


static func _lay_ash_in_air(t: CellTick, x: int, y: int, amount: int) -> void:
	## Ash painted as powder into the air cell (x, y) of a cauldron: the
	## amount beside the cell's air, at ambient.
	var cell := t.world.idx(x, y)
	t.world.add_portion(cell, H.ASH, amount, CellWorld.OWNER_POWDER)
	t.world.set_ambient(cell, t.props)


static func _pool_scene(particles: int) -> CellTick:
	## The pool scene of the handoff rulings: the 24x12 cauldron with six
	## cells of ash on the floor row, (6 to 11, 9) (_lay_ash), the well
	## full of water and `particles` water particles of ONE / 8 in each of
	## the floor cells (12 to 18, 9) (_lay_water): eight for the full pool.
	var t := L.cauldron(24, 12)
	for x in range(6, 12):
		_lay_ash(t, x, 9)
	_lay_water(t, 12, 10, 8)
	for x in range(12, 19):
		_lay_water(t, x, 9, particles)
	return t


static func _bed_scene(piles: int) -> CellTick:
	## The bed under a pool (ruling R62): the 24x12 cauldron with `piles`
	## cells of ash on the floor row, ending at (11, 9) (_lay_ash), water
	## full in the other cells of the floor row (6 to 18, 9), in the well
	## and in the whole of row 8 inside the walls, (4 to 20, 8), over them
	## (_lay_water, eight particles each).
	var t := L.cauldron(24, 12)
	for x in range(6, 19):
		if x >= 12 - piles and x <= 11:
			_lay_ash(t, x, 9)
		else:
			_lay_water(t, x, 9, 8)
	_lay_water(t, 12, 10, 8)
	for x in range(4, 21):
		_lay_water(t, x, 8, 8)
	return t


static func _onto_scene(particles: int) -> CellTick:
	## Ash onto a pool: the pool scene (_pool_scene) with a cell and a half
	## of ash painted as powder in the air over the pool's column x = 15,
	## ONE in (15, 5) and ONE / 2 in (15, 4) (_lay_ash_in_air).
	var t := _pool_scene(particles)
	_lay_ash_in_air(t, 15, 5, ONE)
	_lay_ash_in_air(t, 15, 4, ONE / 2)
	return t


static func _film_scene() -> CellTick:
	## The film scene of the handoff rulings (the scene that pumped under
	## R55 and R56; under R62 a film beside a pile lifts nothing): the 24x12
	## cauldron (LiquidTestHelpers.cauldron: its floor row is y = 9, open
	## from x = 6 to 18, over a one-cell well at (12, 10)) with six cells
	## of ash on the floor row, (6 to 11, 9) (_lay_ash), the well full of
	## water and a film of one water particle, ONE / 8 = LIQ_MIN_Q, in each
	## of (12, 9), (13, 9) and (14, 9) (_lay_water).
	var t := L.cauldron(24, 12)
	for x in range(6, 12):
		_lay_ash(t, x, 9)
	_lay_water(t, 12, 10, 8)
	for x in range(12, 15):
		_lay_water(t, x, 9, 1)
	return t


static func _lay_halves(t: CellTick, x: int, y: int) -> void:
	## A film for the cell (x, y) of a cauldron that the boundary's walk
	## leaves, laid in its twin: two water particles of ONE / 16 at rest,
	## each with its ambient energy (half of an eighth's 600_064), on the
	## first two places of _lay_water's grid, and the cell's air cut to
	## the room they leave, ONE - ONE / 8, at ambient. The cell holds
	## _lay_water's one particle of ONE / 8 in two of one key, so the
	## lone clause of amendment 3 (S33) finds no particle alone of its
	## key to halve.
	var twin := t.solver as LiquidTwinSolver
	var cell := t.world.idx(x, y)
	t.world.amount[cell * CellWorld.SLOTS] = ONE - ONE / 8
	t.world.set_ambient(cell, t.props)
	for k in range(2):
		L.add(twin.state, x * FixedMath.POS_ONE + FixedMath.POS_ONE * (2 * k + 1) / 8, y * FixedMath.POS_ONE + FixedMath.POS_ONE / 4,
			0, 0, H.WATER, LiquidConstants.KIND_LIQUID, ONE / 16, t.world.ambient_energy_of(ONE / 16, H.WATER, t.props))


static func _still_film_scene() -> CellTick:
	## A film beside the pile that stays where it is laid (amendment 3):
	## the pool scene's piles and well (_pool_scene) with a film of ONE /
	## 8 of water in every floor cell from the pile to the far wall, (12
	## to 18, 9), each cell's eighth in two particles of ONE / 16
	## (_lay_halves). Level from the pile to the wall, it gives the flat
	## law no amount to pass, and two of one key a cell give S33 nothing
	## to halve. The film scene of the handoff rulings (_film_scene: one
	## particle of ONE / 8 in each of three cells, the floor open beside
	## them) does not stay: tick_light_pile_beside_lone_film_stays_dry.
	var t := L.cauldron(24, 12)
	for x in range(6, 12):
		_lay_ash(t, x, 9)
	_lay_water(t, 12, 10, 8)
	for x in range(12, 19):
		_lay_halves(t, x, 9)
	return t


static func _rise_scene() -> CellTick:
	## The 8x8 cauldron with a cell of ash (_lay_ash) in its well's floor
	## cell (4, 6) = 52, walls on its other three sides, under a full cell
	## of water, eight particles, in (4, 5) = 44 (_lay_water).
	var t := L.cauldron(8, 8)
	_lay_ash(t, 4, 6)
	_lay_water(t, 4, 5, 8)
	return t


static func _lay_draft(t: CellTick, x: int, y: int) -> void:
	## A liquid over its draft (ruling R56) for the cell (x, y) of a
	## cauldron, laid in its twin at rest: one water particle of ONE / 8 =
	## LIQ_MIN_Q with its ambient energy 600_064 (_ash_well) and four ash
	## sediment particles of ONE / 8, each with its ambient energy 60_006 (an
	## eighth, by fine thermal mass, of a full cell's (104_857 *
	## 19_202_048) >> 22 = 480_048), on the cell's grid of _lay_water, the
	## water first; the cell's air is cut to the room they leave, ONE - 5 *
	## ONE / 8 = 393_216, at ambient. The water's mass, 131_072 * 2^20 =
	## 2^37, lies under a sediment of 524_288 * 2^19 = 2^38: the liquid of
	## handoff_rest_walk_completes_before_erosion.
	var twin := t.solver as LiquidTwinSolver
	var cell := t.world.idx(x, y)
	t.world.amount[cell * CellWorld.SLOTS] = ONE - 5 * (ONE / 8)
	t.world.set_ambient(cell, t.props)
	for k in range(5):
		var sub := H.WATER if k == 0 else H.ASH
		var kind := LiquidConstants.KIND_LIQUID if k == 0 else LiquidConstants.KIND_SEDIMENT
		L.add(twin.state, x * FixedMath.POS_ONE + FixedMath.POS_ONE * (2 * (k % 4) + 1) / 8,
			y * FixedMath.POS_ONE + FixedMath.POS_ONE * (2 * (k / 4) + 1) / 4, 0, 0, sub, kind, ONE / 8,
			t.world.ambient_energy_of(ONE / 8, sub, t.props))


static func _meet_scene() -> CellTick:
	## The meeting scene: the 8x8 cauldron with a cell of ash (_lay_ash) in
	## its well's floor cell (4, 6) = 52 under a liquid over its draft in (4,
	## 5) = 44 (_lay_draft), and a cell of ash on each side of that liquid,
	## in (3, 5) = 43 and (5, 5) = 45 over the floor walls. The banks keep
	## the liquid in its cell, so it stays at rest; it lifts nothing of
	## them, a liquid beside a light pile (R62).
	var t := L.cauldron(8, 8)
	_lay_ash(t, 4, 6)
	_lay_ash(t, 3, 5)
	_lay_ash(t, 5, 5)
	_lay_draft(t, 4, 5)
	return t


static func _twin_holds(twin: LiquidTwinSolver, cell: int, sub: int, kind: int) -> Array[int]:
	## [count, amount, energy] of the twin's live particles of the substance
	## and kind in the cell.
	var s := twin.state
	var row: Array[int] = [0, 0, 0]
	for i in range(s.live):
		if (s.particle(i, LiquidConstants.W_AMOUNT) > 0 and s.cell_of_particle(i) == cell
				and s.particle(i, LiquidConstants.W_SUBSTANCE) == sub and s.particle(i, LiquidConstants.W_KIND) == kind):
			row[0] += 1
			row[1] += s.particle(i, LiquidConstants.W_AMOUNT)
			row[2] += s.particle(i, LiquidConstants.W_ENERGY)
	return row


static func _watch(t: CellTick, ticks: int, start: Dictionary) -> Dictionary:
	## Runs `ticks` whole ticks, run_tick and then its substeps, and
	## returns what they did: "requests", a row [tick, cell, substance,
	## kind, amount, energy] per spawn request of each tick (erosion, the
	## powder pass's hand-offs and the gas pass's traps all travel as
	## requests); "removes", the number of REMOVE edits in the batches the
	## applies sent (a rest is one), and "sent_removes", a row [tick, cell,
	## a, b, c, d] of each of them; "moved", how many of the state hashes
	## read at each tick's hash point and after its substeps differ from
	## the one read before, the first from the state the watch begins in;
	## "books", a line per tick whose T2 identity fails (books_hold chained
	## from `start`, a hash_point or a scene_point); "point", the last
	## tick's hash point, the start of a watch that follows.
	var rows := []
	var removes := 0
	var removed := []
	var moved := 0
	var books := PackedStringArray()
	var point := start
	var state := t.state_hash()
	for _i in range(ticks):
		var tick := t.tick_index
		t.run_tick()
		var held := L.books_hold(t, point["amounts"], point["energy"])
		if held != "ok":
			books.append("tick %d: %s" % [tick, held])
		point = L.hash_point(t)
		for r: Dictionary in t.world.spawn_requests:
			rows.append([tick, int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
		var sent := t.bridge.sent
		for i in range(sent.size()):
			if sent.kind[i] == LiquidEdits.REMOVE:
				removes += 1
				removed.append([tick, sent.cell[i], sent.a[i], sent.b[i], sent.c[i], sent.d[i]])
		if t.state_hash() != state:
			moved += 1
		state = t.state_hash()
		t.run_substeps()
		if t.state_hash() != state:
			moved += 1
		state = t.state_hash()
	return {"requests": rows, "removes": removes, "sent_removes": removed, "moved": moved, "books": books, "point": point}


static func _held(w: CellWorld, cell: int, sub: int, own: int) -> int:
	## The amount of sub the cell holds undissolved under the owner own;
	## over every cell when cell is -1.
	var first := 0 if cell < 0 else cell * CellWorld.SLOTS
	var end := w.cell_count * CellWorld.SLOTS if cell < 0 else (cell + 1) * CellWorld.SLOTS
	var total := 0
	for i in range(first, end):
		if w.amount[i] > 0 and w.substance[i] == sub and w.owner[i] == own and w.solvent[i] == -1:
			total += w.amount[i]
	return total


static func _test_light_pile_beside_liquid_stays_dry() -> Dictionary:
	## Rulings R62 and R63 through whole ticks, on a film and a pool beside
	## the pile: a light pile beside liquid at its own level is not
	## floated. The film scene (_still_film_scene: six cells of ash on the
	## floor beside a film of water, ONE / 8 in each of (12 to 18, 9),
	## over a full well) and the pool scene (_pool_scene(8): the same piles
	## beside seven full cells of water). Until amendment 3 the film was
	## _film_scene's, the scene that pumped: one particle of ONE / 8 in
	## each of (12, 9), (13, 9) and (14, 9) with the floor open beyond;
	## the lone clause (S33) halves such a particle at the boundary and
	## the flat law then spreads the film along the floor, so that scene
	## is not constant; its pile stays dry all the same, which
	## tick_light_pile_beside_lone_film_stays_dry holds. The film here is
	## level from the pile to the far wall, two particles of ONE / 16 a
	## cell: S33 finds no lone particle, no pair has an amount to pass
	## (equal sums; over the full well the optimum is held at 0, no room
	## below), and it stays. The pile (11, 9) has one counting
	## neighbour, the water cell (12, 9) on its right; the ash is light in
	## it, and a liquid lifts a light powder only from above (R62), so it
	## offers nothing, at any spare: under R56 the film took 262_144 of the
	## pile at tick 0 (this test's request before the ruling) and the full
	## cell the whole pile. No pile has liquid above it. Nor does the ash
	## sink: the only way down is the well, diagonal to the pile, whose
	## water is no lighter than ash (R55, R63). So nothing is handed over
	## in either scene: the LEVEL_REST_TICKS = 1 tick in which the first
	## build enters the laid water into the world, and the QUIET_TICKS =
	## 100 ticks after it, hold no request (no erosion, no lift, no powder
	## hand-off, no gas trap) and no remove (no rest), and the 100 hold no
	## change of the state hash, read at every hash point and after every
	## tick's substeps: the water is at rest where it was laid, dammed by
	## the settled pile, and the state is constant as soon as it is in the
	## world. The books hold at every tick (T2, chained from the scene's
	## totals). The end, in both: ash ONE as powder in each of (6 to 11,
	## 9), the six cells settled, 6_291_456 in all and none liquid-owned;
	## the water where it lay, 131_072 in each film cell or ONE in each
	## pool cell, and ONE in the well.
	## Break: let a liquid beside the pile lift it, as before R62 (a
	## request at tick 0 in each scene: 262_144 into the film cell, the
	## whole pile into the pool's), or drop the density clause from
	## PowderPass._sinks (the pile (11, 9) is handed into the well).
	var wrong := PackedStringArray()
	var scenes: Array = [["film", _still_film_scene(), 7, 131_072], ["pool", _pool_scene(8), 7, ONE]]
	for row: Array in scenes:
		var t: CellTick = row[1]
		var w := t.world
		var first := _watch(t, LEVEL_REST_TICKS, L.scene_point(t))
		var quiet := _watch(t, QUIET_TICKS, first["point"])
		var early: Array = first["requests"]
		var late: Array = quiet["requests"]
		var removes := int(first["removes"]) + int(quiet["removes"])
		var moved := int(quiet["moved"])
		var books := PackedStringArray(first["books"])
		books.append_array(PackedStringArray(quiet["books"]))
		var piles: Array[int] = []
		var settled := 0
		for x in range(6, 12):
			piles.append(_held(w, w.idx(x, 9), H.ASH, CellWorld.OWNER_POWDER))
			if w.settled[w.idx(x, 9)] != 0:
				settled += 1
		var water: Array[int] = []
		for x in range(12, 12 + int(row[2])):
			water.append(_held(w, w.idx(x, 9), H.WATER, CellWorld.OWNER_LIQUID))
		var want_water: Array[int] = []
		want_water.resize(int(row[2]))
		want_water.fill(int(row[3]))
		var totals: Array[int] = [_held(w, -1, H.ASH, CellWorld.OWNER_POWDER), _held(w, -1, H.ASH, CellWorld.OWNER_LIQUID),
			_held(w, w.idx(12, 10), H.WATER, CellWorld.OWNER_LIQUID)]
		var want_piles: Array[int] = [ONE, ONE, ONE, ONE, ONE, ONE]
		var want_totals: Array[int] = [6_291_456, 0, ONE]
		if not (early.is_empty() and late.is_empty() and removes == 0 and moved == 0 and books.is_empty()
				and piles == want_piles and settled == 6 and water == want_water and totals == want_totals):
			wrong.append(("%s: requests %s then %s, %d removes, %d hash changes, %d failed books (the first %s), piles %s "
				+ "with %d settled, water %s, totals %s") % [row[0], str(early.slice(0, 3)), str(late.slice(0, 3)), removes,
				moved, books.size(), str(books.slice(0, 1)), str(piles), settled, str(water), str(totals)])
	var msg := ("expected, in the film scene and in the pool scene, no request and no remove over tick 0 and the next "
		+ "100 ticks, no change of the state hash over those 100, the books ok at every tick, the six piles ONE as "
		+ "powder and settled, the water where it lay and the ash totals [powder, liquid-owned, the well's water] "
		+ "[6291456, 0, 1048576]; got the wrong scenes: %s") % ["; ".join(wrong)]
	return H.result("tick_light_pile_beside_liquid_stays_dry", wrong.is_empty(), msg)


static func _film_row(w: CellWorld) -> Array[int]:
	## The world's liquid-owned water in each of the floor cells (12 to
	## 18, 9) of the 24x12 cauldron.
	var water: Array[int] = []
	for x in range(12, 19):
		water.append(_held(w, w.idx(x, 9), H.WATER, CellWorld.OWNER_LIQUID))
	return water


static func _test_light_pile_beside_lone_film_stays_dry() -> Dictionary:
	## The film scene of the handoff rulings under amendment 3 (ruling
	## R420): _film_scene, six cells of ash on the floor beside a film of
	## one water particle of ONE / 8 in each of (12, 9), (13, 9) and (14,
	## 9), the floor open from (15, 9) to the wall at 19, over a full
	## well. The pile stays dry, and the film does not stay where it was
	## laid. By hand:
	##   - The pile (R62, R63, as in
	##     tick_light_pile_beside_liquid_stays_dry): the pile (11, 9) has
	##     one counting neighbour, the water cell (12, 9); a liquid lifts
	##     a light powder only from above, and the film, spreading along
	##     the floor away from the pile, never stands over a pile (the
	##     piles are full cells of the floor row and the row above holds
	##     no liquid); the ash sinks nowhere (the well's water is no
	##     lighter). So tick 0 and the 100 ticks after it hold no request
	##     and no remove, the six piles hold ONE as powder, settled, at
	##     the end, 6_291_456 in all and none liquid-owned, and the books
	##     hold at every tick.
	##   - The film. At tick 0's apply the twin's walk of the size rule
	##     finds each film particle liquid, alone of its key in its
	##     cell, of 131_072 (two slivers or more) in a cell of one. The
	##     particles of (13, 9) and (14, 9) stand over the floor's wall,
	##     an obstacle since this apply uploaded the mask: the floor
	##     carries them and S33 halves each (65_536 and 65_536). The
	##     particle of (12, 9) stands over the well, and no substep has
	##     run yet: the fields are not built, the well reads empty and
	##     untyped, so the particle is read as in flight (S4) and S33
	##     refuses it this once. The twin holds 8 + 1 + 2 + 2 = 13 after
	##     that apply, [1, 2, 2] in the three film cells (read on a scene
	##     of its own, run to tick 0's hash point: the substeps that
	##     follow move the halves).
	##   - The flat law then has amounts to pass (in the first substep
	##     the pair of (14, 9) and (15, 9), phase 0, passes a half whole:
	##     the optimum (131_072 - 0) / 2 = 65_536), so the state hash
	##     changes in the 100 ticks, which it did not under the tree's
	##     law. The water is conserved: (12 to 18, 9) hold 393_216 in
	##     all at the end and the well ONE.
	## Where the film ends and when the solver sleeps again is the
	## replay pin of tick_lone_film_beside_pile_spreads_and_sleeps.
	## Break: let a liquid beside the pile lift it (a request at tick
	## 0), lose water at a division (the row's sum), leave S33 out (3
	## film particles after tick 0's apply and no hash change), or divide
	## a particle the fields read as in flight (14 alive after tick 0's
	## apply).
	var applied := _film_scene()
	applied.run_tick()
	var applied_twin := applied.solver as LiquidTwinSolver
	var counts: Array[int] = [applied_twin.live_count()]
	for x in range(12, 15):
		counts.append(_twin_holds(applied_twin, applied.world.idx(x, 9), H.WATER, LiquidConstants.KIND_LIQUID)[0])
	var t := _film_scene()
	var w := t.world
	var first := _watch(t, LEVEL_REST_TICKS, L.scene_point(t))
	var quiet := _watch(t, QUIET_TICKS, first["point"])
	var early: Array = first["requests"]
	var late: Array = quiet["requests"]
	var removes := int(first["removes"]) + int(quiet["removes"])
	var moved := int(quiet["moved"])
	var books := PackedStringArray(first["books"])
	books.append_array(PackedStringArray(quiet["books"]))
	var piles: Array[int] = []
	var settled := 0
	for x in range(6, 12):
		piles.append(_held(w, w.idx(x, 9), H.ASH, CellWorld.OWNER_POWDER))
		if w.settled[w.idx(x, 9)] != 0:
			settled += 1
	var row := _film_row(w)
	var in_row := 0
	for held in row:
		in_row += held
	var totals: Array[int] = [_held(w, -1, H.ASH, CellWorld.OWNER_POWDER), _held(w, -1, H.ASH, CellWorld.OWNER_LIQUID),
		_held(w, w.idx(12, 10), H.WATER, CellWorld.OWNER_LIQUID), _held(w, -1, H.WATER, CellWorld.OWNER_LIQUID)]
	var want_piles: Array[int] = [ONE, ONE, ONE, ONE, ONE, ONE]
	var dry := (early.is_empty() and late.is_empty() and removes == 0 and books.is_empty() and piles == want_piles and settled == 6
		and totals == [6_291_456, 0, ONE, ONE + 393_216])
	var ok := dry and counts == [13, 1, 2, 2] and moved > 0 and in_row == 393_216
	var msg := ("expected no request and no remove over tick 0 and the next 100 ticks, the books ok at every tick, the six "
		+ "piles ONE as powder and settled, [ash powder, ash liquid-owned, the well's water, all liquid-owned water] "
		+ "[6291456, 0, 1048576, 1441792]; [the twin's particles, those of (12, 9), (13, 9), (14, 9)] after tick 0's apply "
		+ "[13, 1, 2, 2]; the state hash changing in the 100 ticks and (12 to 18, 9) holding 393216 in all; got requests %s "
		+ "then %s, %d removes, %d failed books (the first %s), piles %s with %d settled, totals %s; counts %s; %d hash "
		+ "changes and the row %s (%d)") % [str(early.slice(0, 3)), str(late.slice(0, 3)), removes, books.size(),
			str(books.slice(0, 1)), str(piles), settled, str(totals), str(counts), moved, str(row), in_row]
	return H.result("tick_light_pile_beside_lone_film_stays_dry", ok, msg)


static func _test_lone_film_beside_pile_spreads_and_sleeps() -> Dictionary:
	## Where the film of tick_light_pile_beside_lone_film_stays_dry ends
	## (ruling R420): the film scene run by whole ticks until a tick's
	## twelve substeps are all skipped (the solver asleep again),
	## LONE_FILM_CAP ticks at most. By hand: the pile is dry at the end
	## (the six piles ONE as powder, no ash liquid-owned) and the water
	## conserved (393_216 in the twin's particles outside the well's
	## eight). The figures [the tick whose substeps were all skipped, the
	## twin's live particles, the world's liquid-owned water in (12 to
	## 18, 9)] are LONE_FILM_END, a replay pin. Break: keep the film
	## awake under the cap, wet the pile on the way, or lose water.
	var t := _film_scene()
	var twin := t.solver as LiquidTwinSolver
	var w := t.world
	var slept_at := -1
	for tick in range(LONE_FILM_CAP):
		t.run_tick()
		var before := twin.substeps_run()
		t.run_substeps()
		if twin.substeps_run() == before:
			slept_at = tick
			break
	var afloat := 0
	var s := twin.state
	for i in range(s.live):
		if s.cell_of_particle(i) != w.idx(12, 10):
			afloat += s.particle(i, LiquidConstants.W_AMOUNT)
	var piles := 0
	for x in range(6, 12):
		piles += _held(w, w.idx(x, 9), H.ASH, CellWorld.OWNER_POWDER)
	var wet := _held(w, -1, H.ASH, CellWorld.OWNER_LIQUID)
	var got: Array[int] = [slept_at, twin.live_count()]
	got.append_array(_film_row(w))
	var by_hand := slept_at >= 0 and afloat == 393_216 and piles == 6_291_456 and wet == 0
	var ok := by_hand and got == LONE_FILM_END
	var msg := ("expected the solver asleep again under %d ticks, 393216 of water in the twin outside the well, the piles "
		+ "6291456 as powder and no ash liquid-owned, with [the tick, live, the water of (12 to 18, 9)] = %s (a replay "
		+ "pin); got asleep at %d, %d afloat, piles %d, wet %d, %s") % [
			LONE_FILM_CAP, str(LONE_FILM_END), slept_at, afloat, piles, wet, str(got)]
	return H.result("tick_lone_film_beside_pile_spreads_and_sleeps", ok, msg)


static func _test_light_pile_under_water_rises() -> Dictionary:
	## Rulings R56 and R62 through whole ticks, with the settle stage's end
	## (amendment 1 of the settling design, 8.6, C17): a cell of ash under
	## a full cell of water is lifted into it, the water goes down into the
	## well, the ash level with the dry ledges is spread onto them as any
	## liquid is and rests there as powder, and what stays over the water
	## is afloat (_rise_scene).
	## Tick 0: the pile in the well's floor cell 52 has one counting
	## neighbour, the cell above (its other three sides are wall), whose
	## water carries ONE * 1_048_576 = 2^40 of mass and holds no sediment:
	## it offers min(ONE, 2^40 / 524_288 = 2_097_152) = ONE, the pile
	## whole, and the request is [44, ash, KIND_SEDIMENT, ONE, 480_042]
	## (the energy as in tick_order_with_solver: the ash's share of the
	## pile's 480_112, which leaves 70). The ash enters the solver in the
	## water's cell, which then holds two cells of matter over an empty
	## well: the settle stage lets the water down into the well and
	## spreads the ash it lifts onto the ledges (3, 5) = 43 and (5, 5) =
	## 45, where the rest rule finds support for it, a dry floor, and the
	## applies send its rests, RISE_RESTS (four REMOVEs of ash sediment,
	## at ticks 1, 5, 5 and 7). Under the flat settle law of amendment 3
	## the water coming down closes the well over some of its air: at
	## tick 2 the well, (4, 6) = 52, is closed with 30_075 of air and no
	## way out, and the gas pass traps it, the run's second request,
	## RISE_POCKET (a pocket, three thousand times CRUMB_Q; the bubble
	## rises through the well's water and escapes in (4, 5) = 44, credited
	## at tick 7's build; under the stage's first law the water closed no
	## pocket and tick 0's request was the run's one). After
	## RISE_REST_TICKS = 16 ticks (the state last changes in tick 15; the
	## solver runs its last substep in tick 8 and the cell world's air
	## levels behind it) the QUIET_TICKS = 100 ticks that follow
	## hold no request, no remove and no change of the state hash, read at
	## every hash point and after every tick's substeps, and the books hold
	## at every tick (T2). The end, RISE_END: 848_080 of the ash at rest as
	## powder, 551_615 on the left ledge, 205_070 on the right and 91_395
	## that the powder pass slid from the left ledge into the well, where
	## it lies under the water (643_010 rested on the left ledge less those
	## 91_395); 200_496 liquid-owned and afloat over the well's water, in
	## the well's column, 114_014 in (4, 5) and 86_482 in (4, 6); the water,
	## ONE, 962_094 of it in the well and the rest over the ledges, 27_301
	## and 28_327 in the two cells of the row over the left ledge and
	## 30_854 on the right ledge. Every figure of the end, of the rests
	## and of the pocket is a replay pin of amendment 3's Task F6 (under
	## the stage's first law, the settling plan's amendment Task A7:
	## 913_791 at rest as powder and 134_785 afloat, the constants'
	## notes).
	## Break: let the cell above lift nothing at rest, or let the cell
	## below lift in place of the cell above (no request: the ash stays
	## powder under the water), or rest a floating portion its cell's
	## liquid carries (the afloat ash rests and the totals move).
	var t := _rise_scene()
	var w := t.world
	var twin := t.solver as LiquidTwinSolver
	var first := _watch(t, RISE_REST_TICKS, L.scene_point(t))
	var quiet := _watch(t, QUIET_TICKS, first["point"])
	var early: Array = first["requests"]
	var late: Array = quiet["requests"]
	var late_removes := int(quiet["removes"])
	var moved := int(quiet["moved"])
	var books := PackedStringArray(first["books"])
	books.append_array(PackedStringArray(quiet["books"]))
	var rests: Array = first["sent_removes"]
	var want_rests: Array = []
	for row: Array in RISE_RESTS:
		want_rests.append([row[0], row[1], H.ASH, LiquidConstants.KIND_SEDIMENT, row[2], row[2]])
	var totals: Array[int] = [_held(w, -1, H.ASH, CellWorld.OWNER_POWDER), _held(w, -1, H.ASH, CellWorld.OWNER_LIQUID),
		_held(w, -1, H.WATER, CellWorld.OWNER_LIQUID)]
	var cells: Array = []
	var summed: Array[int] = [0, 0, 0]
	for row: Array in RISE_END:
		var cell := w.idx(row[0], row[1])
		var got_row: Array = [row[0], row[1], _held(w, cell, H.ASH, CellWorld.OWNER_POWDER),
			_held(w, cell, H.ASH, CellWorld.OWNER_LIQUID), _held(w, cell, H.WATER, CellWorld.OWNER_LIQUID)]
		cells.append(got_row)
		for k in range(3):
			summed[k] += int(got_row[k + 2])
	var afloat_outside := 0
	for k in range(twin.state.live):
		if (twin.state.particle(k, LiquidConstants.W_SUBSTANCE) == H.ASH
				and twin.state.particle(k, LiquidConstants.W_POS_X) / FixedMath.POS_ONE != 4):
			afloat_outside += 1
	var want_tick_0: Array = [[0, 44, H.ASH, LiquidConstants.KIND_SEDIMENT, ONE, 480_042], RISE_POCKET]
	var want_totals: Array[int] = [848_080, 200_496, ONE]
	var ok: bool = (early == want_tick_0 and rests == want_rests and late.is_empty() and late_removes == 0
		and moved == 0 and books.is_empty() and totals == want_totals and cells == RISE_END and summed == want_totals
		and afloat_outside == 0)
	var msg := ("expected the two requests of the run, tick 0's lift and tick 2's pocket of air [[0, 44, 3, 2, 1048576, 480042], [2, 52, 1, 1, 30075, 39]], the rests %s over "
		+ "ticks 0 to %d, over the next 100 ticks no request, no remove and no change of the state hash, the books "
		+ "ok at every tick, the totals [ash powder, ash liquid-owned, water] %s, the cells [x, y, ash powder, ash "
		+ "liquid-owned, water] %s holding all of them and no ash particle out of the well's column; got the "
		+ "requests %s and the rests %s, then %d requests (the first %s), %d removes and %d hash changes, %d failed "
		+ "books (the first %s), totals %s, cells %s, %d ash particles out of the column") % [
			str(want_rests), RISE_REST_TICKS - 1, str(want_totals), str(RISE_END), str(early.slice(0, 3)), str(rests),
			late.size(), str(late.slice(0, 3)), late_removes, moved, books.size(), str(books.slice(0, 1)), str(totals),
			str(cells), afloat_outside]
	return H.result("tick_light_pile_under_water_rises", ok, msg)


static func _test_light_bed_under_pool_comes_to_rest() -> Dictionary:
	## Rulings R61 and R62 through whole ticks, with the settle stage's end
	## (amendment 1 of the settling design, 8.6, C17): a bed of ash under a
	## pool is lifted, the solver turns the columns over and the pool comes
	## to rest with all the ash afloat. The bed scene (_bed_scene) with
	## three piles, (9 to 11, 9). The cell above a pile, in row 8, is full
	## of water (carrier mass 2^40 and no sediment), so at tick 0 it lifts
	## the whole pile under it (R62: min(ONE, 2^40 / 524_288) = ONE) with
	## the ash's share of the pile's 480_112, 480_042
	## (tick_light_pile_under_water_rises): the requests [cell, ash,
	## KIND_SEDIMENT, ONE, 480_042] of the cells 201, 202 and 203, (9 to 11,
	## 8), side by side. The water beside a pile, in the floor row, takes
	## nothing: a liquid lifts a light powder from above alone. Each lifted
	## cell then holds two cells of matter, and the solver turns the columns
	## over: the water goes down into the cells the piles left and the ash
	## rises to the top of the liquid, where it is afloat (R61: a sediment
	## particle lighter than its medium takes no push under an AIR cell, so
	## a floating layer has a resting state). The cells the piles left hold
	## air, and the water that comes down pushes it out through the cells
	## still open: a cell the build closes gives all of its gas, the
	## remainder of its share with it (GasDisplacement.run; Task 14b,
	## ruling R69). So the gas pass traps only what a closing cell with no
	## way out holds, a pocket, and no gas request of the scene is under
	## CRUMB_Q = 10 quanta: that is the behaviour, and the test asserts it.
	## Under the settle stage the water comes down level and closes no
	## pocket: there is no gas request at all (under the laws before it
	## there were nine pockets on the way, from [14, 226, 196_608, 259] to
	## [96, 225, 65_536, 86], and the state last changed in tick 111). After
	## BED_REST_TICKS = 16 ticks (the state last changes in tick 15, a
	## replay pin of amendment 3's Task F6 under the flat law; in tick 10
	## under the stage's first law) the QUIET_TICKS
	## = 100 ticks that follow hold no request, no remove and no change of
	## the state hash, read at every hash point and after every tick's
	## substeps; the books hold at every tick (T2). BED_REST_TICKS is a
	## replay pin: another law would move it, and it would be re-derived
	## with it, while the assertion on the size of a gas request would
	## stand. The end: no ash is powder-owned and all of it, 3 * ONE, is
	## liquid-owned; every cell of the floor row holds a cell of water to
	## the dead band, at least FRAC_ONE - SHARE_MIN_Q + 1 (the settle
	## stage's own rest state, S11: it moves no share under SHARE_MIN_Q),
	## and no ash: the bed is gone.
	## The beds of one, two, four, five and six piles rested as well under
	## the split that went forward (Task 14b's probe 3: the state last
	## changed in ticks 66, 76, 157, 358 and 320; not run again under
	## ruling R91 or the settle stage) and are not pinned (ruling R67 for
	## the one-pile bed; an awake tick of the six-pile pool costs about 150
	## ms).
	## Break: let the cell above lift nothing (no request at tick 0: the
	## piles stay), let the water beside the piles lift (the requests of tick
	## 0 name floor cells), drop the afloat clause of LiqBuoyancy.supported
	## (the hash changes in the quiet ticks), or leave the remainder of a
	## share in a closing cell, the law until Task 14b (gas requests under
	## ten quanta, crumbs that stir the pool as full particles).
	var piles := 3
	var t := _bed_scene(piles)
	var w := t.world
	var first := _watch(t, BED_REST_TICKS, L.scene_point(t))
	var quiet := _watch(t, QUIET_TICKS, first["point"])
	var early: Array = first["requests"]
	var late: Array = quiet["requests"]
	var late_removes := int(quiet["removes"])
	var moved := int(quiet["moved"])
	var books := PackedStringArray(first["books"])
	books.append_array(PackedStringArray(quiet["books"]))
	var lifted: Array = early.filter(
		func(r: Array) -> bool: return r[0] == 0 and r[3] == LiquidConstants.KIND_SEDIMENT)
	var want_lifted: Array = []
	for cell: int in [201, 202, 203]:
		want_lifted.append([0, cell, H.ASH, LiquidConstants.KIND_SEDIMENT, ONE, 480_042])
	var trapped: Array = early.filter(func(r: Array) -> bool: return r[3] == LiquidConstants.KIND_GAS)
	var want_trapped: Array = []
	var crumbs: Array = (early + late).filter(
		func(r: Array) -> bool: return r[3] == LiquidConstants.KIND_GAS and r[4] < CRUMB_Q)
	var totals: Array[int] = [_held(w, -1, H.ASH, CellWorld.OWNER_POWDER), _held(w, -1, H.ASH, CellWorld.OWNER_LIQUID)]
	var want_totals: Array[int] = [0, piles * ONE]
	var floor_water := 0
	var floor_ash := 0
	for x in range(6, 19):
		if _held(w, w.idx(x, 9), H.WATER, CellWorld.OWNER_LIQUID) >= ONE - LiquidConstants.SHARE_MIN_Q + 1:
			floor_water += 1
		floor_ash += (_held(w, w.idx(x, 9), H.ASH, CellWorld.OWNER_POWDER)
			+ _held(w, w.idx(x, 9), H.ASH, CellWorld.OWNER_LIQUID))
	var ok := (lifted == want_lifted and crumbs.is_empty() and trapped == want_trapped and late.is_empty()
		and late_removes == 0 and moved == 0
		and books.is_empty() and totals == want_totals and floor_water == 13 and floor_ash == 0)
	var msg := ("expected, for the bed of three piles, every pile lifted whole at tick 0 by the cell above it, %s, "
		+ "no gas request under %d quanta, the gas requests %s, and after %d ticks 100 ticks with no request, no "
		+ "remove and no change of the state hash, the books ok at every tick, the ash [powder-owned, liquid-owned] "
		+ "%s and the thirteen floor cells full of water to the dead band with no ash; got tick 0 lifted %s, %d gas "
		+ "requests under %d quanta (the first %s), %d gas requests in all (the first %s), then %d requests (the "
		+ "first %s), %d removes and %d hash changes, %d failed books (the first %s), the ash %s, %d floor cells of "
		+ "water to the dead band and %d of ash on the floor row") % [
			str(want_lifted), CRUMB_Q, str(want_trapped), BED_REST_TICKS, str(want_totals), str(lifted), crumbs.size(),
			CRUMB_Q, str(crumbs.slice(0, 3)), trapped.size(), str(trapped.slice(0, 5)), late.size(), str(late.slice(0, 3)),
			late_removes, moved, books.size(), str(books.slice(0, 1)), str(totals), floor_water, floor_ash]
	return H.result("tick_light_bed_under_pool_comes_to_rest", ok, msg)


static func _test_ash_onto_pool_lies_as_powder() -> Dictionary:
	## Rulings R55, R62 and R63 through whole ticks: ash poured onto a pool
	## lies on it as powder. A cell and a half of ash painted in the air
	## over column x = 15 of the pool scene (_onto_scene) falls. It is no
	## denser than the water, so it does not sink (R63); it enters the
	## room of the cells it reaches as powder, and it stays powder: no
	## liquid is above it to lift it (R62). (a) The full pool, eight
	## particles in each pool cell: the surface cells have no room, so the
	## ash lies in the row over them, ONE in (15, 8) and, rolled off the
	## heap, ONE / 2 in (16, 8), a crust on the water. (b) The pool with
	## room, five particles of water, 655_360, in each pool cell, ONE -
	## 655_360 = 393_216 of room in each: the ash fills the room of (15, 9)
	## and, rolling off, of (14, 9) and (16, 9), 393_216 in each beside the
	## cell's water, and the last 1_572_864 - 3 * 393_216 = 393_216 lie in
	## (15, 8) on the full cell under them. After ONTO_REST_TICKS = 4 and
	## 7 ticks (pinned by replay: the state last changes in ticks 3 and 6;
	## (b)'s was 5 before the settle stage, re-taken in the settling plan's
	## amendment Task A7)
	## the QUIET_TICKS = 100 ticks that follow hold no request, no remove
	## and no change of the state hash, read at every hash point and after
	## every tick's substeps. No sediment request and no remove is made
	## before them either (the air the falling ash shuts into (b)'s cells
	## is trapped, three requests of KIND_GAS), and the books hold at every
	## tick (T2). The end: all the ash powder-owned, the piles' 6_291_456
	## and the poured 1_572_864, 7_864_320, none liquid-owned; the poured
	## ash in the cells named, each settled.
	## Break: hand a powder off into any liquid, as before R55 and R63 (the
	## ash sinks into the pool as sediment), or let a liquid beside a
	## powder lift it ((b): the ash of (15, 9) goes to its neighbours'
	## water).
	var wrong := PackedStringArray()
	var cases: Array = [
		["the full pool", 8, ONTO_REST_TICKS[0], [[15, 8, ONE], [16, 8, ONE / 2]], ONE],
		["the pool with room", 5, ONTO_REST_TICKS[1], [[14, 9, 393_216], [15, 9, 393_216], [16, 9, 393_216], [15, 8, 393_216]],
			655_360],
	]
	for row: Array in cases:
		var t := _onto_scene(int(row[1]))
		var w := t.world
		var first := _watch(t, int(row[2]), L.scene_point(t))
		var quiet := _watch(t, QUIET_TICKS, first["point"])
		var early: Array = first["requests"]
		var late: Array = quiet["requests"]
		var removes := int(first["removes"]) + int(quiet["removes"])
		var moved := int(quiet["moved"])
		var books := PackedStringArray(first["books"])
		books.append_array(PackedStringArray(quiet["books"]))
		var sediment: Array = early.filter(func(r: Array) -> bool: return r[3] == LiquidConstants.KIND_SEDIMENT)
		var poured: Array = []
		var settled := 0
		for cell: Array in row[3]:
			var c := w.idx(int(cell[0]), int(cell[1]))
			poured.append([int(cell[0]), int(cell[1]), _held(w, c, H.ASH, CellWorld.OWNER_POWDER)])
			if w.settled[c] != 0:
				settled += 1
		var pool_water: Array[int] = []
		for x in range(12, 19):
			pool_water.append(_held(w, w.idx(x, 9), H.WATER, CellWorld.OWNER_LIQUID))
		var want_water: Array[int] = []
		want_water.resize(7)
		want_water.fill(int(row[4]))
		var totals: Array[int] = [_held(w, -1, H.ASH, CellWorld.OWNER_POWDER), _held(w, -1, H.ASH, CellWorld.OWNER_LIQUID)]
		var want_totals: Array[int] = [7_864_320, 0]
		if not (sediment.is_empty() and late.is_empty() and removes == 0 and moved == 0 and books.is_empty()
				and poured == row[3] and settled == poured.size() and pool_water == want_water and totals == want_totals):
			wrong.append(("%s: sediment requests %s, then after %d ticks %d requests (the first %s), %d removes in all "
				+ "and %d hash changes, %d failed books (the first %s), the poured ash %s (expected %s) with %d cells "
				+ "settled, the pool's water %s, totals %s") % [row[0], str(sediment.slice(0, 3)), int(row[2]), late.size(),
				str(late.slice(0, 3)), removes, moved, books.size(), str(books.slice(0, 1)), str(poured), str(row[3]),
				settled, str(pool_water), str(totals)])
	var msg := ("expected, over the full pool and over the pool with room, no sediment request and no remove, and "
		+ "after %s ticks 100 ticks with no request and no change of the state hash, the books ok at every tick, "
		+ "the poured ash powder-owned and settled where it lies and the ash totals [powder, liquid-owned] "
		+ "[7864320, 0]; got the wrong scenes: %s") % [str(ONTO_REST_TICKS), "; ".join(wrong)]
	return H.result("tick_ash_onto_pool_lies_as_powder", wrong.is_empty(), msg)

static func _test_rest_and_lift_meet_in_one_apply() -> Dictionary:
	## Rulings R56 and R62 through whole ticks: the cell above a pile can
	## rest its sediment and take the pile's lift in one tick, so one batch
	## holds a remove and a spawn of the same cell, substance and kind, and
	## the solver must take the remove first. The meeting scene
	## (_meet_scene) is the fixture of
	## handoff_rest_walk_completes_before_erosion (a) run through run_tick
	## and the substeps. Cell 44, over the pile of cell 52, holds water ONE /
	## 8, of mass 2^37, under ash sediment ONE / 2, of mass 2^38: it is over
	## its draft. Tick 0: the pass reads a mask that is all open before the
	## first apply, so nothing rests, and the liquid has no spare, so
	## nothing is lifted: no request and no remove. That apply uploads the
	## mask, the pile of cell 52 an obstacle in it, and the liquid, banked by
	## the piles of cells 43 and 45, is at rest through the substeps. Tick
	## 1: the rest walk moves the cell's ash, more than its water carries,
	## whole to OWNER_POWDER with the remove [44, REMOVE, ash, KIND_SEDIMENT,
	## 524_288, 524_288]; the water then carries nothing, and the erosion
	## walk lifts 2^37 / 2^19 = 262_144 of the pile into it, the request
	## [44, ash, KIND_SEDIMENT, 262_144, 120_010]: the ash's share of the
	## pile's 480_112 by fine thermal mass, (262_144 * 524_288 * 209_715) >>
	## 30 = 26_843_520 over the cell's 107_374_080 + 15_458 = 107_389_538
	## (tick_order_with_solver): 480_112 * 26_843_520 =
	## 12_887_896_074_240, / 107_389_538 = 120_010 (remainder 77_618_860);
	## the pile keeps 786_432 and 360_102. The twin applies the edits before
	## the spawns (LiquidTwinSolver.apply: LiqApply, LiqCompact, then
	## LiqSpawn), so the remove takes the four particles it was queued for,
	## 524_288 of 524_288, and the two particles the request spawns, 131_072
	## each, are alive in cell 44 after that apply with the request's
	## 120_010, beside the water: four live particles, the water being two
	## of 65_536 since tick 0. The lone clause of amendment 3 (S33) halves
	## the water particle at tick 0's apply: it is liquid, alone of its
	## key in cell 44 (the four ash sediments are another key), of
	## 131_072 in a cell of five, and that apply's mask makes the pile
	## under it an obstacle, so it is carried and not in flight; from
	## then on the cell holds two waters of one key and no boundary
	## divides them again: [2, 131_072] of water at every tick. The build
	## of tick 2 returns the lifted ash to the world as cell 44's
	## liquid-owned 262_144, which its water carries exactly (2^37 on 2^37),
	## and the powder pass of that tick drops 262_144 of the rested ash into
	## the room the lift left in the pile. The rows per tick, read after
	## run_tick: [the twin's ash sediment particles in cell 44, their
	## amount, cell 44's ash as powder, as liquid-owned, cell 52's ash as
	## powder] = [4, 524_288, 0, 524_288, ONE], [2, 262_144, 524_288, 0,
	## 786_432], then twice [2, 262_144, 262_144, 262_144, ONE]. No other
	## request and no other remove is made in the MEET_TICKS = 4 ticks, the
	## ash total, world plus handed, is 3 * ONE + ONE / 2 = 3_670_016 at
	## every hash point and the books hold at every tick (T2).
	## Break: let the twin append the spawns before it applies the edits
	## (LiquidTwinSolver.apply with LiqSpawn ahead of LiqCellLists and
	## LiqApply, the order a GPU port must not take: the remove of tick 1
	## then takes the two spawned particles with the four it was queued for,
	## no ash sediment is alive in cell 44 after that apply, the remove
	## walk's assert fires, and 262_144 of ash is missing from the books of
	## tick 2), or run the erosion walk before the rest walk (the pile finds
	## no spare at tick 1, and the lift comes at tick 2, in a batch of its
	## own), or leave the lone clause out of the apply's walk (one water
	## particle in cell 44 at every tick and three live after tick 1's
	## apply).
	var t := _meet_scene()
	var twin := t.solver as LiquidTwinSolver
	var w := t.world
	var over := w.idx(4, 5)
	var pile := w.idx(4, 6)
	var point := L.scene_point(t)
	var requests := []
	var removes := []
	var rows := []
	var books := PackedStringArray()
	var ash_totals: Array[int] = []
	var spawned_energy := -1
	var pile_energy := -1
	var live := -1
	var waters := []
	for tick in range(MEET_TICKS):
		t.run_tick()
		var held := L.books_hold(t, point["amounts"], point["energy"])
		if held != "ok":
			books.append("tick %d: %s" % [tick, held])
		point = L.hash_point(t)
		ash_totals.append(int(point["amounts"][H.ASH]))
		for r: Dictionary in w.spawn_requests:
			requests.append([tick, int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
		var sent := t.bridge.sent
		for i in range(sent.size()):
			if sent.kind[i] == LiquidEdits.REMOVE:
				removes.append([tick, sent.cell[i], sent.a[i], sent.b[i], sent.c[i], sent.d[i]])
		var afloat := _twin_holds(twin, over, H.ASH, LiquidConstants.KIND_SEDIMENT)
		waters.append(_twin_holds(twin, over, H.WATER, LiquidConstants.KIND_LIQUID).slice(0, 2))
		rows.append([afloat[0], afloat[1], _held(w, over, H.ASH, CellWorld.OWNER_POWDER),
			_held(w, over, H.ASH, CellWorld.OWNER_LIQUID), _held(w, pile, H.ASH, CellWorld.OWNER_POWDER)])
		if tick == 1:
			spawned_energy = afloat[2]
			pile_energy = w.energy[pile]
			live = twin.live_count()
		t.run_substeps()
	var want_requests := [[1, 44, H.ASH, LiquidConstants.KIND_SEDIMENT, 262_144, 120_010]]
	var want_removes := [[1, 44, H.ASH, LiquidConstants.KIND_SEDIMENT, 524_288, 524_288]]
	var want_rows := [[4, 524_288, 0, 524_288, ONE], [2, 262_144, 524_288, 0, 786_432],
		[2, 262_144, 262_144, 262_144, ONE], [2, 262_144, 262_144, 262_144, ONE]]
	var want_totals: Array[int] = [3_670_016, 3_670_016, 3_670_016, 3_670_016]
	var ok := (over == 44 and pile == 52 and requests == want_requests and removes == want_removes and rows == want_rows
		and spawned_energy == 120_010 and pile_energy == 360_102 and live == 4 and ash_totals == want_totals
		and waters == [[2, 131_072], [2, 131_072], [2, 131_072], [2, 131_072]]
		and books.is_empty() and t.messages.is_empty())
	var msg := ("expected over %d ticks the one request [tick, cell, substance, kind, amount, energy] %s and the one "
		+ "remove [tick, cell, substance, kind, amount, total] %s, in the batch of tick 1; the rows [the twin's ash "
		+ "sediment particles in cell 44, their amount, cell 44's ash powder, its liquid-owned ash, cell 52's ash "
		+ "powder] %s; after the apply of tick 1 the spawned ash alive with 120010, the pile at 360102 and 4 live "
		+ "particles; cell 44's water [particles, amount] [2, 131072] after every tick's apply; the ash total %s and the "
		+ "books ok at every tick; got requests %s, removes %s, rows %s, spawned energy %d, pile energy %d, live %d, waters "
		+ "%s, totals %s, books %s, messages %s") % [
			MEET_TICKS, str(want_requests), str(want_removes), str(want_rows), str(want_totals), str(requests), str(removes),
			str(rows), spawned_energy, pile_energy, live, str(waters), str(ash_totals), str(books), str(t.messages)]
	return H.result("tick_rest_and_lift_meet_in_one_apply", ok, msg)
