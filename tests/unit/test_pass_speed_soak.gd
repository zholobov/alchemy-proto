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
## props, vessel, sleeper, passes, bridge and stub, nothing shared. Round 2
## (R2-L6) adds to every pair a third tick, the scene built a third time
## by the same builder with PassSpeedHelpers.set_references and every rule
## on (_was): the tick the round started from, held to the on run after
## every tick by the same comparisons; each scene asserts that it never
## differed (was_diff_tick -1) and that every form's count read 0 in it
## (was_fast), the burner scenes that heat's form was taken in the on run
## (fast["conductivities_formed"] above 0), the powder scenes that the
## powder's walks were taken in it (fast["fall_walks"] and
## fast["roll_walks"] above 0) and weighed slots by form F12's walk in it
## (fast["speed_walks"] above 0), the two moving pools that the gas
## advection's listing put origins out before their slots in it
## (fast["unwalked_origins"] above 0) and that the gas pass's pooling
## delivered by _deliver_fast in it (fast["fast_deliveries"] above 0), the
## powder across chunks that the gas pass's links called _list_link in it
## (fast["link_calls"] above 0) and the puff that its diffusion called
## _list_diffusion in it (fast["diffusion_calls"] above 0) and that its
## pooling, too, delivered by _deliver_fast in it (fast["fast_deliveries"]
## above 0) and that its field's refresh_touched handed cells to
## refresh_list in it (fast["list_refreshed"] above 0) and that its
## advection's rise stepped origins in it (fast["rise_origins"] above 0),
## and every scene that the gas field's rebuild took cells from its stack
## in the on run (fast["flood_cells"] above 0, _flooded), and the two
## moving pools and the twin pour that the bridge's apply formed shares in
## its loop in the on run (fast["shares_in_place"] above 0), and the same
## three, the powder into the pool and the burner under the moving pool
## that the bridge's build tested cells for its blob in its loop in the on
## run (fast["blob_tested"] above 0), and those five that the bridge's
## build entered cells by each of the two direct entries of its step 3 and
## dropped cells in step 1's walk of its list in the on run
## (fast["entered_alone"], fast["entered_open"] and
## fast["dropped_in_place"] above 0, _entered), and the burner under the
## resting pool the first and the third of these. The twin pour is the one
## scene under a real solver (LiquidTwinSolver): the solver answers the
## apply, and the next readback is what it made of the edits and the mask.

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
		_test_soak_twin_pour(),
		_test_soak_timed_doubles_in_step(),
		_test_soak_reference_tick_is_the_references(),
		_test_soak_set_rules_writes_every_switch(),
		_test_soak_set_references_carries_every_switch(),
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


static func _was(t: CellTick) -> CellTick:
	## The tick as the third tick of a pair: the references in its passes'
	## place (PassSpeedHelpers.set_references) and every rule on.
	P.set_references(t)
	P.set_rules(t, true)
	return t


static func _was_clean(r: Dictionary) -> bool:
	## Whether the third tick never differed from the on run and every
	## form's count read 0 in it over the ticks run.
	if int(r["was_diff_tick"]) != -1:
		return false
	var was_fast: Dictionary = r["was_fast"]
	for count_name: String in was_fast:
		if int(was_fast[count_name]) != 0:
			return false
	return true


static func _walked(r: Dictionary) -> bool:
	## Whether the powder's two walks were taken in the on run (the forms'
	## counts fall_walks and roll_walks above 0 over the ticks run) and
	## weighed slots by form F12's walk in it (speed_walks, the calls of
	## PowderPass._speed_walk, above 0 over the ticks run).
	var fast: Dictionary = r["fast"]
	return int(fast["fall_walks"]) > 0 and int(fast["roll_walks"]) > 0 and int(fast["speed_walks"]) > 0


static func _flooded(r: Dictionary) -> bool:
	## Whether the gas field's rebuild (form F6) took cells from its stack
	## in the on run (fast["flood_cells"] above 0 over the ticks run): the
	## gas pass's first run makes its field, whose refresh_all rebuilds the
	## bodies, and flood_cells holds the last rebuild's figure, the free
	## cells of the world; a scene's vessel holds free cells, and the
	## assertion holds that one rebuild was the product's.
	return int(r["fast"]["flood_cells"]) > 0


static func _entered(r: Dictionary) -> bool:
	## Whether the bridge's build (form F1's second half) entered a cell by
	## each of the two direct entries of its step 3 and dropped a cell in
	## step 1's walk of its list in the on run (fast["entered_alone"],
	## fast["entered_open"] and fast["dropped_in_place"] above 0 over the
	## ticks run; each is set to 0 at every build's head, so a sum is its
	## builds' own figures). The assertions hold that some build's step 3
	## reached an open cell with no escaped and no overflow entry, every
	## merge slot in use above 0, that held no portion and whose slots sum
	## to the portion's bound or less; that some build's reached such a
	## cell that the first entry does not take, with a slot for each of
	## its merge slots; and that some build walked a list (one behind the
	## run's first: the first build walks every cell and adds 0) that
	## holds a cell that is no wall and has no portion with a solvent word.
	var fast: Dictionary = r["fast"]
	return int(fast["entered_alone"]) > 0 and int(fast["entered_open"]) > 0 and int(fast["dropped_in_place"]) > 0


static func _above(r: Dictionary, rules: PackedStringArray) -> bool:
	## Whether every rule named passed something by.
	var p: Dictionary = r["passed"]
	for rule in rules:
		if int(p[rule]) <= 0:
			return false
	return true


static func _add_passed(into: Dictionary, r: Dictionary) -> void:
	## Adds a pair's passed counts into a running sum, by the keys of
	## PassSpeedHelpers.PASSED_KEYS (a key the sum does not hold yet starts
	## at 0).
	var p: Dictionary = r["passed"]
	for rule in P.PASSED_KEYS:
		into[rule] = int(into.get(rule, 0)) + int(p[rule])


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
	## heat-active, so the heat run of one cycle passes them by. The gas
	## pass's links call _list_link in both on runs (fast["link_calls"]
	## above 0): a cell of the pour holds sand ONE, a pile (solid at least
	## PowderPass.POWDER_SOLID_Q), and an active pile calls _list_link
	## toward each in-bounds neighbour; the assertion holds that some
	## tick's links made a call. The powder's walks weigh slots by form
	## F12's walk in both on runs (fast["speed_walks"] above 0, _walked):
	## the fall weighs every grain of the pour against the cell below it.
	## fast["flood_cells"] above 0 in both on runs (_flooded).
	## Break: W1's flags found once a run and a grain's entry not flagging
	## its destination's chunk (PowderPass.run, _mark): both pairs part at
	## tick 1 by state_hash; or left_sleeps and up_sleeps of
	## HeatPass._conduct_chunk on the old predicate (heat-active or active):
	## both part at tick 26 by state_hash; or PowderPass._fall_column and
	## _roll_pair not adding their calls to speed_walks: fast's speed_walks
	## reads 0 here and in soak_powder_into_pool.
	var on := _across_chunks(true)
	var off := _off(_across_chunks(true))
	var was := _was(_across_chunks(true))
	var r := P.run_pair(on, off, SOAK_TICKS, false, was)
	var rev := _across_chunks(true)
	rev.powder.reverse_units = true
	var off2 := _off(_across_chunks(true))
	var was_rev := _across_chunks(true)
	was_rev.powder.reverse_units = true
	was_rev = _was(was_rev)
	var r_rev := P.run_pair(rev, off2, SOAK_TICKS, false, was_rev)
	var three := on.state_hash() == off.state_hash() and rev.state_hash() == on.state_hash()
	var ok: bool = (r["diff_tick"] == -1 and r_rev["diff_tick"] == -1 and three
		and _above(r, PackedStringArray(["w1", "w3", "w4"])) and _was_clean(r) and _was_clean(r_rev)
		and _walked(r) and _walked(r_rev) and int(r["fast"]["link_calls"]) > 0 and int(r_rev["fast"]["link_calls"]) > 0
		and _flooded(r) and _flooded(r_rev))
	var msg := "expected no difference in either pair or its third tick, every form's count 0 in the third, the three hashes equal, w1, w3, w4 above 0 and fall_walks, roll_walks, speed_walks, link_calls and flood_cells above 0 in both on runs; got on/off %s; reversed/off %s; hashes %d, %d, %d" % [
		P.said(r), P.said(r_rev), on.state_hash(), off.state_hash(), rev.state_hash()]
	return H.result("soak_powder_across_chunks", ok, msg)


