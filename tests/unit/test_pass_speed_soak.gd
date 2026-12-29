class_name TestPassSpeedSoak
extends RefCounted
## The pass-speed plan's differential soak (gate E1, plan Task 6): whole
## ticks run in pairs, every rule on (the switches as a new tick has them)
## against every rule off (PassSpeedHelpers.set_rules(t, false)), tick for
## tick, over scenes that make each rule pass work by, and nothing may
## differ: after every tick the two ticks' state hashes, the two worlds'
## hashes, the two gas fields and the two sleepers' flags
## (PassSpeedHelpers.run_pair). Each scene also asserts that every rule
## named for it passed something by over the ticks in which the world
## changed (passed w1 to w4 above 0, asserted as the brief writes it,
## ruling PS-R10), so that no comparison is vacuous. The last test holds
## the three timed doubles of the probes to their passes, counts and all
## (L7). The two members of each pair are built apart: their own world,
## props, vessel, sleeper, passes, bridge and stub, nothing shared.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const P := preload("res://tests/unit/pass_speed_helpers.gd")
const TICK_SUITE := preload("res://tests/unit/test_cell_tick.gd")
const ONE := FixedMath.FRAC_ONE
## The ticks a scene runs when it is not run until it sleeps (L10).
const SOAK_TICKS := 60
## The cut-off of a scene run until it sleeps: the tick suite's MAX_TICKS.
const MAX_TICKS := 300
## The four-column pour of the tick suite (POUR_COLUMNS there), rows 10
## and 11.
const POUR_COLUMNS: PackedInt32Array = [10, 13, 19, 22]


static func run_tests() -> Array:
	return [
		_test_soak_powder_across_chunks(),
		_test_soak_pool_moving(),
		_test_soak_layered_pool_moving(),
		_test_soak_powder_into_pool(),
		_test_soak_puff_and_sinking_front(),
		_test_soak_burner_under_liquid(),
		_test_soak_burner_under_moving_pool(),
		_test_soak_sleeps_and_wakes(),
		_test_soak_loaded_mid_run(),
		_test_soak_timed_doubles_in_step(),
	]


static func _paint(tick: int, cell: int, sub: int, own: int) -> Dictionary:
	## One paint event of a full cell, as apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": ONE, "owner": own}


static func _pour(t: CellTick, tick: int) -> Array:
	## The four-column pour as powder events for one tick: sand ONE at
	## columns 10, 13, 19 and 22, rows 10 and 11.
	var events: Array = []
	for x in POUR_COLUMNS:
		for y in range(10, 12):
			events.append(_paint(tick, t.world.idx(x, y), H.SAND, CellWorld.OWNER_POWDER))
	return events


static func _across_chunks(second_pour: bool) -> CellTick:
	## The 64x48 vessel with the four-column pour queued for tick 0 and,
	## with second_pour, again for tick 12.
	var t := P.vessel_tick(64, 48)
	t.apply_inputs(_pour(t, 0))
	if second_pour:
		t.apply_inputs(_pour(t, 12))
	return t


static func _moving_pool(layered: bool) -> CellTick:
	## LaidPools' tick with the moving pool's two readbacks laid on its stub
	## (bridge_probe.gd's _scene): each call lays its own, on its own world.
	var t := LaidPools.new_tick()
	var laid := LaidPools.moving(t, layered)
	var stub := t.solver as StubLiquidSolver
	stub.laid = [laid["first"], laid["second"]]
	return t


static func _resting_pool() -> CellTick:
	## LaidPools' tick with the resting pool's one readback laid on its stub.
	var t := LaidPools.new_tick()
	var stub := t.solver as StubLiquidSolver
	stub.laid = [LaidPools.resting(t, false)]
	return t


static func _off(t: CellTick) -> CellTick:
	## The tick with every rule off.
	P.set_rules(t, false)
	return t


static func _above(r: Dictionary, rules: PackedStringArray) -> bool:
	## Whether every rule named passed something by.
	var p: Dictionary = r["passed"]
	for rule in rules:
		if int(p[rule]) <= 0:
			return false
	return true