static func _test_soak_pool_moving() -> Dictionary:
	## Scene: LaidPools.new_tick(), the 96x72 vessel full of air, with
	## LaidPools.moving(t, false)'s two readbacks laid on its stub and handed
	## in turn; 60 ticks. Asserts: no difference, and w1 to w4, w7 and w10
	## above 0. Why each rule passes work by: the bridge's build writes four
	## cells of five of the pool at every tick, so every chunk of the pool
	## and its ring is active; W1, none of them holds powder, and the rest rule
	## passes them by; W7, no chunk of the world holds powder or a fall
	## carry, so every substep's search flags none and its walks are passed
	## by (3 a tick); W2, in the air above the pool and in the pool's
	## closed cells most column segments hold no cell that can feed an
	## exchange; W3, the air above the pool stands in pairs of the same one
	## gas; W4, the chunks of the air above the pool are woken by the pool's
	## chunks' marks alone and are at one temperature; W10, those same
	## chunks, woken by the marks next to them alone and written by no pass,
	## are not refreshed by the gas snapshot, whose chain of looks stands
	## from the tick's first run on (a look behind every begin_tick). The
	## gas advection's listing puts origins out before their slots in the
	## on run (fast["unwalked_origins"] above 0): every chunk of the pool is
	## active, and an open cell of the pool whose cell above is closed by
	## its liquid (pairs 1, 8 and 9 in both readbacks, 6 and 7 at thirteen
	## twelfths) or open with its air taken out (6 and 7 at twelve) is an
	## origin with a closed cell or no gas above; the assertion holds that
	## the pool's pattern sets such cells one above the other. The gas
	## pass's pooling delivers by _deliver_fast in the on run
	## (fast["fast_deliveries"] above 0): the assertion holds that some
	## tick's pooling met a body out of band and reached its distribution
	## with an eligible deficit cell. fast["flood_cells"] above 0
	## (_flooded). The bridge's apply forms shares in its loop in the on run
	## (fast["shares_in_place"] above 0): the readbacks lay the pool's water
	## in the open cells of rows 38 to 70, which the vessel fills with air,
	## and a cell that keeps a portion of another owner beside its water, is
	## no wall and holds no dissolved portion has its share formed in the
	## loop; the assertion holds that the builds leave such cells. The
	## bridge's build tests cells for its blob in its loop in the on run
	## (fast["blob_tested"] above 0): the readbacks hold no overflow entry
	## (LaidPools writes no overflow list), and the assertion holds that a
	## build's list holds a cell with a portion that is no wall. The
	## bridge's build enters cells by each of its two direct entries and
	## drops cells in the walk of its list in the on run (_entered). The
	## readbacks name the pool's 2377 open cells, in pairs of ten kinds
	## (LaidPools.moving): 1188 whole pairs, kinds 0 to 7 of 119 pairs each
	## and 8 and 9 of 118, and a last cell alone that is still. The still
	## pairs and the pairs that stay open (kinds 0 and 2 to 5: 5 * 119
	## pairs and the last cell, 1191 cells) keep their air, so the first
	## build's step 3 reaches each holding one portion and with one merge
	## slot in use, a slot for it: the second entry's. The other pairs
	## (kinds 1 and 6 to 9: 3 * 119 + 2 * 118 pairs, 1186 cells) have their
	## air taken out and hold no portion, and their one slot holds fourteen
	## twelfths of a cell at most, under the portion's bound of 32 cells:
	## the first entry's. The readbacks hold no escaped and no overflow
	## entry and no slot of no amount. So behind tick 0 entered_alone is
	## 1186 and entered_open 1191 (the sums over the 60 ticks are above
	## those; the assertions ask no more than above 0), and every build
	## behind the first walks the list the build before it left, which
	## holds those cells, none a wall.
	## Break: set_rules not writing gas.pass_by_dead: the pair stops at tick
	## 14, the off run's gas.advection.passed_segments 80, not 0; or
	## set_rules not writing gas.snap_by_marks: the pair stops at tick 1,
	## the off run's gas.snap_passed 2048, not 0; or
	## GasPooling._remove_surplus forming a share's fine thermal mass
	## without its low term: the third tick parts from the on run at tick 0
	## by state_hash; or GasPooling._deliver_fast not counting: fast's
	## fast_deliveries reads 0; or LiquidBridge._form_set_energy not counting
	## shares_in_place: fast's shares_in_place reads 0; or
	## LiquidBridge._displace not counting blob_tested: fast's blob_tested
	## reads 0; or ReferenceBridgeWalks without its _displace (the
	## product's then runs in the third tick): the third tick parts at tick
	## 0, its blob_tested 1191, not 0; or LiquidBridge.build not counting
	## entered_alone, or entered_open, or LiquidBridge._drop_and_list not
	## counting dropped_in_place: fast's count of that name reads 0; or
	## ReferenceBridgeWalks without its build (the product's then runs in
	## the third tick): the third tick stops at tick 0, "the reference
	## tick's count entered_alone is not 0" (1186); or ReferenceBridgeWalks
	## without its _drop_and_list: the third tick stops at tick 1, "the
	## reference tick's count dropped_in_place is not 0" (2377).
	var on := _moving_pool(false)
	var off := _off(_moving_pool(false))
	var was := _was(_moving_pool(false))
	var r := P.run_pair(on, off, SOAK_TICKS, false, was)
	var unwalked: int = r["fast"]["unwalked_origins"]
	var deliveries: int = r["fast"]["fast_deliveries"]
	var shares: int = r["fast"]["shares_in_place"]
	var tested: int = r["fast"]["blob_tested"]
	var ok: bool = (r["diff_tick"] == -1 and _above(r, PackedStringArray(["w1", "w2", "w3", "w4", "w7", "w10"]))
		and _was_clean(r) and unwalked > 0 and deliveries > 0 and _flooded(r) and shares > 0 and tested > 0
		and _entered(r))
	return H.result("soak_pool_moving", ok, "expected no difference, none in the third tick, every form's count 0 there, w1 to w4, w7 and w10 above 0 and fast[\"unwalked_origins\"], fast[\"fast_deliveries\"], fast[\"flood_cells\"], fast[\"shares_in_place\"], fast[\"blob_tested\"], fast[\"entered_alone\"], fast[\"entered_open\"] and fast[\"dropped_in_place\"] above 0; got %s" % P.said(r))


static func _test_soak_layered_pool_moving() -> Dictionary:
	## Scene: as soak_pool_moving with LaidPools.moving(t, true): mercury
	## from row 55 down, water above it, both in row 54; 60 ticks. Asserts
	## and why each rule passes work by: as there (w7 and w10 above 0
	## included), the
	## layered pool adding two merge slots a cell in its row 54 and a second
	## liquid under the same air; fast["unwalked_origins"] above 0 as there, the pattern of
	## the pairs being the same, and fast["fast_deliveries"],
	## fast["flood_cells"], fast["shares_in_place"] and fast["blob_tested"]
	## above 0 as there, and the build's three counts above 0 as there
	## (_entered).
	## Break: set_rules not writing gas.pass_by_dead: the pair stops at tick
	## 14, the off run's gas.advection.passed_segments 80, not 0; or
	## set_rules not writing gas.snap_by_marks: the pair stops at tick 1,
	## the off run's gas.snap_passed 2048, not 0; or
	## LiquidBridge._form_set_energy not counting shares_in_place: fast's
	## shares_in_place reads 0; or LiquidBridge._displace not counting
	## blob_tested: fast's blob_tested reads 0; or LiquidBridge.build not
	## counting entered_open: fast's entered_open reads 0; or the search
	## of the second direct entry of LiquidBridge.build's step 3 without
	## its substance term (a cell's second liquid joined to its first):
	## the pair agrees and its third tick parts at tick 0 by state_hash.
	var on := _moving_pool(true)
	var off := _off(_moving_pool(true))
	var was := _was(_moving_pool(true))
	var r := P.run_pair(on, off, SOAK_TICKS, false, was)
	var unwalked: int = r["fast"]["unwalked_origins"]
	var deliveries: int = r["fast"]["fast_deliveries"]
	var shares: int = r["fast"]["shares_in_place"]
	var tested: int = r["fast"]["blob_tested"]
	var ok: bool = (r["diff_tick"] == -1 and _above(r, PackedStringArray(["w1", "w2", "w3", "w4", "w7", "w10"]))
		and _was_clean(r) and unwalked > 0 and deliveries > 0 and _flooded(r) and shares > 0 and tested > 0
		and _entered(r))
	return H.result("soak_layered_pool_moving", ok, "expected no difference, none in the third tick, every form's count 0 there, w1 to w4, w7 and w10 above 0 and fast[\"unwalked_origins\"], fast[\"fast_deliveries\"], fast[\"flood_cells\"], fast[\"shares_in_place\"], fast[\"blob_tested\"], fast[\"entered_alone\"], fast[\"entered_open\"] and fast[\"dropped_in_place\"] above 0; got %s" % P.said(r))