static func _add_passed(into: Dictionary, r: Dictionary) -> void:
	## Adds a pair's passed counts into a running sum.
	var p: Dictionary = r["passed"]
	for rule: String in ["w1", "w2", "w3", "w4"]:
		into[rule] = int(into[rule]) + int(p[rule])


static func _test_soak_powder_across_chunks() -> Dictionary:
	## Scene: the 64x48 iron vessel full of air (8 by 6 chunks of 8), sand
	## ONE as powder events at columns 10, 13, 19 and 22, rows 10 and 11, at
	## tick 0 and again at tick 12; 60 ticks. Asserts: the pair on against
	## off never differs; a third run with the rules on and
	## powder.reverse_units, paired with a second off run, never differs
	## either, and the three hashes are equal after the last tick (the
	## units' order changes nothing with the rules on). Why each rule
	## passes work by: W1, the grains fall through chunks that hold no
	## powder and wake their neighbours, which the rest rule then passes by
	## (an active chunk with no grain); W3, the air of the vessel stands in
	## pairs of cells that hold the same one gas, which diffusion passes by;
	## W4, a grain's chunk wakes its eight neighbours by its mark alone, and
	## while the vessel is at one temperature those neighbours are not
	## heat-active, so the heat run of one cycle passes them by.
	## Break: W1's flags found once a run and a grain's entry not flagging
	## its destination's chunk (PowderPass.run, _mark): both pairs part at
	## tick 1 by state_hash; or left_sleeps and up_sleeps of
	## HeatPass._conduct_chunk on the old predicate (heat-active or active):
	## both part at tick 26 by state_hash.
	var on := _across_chunks(true)
	var off := _off(_across_chunks(true))
	var r := P.run_pair(on, off, SOAK_TICKS, false)
	var rev := _across_chunks(true)
	rev.powder.reverse_units = true
	var off2 := _off(_across_chunks(true))
	var r_rev := P.run_pair(rev, off2, SOAK_TICKS, false)
	var three := on.state_hash() == off.state_hash() and rev.state_hash() == on.state_hash()
	var ok: bool = (r["diff_tick"] == -1 and r_rev["diff_tick"] == -1 and three
		and _above(r, PackedStringArray(["w1", "w3", "w4"])))
	var msg := "expected no difference in either pair, the three hashes equal and w1, w3, w4 above 0; got on/off %s; reversed/off %s; hashes %d, %d, %d" % [
		P.said(r), P.said(r_rev), on.state_hash(), off.state_hash(), rev.state_hash()]
	return H.result("soak_powder_across_chunks", ok, msg)


static func _test_soak_pool_moving() -> Dictionary:
	## Scene: LaidPools.new_tick(), the 96x72 vessel full of air, with
	## LaidPools.moving(t, false)'s two readbacks laid on its stub and handed
	## in turn; 60 ticks. Asserts: no difference, and w1 to w4 above 0. Why
	## each rule passes work by: the bridge's build writes four cells of
	## five of the pool at every tick, so every chunk of the pool and its
	## ring is active; W1, none of them holds powder, and the rest rule
	## passes them by; W2, in the air above the pool and in the pool's
	## closed cells most column segments hold no cell that can feed an
	## exchange; W3, the air above the pool stands in pairs of the same one
	## gas; W4, the chunks of the air above the pool are woken by the pool's
	## chunks' marks alone and are at one temperature.
	## Break: set_rules not writing gas.pass_by_dead: the pair stops at tick
	## 14, the off run's gas.advection.passed_segments 80, not 0.
	var on := _moving_pool(false)
	var off := _off(_moving_pool(false))
	var r := P.run_pair(on, off, SOAK_TICKS, false)
	var ok: bool = r["diff_tick"] == -1 and _above(r, PackedStringArray(["w1", "w2", "w3", "w4"]))
	return H.result("soak_pool_moving", ok, "expected no difference and w1 to w4 above 0; got %s" % P.said(r))