static func _test_soak_powder_into_pool() -> Dictionary:
	## Scene: the moving pool of soak_pool_moving; sand ONE as powder events
	## in row 20, columns 40 to 47, at tick 0 and at tick 10; 60 ticks. The
	## sand falls through the air onto the moving pool. Asserts: no
	## difference, and w1, w3 above 0. Why: W1, of the active chunks (the
	## pool's, its ring's and the sand's) only the few the sand passes
	## through hold powder, and the rest rule passes the others by; W3, the
	## air around the falling sand and above the pool stands in pairs of
	## the same one gas. fast["flood_cells"] above 0 (_flooded), and
	## fast["blob_tested"] above 0 as in soak_pool_moving, and the build's
	## three counts above 0 as there (_entered).
	## Break: W1's flags found once a run and a grain's entry not flagging
	## its destination's chunk: the pair parts at tick 1 by state_hash; or
	## set_rules not writing gas.pass_by_dead: it stops at tick 5, the off
	## run's gas.advection.passed_segments 640; or LiquidBridge._displace
	## not counting blob_tested: fast's blob_tested reads 0; or
	## LiquidBridge.build not counting entered_open: fast's entered_open
	## reads 0.
	var on := _moving_pool(false)
	var off := _off(_moving_pool(false))
	var was := _was(_moving_pool(false))
	for t: CellTick in [on, off, was]:
		for tick in [0, 10]:
			var events: Array = []
			for x in range(40, 48):
				events.append(_paint(tick, t.world.idx(x, 20), H.SAND, CellWorld.OWNER_POWDER))
			t.apply_inputs(events)
	var r := P.run_pair(on, off, SOAK_TICKS, false, was)
	var ok: bool = (r["diff_tick"] == -1 and _above(r, PackedStringArray(["w1", "w3"])) and _was_clean(r)
		and _walked(r) and _flooded(r) and int(r["fast"]["blob_tested"]) > 0 and _entered(r))
	return H.result("soak_powder_into_pool", ok, "expected no difference, none in the third tick, every form's count 0 there, w1, w3 above 0 and fall_walks, roll_walks, speed_walks, flood_cells, blob_tested, entered_alone, entered_open and dropped_in_place above 0 in the on run; got %s" % P.said(r))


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
	## stands in pairs of the same one gas. The gas pass's diffusion calls
	## _list_diffusion in the on run (fast["diffusion_calls"] above 0): as
	## laid, at the column's sides steam ONE stands beside air ONE, two free
	## cells whose sole gases differ, a pair rule W3 hands on and whose
	## other cell diffuses; the assertion holds that some tick's diffusion
	## made a call. The gas pass's pooling delivers by _deliver_fast in the
	## on run (fast["fast_deliveries"] above 0, the count summed over the 60
	## ticks): the assertion holds that some tick's pooling met a body out
	## of band and reached its distribution with an eligible deficit cell.
	## The gas field's refresh_touched hands cells to refresh_list in the on
	## run (fast["list_refreshed"] above 0, the count summed over the 60
	## ticks; it holds the run's last refresh_touched, behind the sky
	## reset): the assertion holds that some tick's last refresh listed a
	## cell. fast["flood_cells"] above 0 (_flooded). The gas advection's
	## rise steps origins in the on run (fast["rise_origins"] above 0, the
	## count summed over the 60 ticks): as laid, the steam of the four
	## columns lifts under the air above it, so the first tick's listing
	## lists those columns and its rise steps their origins.
	## Break: GasAdvection._advance not making live the cell below an
	## exchange (cell + width): the pair parts at tick 0 by state_hash; or
	## GasField.refresh_cell leaving sole unwritten: at tick 0 by
	## state_hash; or set_rules not writing gas.pass_by_dead: it stops at
	## tick 0, the off run's gas.advection.passed_segments 160; or
	## GasPooling._deliver_fast not counting: fast's fast_deliveries reads
	## 0; or GasField.refresh_touched not setting list_refreshed: fast's
	## list_refreshed reads 0; or the right scan of GasField.rebuild_bodies
	## without its sky test: the third tick parts at tick 0 by the gas
	## field's sky_adjacent; or rebuild_bodies not counting its pops: fast's
	## flood_cells reads 0 here and in every scene that asserts it; or
	## GasAdvection._rise_column not adding its origins to rise_origins:
	## fast's rise_origins reads 0.
	var on := _steam_columns(P.vessel_tick(64, 48))
	var off := _off(_steam_columns(P.vessel_tick(64, 48)))
	var was := _was(_steam_columns(P.vessel_tick(64, 48)))
	var r := P.run_pair(on, off, SOAK_TICKS, false, was)
	var ok: bool = (r["diff_tick"] == -1 and _above(r, PackedStringArray(["w2", "w3"])) and _was_clean(r)
		and int(r["fast"]["diffusion_calls"]) > 0 and int(r["fast"]["fast_deliveries"]) > 0
		and int(r["fast"]["list_refreshed"]) > 0 and _flooded(r) and int(r["fast"]["rise_origins"]) > 0)
	return H.result("soak_puff_and_sinking_front", ok, "expected no difference, none in the third tick, every form's count 0 there, w2, w3 above 0 and fast[\"diffusion_calls\"], fast[\"fast_deliveries\"], fast[\"list_refreshed\"], fast[\"flood_cells\"] and fast[\"rise_origins\"] above 0; got %s" % P.said(r))


static func _test_soak_burner_under_liquid() -> Dictionary:
	## Scene: LaidPools.new_tick() with LaidPools.resting(t, false)'s one
	## readback laid (the cauldron half full of water at rest), a burner-on
	## event at tick 0; 60 ticks. The burner heats the vessel's floor under
	## the pool. Asserts: no difference, and w3, w4 above 0. Why: W3, the
	## air above the pool stands in pairs of the same one gas; W4, the
	## burner's cells and the warming wall mark their chunks, whose
	## neighbours wake by those marks alone, and the ones away from the
	## warm front are not heat-active, so the heat run passes them by.
	## fast["flood_cells"] above 0 (_flooded). The bridge's build enters
	## cells by the first direct entry of its step 3 and drops cells in the
	## walk of its list in the on run (fast["entered_alone"] and
	## fast["dropped_in_place"] above 0): the assertions hold that some
	## build's step 3 reached an open cell the readback names that held no
	## portion (LaidPools.resting takes the air out of the cells its
	## readback names), and that some build behind the first walked a list
	## holding a cell that is no wall and has no dissolved portion.
	## fast["entered_open"] is 0 and fast["dropped_in_place"] is under
	## fast["entered_alone"]: the readback names the same 2377 cells at
	## every tick, each holding no portion as step 3 reaches it (the second
	## entry takes a cell that holds one), so every build enters them by
	## the first entry; the first build walks every cell and adds 0 to
	## dropped_in_place, and each later build drops in its walk the cells
	## the build before it entered (measured over the 60 ticks:
	## entered_alone 142620, 60 * 2377; dropped_in_place 140243, 59 *
	## 2377). These two assertions hold that PassSpeedHelpers.fast_counts
	## reads each of the three counts under its own name: in no other
	## scene do the three part so. fast["blob_tested"] reads 0 here (the
	## sum over the 60 ticks the test prints) and no assertion stands on
	## it: LiquidBridge._displace counts a cell of the build's list as its
	## walk reaches it when the cell holds a portion, is no wall, and the
	## build's readback has no overflow entry (with one, each such cell is
	## tested by gas_quantity and _closes, uncounted), and no cell of the
	## list holds a portion there. LaidPools.resting takes the air out of
	## every cell its readback names, so before the first build those cells
	## hold nothing; each later build's step 1 drops in the walk of its list
	## the liquid the build before it entered (dropped_in_place above), and
	## behind the drop the cell holds no portion again, as the printed sum 0
	## shows. A build is made at every tick (entered_alone 60 * 2377).
	## Break: left_sleeps and up_sleeps of HeatPass._conduct_chunk on the
	## old predicate (heat-active or active): the pair parts at tick 1 by
	## state_hash; or set_rules not writing gas.pass_by_dead: it stops at
	## tick 12, the off run's gas.advection.passed_segments 50; or the clamp
	## of HeatPass._conduct_chunk's loop formed over 2 * (cap_h + cap_c) in
	## place of 4 *: the pair agrees and its third tick parts at tick 1 by
	## state_hash; or LiquidBridge.build not counting entered_alone: fast's
	## entered_alone reads 0; or LiquidBridge._drop_and_list not counting
	## dropped_in_place: fast's dropped_in_place reads 0; or
	## PassSpeedHelpers.fast_counts reading one of the three counts for
	## another: entered_open for entered_alone, which then reads 0;
	## entered_alone for entered_open, which then reads 142620;
	## entered_alone for dropped_in_place, which then reads 142620, not
	## under entered_alone.
	var on := _resting_pool()
	var off := _off(_resting_pool())
	var was := _was(_resting_pool())
	for t: CellTick in [on, off, was]:
		t.apply_inputs([{"tick": 0, "type": "burner", "on": true}])
	var r := P.run_pair(on, off, SOAK_TICKS, false, was)
	var fast: Dictionary = r["fast"]
	var ok: bool = (r["diff_tick"] == -1 and _above(r, PackedStringArray(["w3", "w4"])) and _was_clean(r)
		and int(fast["conductivities_formed"]) > 0 and _flooded(r) and int(fast["entered_alone"]) > 0
		and int(fast["dropped_in_place"]) > 0 and int(fast["entered_open"]) == 0
		and int(fast["dropped_in_place"]) < int(fast["entered_alone"]))
	return H.result("soak_burner_under_liquid", ok, "expected no difference, none in the third tick, every form's count 0 there, w3, w4 above 0 and fast conductivities_formed, flood_cells, entered_alone and dropped_in_place above 0, entered_open 0 and dropped_in_place under entered_alone; got %s" % P.said(r))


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
	## so the heat run of one cycle passes them by. fast["flood_cells"]
	## above 0 (_flooded), and fast["blob_tested"] above 0 as in
	## soak_pool_moving. (soak_burner_under_liquid's blob_tested reads 0, and
	## no assertion stands there; its comment gives why.) The build's three
	## counts above 0 as in soak_pool_moving (_entered).
	## Break: left_sleeps and up_sleeps of HeatPass._conduct_chunk on the
	## old predicate (heat-active or active): the pair parts at tick 2 by
	## state_hash; or the clamp of HeatPass._conduct_chunk's loop formed over
	## 2 * (cap_h + cap_c) in place of 4 *: the pair agrees and its third
	## tick parts at tick 1 by state_hash; or LiquidBridge._displace not
	## counting blob_tested: fast's blob_tested reads 0; or
	## LiquidBridge.build not counting entered_open: fast's entered_open
	## reads 0.
	var on := _moving_pool(false)
	var off := _off(_moving_pool(false))
	var was := _was(_moving_pool(false))
	for t: CellTick in [on, off, was]:
		t.apply_inputs([{"tick": 0, "type": "burner", "on": true}])
	var r := P.run_pair(on, off, SOAK_TICKS, false, was)
	var fast: Dictionary = r["fast"]
	var ok: bool = (r["diff_tick"] == -1 and _above(r, PackedStringArray(["w3", "w4"])) and _was_clean(r)
		and int(fast["conductivities_formed"]) > 0 and _flooded(r) and int(fast["blob_tested"]) > 0 and _entered(r))
	return H.result("soak_burner_under_moving_pool", ok, "expected no difference, none in the third tick, every form's count 0 there, w3, w4 above 0 and fast conductivities_formed, flood_cells, blob_tested, entered_alone, entered_open and dropped_in_place above 0; got %s" % P.said(r))