static func _test_soak_layered_pool_moving() -> Dictionary:
	## Scene: as soak_pool_moving with LaidPools.moving(t, true): mercury
	## from row 55 down, water above it, both in row 54; 60 ticks. Asserts
	## and why each rule passes work by: as there, the layered pool adding
	## two merge slots a cell in its row 54 and a second liquid under the
	## same air.
	## Break: set_rules not writing gas.pass_by_dead: the pair stops at tick
	## 14, the off run's gas.advection.passed_segments 80, not 0.
	var on := _moving_pool(true)
	var off := _off(_moving_pool(true))
	var r := P.run_pair(on, off, SOAK_TICKS, false)
	var ok: bool = r["diff_tick"] == -1 and _above(r, PackedStringArray(["w1", "w2", "w3", "w4"]))
	return H.result("soak_layered_pool_moving", ok, "expected no difference and w1 to w4 above 0; got %s" % P.said(r))


static func _test_soak_powder_into_pool() -> Dictionary:
	## Scene: the moving pool of soak_pool_moving; sand ONE as powder events
	## in row 20, columns 40 to 47, at tick 0 and at tick 10; 60 ticks. The
	## sand falls through the air onto the moving pool. Asserts: no
	## difference, and w1, w3 above 0. Why: W1, of the active chunks (the
	## pool's, its ring's and the sand's) only the few the sand passes
	## through hold powder, and the rest rule passes the others by; W3, the
	## air around the falling sand and above the pool stands in pairs of
	## the same one gas.
	## Break: W1's flags found once a run and a grain's entry not flagging
	## its destination's chunk: the pair parts at tick 1 by state_hash; or
	## set_rules not writing gas.pass_by_dead: it stops at tick 5, the off
	## run's gas.advection.passed_segments 640.
	var on := _moving_pool(false)
	var off := _off(_moving_pool(false))
	for t: CellTick in [on, off]:
		for tick in [0, 10]:
			var events: Array = []
			for x in range(40, 48):
				events.append(_paint(tick, t.world.idx(x, 20), H.SAND, CellWorld.OWNER_POWDER))
			t.apply_inputs(events)
	var r := P.run_pair(on, off, SOAK_TICKS, false)
	var ok: bool = r["diff_tick"] == -1 and _above(r, PackedStringArray(["w1", "w3"]))
	return H.result("soak_powder_into_pool", ok, "expected no difference and w1, w3 above 0; got %s" % P.said(r))


static func _steam_columns(t: CellTick) -> CellTick:
	## Before the first tick: the air of every open cell of columns 30 to 33
	## from row 16 down to the floor replaced by steam ONE at ambient (the
	## cell's gas emptied and compacted away, steam ONE added, the energy set
	## to ambient for what it holds). A new tick's sleeper starts awake.
	var w := t.world
	for x in range(30, 34):
		for y in range(16, w.height):
			var cell := w.idx(x, y)
			if w.mask[cell] == CellWorld.MASK_WALL:
				continue
			for s in range(w.count[cell]):
				w.amount[cell * CellWorld.SLOTS + s] = 0
			w.compact(cell)
			w.add_portion(cell, H.STEAM, ONE, CellWorld.OWNER_GAS)
			w.set_ambient(cell, t.props)
	t.apply_inputs([_paint(5, w.idx(10, 30), H.STEAM, CellWorld.OWNER_GAS)])
	return t


static func _test_soak_puff_and_sinking_front() -> Dictionary:
	## Scene: the 64x48 vessel full of air; before the first tick the air of
	## columns 30 to 33 from row 16 to the floor replaced by steam ONE at
	## ambient, and a steam ONE gas event at (10, 30) at tick 5; 60 ticks.
	## The steam column rises through the air and the air sinks into the
	## place it leaves, a front sinking through chunk rows. Asserts: no
	## difference, and w2, w3 above 0. Why: W2, the listed columns away from
	## the steam (the air at one density beside the rising column and the
	## puff) hold segments in which no cell can feed an exchange, which the
	## substeps pass by; W3, the air away from the column and the puff
	## stands in pairs of the same one gas.
	## Break: GasAdvection._advance not making live the cell below an
	## exchange (cell + width): the pair parts at tick 0 by state_hash; or
	## GasField.refresh_cell leaving sole unwritten: at tick 0 by
	## state_hash; or set_rules not writing gas.pass_by_dead: it stops at
	## tick 0, the off run's gas.advection.passed_segments 160.
	var on := _steam_columns(P.vessel_tick(64, 48))
	var off := _off(_steam_columns(P.vessel_tick(64, 48)))
	var r := P.run_pair(on, off, SOAK_TICKS, false)
	var ok: bool = r["diff_tick"] == -1 and _above(r, PackedStringArray(["w2", "w3"]))
	return H.result("soak_puff_and_sinking_front", ok, "expected no difference and w2, w3 above 0; got %s" % P.said(r))