static func _thin_pour() -> CellTick:
	## The scene of the tick suite's tick_thin_pour_sleeps: the 96x72 vessel
	## full of air with 3x3 sand blobs painted (TestCellTick._paint_sand_blob,
	## the suite's own fixture) at the centres x in 20, 23, ..., 74 and y in
	## 60, 63, 66.
	var t := P.vessel_tick(96, 72)
	for centre in H.pour_centres():
		TICK_SUITE._paint_sand_blob(t, centre.x, centre.y)
	return t


static func _thin_pour_events(t: CellTick, tick: int) -> Array:
	## The same pour as powder events for one tick: sand ONE in every
	## in-bounds open cell of each 3x3 blob of _thin_pour.
	var events: Array = []
	var w := t.world
	for centre in H.pour_centres():
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var x := centre.x + dx
				var y := centre.y + dy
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
	## first part asleep (asleep_tick at 0 or above), and w1, w6, w8 and w9
	## above 0 over both. Why W1 passes work by: the slab lies in the
	## vessel's bottom chunk rows; the chunks above and beside it that its
	## marks wake hold no powder, and the rest rule passes them by. Why W6 does: the first
	## part ends behind the first tick whose passes find no chunk active
	## (asleep_tick), in which the on run's powder pass returns at its head
	## (substeps_begun 0) and the off run's begins its 3 substeps. Why W8
	## does: the tick whose passes find no chunk active is a tick whose
	## begin_tick found no chunk marked (a marked chunk is active by its own
	## mark, and nothing inside a tick writes active), so the on run's
	## sleeper filled there (quiet_begin 1). Why W9 does: from the pair's
	## second tick on, each tick's heat run follows the one of the tick
	## before on the same world, sleeper and list (the vessel's boundary
	## cells, its edge walls and sky cells, which ring the vessel), so the
	## on run's guard holds; a boundary cell whose chunk is neither active
	## nor marked when the relaxation runs (in the tick whose passes find no
	## chunk active, every one whose chunk the heat run's own conduction did
	## not mark) is passed by there and weighed by the off run.
	## fast["flood_cells"]
	## above 0 in the first part (_flooded; the gas pass's first run, which
	## makes its field, is the first part's).
	## Break: left_sleeps and up_sleeps of HeatPass._conduct_chunk on the
	## old predicate (heat-active or active): the first part parts at tick 1
	## by state_hash; or set_rules not writing gas.pass_by_dead: the second
	## part stops at tick 15, the off run's gas.advection.passed_segments 50;
	## or set_rules not writing powder.head_return: w6 reads 0 over both
	## parts; or set_rules not writing sleep.quiet_fill: the first part
	## stops at the tick it falls asleep, the off run's sleep.quiet_begin
	## 1; or set_rules not writing heat.relax_by_marks: w9 reads 0 over both
	## parts.
	var on := _thin_pour()
	var off := _off(_thin_pour())
	var was := _was(_thin_pour())
	var r1 := P.run_pair(on, off, MAX_TICKS, true, was)
	var r2 := {"diff_tick": -1, "what": "not run", "ticks": 0, "asleep_tick": -1, "passed": P.no_passed(),
		"was_diff_tick": -1, "was_what": "not run", "fast": {}, "was_fast": {}}
	if r1["diff_tick"] == -1 and r1["was_diff_tick"] == -1:
		for t: CellTick in [on, off, was]:
			t.apply_inputs(_thin_pour_events(t, t.tick_index))
		r2 = P.run_pair(on, off, SOAK_TICKS, true, was)
	var sum := P.no_passed()
	_add_passed(sum, r1)
	_add_passed(sum, r2)
	var ok: bool = (r1["diff_tick"] == -1 and r2["diff_tick"] == -1 and r1["asleep_tick"] >= 0 and int(sum["w1"]) > 0
		and int(sum["w6"]) > 0 and int(sum["w8"]) > 0 and int(sum["w9"]) > 0 and _was_clean(r1) and _was_clean(r2)
		and _flooded(r1))
	var msg := "expected no difference in either part or its third tick, every form's count 0 in the third, the first asleep, w1, w6, w8 and w9 above 0 over both and flood_cells above 0 in the first; got first %s; second %s; w1 over both %d, w6 %d, w8 %d, w9 %d" % [
		P.said(r1), P.said(r2), sum["w1"], sum["w6"], sum["w8"], sum["w9"]]
	return H.result("soak_sleeps_and_wakes", ok, msg)


static func _test_soak_loaded_mid_run() -> Dictionary:
	## Scene (Review Focus 1): soak_powder_across_chunks' pair without its
	## second pour, 8 ticks; then each tick replaced by
	## LiquidTestHelpers.loaded of itself (a new world copied, a new
	## vessel, a new sleeper started awake, new passes with the switches at
	## their defaults) and set_rules applied again (on to the on run's copy,
	## off to the off run's), 12 more ticks, beside the on run never loaded
	## (the first on tick, run on), whose state hash the loaded on run's
	## must equal after every tick; the third tick (_was) is loaded as the
	## pair is and has the references installed again and every rule on
	## (_was of the loaded copy: a loaded tick has new passes). Asserts: no
	## difference in either part, none in the third tick and every form's
	## count 0 there, the loaded run equal to the run never loaded at every
	## tick, and w1 above 0 over the 20 ticks. Why W1 passes work by: as in
	## soak_powder_across_chunks, the grains wake chunks that hold no
	## powder; after the load the new sleeper starts with every chunk
	## active, and the rest rule passes by every one of them that holds no
	## grain. fast["flood_cells"] above 0 before the load (_flooded) and
	## summed over the 12 ticks after it: the loaded on run's new gas pass
	## makes a new field, whose refresh_all rebuilds the bodies.
	## Break: W1's flags found once a run and a grain's entry not flagging
	## its destination's chunk: the pair parts at tick 1, before the load,
	## by state_hash; or set_rules not applied again to the off run's loaded
	## copy: the pair stops at tick 8, the first after the load, the off
	## run's gas.same_sole_pairs 5013.
	var on := _across_chunks(false)
	var off := _off(_across_chunks(false))
	var was := _was(_across_chunks(false))
	var r1 := P.run_pair(on, off, 8, false, was)
	var sum := {"w1": 0, "w2": 0, "w3": 0, "w4": 0}
	_add_passed(sum, r1)
	var never := on
	var on2: CellTick = L.loaded(on)
	var off2: CellTick = L.loaded(off)
	var was2: CellTick = _was(L.loaded(was))
	P.set_rules(on2, true)
	P.set_rules(off2, false)
	var diff := "" if r1["diff_tick"] == -1 and _was_clean(r1) else "before the load: %s" % P.said(r1)
	var ticks := 0
	var flood_after := 0
	while diff == "" and ticks < 12:
		var r := P.run_pair(on2, off2, 1, false, was2)
		_add_passed(sum, r)
		flood_after += int(r["fast"]["flood_cells"])
		never.run_tick()
		ticks += 1
		if r["diff_tick"] != -1 or not _was_clean(r):
			diff = "after the load: %s" % P.said(r)
		elif on2.state_hash() != never.state_hash():
			diff = "after the load, tick %d: the loaded on run's hash %d against the run never loaded %d" % [
				on2.tick_index - 1, on2.state_hash(), never.state_hash()]
	var ok: bool = diff == "" and ticks == 12 and int(sum["w1"]) > 0 and _flooded(r1) and flood_after > 0
	var msg := "expected no difference over 8 + 12 ticks, the loaded run equal to the run never loaded, w1 above 0, and flood_cells above 0 before the load and after it; got %s; %d ticks after the load; passed w1 %d w2 %d w3 %d w4 %d; flood_cells before %d, after %d" % [
		"no difference" if diff == "" else diff, ticks, sum["w1"], sum["w2"], sum["w3"], sum["w4"],
		int(r1["fast"]["flood_cells"]), flood_after]
	return H.result("soak_loaded_mid_run", ok, msg)