static func _test_soak_burner_under_liquid() -> Dictionary:
	## Scene: LaidPools.new_tick() with LaidPools.resting(t, false)'s one
	## readback laid (the cauldron half full of water at rest), a burner-on
	## event at tick 0; 60 ticks. The burner heats the vessel's floor under
	## the pool. Asserts: no difference, and w3, w4 above 0. Why: W3, the
	## air above the pool stands in pairs of the same one gas; W4, the
	## burner's cells and the warming wall mark their chunks, whose
	## neighbours wake by those marks alone, and the ones away from the
	## warm front are not heat-active, so the heat run passes them by.
	## Break: left_sleeps and up_sleeps of HeatPass._conduct_chunk on the
	## old predicate (heat-active or active): the pair parts at tick 1 by
	## state_hash; or set_rules not writing gas.pass_by_dead: it stops at
	## tick 12, the off run's gas.advection.passed_segments 50.
	var on := _resting_pool()
	var off := _off(_resting_pool())
	for t: CellTick in [on, off]:
		t.apply_inputs([{"tick": 0, "type": "burner", "on": true}])
	var r := P.run_pair(on, off, SOAK_TICKS, false)
	var ok: bool = r["diff_tick"] == -1 and _above(r, PackedStringArray(["w3", "w4"]))
	return H.result("soak_burner_under_liquid", ok, "expected no difference and w3, w4 above 0; got %s" % P.said(r))


static func _test_soak_burner_under_moving_pool() -> Dictionary:
	## Scene (the final review's Minor 10 and first recommended check;
	## ledger ruling PS-R23): the moving pool of soak_pool_moving
	## (_moving_pool(false) for both members, the off member through _off)
	## with a burner-on event at tick 0 on both, as soak_burner_under_liquid
	## queues it; 60 ticks. The bridge's build rewrites cells of the pool at
	## every tick while the burner heats the vessel's floor under it, so a
	## heat flux runs through chunks the pool keeps active. Asserts: no
	## difference, and w3, w4 above 0. Why: W3, the air above the pool
	## stands in pairs of the same one gas, which diffusion passes by; W4,
	## the chunks of the air above the pool are woken by the pool's chunks'
	## marks alone, and those away from the warm front are not heat-active,
	## so the heat run of one cycle passes them by.
	## Break: left_sleeps and up_sleeps of HeatPass._conduct_chunk on the
	## old predicate (heat-active or active): the pair parts at tick 2 by
	## state_hash.
	var on := _moving_pool(false)
	var off := _off(_moving_pool(false))
	for t: CellTick in [on, off]:
		t.apply_inputs([{"tick": 0, "type": "burner", "on": true}])
	var r := P.run_pair(on, off, SOAK_TICKS, false)
	var ok: bool = r["diff_tick"] == -1 and _above(r, PackedStringArray(["w3", "w4"]))
	return H.result("soak_burner_under_moving_pool", ok, "expected no difference and w3, w4 above 0; got %s" % P.said(r))


static func _thin_pour() -> CellTick:
	## The scene of the tick suite's tick_thin_pour_sleeps: the 96x72 vessel
	## full of air with 3x3 sand blobs painted (TestCellTick._paint_sand_blob,
	## the suite's own fixture) at the centres x in 20, 23, ..., 74 and y in
	## 60, 63, 66.
	var t := P.vessel_tick(96, 72)
	for cx in range(20, 76, 3):
		for cy in range(60, 67, 3):
			TICK_SUITE._paint_sand_blob(t, cx, cy)
	return t


static func _thin_pour_events(t: CellTick, tick: int) -> Array:
	## The same pour as powder events for one tick: sand ONE in every
	## in-bounds open cell of each 3x3 blob of _thin_pour.
	var events: Array = []
	var w := t.world
	for cx in range(20, 76, 3):
		for cy in range(60, 67, 3):
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var x := cx + dx
					var y := cy + dy
					if w.in_bounds(x, y) and w.mask[w.idx(x, y)] != CellWorld.MASK_WALL:
						events.append(_paint(tick, w.idx(x, y), H.SAND, CellWorld.OWNER_POWDER))
	return events


static func _test_soak_sleeps_and_wakes() -> Dictionary:
	## Scene: the tick suite's thin pour (_thin_pour), the pair run until
	## the first tick whose passes find no chunk active (at most 300 ticks);
	## then the same pour as powder events (sand ONE in every open cell of
	## the blobs) queued on both for the next tick, which falls into the
	## cells the slab's settling left empty, and the pair run until asleep
	## again or for 60 ticks. Asserts: no difference in either part, the
	## first part asleep (asleep_tick at 0 or above), and w1 above 0 over
	## both. Why W1 passes work by: the slab lies in the vessel's bottom
	## chunk rows; the chunks above and beside it that its marks wake hold
	## no powder, and the rest rule passes them by.
	## Break: left_sleeps and up_sleeps of HeatPass._conduct_chunk on the
	## old predicate (heat-active or active): the first part parts at tick 1
	## by state_hash; or set_rules not writing gas.pass_by_dead: the second
	## part stops at tick 15, the off run's gas.advection.passed_segments 50.
	var on := _thin_pour()
	var off := _off(_thin_pour())
	var r1 := P.run_pair(on, off, MAX_TICKS, true)
	var r2 := {"diff_tick": -1, "what": "not run", "ticks": 0, "asleep_tick": -1, "passed": {"w1": 0, "w2": 0, "w3": 0, "w4": 0}}
	if r1["diff_tick"] == -1:
		for t: CellTick in [on, off]:
			t.apply_inputs(_thin_pour_events(t, t.tick_index))
		r2 = P.run_pair(on, off, SOAK_TICKS, true)
	var sum := {"w1": 0, "w2": 0, "w3": 0, "w4": 0}
	_add_passed(sum, r1)
	_add_passed(sum, r2)
	var ok: bool = r1["diff_tick"] == -1 and r2["diff_tick"] == -1 and r1["asleep_tick"] >= 0 and int(sum["w1"]) > 0
	var msg := "expected no difference in either part, the first asleep and w1 above 0 over both; got first %s; second %s; w1 over both %d" % [
		P.said(r1), P.said(r2), sum["w1"]]
	return H.result("soak_sleeps_and_wakes", ok, msg)


static func _test_soak_loaded_mid_run() -> Dictionary:
	## Scene (Review Focus 1): soak_powder_across_chunks' pair without its
	## second pour, 8 ticks; then each tick replaced by
	## LiquidTestHelpers.loaded of itself (a new world copied, a new
	## vessel, a new sleeper started awake, new passes with the switches at
	## their defaults) and set_rules applied again (on to the on run's copy,
	## off to the off run's), 12 more ticks, beside the on run never loaded
	## (the first on tick, run on), whose state hash the loaded on run's
	## must equal after every tick. Asserts: no difference in either part,
	## the loaded run equal to the run never loaded at every tick, and w1
	## above 0 over the 20 ticks. Why W1 passes work by: as in
	## soak_powder_across_chunks, the grains wake chunks that hold no
	## powder; after the load the new sleeper starts with every chunk
	## active, and the rest rule passes by every one of them that holds no
	## grain.
	## Break: W1's flags found once a run and a grain's entry not flagging
	## its destination's chunk: the pair parts at tick 1, before the load,
	## by state_hash; or set_rules not applied again to the off run's loaded
	## copy: the pair stops at tick 8, the first after the load, the off
	## run's gas.same_sole_pairs 5013.
	var on := _across_chunks(false)
	var off := _off(_across_chunks(false))
	var r1 := P.run_pair(on, off, 8, false)
	var sum := {"w1": 0, "w2": 0, "w3": 0, "w4": 0}
	_add_passed(sum, r1)
	var never := on
	var on2: CellTick = L.loaded(on)
	var off2: CellTick = L.loaded(off)
	P.set_rules(on2, true)
	P.set_rules(off2, false)
	var diff := "" if r1["diff_tick"] == -1 else "before the load: %s" % P.said(r1)
	var ticks := 0
	while diff == "" and ticks < 12:
		var r := P.run_pair(on2, off2, 1, false)
		_add_passed(sum, r)
		never.run_tick()
		ticks += 1
		if r["diff_tick"] != -1:
			diff = "after the load: %s" % P.said(r)
		elif on2.state_hash() != never.state_hash():
			diff = "after the load, tick %d: the loaded on run's hash %d against the run never loaded %d" % [
				on2.tick_index - 1, on2.state_hash(), never.state_hash()]
	var ok: bool = diff == "" and ticks == 12 and int(sum["w1"]) > 0
	var msg := "expected no difference over 8 + 12 ticks, the loaded run equal to the run never loaded, and w1 above 0; got %s; %d ticks after the load; passed w1 %d w2 %d w3 %d w4 %d" % [
		"no difference" if diff == "" else diff, ticks, sum["w1"], sum["w2"], sum["w3"], sum["w4"]]
	return H.result("soak_loaded_mid_run", ok, msg)