static func _twin_pour() -> CellTick:
	## The scene of the controller's probe of round 1's records (its _build
	## with burner; the probe's text is controller-checks/twin_pair_probe.gd.txt
	## inside round 1's archive,
	## docs/superpowers/sdd-records/2026-12-28-pass-speed/2026-12-28-pass-speed.tar.xz,
	## read as that folder's README.md says): L.cauldron(32, 24) under
	## the twin solver (LiquidTwinSolver), the pour (L.pour) at x 16 on at
	## tick 0 and off at tick 14, the burner on at tick 0, and sand ONE as
	## powder painted into x 6 to 9 of row 4 at ticks 4 and 20.
	var t: CellTick = L.cauldron(32, 24)
	var events: Array = [L.pour(0, 16, true), L.pour(14, 16, false), {"tick": 0, "type": "burner", "on": true}]
	for tick in [4, 20]:
		for x in range(6, 10):
			events.append(_paint(tick, t.world.idx(x, 4), H.SAND, CellWorld.OWNER_POWDER))
	t.apply_inputs(events)
	return t


static func _test_soak_twin_pour() -> Dictionary:
	## Scene (R2-L12; round 1's final review, its second recommended check):
	## the controller's probe's scene under the twin solver (_twin_pour), on,
	## off and the third tick, 16 ticks, the solver's substeps run between
	## ticks (run_pair's `substeps`: each tick runs the substeps the tick
	## before owes, before every run_tick but its first). What the 16 ticks
	## hold, from the script: a spigot event is a level, so the applies of
	## ticks 0 to 13 hand the solver the pour on and those of ticks 14 and
	## 15 the pour off; the burner is on from tick 0; the sand painted at
	## tick 4 enters the world in tick 4's inputs, and the sand queued for
	## tick 20 never does (the scene stops behind tick 15, and the events
	## not yet due stay queued). Here the solver answers each apply: the
	## SET_ENERGY edits, the spawns and the obstacle mask the bridge hands it
	## change the particles, the next readback is what the substeps made of
	## them, and the state hash folds the twin's own. Asserts: no
	## difference, none in the third tick and every form's count 0 there,
	## the bridge's apply forming shares in its loop in the on run
	## (fast["shares_in_place"] above 0: the pour's water beside the
	## cauldron's air), the bridge's build testing cells for its blob in
	## its loop in the on run (fast["blob_tested"] above 0: the assertion
	## holds that some build met no overflow entry and a cell of its list
	## that holds a portion and is no wall), the bridge's build entering
	## cells by each of its two direct entries and dropping cells in the
	## walk of its list in the on run (_entered: the pour's water enters
	## cells of the cauldron's air, which the second entry takes, and the
	## assertion on entered_alone holds that some build's step 3 reached a
	## cell of the pour that held no portion; its sum over the 16 ticks is
	## 6, beside entered_open 368 and dropped_in_place 315), and
	## at the end liquid-owned and powder-owned portions in the on run's
	## world (the pour's water and the sand of tick 4).
	## Break: LiquidBridge._form_set_energy forming a portion's fine thermal
	## mass without its low term: the third tick parts from the on run at
	## tick 1 by state_hash; or run_pair running no substeps: liquid-owned
	## slots 0 at the end; or LiquidBridge._displace not counting
	## blob_tested: fast's blob_tested reads 0; or LiquidBridge.build not
	## counting entered_alone, or entered_open, or
	## LiquidBridge._drop_and_list not counting dropped_in_place: fast's
	## count of that name reads 0.
	var on := _twin_pour()
	var off := _off(_twin_pour())
	var was := _was(_twin_pour())
	var r := P.run_pair(on, off, 16, false, was, true)
	var shares: int = r["fast"]["shares_in_place"]
	var tested: int = r["fast"]["blob_tested"]
	var liquid := on.world.owner.count(CellWorld.OWNER_LIQUID)
	var powder := on.world.owner.count(CellWorld.OWNER_POWDER)
	var ok: bool = (r["diff_tick"] == -1 and r["ticks"] == 16 and _was_clean(r) and shares > 0 and tested > 0 and _entered(r)
		and liquid > 0 and powder > 0)
	return H.result("soak_twin_pour", ok, "expected 16 ticks with no difference, none in the third tick, every form's count 0 there, fast[\"shares_in_place\"], fast[\"blob_tested\"], fast[\"entered_alone\"], fast[\"entered_open\"] and fast[\"dropped_in_place\"] above 0, and liquid-owned and powder-owned slots at the end above 0; got %s; liquid-owned slots %d, powder-owned %d" % [
		P.said(r), liquid, powder])


static func _test_soak_timed_doubles_in_step() -> Dictionary:
	## Scene (risk 7; L7): the moving pool, rules on, 10 ticks, beside a
	## second moving pool whose heat, powder and gas passes are the probes'
	## timed doubles (TimedHeatPass, TimedPowderPass, TimedGasPass). Asserts:
	## after every tick equal state hashes and equal heat.visited_chunks,
	## powder.walked_chunks, powder.holder_searches, gas.same_sole_pairs,
	## gas.advection.passed_segments, sleep.heat_cycles,
	## heat.conductivities_formed (round 2's count of form F3) and
	## heat.clamped_pairs (the count of form F10; TimedHeatPass.run calls
	## _enter, which resets it, and _conduct_chunk) and powder.fall_walks,
	## powder.roll_walks and powder.settle_walks (form F9's counts over
	## rule W1's walks) and powder.speed_walks (form F12's count, which
	## TimedPowderPass.run resets as PowderPass.run does) and
	## gas.advection.unwalked_origins and gas.advection.rise_origins (the
	## counts of forms F2 and F11; TimedGasPass calls advection.run as a
	## unit) and powder.substeps_begun and powder.substeps_walked (the
	## counts of rules W6 and W7; TimedPowderPass.run calls the pass's
	## _returns_at_head and _begin_substep) and heat.relaxed_cells (the count
	## of rule W9; TimedHeatPass.run calls _relax as a unit) and
	## gas.snap_passed (the count of rule W10; TimedGasPass.run calls the
	## pass's _start_chain where it refreshes its field whole, its _look
	## where it returns with no chunk active, and _snapshot as a unit) and
	## gas.link_calls and gas.diffusion_calls (the counts of form F4's
	## links and of form F8, which TimedGasPass.run resets as GasPass.run
	## does) and gas.pooling.fast_deliveries (the count of form F4's
	## pooling; TimedGasPass calls pooling.run as a unit, which resets it)
	## and gas.field.flood_cells and gas.field.list_refreshed (the counts of
	## forms F6 and F7; TimedGasPass makes a GasField and calls its
	## refresh_all, refresh_touched and, through _snapshot, rebuild_bodies,
	## which set them): a double repeats its pass's calls (L7) and must
	## count what the pass counts; and unwalked_origins, diffusion_calls,
	## fast_deliveries, flood_cells and list_refreshed above 0 behind every
	## tick of the plain run (unwalked_zero_tick, diffusion_zero_tick,
	## deliveries_zero_tick, flood_zero_tick and listed_zero_tick -1), as
	## soak_pool_moving's on run has the first (the pool's open cells under
	## its closed ones); flood_cells holds the last rebuild's figure, the
	## free cells of the vessel at the field's first refresh_all or at a
	## later rebuild; the others as the assertion holds them. No rule is named: both runs have every rule on.
	## The pool holds no powder, so with the rules on its powder counts
	## read 0 in both runs, and no pile, so link_calls reads 0 in both (a
	## free cell calls _list_link toward a pile alone); a second part holds
	## the powder double and the gas double's link_calls where they do not:
	## the 64x48 vessel with the four-column pour of
	## soak_powder_across_chunks at tick 0 (_across_chunks(false)), 10
	## ticks, beside the same scene whose powder pass is TimedPowderPass and
	## whose gas pass is TimedGasPass, asserting after every tick equal
	## state hashes and equal walked_chunks, holder_searches, fall_walks,
	## roll_walks, settle_walks, speed_walks, substeps_begun,
	## substeps_walked, link_calls, diffusion_calls, flood_cells and
	## list_refreshed, and each of fall_walks, roll_walks, settle_walks and
	## link_calls above 0 behind every tick of the plain run (zero_tick -1)
	## and summed over its ticks above 0 (the sand's cells are piles, each
	## calling _list_link toward its in-bounds neighbours while its chunk
	## is active).
	## Break: TimedHeatPass.run without its call of _enter: at tick 1
	## heat.visited_chunks 68 against 208 (the double's count no longer
	## cleared at its run's head); or TimedPowderPass.run without its reset
	## of fall_walks (the second part parts at tick 1 by powder.fall_walks)
	## or of speed_walks (the second part parts at tick 1 by speed_walks);
	## or TimedGasPass.run without its reset of diffusion_calls (the first
	## part parts at tick 1 by gas.diffusion_calls) or of link_calls (the
	## second part parts at tick 1 by gas.link_calls); or TimedGasPass.run
	## without its call of _start_chain (the first part parts at tick 1 by
	## gas.snap_passed, 2048 against 0); or TimedGasPass.run
	## making a ReferenceGasPooling (the first part parts at tick 0 by
	## gas.pooling.fast_deliveries, 241 against 0); or TimedGasPass.run
	## making a ReferenceGasField (the first part parts at tick 0 by
	## gas.field.flood_cells, 4855 against 0); or GasField.refresh_touched
	## not setting list_refreshed (list_refreshed 0 behind tick 0 of the
	## plain run); or TimedLiquidBridge extending ReferenceBridgeWalks (the
	## first part parts at tick 0 by bridge.shares_in_place, 1424 against
	## 0); or LiquidBridge._displace not counting blob_tested (blob_tested 0
	## behind tick 0 of the plain run); or LiquidBridge.build not counting
	## entered_alone, or entered_open (the count 0 behind tick 0 of the
	## plain run), or LiquidBridge._drop_and_list not counting
	## dropped_in_place (0 behind tick 1 of the plain run).
	## The bridge: LaidPools.new_tick gives both runs the probes' timed
	## bridge (TimedLiquidBridge, which extends LiquidBridge and wraps its
	## take_readback, build and apply by super); the plain run's is replaced
	## by the product's LiquidBridge before its first tick, so that the
	## first part asserts after every tick equal bridge.shares_in_place
	## (form F5's count, which the timed bridge carries through the apply
	## it wraps), and shares_in_place above 0 behind every tick of the plain
	## run (shares_zero_tick -1), as the assertion holds it; and equal
	## bridge.blob_tested (form F1's count, which the timed bridge carries
	## through the build it wraps), above 0 behind every tick of the plain
	## run (blob_zero_tick -1), as the assertion holds it; and equal
	## bridge.entered_alone, bridge.entered_open and bridge.dropped_in_place
	## (the counts of form F1's second half, which the timed bridge carries
	## through the build it wraps), the first two above 0 behind every tick
	## of the plain run (alone_zero_tick and open_zero_tick -1) and the
	## third 0 behind tick 0 (dropped_first 0: the first build walks every
	## cell, its bridge not knowing its list) and above 0 behind every
	## later tick (dropped_zero_tick -1), as the assertions hold them.
	var plain := _moving_pool(false)
	plain.bridge = LiquidBridge.new(plain.world, plain.props)
	var timed := _moving_pool(false)
	timed.heat = TimedHeatPass.new()
	timed.powder = TimedPowderPass.new()
	timed.gas = TimedGasPass.new()
	var diff := ""
	var tick := 0
	var unwalked_zero_tick := -1
	var diffusion_zero_tick := -1
	var deliveries_zero_tick := -1
	var flood_zero_tick := -1
	var listed_zero_tick := -1
	var shares_zero_tick := -1
	var blob_zero_tick := -1
	var alone_zero_tick := -1
	var open_zero_tick := -1
	var dropped_zero_tick := -1
	var dropped_first := -1
	while diff == "" and tick < 10:
		plain.run_tick()
		timed.run_tick()
		var seg_plain := -1 if plain.gas.advection == null else plain.gas.advection.passed_segments
		var seg_timed := -1 if timed.gas.advection == null else timed.gas.advection.passed_segments
		var unwalked_plain := -1 if plain.gas.advection == null else plain.gas.advection.unwalked_origins
		var unwalked_timed := -1 if timed.gas.advection == null else timed.gas.advection.unwalked_origins
		var rise_plain := -1 if plain.gas.advection == null else plain.gas.advection.rise_origins
		var rise_timed := -1 if timed.gas.advection == null else timed.gas.advection.rise_origins
		if unwalked_zero_tick == -1 and unwalked_plain <= 0:
			unwalked_zero_tick = tick
		if diffusion_zero_tick == -1 and plain.gas.diffusion_calls <= 0:
			diffusion_zero_tick = tick
		var deliveries_plain := -1 if plain.gas.pooling == null else plain.gas.pooling.fast_deliveries
		var deliveries_timed := -1 if timed.gas.pooling == null else timed.gas.pooling.fast_deliveries
		if deliveries_zero_tick == -1 and deliveries_plain <= 0:
			deliveries_zero_tick = tick
		var flood_plain := -1 if plain.gas.field == null else plain.gas.field.flood_cells
		var flood_timed := -1 if timed.gas.field == null else timed.gas.field.flood_cells
		var listed_plain := -1 if plain.gas.field == null else plain.gas.field.list_refreshed
		var listed_timed := -1 if timed.gas.field == null else timed.gas.field.list_refreshed
		if flood_zero_tick == -1 and flood_plain <= 0:
			flood_zero_tick = tick
		if listed_zero_tick == -1 and listed_plain <= 0:
			listed_zero_tick = tick
		if shares_zero_tick == -1 and plain.bridge.shares_in_place <= 0:
			shares_zero_tick = tick
		if blob_zero_tick == -1 and plain.bridge.blob_tested <= 0:
			blob_zero_tick = tick
		if alone_zero_tick == -1 and plain.bridge.entered_alone <= 0:
			alone_zero_tick = tick
		if open_zero_tick == -1 and plain.bridge.entered_open <= 0:
			open_zero_tick = tick
		if tick == 0:
			dropped_first = plain.bridge.dropped_in_place
		elif dropped_zero_tick == -1 and plain.bridge.dropped_in_place <= 0:
			dropped_zero_tick = tick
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
		elif plain.heat.conductivities_formed != timed.heat.conductivities_formed:
			diff = "heat.conductivities_formed %d against %d" % [plain.heat.conductivities_formed,
				timed.heat.conductivities_formed]
		elif plain.heat.clamped_pairs != timed.heat.clamped_pairs:
			diff = "heat.clamped_pairs %d against %d" % [plain.heat.clamped_pairs, timed.heat.clamped_pairs]
		elif plain.heat.relaxed_cells != timed.heat.relaxed_cells:
			diff = "heat.relaxed_cells %d against %d" % [plain.heat.relaxed_cells, timed.heat.relaxed_cells]
		elif plain.gas.snap_passed != timed.gas.snap_passed:
			diff = "gas.snap_passed %d against %d" % [plain.gas.snap_passed, timed.gas.snap_passed]
		elif plain.powder.fall_walks != timed.powder.fall_walks:
			diff = "powder.fall_walks %d against %d" % [plain.powder.fall_walks, timed.powder.fall_walks]
		elif plain.powder.roll_walks != timed.powder.roll_walks:
			diff = "powder.roll_walks %d against %d" % [plain.powder.roll_walks, timed.powder.roll_walks]
		elif plain.powder.settle_walks != timed.powder.settle_walks:
			diff = "powder.settle_walks %d against %d" % [plain.powder.settle_walks, timed.powder.settle_walks]
		elif plain.powder.speed_walks != timed.powder.speed_walks:
			diff = "powder.speed_walks %d against %d" % [plain.powder.speed_walks, timed.powder.speed_walks]
		elif plain.powder.substeps_begun != timed.powder.substeps_begun:
			diff = "powder.substeps_begun %d against %d" % [plain.powder.substeps_begun, timed.powder.substeps_begun]
		elif plain.powder.substeps_walked != timed.powder.substeps_walked:
			diff = "powder.substeps_walked %d against %d" % [plain.powder.substeps_walked,
				timed.powder.substeps_walked]
		elif unwalked_plain != unwalked_timed:
			diff = "gas.advection.unwalked_origins %d against %d" % [unwalked_plain, unwalked_timed]
		elif rise_plain != rise_timed:
			diff = "gas.advection.rise_origins %d against %d" % [rise_plain, rise_timed]
		elif plain.gas.link_calls != timed.gas.link_calls:
			diff = "gas.link_calls %d against %d" % [plain.gas.link_calls, timed.gas.link_calls]
		elif plain.gas.diffusion_calls != timed.gas.diffusion_calls:
			diff = "gas.diffusion_calls %d against %d" % [plain.gas.diffusion_calls, timed.gas.diffusion_calls]
		elif deliveries_plain != deliveries_timed:
			diff = "gas.pooling.fast_deliveries %d against %d" % [deliveries_plain, deliveries_timed]
		elif flood_plain != flood_timed:
			diff = "gas.field.flood_cells %d against %d" % [flood_plain, flood_timed]
		elif listed_plain != listed_timed:
			diff = "gas.field.list_refreshed %d against %d" % [listed_plain, listed_timed]
		elif plain.bridge.shares_in_place != timed.bridge.shares_in_place:
			diff = "bridge.shares_in_place %d against %d" % [plain.bridge.shares_in_place, timed.bridge.shares_in_place]
		elif plain.bridge.blob_tested != timed.bridge.blob_tested:
			diff = "bridge.blob_tested %d against %d" % [plain.bridge.blob_tested, timed.bridge.blob_tested]
		elif plain.bridge.entered_alone != timed.bridge.entered_alone:
			diff = "bridge.entered_alone %d against %d" % [plain.bridge.entered_alone, timed.bridge.entered_alone]
		elif plain.bridge.entered_open != timed.bridge.entered_open:
			diff = "bridge.entered_open %d against %d" % [plain.bridge.entered_open, timed.bridge.entered_open]
		elif plain.bridge.dropped_in_place != timed.bridge.dropped_in_place:
			diff = "bridge.dropped_in_place %d against %d" % [plain.bridge.dropped_in_place, timed.bridge.dropped_in_place]
		if diff != "":
			diff = "tick %d: %s" % [tick, diff]
		tick += 1
	var pour_plain := _across_chunks(false)
	var pour_timed := _across_chunks(false)
	pour_timed.powder = TimedPowderPass.new()
	pour_timed.gas = TimedGasPass.new()
	var pour_diff := ""
	var pour_tick := 0
	var walks := PackedInt32Array([0, 0, 0, 0])
	var zero_tick := -1
	while pour_diff == "" and pour_tick < 10:
		pour_plain.run_tick()
		pour_timed.run_tick()
		var a := pour_plain.powder
		var b := pour_timed.powder
		walks[0] += a.fall_walks
		walks[1] += a.roll_walks
		walks[2] += a.settle_walks
		walks[3] += pour_plain.gas.link_calls
		if zero_tick == -1 and (a.fall_walks == 0 or a.roll_walks == 0 or a.settle_walks == 0
				or pour_plain.gas.link_calls == 0):
			zero_tick = pour_tick
		var ca := [pour_plain.state_hash(), a.walked_chunks, a.holder_searches, a.fall_walks, a.roll_walks,
			a.settle_walks, a.speed_walks, a.substeps_begun, a.substeps_walked, pour_plain.gas.link_calls,
			pour_plain.gas.diffusion_calls, pour_plain.gas.field.flood_cells, pour_plain.gas.field.list_refreshed]
		var cb := [pour_timed.state_hash(), b.walked_chunks, b.holder_searches, b.fall_walks, b.roll_walks,
			b.settle_walks, b.speed_walks, b.substeps_begun, b.substeps_walked, pour_timed.gas.link_calls,
			pour_timed.gas.diffusion_calls, pour_timed.gas.field.flood_cells, pour_timed.gas.field.list_refreshed]
		if ca != cb:
			pour_diff = "tick %d: [state_hash, powder.walked_chunks, holder_searches, fall_walks, roll_walks, settle_walks, speed_walks, substeps_begun, substeps_walked, gas.link_calls, gas.diffusion_calls, gas.field.flood_cells, gas.field.list_refreshed] %s against %s" % [
				pour_tick, str(ca), str(cb)]
		pour_tick += 1
	var ok: bool = (diff == "" and tick == 10 and unwalked_zero_tick == -1 and diffusion_zero_tick == -1
		and deliveries_zero_tick == -1 and flood_zero_tick == -1 and listed_zero_tick == -1 and shares_zero_tick == -1
		and blob_zero_tick == -1 and alone_zero_tick == -1 and open_zero_tick == -1 and dropped_zero_tick == -1
		and dropped_first == 0
		and pour_diff == "" and pour_tick == 10 and walks[0] > 0 and walks[1] > 0 and walks[2] > 0 and walks[3] > 0
		and zero_tick == -1)
	var msg := "expected the timed doubles in step with the passes over 10 ticks, unwalked_origins and diffusion_calls above 0 behind every tick of the plain run (the first tick with each 0: -1), and the powder and gas doubles over the pour's 10 ticks with fall_walks, roll_walks, settle_walks and link_calls above 0 behind every tick (the first tick with one of them 0: -1) and summed above 0; got %s after %d ticks (last counts: visited %d, walked %d, same-sole pairs %d, heat cycles %d); the pour: %s after %d ticks, the first tick with one of them 0: %d, sums %s" % [
		"no difference" if diff == "" else diff, tick, plain.heat.visited_chunks, plain.powder.walked_chunks, plain.gas.same_sole_pairs,
		plain.sleep.heat_cycles, "no difference" if pour_diff == "" else pour_diff, pour_tick, zero_tick, str(walks)]
	msg += ("; unwalked_origins first 0 behind tick %d, diffusion_calls behind tick %d, fast_deliveries (expected "
		+ "above 0 behind every tick as well) behind tick %d, flood_cells behind tick %d, list_refreshed behind tick "
		+ "%d (both expected above 0 behind every tick as well), bridge.shares_in_place behind tick %d (expected above 0 "
		+ "behind every tick as well), bridge.blob_tested behind tick %d (expected above 0 behind every tick as well)") % [
			unwalked_zero_tick, diffusion_zero_tick, deliveries_zero_tick, flood_zero_tick, listed_zero_tick, shares_zero_tick,
			blob_zero_tick]
	msg += ("; bridge.entered_alone first 0 behind tick %d, bridge.entered_open behind tick %d (both expected above 0 behind "
		+ "every tick: -1), bridge.dropped_in_place %d behind tick 0 (expected 0) and first 0 behind a later tick %d "
		+ "(expected -1)") % [alone_zero_tick, open_zero_tick, dropped_first, dropped_zero_tick]
	return H.result("soak_timed_doubles_in_step", ok, msg)