static func _test_soak_timed_doubles_in_step() -> Dictionary:
	## Scene (risk 7; L7): the moving pool, rules on, 10 ticks, beside a
	## second moving pool whose heat, powder and gas passes are the probes'
	## timed doubles (TimedHeatPass, TimedPowderPass, TimedGasPass). Asserts:
	## after every tick equal state hashes and equal heat.visited_chunks,
	## powder.walked_chunks, powder.holder_searches, gas.same_sole_pairs,
	## gas.advection.passed_segments and sleep.heat_cycles: a double repeats
	## its pass's calls (L7) and must count what the pass counts. No rule is
	## named: both runs have every rule on.
	## Break: TimedHeatPass.run without its call of _enter: at tick 1
	## heat.visited_chunks 68 against 208 (the double's count no longer
	## cleared at its run's head).
	var plain := _moving_pool(false)
	var timed := _moving_pool(false)
	timed.heat = TimedHeatPass.new()
	timed.powder = TimedPowderPass.new()
	timed.gas = TimedGasPass.new()
	var diff := ""
	var tick := 0
	while diff == "" and tick < 10:
		plain.run_tick()
		timed.run_tick()
		var seg_plain := -1 if plain.gas.advection == null else plain.gas.advection.passed_segments
		var seg_timed := -1 if timed.gas.advection == null else timed.gas.advection.passed_segments
		if plain.state_hash() != timed.state_hash():
			diff = "state_hash %d against %d" % [plain.state_hash(), timed.state_hash()]
		elif plain.heat.visited_chunks != timed.heat.visited_chunks:
			diff = "heat.visited_chunks %d against %d" % [plain.heat.visited_chunks, timed.heat.visited_chunks]
		elif plain.powder.walked_chunks != timed.powder.walked_chunks:
			diff = "powder.walked_chunks %d against %d" % [plain.powder.walked_chunks, timed.powder.walked_chunks]
		elif plain.powder.holder_searches != timed.powder.holder_searches:
			diff = "powder.holder_searches %d against %d" % [plain.powder.holder_searches, timed.powder.holder_searches]
		elif plain.gas.same_sole_pairs != timed.gas.same_sole_pairs:
			diff = "gas.same_sole_pairs %d against %d" % [plain.gas.same_sole_pairs, timed.gas.same_sole_pairs]
		elif seg_plain != seg_timed:
			diff = "gas.advection.passed_segments %d against %d" % [seg_plain, seg_timed]
		elif plain.sleep.heat_cycles != timed.sleep.heat_cycles:
			diff = "sleep.heat_cycles %d against %d" % [plain.sleep.heat_cycles, timed.sleep.heat_cycles]
		if diff != "":
			diff = "tick %d: %s" % [tick, diff]
		tick += 1
	var ok: bool = diff == "" and tick == 10
	var msg := "expected the timed doubles in step with the passes over 10 ticks; got %s after %d ticks (last counts: visited %d, walked %d, same-sole pairs %d, heat cycles %d)" % [
		"no difference" if diff == "" else diff, tick, plain.heat.visited_chunks, plain.powder.walked_chunks, plain.gas.same_sole_pairs,
		plain.sleep.heat_cycles]
	return H.result("soak_timed_doubles_in_step", ok, msg)