static func _reference_scene() -> CellTick:
	## P.vessel_tick(24, 16) with the heat pass's burner on and substeps 2.
	var t := P.vessel_tick(24, 16)
	t.heat.burner_on = true
	t.heat.substeps = 2
	return t


static func _test_soak_reference_tick_is_the_references() -> Dictionary:
	## The third tick is the references' (Review Focus 3; R2-L3, R2-L6).
	## Scene: P.vessel_tick(24, 16), the iron vessel full of air at ambient
	## (3 by 2 chunks), the burner on and substeps 2 set before
	## set_references, on its powder pass reverse_units true and
	## pass_by_empty false, and on its gas pass sole_first false and
	## pass_by_dead false. Asserts: the tick's heat pass is a
	## ReferenceHeatPass carrying burner_on true and substeps 2, its
	## powder pass a ReferencePowderPass carrying reverse_units true and
	## pass_by_empty false, and its gas pass a ReferenceGasPass carrying
	## sole_first false and pass_by_dead false (none of these settings
	## changes a result: the units share no writes, and rules W1 to W3 pass
	## by only work that would write nothing, so the hashes behind one tick
	## agree with the product tick's, whose passes keep the defaults). Then
	## one tick of it and one of a product tick of the same scene: behind
	## it the reference's gas advection a ReferenceGasAdvection, its
	## pooling a ReferenceGasPooling and its field a ReferenceGasField (all
	## three made by the gas pass's first run), the two hashes equal, every
	## count of the reference's fast_counts 0, and the product's
	## clamped_pairs (form F10's count) above 0. Why above 0: a new sleeper
	## starts with every chunk heat-active, so the first heat run walks
	## every pair, and the vessel's iron wall at ambient, e_ambient(907_749)
	## = 4_155_788 at temperature (4_155_788 << 22) / 907_749 = 19_202_046,
	## stands beside air at ambient, 1378 at (1378 << 22) / 301 =
	## 19_201_830: two thermal masses above 0 and two temperatures, and the
	## clamp 301 * 907_749 / (4 * 908_050) = 75 times the difference 216 is
	## 16_200, which shifted right by 22 is 0: the walk puts such a pair out
	## before either conductivity is formed. Every pair of the scene that
	## differs is such a pair, so the product's conductivities_formed reads
	## 0 and the first count of fast_counts that is not 0 is clamped_pairs.
	## Last, run_pair handed a product tick of the scene (every rule on) as
	## `was`, beside the scene's pair on and off: the pair never differs and
	## the run stops behind its first tick, the tick of index 0 (ticks 1),
	## with was_what "the reference tick's count clamped_pairs is not 0", by
	## the same walk. And a tick with a solver (L.cauldron(16, 12), its twin
	## attached) behind set_references: its bridge a ReferenceBridgeWalks;
	## the vessel tick above, which has no solver, keeps the bridge it was
	## made with (a LiquidBridge that is no ReferenceBridgeWalks).
	## Break: set_references not replacing t.bridge (bridges false: the
	## solver tick's bridge is a LiquidBridge); or not replacing t.heat
	## (the tick's heat pass is a HeatPass and its clamped_pairs above 0
	## behind the tick); or
	## not replacing t.powder (the tick's powder pass is a PowderPass); or
	## not replacing t.gas (the tick's gas pass is a GasPass, its
	## advection a GasAdvection, its pooling a GasPooling and its field a
	## GasField alone); or not
	## carrying sole_first; or ReferenceGasPass.run making a GasPooling
	## (the pooling is not a ReferenceGasPooling); or ReferenceGasPass.run
	## making a GasField (its field is not a ReferenceGasField, its count
	## flood_cells 244, not 0, and every scene's third tick stops at tick 0
	## on "the reference tick's count flood_cells is not 0").
	var ref := _reference_scene()
	ref.powder.reverse_units = true
	ref.powder.pass_by_empty = false
	ref.gas.sole_first = false
	ref.gas.pass_by_dead = false
	P.set_references(ref)
	var is_ref := ref.heat is ReferenceHeatPass and ref.powder is ReferencePowderPass and ref.gas is ReferenceGasPass
	var solved: CellTick = L.cauldron(16, 12)
	P.set_references(solved)
	var bridges := solved.bridge is ReferenceBridgeWalks and not (ref.bridge is ReferenceBridgeWalks)
	var carried := (ref.heat.burner_on and ref.heat.substeps == 2 and ref.powder.reverse_units
		and not ref.powder.pass_by_empty and not ref.gas.sole_first and not ref.gas.pass_by_dead)
	var product := _reference_scene()
	ref.run_tick()
	product.run_tick()
	var adv_ref := ref.gas.advection is ReferenceGasAdvection
	var pooling_ref := ref.gas.pooling is ReferenceGasPooling
	var field_ref := ref.gas.field is ReferenceGasField
	var same := ref.state_hash() == product.state_hash()
	var ref_counts := P.fast_counts(ref)
	var ref_zero := true
	for count_name: String in ref_counts:
		if ref_counts[count_name] != 0:
			ref_zero = false
	var clamped: int = P.fast_counts(product)["clamped_pairs"]
	var on := _reference_scene()
	var off := _off(_reference_scene())
	var bad := _reference_scene()
	P.set_rules(bad, true)
	var r := P.run_pair(on, off, 4, false, bad)
	var stop := "the reference tick's count clamped_pairs is not 0"
	var ok: bool = (is_ref and bridges and carried and adv_ref and pooling_ref and field_ref and same and ref_zero and clamped > 0
		and r["diff_tick"] == -1
		and r["was_diff_tick"] == 0 and r["ticks"] == 1 and r["was_what"] == stop)
	var msg := ("expected a ReferenceHeatPass with burner_on true and substeps 2, a ReferencePowderPass with "
		+ "reverse_units true and pass_by_empty false and a ReferenceGasPass with sole_first and pass_by_dead "
		+ "false, behind one tick a ReferenceGasAdvection, a ReferenceGasPooling and a ReferenceGasField, equal hashes, the "
		+ "reference's counts 0 and the product's clamped_pairs above 0, and run_pair with a product tick as "
		+ "was stopped behind tick 0 (1 tick) by \"%s\", and the solver tick's bridge a ReferenceBridgeWalks, the vessel "
		+ "tick's not; got reference %s, bridges %s, carried %s, its advection the "
		+ "reference's %s, its pooling the reference's %s, its field the reference's %s, hashes equal %s, the "
		+ "reference's counts %s, the product's clamped_pairs %d, run_pair %s") % [stop, str(is_ref),
			str(bridges), str(carried), str(adv_ref), str(pooling_ref), str(field_ref), str(same), str(ref_counts), clamped,
			P.said(r)]
	return H.result("soak_reference_tick_is_the_references", ok, msg)


## The switches of the rules W1 to W4 and W6 to W10 as "<member of the
## tick>.<switch>", in set_rules' order: W1 PowderPass.pass_by_empty, W6
## PowderPass.head_return, W7 PowderPass.skip_unheld, W8
## ChunkSleep.quiet_fill, W2 GasPass.pass_by_dead, W3 GasPass.sole_first,
## W10 GasPass.snap_by_marks, W4 HeatPass.by_marks, W9
## HeatPass.relax_by_marks.
const SWITCHES: PackedStringArray = ["powder.pass_by_empty", "powder.head_return", "powder.skip_unheld",
	"sleep.quiet_fill", "gas.pass_by_dead", "gas.sole_first", "gas.snap_by_marks", "heat.by_marks",
	"heat.relax_by_marks"]


static func _switch_holder(t: CellTick, member: String) -> Object:
	## The member of the tick a switch of SWITCHES stands on.
	if member == "powder":
		return t.powder
	if member == "sleep":
		return t.sleep
	if member == "gas":
		return t.gas
	return t.heat


static func _switches(t: CellTick) -> PackedInt32Array:
	## Each switch of SWITCHES as the tick holds it, 1 for true, 0 else.
	var read := PackedInt32Array()
	for entry in SWITCHES:
		var parts := entry.split(".")
		read.append(1 if _switch_holder(t, parts[0]).get(parts[1]) == true else 0)
	return read


static func _test_soak_set_rules_writes_every_switch() -> Dictionary:
	## The harness's set_rules (plan R3-L6; ruling PS3-R6 as amended; the
	## round's coverage audit, Task 9) writes every switch of the rules W1
	## to W4 and W6 to W10 (SWITCHES) on the tick's own passes and its
	## sleeper. Every off run of the soak's pairs is made by set_rules(t,
	## false), and a switch it left out could hide there: rule W7's switch
	## acts only with W1's on, so an off run whose skip_unheld stood on
	## behaves as one with it off, and no scene parts (Task 1, mutation 6,
	## `logs/task-1/mut-6-set-rules-without-skip-unheld.log`: 12 of 12). A
	## tick of P.vessel_tick(24, 16): each switch is true when its object is
	## made, so the new tick reads [1, 1, 1, 1, 1, 1, 1, 1, 1]; behind
	## set_rules(t, false) every switch reads 0, [0, 0, 0, 0, 0, 0, 0, 0,
	## 0]; behind set_rules(t, true) on the same tick every one reads 1
	## again, so each is written with the value handed and not a constant.
	## Break: set_rules not writing powder.skip_unheld (the off reading [0,
	## 0, 1, 0, 0, 0, 0, 0, 0]).
	var t := P.vessel_tick(24, 16)
	var made := _switches(t)
	P.set_rules(t, false)
	var off := _switches(t)
	P.set_rules(t, true)
	var on := _switches(t)
	var all_on := PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1])
	var ok := made == all_on and off == PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0]) and on == all_on
	var msg := ("expected the switches %s at [1, 1, 1, 1, 1, 1, 1, 1, 1] as made, [0, 0, 0, 0, 0, 0, 0, 0, 0] behind "
		+ "set_rules(t, false) and [1, 1, 1, 1, 1, 1, 1, 1, 1] behind set_rules(t, true); got %s, %s and %s") % [
			str(SWITCHES), str(made), str(off), str(on)]
	return H.result("soak_set_rules_writes_every_switch", ok, msg)


static func _test_soak_set_references_carries_every_switch() -> Dictionary:
	## The harness's set_references (plan R3-L6; the round's coverage audit,
	## Task 9) carries every switch of the rules W1 to W4 and W6 to W10 on
	## a pass to the reference it puts in that pass's place, each from its
	## own member. No soak scene reads a carried switch: the third tick of
	## every pair is made by set_references followed by set_rules(t, true),
	## and soak_reference_tick_is_the_references reads pass_by_empty,
	## sole_first and pass_by_dead alone. For each switch of SWITCHES in
	## turn, a new tick of P.vessel_tick(24, 16) (no solver; every switch
	## true as made) with that switch alone set false, then
	## set_references(t): the tick's heat, powder and gas passes are now a
	## ReferenceHeatPass, a ReferencePowderPass and a ReferenceGasPass, each
	## made with every switch true and handed the replaced pass's switches,
	## and the sleeper is the tick's own (set_references makes no sleeper,
	## so quiet_fill keeps what it held). Each reading is 1 but at that
	## switch, 0 there: nine rows, each as derived (a switch not carried
	## reads 1 in its own row; one carried from another member reads that
	## member's 1 in its own row and 0 in the other's).
	## Break: set_references not carrying heat.relax_by_marks (the ninth
	## row reads [1, 1, 1, 1, 1, 1, 1, 1, 1]).
	var good := 0
	var first_bad := ""
	var refs := 0
	for k in range(SWITCHES.size()):
		var t := P.vessel_tick(24, 16)
		var parts := SWITCHES[k].split(".")
		_switch_holder(t, parts[0]).set(parts[1], false)
		P.set_references(t)
		if t.heat is ReferenceHeatPass and t.powder is ReferencePowderPass and t.gas is ReferenceGasPass:
			refs += 1
		var want := PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1])
		want[k] = 0
		var read := _switches(t)
		if read == want:
			good += 1
		elif first_bad == "":
			first_bad = "%s false: %s" % [SWITCHES[k], str(read)]
	var ok := good == 9 and refs == 9
	var msg := ("expected the nine rows each 1 but at its own switch (%s), the passes the references in all nine; "
		+ "got %d rows as derived, the first other %s, the references in %d") % [str(SWITCHES), good,
			"none" if first_bad == "" else first_bad, refs]
	return H.result("soak_set_references_carries_every_switch", ok, msg)
