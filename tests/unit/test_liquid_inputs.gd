class_name TestLiquidInputs
extends RefCounted
## Unit tests for the liquid inputs of the tick (liquids design 2026-11-02,
## 6.7 and 7.3; plan Task 15; rulings R42 to R45, R51, R71, R73 and R74):
## the spigot event, stored as the player's standing setting, refused with
## the spigot switched off when one of its words would trip the solver,
## and logged either way; the event the tick hands the solver, the setting
## with its rate cut to the room of the nozzle's cell; liquid paint, a spawn
## request at ambient booked as the tick's paint, which changes nothing in
## the world until the merge returns it; the entry rule of the
## kind-from-phase invariant, a paint event's owner agreeing with its
## substance's phase, and its ids lying in the grid and the table; the
## tick without a solver, which takes neither; the build's place before
## the inputs, which keeps the books of an input that changes a cell
## holding liquid and gives a paint this tick's room; and the replay of a
## log holding every event type. Every expected quantum is derived by hand in
## its test's comment from CellWorld.ambient_energy_of and the spigot's
## schedule (exact T1), every assertion is an equality on integers or on
## whole dictionaries (a log entry with a missing or an extra key fails),
## and a scene that runs the solver asserts ledgers, totals and hash
## equalities between runs, never a pinned position. The fixtures: the
## cauldron of LiquidTestHelpers (the iron vessel full of air at ambient
## with a twin attached, run seed 42), 8x8 unless a test says otherwise,
## and for the spigot's checks a world of open cells with one wall.
##
## Water's ambient energy, used throughout: ambient_energy_of(a, water) =
## mul_div(e_full, fine(a), fine(ONE)) with e_full = e_ambient(1_048_576) =
## (1_048_576 * 19_202_048) >> 22 = 4_800_512, fine(a) = (a * 2^20 * 2^20)
## >> 30 = a * 1024 and fine(ONE) = 2^30, so it is floor(a * 4_800_512 /
## 2^20) = floor(a * 293 / 64).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
const POS_ONE := FixedMath.POS_ONE
const HALF := FixedMath.POS_ONE / 2
const CAP := LiquidConstants.VEL_CAP_Q
const POWDER := CellWorld.OWNER_POWDER
const GAS := CellWorld.OWNER_GAS
const LIQUID := CellWorld.OWNER_LIQUID
const KIND_LIQUID := LiquidConstants.KIND_LIQUID
## Cells of the 8x8 cauldron (cell = y * 8 + x; its open cells are row 0,
## the sky, rows 1 to 4 at x 2 to 5, row 5 at x 3 to 5 and (4, 6)): the
## well's floor cell (4, 6), iron on its other three sides; the cell above
## it, (4, 5), its one open neighbour; and the wall cell (1, 2), left of
## the open cell (2, 2).
const WELL := 52
const OVER_WELL := 44
const WALL := 17
## The scenes' spigot (_pour): the nozzle at the centre of the open cell
## (4, 2), over the well's column, (4 * 65_536 + 32_768, 2 * 65_536 +
## 32_768) = (294_912, 163_840).
const NOZZLE_X := 4 * FixedMath.POS_ONE + FixedMath.POS_ONE / 2
const NOZZLE_Y := 2 * FixedMath.POS_ONE + FixedMath.POS_ONE / 2
## Its rate, three eighths of a cell a tick: 393_216 = 12 * 32_768, so each
## of a tick's twelve substeps spawns one particle of 32_768 with no carry
## (LiqSpigot: total = rate_q + carry, amount = total / 12), each at
## floor(32_768 * 293 / 64) = 150_016, and a tick spawns 393_216 of water
## at 12 * 150_016 = 1_800_192.
const RATE := 393_216
const RATE_ENERGY := 1_800_192
## ambient_energy_of(ONE, sub) for air, water, sand and steam (the cell
## tick suite derives the last two: tick_powder_input_law,
## tick_gas_input_law).
const E_AIR := 1378
const E_WATER := 4_800_512
const E_SAND := 2_400_251
const E_STEAM := 1437
## The energy of an eighth of a cell of water at 373 K: a full cell holds
## energy_at(1_048_576, 373 * 65_536) = (1_048_576 * 24_444_928) >> 22 =
## 6_111_232, and an eighth of that is 763_904.
const HOT_EIGHTH := 763_904
## The cell of the scenes' nozzle, (4, 2).
const NOZZLE_CELL := 20
## The largest rate the word check of ruling R43 admits, 2^31 - 1, 2048
## cells a tick less a quantum.
const RATE_WORD_MAX := 2_147_483_647
## The least 64-bit integer, -2^63, the one value that is its own
## negative: absi of it is itself.
const I64_MIN := -9_223_372_036_854_775_807 - 1
## The state hash at the last of the 72 hash points of
## inputs_spigot_held_on_in_the_cauldron, pinned by replay (plan Task
## 15b's fix round 1, the merge's ceiling of ruling R78), re-taken in
## the settling plan's amendment Task A7 under stage 14b
## (-5_164_651_507_199_751_245) and again under the flat settle law of
## amendment 3 (Task F6, 2026-12-26, the replay run twice). And the
## first tick at which the held-on spigot hands nothing, pinned by
## replay with it (the test's comment).
const HELD_ON_HASH := 5_943_232_331_702_684_428
const HELD_ON_FULL_TICK := 29


static func run_tests() -> Array:
	return [
		_test_spigot_logged_and_pending(),
		_test_spigot_standing_state(),
		_test_spigot_later_event_replaces(),
		_test_spigot_refused_cases(),
		_test_spigot_into_wall_spawns_nothing(),
		_test_spigot_refused_replaces_running(),
		_test_spigot_off_event_applied(),
		_test_spigot_rate_zero_spawns_nothing(),
		_test_spigot_books_chain(),
		_test_spigot_replay(),
		_test_liquid_paint_requests(),
		_test_liquid_paint_into_sky_cell_leaves(),
		_test_liquid_paint_second_event_same_cell(),
		_test_liquid_paint_room_counts_world(),
		_test_liquid_paint_not_an_input(),
		_test_liquid_paint_world_untouched_at_input(),
		_test_liquid_paint_books_chain(),
		_test_paint_owner_agrees_with_phase(),
		_test_no_solver_liquid_events_ignored(),
		_test_late_liquid_events_dropped(),
		_test_mixed_arrival_order(),
		_test_log_complete_with_liquids(),
		_test_paint_into_liquid_cell_books_hold(),
		_test_displaced_gas_into_liquid_cell_books_hold(),
		_test_liquid_paint_consecutive_ticks(),
		_test_paint_ids_outside_the_table(),
		_test_inputs_wake_their_chunk_in_their_tick(),
		_test_timings_leave_the_inputs_out(),
		_test_spigot_delivers_into_room(),
		_test_spigot_full_cell_hands_nothing(),
		_test_spigot_nozzle_in_obstacle_hands_nothing(),
		_test_spigot_throttled_replay(),
		_test_spigot_held_on_in_the_cauldron(),
	]


static func _spigot(tick: int, x_q: int, y_q: int, vel_x_q: int, vel_y_q: int, sub: int, rate_q: int, on: bool) -> Dictionary:
	## One spigot event as apply_inputs takes it (design 6.7).
	return {"tick": tick, "type": "spigot", "x_q": x_q, "y_q": y_q, "vel_x_q": vel_x_q, "vel_y_q": vel_y_q,
		"substance": sub, "rate_q": rate_q, "on": on}


static func _pour(tick: int, on: bool = true) -> Dictionary:
	## The scenes' spigot event: water from the nozzle, aimed straight down
	## at a cell per tick, RATE a tick.
	return _spigot(tick, NOZZLE_X, NOZZLE_Y, 0, POS_ONE, H.WATER, RATE, on)


static func _paint(tick: int, cell: int, sub: int, amount: int, own: int) -> Dictionary:
	## One paint event as apply_inputs takes it.
	return {"tick": tick, "type": "paint", "cell": cell, "substance": sub, "amount": amount, "owner": own}


static func _burner(tick: int, on: bool) -> Dictionary:
	## One burner event as apply_inputs takes it.
	return {"tick": tick, "type": "burner", "on": on}


static func _but(e: Dictionary, changes: Dictionary) -> Dictionary:
	## A copy of an event with the given fields changed or added.
	var copy := e.duplicate()
	copy.merge(changes, true)
	return copy


static func _fields(e: Dictionary) -> Dictionary:
	## The seven fields of a spigot event, what pending_spigot holds once
	## the event is applied.
	return {"on": e["on"], "x_q": e["x_q"], "y_q": e["y_q"], "vel_x_q": e["vel_x_q"], "vel_y_q": e["vel_y_q"],
		"substance": e["substance"], "rate_q": e["rate_q"]}


static func _state_of(fields: Dictionary, carry: int) -> Dictionary:
	## The solver's spigot state after an apply that carried the fields:
	## the seven and its own carry.
	return _but(fields, {"carry": carry})


static func _logged(e: Dictionary, applied: bool) -> Dictionary:
	## The log entry of a spigot event: the event as received, its tick and
	## type with it, and the applied key.
	return _but(e, {"applied": applied})


static func _painted(e: Dictionary, amount: int, energy: int, applied_for: int) -> Dictionary:
	## The log entry of a paint event: the event with the amount and the
	## energy that entered, or were requested, and the applied_for figure.
	return _but(e, {"amount": amount, "energy": energy, "applied_for": applied_for})


static func _entry(t: CellTick, k: int) -> Dictionary:
	## The k-th entry of the tick's input log, empty when the log is
	## shorter, so that a missing entry fails an equality.
	if k < 0 or k >= t.inputs.size():
		return {}
	var e: Dictionary = t.inputs[k]
	return e


static func _requests(w: CellWorld) -> Array:
	## The world's spawn requests as [cell, substance, kind, amount, energy]
	## rows, in the list's order.
	var rows := []
	for r: Dictionary in w.spawn_requests:
		rows.append([int(r["cell"]), int(r["substance"]), int(r["kind"]), int(r["amount"]), int(r["energy"])])
	return rows


static func _book(totals: Dictionary) -> Array:
	## One of the ledger's per-substance books as [substance, amount] rows,
	## substances ascending.
	var subs := totals.keys()
	subs.sort()
	var rows := []
	for sub: int in subs:
		rows.append([sub, int(totals[sub])])
	return rows


static func _slots(w: CellWorld, cell: int) -> Array[int]:
	## [count, energy, then the substance, amount and owner of each slot] of
	## a cell.
	var row: Array[int] = [w.count[cell], w.energy[cell]]
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		row.append_array([w.substance[i], w.amount[i], w.owner[i]])
	return row


static func _held(w: CellWorld, cell: int, sub: int, own: int) -> int:
	## The amount of sub the cell holds undissolved under the owner own.
	var total := 0
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if w.substance[i] == sub and w.owner[i] == own and w.solvent[i] == -1:
			total += w.amount[i]
	return total


static func _twin(t: CellTick) -> LiquidTwinSolver:
	## The tick's solver as the twin the cauldron attached.
	return t.solver as LiquidTwinSolver


static func _twin_spigot(t: CellTick) -> Dictionary:
	## A copy of the twin's spigot state: the seven fields and the carry.
	return _twin(t).state.spigot.duplicate()


static func _twin_holds(t: CellTick, sub: int, cell: int = -1) -> Array[int]:
	## [amount, energy] summed over the twin's particles of the substance,
	## in the cell or, with -1, anywhere.
	var s := _twin(t).state
	var row: Array[int] = [0, 0]
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_SUBSTANCE) != sub or (cell >= 0 and s.cell_of_particle(i) != cell):
			continue
		row[0] += s.particle(i, LiquidConstants.W_AMOUNT)
		row[1] += s.particle(i, LiquidConstants.W_ENERGY)
	return row


static func _handed(t: CellTick) -> int:
	## The rate of the spigot event the tick's apply handed the solver,
	## read from the twin's spigot state.
	return int(_twin_spigot(t)["rate_q"])


static func _fill(w: CellWorld, cell: int) -> int:
	## FRAC: the room-taking amount the cell holds, what room() sets
	## against a cell. Unlike room it is not clamped, so a crowded cell
	## reads above FRAC_ONE.
	var taken := 0
	for s in range(w.count[cell]):
		var i := cell * CellWorld.SLOTS + s
		if w.is_room_taking(i):
			taken += w.amount[i]
	return taken


static func _room_left(t: CellTick, cell: int) -> int:
	## FRAC: the room the tick's spigot event may take in the cell, read at
	## the hash point: world.room less the amounts the tick's spawn
	## requests ask of the cell, never below 0 (ruling R74's figure before
	## the setting's rate is set against it).
	var asked := 0
	for r: Dictionary in t.world.spawn_requests:
		if int(r["cell"]) == cell:
			asked += int(r["amount"])
	return maxi(0, t.world.room(cell) - asked)


static func _last_five(rate: int) -> int:
	## FRAC: what the last five substeps of a tick spawn at the given rate
	## (LiqSpigot's schedule: total = rate + carry, amount = total / 12, the
	## remainder carried, from a carry of 0). With the scenes' aim that is
	## what is still in the nozzle's cell at the tick's end: a particle
	## born at the cell's centre moves (65_536 + 3276 j) / 12 in its j-th
	## substep, 31_401 in five and 38_501 in six against the 32_768 to the
	## cell's edge, and one born in substep k has moved 12 - k substeps.
	var carry := 0
	var kept := 0
	for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
		var total := rate + carry
		var amount := total / LiquidConstants.SUBSTEPS_PER_TICK
		carry = total - amount * LiquidConstants.SUBSTEPS_PER_TICK
		if k >= 7:
			kept += amount
	return kept


static func _vessel(width: int, height: int) -> CellTick:
	## The cauldron's world without a solver: the iron vessel full of air
	## at ambient.
	var w := CellWorld.new(width, height)
	var p := L.props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	return CellTick.new(w, p, v)


static func _open_tick(width: int, height: int, wall: int) -> CellTick:
	## A tick over a width by height world of open cells with one iron wall
	## cell, a bare vessel and a twin attached: the fixture of the spigot's
	## checks, where every position on the grid but the wall's lies in an
	## open cell. No pass runs on it; its events go through _apply_due.
	var w := CellWorld.new(width, height)
	var p := L.props()
	w.mask[wall] = CellWorld.MASK_WALL
	w.wall_substance[wall] = H.IRON
	var t := CellTick.new(w, p, Vessel.new())
	var solver := LiquidTwinSolver.new()
	solver.setup(width, height, p, t.run_seed)
	t.solver = solver
	return t


static func _lay_water(t: CellTick, x: int, y: int, particles: int, energy_each: int = E_WATER / 8) -> void:
	## Water for the cell (x, y) of a cauldron, laid in its twin as the cell
	## tick suite lays it: `particles` particles of ONE / 8 at rest, each
	## with the given energy, by default its ambient energy 4_800_512 / 8 =
	## 600_064, on the cell's grid of four columns and two rows, and the
	## cell's air cut to the room they leave, at ambient. The first tick's
	## build enters the water into the world.
	var cell := t.world.idx(x, y)
	t.world.amount[cell * CellWorld.SLOTS] = ONE - particles * (ONE / 8)
	t.world.set_ambient(cell, t.props)
	for k in range(particles):
		L.add(_twin(t).state, x * POS_ONE + POS_ONE * (2 * (k % 4) + 1) / 8, y * POS_ONE + POS_ONE * (2 * (k / 4) + 1) / 4,
			0, 0, H.WATER, KIND_LIQUID, ONE / 8, energy_each)


static func _pool(energy_each: int) -> CellTick:
	## The cauldron with half a cell of water in the well's floor cell 52:
	## four particles of ONE / 8 laid at rest in its twin (_lay_water), each
	## with the given energy, beside the half cell of air they leave. The
	## cell is the pool of the tests of ruling R71.
	var t := L.cauldron(8, 8)
	_lay_water(t, 4, 6, 4, energy_each)
	return t


static func _pool_books(energy_each: int, event: Dictionary) -> Array:
	## Runs the pool (_pool) with one event queued for four ticks, the T2
	## identity read at each hash point, and returns [the lines of the
	## identities that failed, the tick's log, the well cell's temperature
	## in whole degrees at tick 0's hash point].
	var t := _pool(energy_each)
	t.apply_inputs([event])
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var degrees := -1
	for tick in range(4):
		point = L.tick_booked(t, point, books)
		if tick == 0:
			degrees = t.world.temperature_q(WELL, t.props) / FixedMath.TEMP_ONE
		t.run_substeps()
	return [books, t.inputs, degrees]


static func _open_world(with_solver: bool) -> CellTick:
	## A tick over an 8 wide, 6 high world of open cells full of air at
	## ambient, with a bare vessel and, when asked, a twin attached: the
	## fixture of the paint's id checks. Its last cell is open, so an event
	## on cell -1, which reads the arrays' last entries, would be painted
	## were it admitted.
	var w := CellWorld.new(8, 6)
	var p := L.props()
	H.fill_air(w, p)
	var t := CellTick.new(w, p, Vessel.new())
	if with_solver:
		var solver := LiquidTwinSolver.new()
		solver.setup(8, 6, p, t.run_seed)
		t.solver = solver
	return t


static func _run_hashes(t: CellTick, ticks: int) -> Array[int]:
	## Runs `ticks` whole ticks and returns the state hash read at each
	## tick's hash point, after run_tick and before its substeps.
	var hashes: Array[int] = []
	for _i in range(ticks):
		t.run_tick()
		hashes.append(t.state_hash())
		t.run_substeps()
	return hashes


static func _test_spigot_logged_and_pending() -> Dictionary:
	## Design 6.7 and P1, rulings R42 and R43: a spigot event is an input of
	## the tick it is stamped with. The cauldron given the scenes' event
	## (_pour: water from (294_912, 163_840), aimed (0, 65_536), 393_216 a
	## tick, on) stamped with tick 2, beside a cauldron given nothing. At
	## ticks 0 and 1 the event changes nothing: the log is empty,
	## pending_spigot is spigot_off(), the twin's spigot state is the off
	## state with carry 0 and the two cauldrons hash equal. At tick 2 it
	## applies: the log holds one entry, the event as received with its
	## tick, its type and "applied" true; pending_spigot holds exactly its
	## seven fields; the twin's state after the apply carries them with
	## carry 0; and the hashes differ (the solver's hash folds the spigot).
	## The dictionary the caller queued is then changed (rate_q 7): the
	## stored state and the log entry still read 393_216, each being a copy.
	## Break: leave the spigot type out of _apply_due's match (the log stays
	## empty), store the event dictionary itself (pending_spigot then holds
	## its tick and type beside the seven), or apply an event as it arrives.
	var t := L.cauldron(8, 8)
	var quiet := L.cauldron(8, 8)
	var event := _pour(2)
	t.apply_inputs([event])
	var early := true
	for _i in range(2):
		t.run_tick()
		quiet.run_tick()
		early = (early and t.inputs.is_empty() and t.pending_spigot == CellTick.spigot_off()
			and _twin_spigot(t) == _state_of(CellTick.spigot_off(), 0) and t.state_hash() == quiet.state_hash())
		t.run_substeps()
		quiet.run_substeps()
	t.run_tick()
	quiet.run_tick()
	var fields := _fields(event)
	var logged := t.inputs.size() == 1 and _entry(t, 0) == _logged(event, true)
	var stored := t.pending_spigot == fields
	var carried := _twin_spigot(t) == _state_of(fields, 0)
	var differs := t.state_hash() != quiet.state_hash()
	event["rate_q"] = 7
	var copies := int(t.pending_spigot["rate_q"]) == RATE and int(_entry(t, 0).get("rate_q", -1)) == RATE
	var ok := early and logged and stored and carried and differs and copies
	var msg := ("expected nothing before tick 2 (an empty log, spigot_off() pending, the twin's spigot off, the hash of the "
		+ "cauldron given nothing), then at tick 2 the one entry %s, pending_spigot %s, the twin's spigot %s, another hash, "
		+ "and both copies still at rate_q %d after the caller's dictionary changed; got nothing early %s, logged %s (log "
		+ "%s), stored %s (pending %s), carried %s (the twin's %s), hash differs %s, copies kept %s") % [
			str(_logged(_pour(2), true)), str(fields), str(_state_of(fields, 0)), RATE, str(early), str(logged), str(t.inputs),
			str(stored), str(t.pending_spigot), str(carried), str(_twin_spigot(t)), str(differs), str(copies)]
	return H.result("inputs_spigot_logged_and_pending", ok, msg)


static func _test_spigot_standing_state() -> Dictionary:
	## Ruling R42: pending_spigot is a level, not an edge. The apply hands
	## it to the solver at every tick and the twin copies its seven fields
	## each time, so one on event keeps the spigot running until the next
	## spigot event. The cauldron given the scenes' event at tick 1 and
	## nothing else, five ticks, each row read at the tick's hash point and
	## its last figure after the tick's substeps: [log size, pending is the
	## event's seven fields, spigot_in[water], spigot_in's size,
	## spigot_energy_in, the world's water, the twin's water]. Tick 0:
	## nothing. Tick 1: the event is stored and its substeps spawn 393_216
	## (twelve particles of 32_768, see RATE). Ticks 2, 3 and 4: the event
	## is still pending, each build books exactly the 393_216 the substeps
	## before it spawned, at 1_800_192, the world's water is what the merge
	## returned, 393_216 a tick, and the twin is one tick's spawn ahead. The
	## books hold at every hash point, and the twin's spigot after tick 4
	## is still the event with carry 0. Break: reset pending_spigot to
	## spigot_off() at the end of run_tick (tick 2's apply switches the
	## spigot off: tick 3's row reads no spigot_in and the water stops at
	## 393_216).
	var t := L.cauldron(8, 8)
	var event := _pour(1)
	var fields := _fields(event)
	t.apply_inputs([event])
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var rows := []
	for _i in range(5):
		point = L.tick_booked(t, point, books)
		var ledger := t.bridge.ledger
		var row: Array[int] = [t.inputs.size(), 1 if t.pending_spigot == fields else 0, int(ledger.spigot_in.get(H.WATER, 0)),
			ledger.spigot_in.size(), ledger.spigot_energy_in, H.total_amount(t.world, H.WATER)]
		t.run_substeps()
		row.append(_twin_holds(t, H.WATER)[0])
		rows.append(row)
	var expected := [
		[0, 0, 0, 0, 0, 0, 0],
		[1, 1, 0, 0, 0, 0, RATE],
		[1, 1, RATE, 1, RATE_ENERGY, RATE, 2 * RATE],
		[1, 1, RATE, 1, RATE_ENERGY, 2 * RATE, 3 * RATE],
		[1, 1, RATE, 1, RATE_ENERGY, 3 * RATE, 4 * RATE],
	]
	var state_kept := _twin_spigot(t) == _state_of(fields, 0)
	var ok := rows == expected and books.is_empty() and state_kept
	var msg := ("expected the rows [log size, pending is the event, spigot_in water, spigot_in size, spigot energy in, the "
		+ "world's water, the twin's water after the substeps] of ticks 0 to 4 = %s, the books ok at every hash point and "
		+ "the twin's spigot still the event with carry 0; got %s, books %s, the twin's spigot %s") % [
			str(expected), str(rows), str(books), str(_twin_spigot(t))]
	return H.result("inputs_spigot_standing_state", ok, msg)


static func _test_spigot_later_event_replaces() -> Dictionary:
	## Ruling R43's last clause: the tick sees one spigot state; a later
	## spigot event stamped with the same tick replaces the earlier, and
	## both are logged, in arrival order. The cauldron given, for tick 0,
	## the scenes' water event and then a mercury event (the nozzle at the
	## centre of the open cell (2, 1), (163_840, 98_304), aimed (32_768, 0),
	## 131_072 a tick, on). After the tick the log holds both entries,
	## applied, the water's first; pending_spigot and the twin's spigot are
	## the mercury event's; the substeps spawn 131_072 of mercury (per
	## substep 10_922, 10_923, 10_923 with the carries 8, 4, 0, four times)
	## and no water; and tick 1's build books spigot_in as {mercury:
	## 131_072} alone. Break: keep the first event of a tick (the substeps
	## spawn 393_216 of water), or log only the event that is stored.
	var t := L.cauldron(8, 8)
	var first := _pour(0)
	var second := _spigot(0, 2 * POS_ONE + HALF, POS_ONE + HALF, POS_ONE / 2, 0, H.MERCURY, 131_072, true)
	t.apply_inputs([first, second])
	t.run_tick()
	var logged := t.inputs.size() == 2 and _entry(t, 0) == _logged(first, true) and _entry(t, 1) == _logged(second, true)
	var stored := t.pending_spigot == _fields(second) and _twin_spigot(t) == _state_of(_fields(second), 0)
	t.run_substeps()
	var spawned: Array[int] = [_twin_holds(t, H.WATER)[0], _twin_holds(t, H.MERCURY)[0]]
	t.run_tick()
	var booked := _book(t.bridge.ledger.spigot_in)
	var ok := logged and stored and spawned == [0, 131_072] and booked == [[H.MERCURY, 131_072]]
	var msg := ("expected both events logged applied in arrival order, the later one pending and in the twin, the substeps "
		+ "spawning [water, mercury] = [0, 131072] and tick 1's spigot_in [[8, 131072]]; got logged %s (log %s), stored %s "
		+ "(pending %s), spawned %s, spigot_in %s") % [
			str(logged), str(t.inputs), str(stored), str(t.pending_spigot), str(spawned), str(booked)]
	return H.result("inputs_spigot_later_event_replaces", ok, msg)


static func _refused_cases() -> Array:
	## The cases of inputs_spigot_refused_cases as [name, event, applied]
	## rows: the base event of that test with one check of ruling R43 at its
	## boundary, the refused value and the accepted one beside it.
	var base := _spigot(0, 3 * POS_ONE + 100, 2 * POS_ONE + 200, 0, POS_ONE, H.WATER, RATE, true)
	return [
		["the base event", base, true],
		["x_q -1", _but(base, {"x_q": -1}), false],
		["x_q 0", _but(base, {"x_q": 0}), true],
		["x_q the grid's last quantum", _but(base, {"x_q": 8 * POS_ONE - 1}), true],
		["x_q width * POS_ONE", _but(base, {"x_q": 8 * POS_ONE}), false],
		["y_q -1", _but(base, {"y_q": -1}), false],
		["y_q 0", _but(base, {"y_q": 0}), true],
		["y_q the grid's last quantum", _but(base, {"y_q": 6 * POS_ONE - 1}), true],
		["y_q height * POS_ONE", _but(base, {"y_q": 6 * POS_ONE}), false],
		["the wall's first quantum", _but(base, {"x_q": 2 * POS_ONE, "y_q": 4 * POS_ONE}), false],
		["the wall's last quantum", _but(base, {"x_q": 3 * POS_ONE - 1, "y_q": 5 * POS_ONE - 1}), false],
		["the last quantum left of the wall", _but(base, {"x_q": 2 * POS_ONE - 1, "y_q": 4 * POS_ONE}), true],
		["the first quantum right of the wall", _but(base, {"x_q": 3 * POS_ONE, "y_q": 5 * POS_ONE - 1}), true],
		["the last quantum above the wall", _but(base, {"x_q": 2 * POS_ONE, "y_q": 4 * POS_ONE - 1}), true],
		["the first quantum below the wall", _but(base, {"x_q": 3 * POS_ONE - 1, "y_q": 5 * POS_ONE}), true],
		["the wall's transpose, cell (4, 2)", _but(base, {"x_q": 4 * POS_ONE + HALF, "y_q": 2 * POS_ONE + HALF}), true],
		["substance 0", _but(base, {"substance": 0}), false],
		["substance -1", _but(base, {"substance": -1}), false],
		["substance 9, past the table", _but(base, {"substance": 9}), false],
		["substance 8, mercury, the table's last id", _but(base, {"substance": H.MERCURY}), true],
		["sand, a powder", _but(base, {"substance": H.SAND}), false],
		["steam, a gas", _but(base, {"substance": H.STEAM}), false],
		["iron, a solid", _but(base, {"substance": H.IRON}), false],
		["rate_q -1", _but(base, {"rate_q": -1}), false],
		["rate_q 0", _but(base, {"rate_q": 0}), true],
		["rate_q 2^31 - 1", _but(base, {"rate_q": RATE_WORD_MAX}), true],
		["rate_q 2^31", _but(base, {"rate_q": RATE_WORD_MAX + 1}), false],
		["vel_x_q at the cap", _but(base, {"vel_x_q": CAP}), true],
		["vel_x_q the cap + 1", _but(base, {"vel_x_q": CAP + 1}), false],
		["vel_x_q at minus the cap", _but(base, {"vel_x_q": -CAP}), true],
		["vel_x_q minus the cap - 1", _but(base, {"vel_x_q": -CAP - 1}), false],
		["vel_x_q -2^63", _but(base, {"vel_x_q": I64_MIN}), false],
		["vel_y_q at the cap", _but(base, {"vel_y_q": CAP}), true],
		["vel_y_q the cap + 1", _but(base, {"vel_y_q": CAP + 1}), false],
		["vel_y_q at minus the cap", _but(base, {"vel_y_q": -CAP}), true],
		["vel_y_q minus the cap - 1", _but(base, {"vel_y_q": -CAP - 1}), false],
		["vel_y_q -2^63", _but(base, {"vel_y_q": I64_MIN}), false],
		["an off event", _but(base, {"on": false}), true],
		["an off event off the grid", _but(base, {"on": false, "x_q": -1}), false],
	]


static func _test_spigot_refused_cases() -> Dictionary:
	## Ruling R43: what makes a spigot event applied, one case per check at
	## its boundary, the accepted neighbour beside the refused value. The
	## fixture is an 8 wide, 6 high world of open cells with one wall, cell
	## (2, 4) = 34 (_open_tick; the grid is not square and the wall's
	## transpose (4, 2) is open, so the cell formula's x, y, width and
	## height each show), with a twin attached and no pass run: each case's
	## event follows a base event (water from (196_708, 131_272), in the
	## open cell (3, 2), aimed (0, 65_536), 393_216 a tick, on) in one tick
	## through _apply_due. The grid: x_q is refused at -1 and at 8 * 65_536 =
	## 524_288 and accepted at 0 and 524_287; y_q refused at -1 and at 6 *
	## 65_536 = 393_216 and accepted at 0 and 393_215. The wall (x_q 131_072
	## to 196_607, y_q 262_144 to 327_679): refused at its first and its
	## last quantum, accepted one quantum outside on each of its four sides
	## and in (4, 2). The substance: 0, -1 and 9 (the table has ids 1 to 8)
	## refused, mercury (8, a liquid) accepted, sand (a powder), steam (a
	## gas) and iron (a solid) refused, water accepted (the base event). The
	## rate: -1 refused, 0 accepted, 2^31 - 1, the largest signed word,
	## accepted and 2^31 refused (a setting may ask for any rate a word
	## holds: the tick hands the solver no more than the nozzle's cell has
	## room for, ruling R74). Each aim component: accepted at 655_360 and at
	## -655_360, refused at 655_361 and at -655_361, and refused at -2^63,
	## the one 64-bit value that is its own negative: its absolute value is
	## still -2^63, under any cap, so the check compares each component
	## against both bounds (an event with that word would be stored and
	## every substep's spigot stage would then raise). And on: an off event
	## that passes is applied, one that fails is refused. An accepted case
	## leaves pending_spigot its seven fields as received and logs "applied"
	## true; a refused case leaves spigot_off(), although the base event
	## before it was pending, and logs the event as received with "applied"
	## false; the base event is logged applied before each. Break: drop one
	## check of _spigot_applies (its refused case is accepted and stored),
	## turn one comparison strict or loose (its boundary case flips), test
	## an aim component's absolute value against the cap (-2^63 passes), form
	## the nozzle's cell with x and y exchanged or with the height for the
	## width (a wall case flips), or keep the refused event's fields with on
	## cleared in place of spigot_off().
	var t := _open_tick(8, 6, 34)
	var cases := _refused_cases()
	var base: Dictionary = cases[0][1]
	var wrong := PackedStringArray()
	for k in range(cases.size()):
		var case_name: String = cases[k][0]
		var event: Dictionary = cases[k][1]
		var applied: bool = cases[k][2]
		t.apply_inputs([base, event])
		t._apply_due()
		var n := t.inputs.size()
		var logged := n == 2 * (k + 1) and _entry(t, n - 2) == _logged(base, true) and _entry(t, n - 1) == _logged(event, applied)
		var stored := t.pending_spigot == (_fields(event) if applied else CellTick.spigot_off())
		if not logged or not stored:
			wrong.append("%s (expected applied %s; logged %s, pending %s)" % [
				case_name, str(applied), str(_entry(t, n - 1)), str(t.pending_spigot)])
	var ok := wrong.is_empty() and cases.size() == 39
	var msg := ("expected each of the 39 cases logged after the base event with its applied flag and stored as received "
		+ "when applied, spigot_off() pending when refused; got %d cases, %d wrong: %s") % [
			cases.size(), wrong.size(), "; ".join(wrong)]
	return H.result("inputs_spigot_refused_cases", ok, msg)


static func _test_spigot_into_wall_spawns_nothing() -> Dictionary:
	## Ruling R43 through a whole tick (the plan's review focus 3): a spigot
	## whose nozzle lies in a wall cell is refused and the solver spawns
	## nothing. The cauldron given, for tick 0, the scenes' event with its
	## nozzle at (131_071, 163_840), the last quantum of the wall cell (1,
	## 2), beside a cauldron given nothing and a control given the same
	## event one quantum to the right, at 131_072, the first quantum of the
	## open cell (2, 2). The refused event is logged as received with
	## "applied" false, pending_spigot is spigot_off() and the twin's spigot
	## is the off state; after the tick's substeps the twin holds no
	## particle and its spigot sums are 0; tick 1's build books no
	## spigot_in; the books hold at both hash points; and at both the
	## cauldron hashes as the one given nothing: a refused event leaves no
	## trace but its log entry. The control's event is logged applied and
	## tick 1 books spigot_in {water: 393_216}. Break: drop the wall check
	## of _spigot_applies (the event is stored and the stream spawns inside
	## the wall), or keep a refused event's fields with on left true.
	var t := L.cauldron(8, 8)
	var quiet := L.cauldron(8, 8)
	var control := L.cauldron(8, 8)
	var in_wall := _spigot(0, 2 * POS_ONE - 1, 2 * POS_ONE + HALF, 0, POS_ONE, H.WATER, RATE, true)
	var beside := _but(in_wall, {"x_q": 2 * POS_ONE})
	t.apply_inputs([in_wall])
	control.apply_inputs([beside])
	var books := PackedStringArray()
	var point := L.hash_point(t)
	point = L.tick_booked(t, point, books)
	quiet.run_tick()
	control.run_tick()
	var refused := (t.inputs.size() == 1 and _entry(t, 0) == _logged(in_wall, false) and t.pending_spigot == CellTick.spigot_off()
		and _twin_spigot(t) == _state_of(CellTick.spigot_off(), 0))
	var same_0 := t.state_hash() == quiet.state_hash()
	t.run_substeps()
	quiet.run_substeps()
	control.run_substeps()
	var none: Array[int] = [_twin(t).live_count(), _twin(t).state.spigot_amount, _twin(t).state.spigot_energy]
	point = L.tick_booked(t, point, books)
	quiet.run_tick()
	control.run_tick()
	var unbooked := t.bridge.ledger.spigot_in.is_empty() and t.bridge.ledger.spigot_energy_in == 0
	var same_1 := t.state_hash() == quiet.state_hash()
	var applied := (control.inputs.size() == 1 and _entry(control, 0) == _logged(beside, true)
		and _book(control.bridge.ledger.spigot_in) == [[H.WATER, RATE]])
	var ok := refused and same_0 and none == [0, 0, 0] and unbooked and same_1 and books.is_empty() and applied
	var msg := ("expected the wall event logged with applied false, spigot_off() pending and in the twin, the hash of the "
		+ "cauldron given nothing at ticks 0 and 1, [live, spigot_amount, spigot_energy] = [0, 0, 0] after the substeps, no "
		+ "spigot_in at tick 1 and the books ok, and the control one quantum to the right applied with spigot_in [[4, %d]]; "
		+ "got refused %s (log %s, pending %s), same hash %s and %s, %s, unbooked %s, books %s, control applied %s (log %s, "
		+ "spigot_in %s)") % [
			RATE, str(refused), str(t.inputs), str(t.pending_spigot), str(same_0), str(same_1), str(none), str(unbooked),
			str(books), str(applied), str(control.inputs), str(_book(control.bridge.ledger.spigot_in))]
	return H.result("spigot_into_wall_spawns_nothing", ok, msg)


static func _test_spigot_refused_replaces_running() -> Dictionary:
	## Ruling R43: a refused event still replaces a running spigot, which
	## goes off. The cauldron given the scenes' event at tick 0 and, at tick
	## 1, an event with its nozzle in the wall cell (1, 1), (98_304, 98_304).
	## Tick 0: the pour is pending and its substeps spawn 393_216. Tick 1:
	## the log holds the pour, applied, and the wall event, not applied;
	## pending_spigot is spigot_off() and so is the twin's spigot from that
	## tick's apply; the build still books the 393_216 spawned before it.
	## Tick 1's substeps spawn nothing: the twin holds 393_216 and its
	## spigot sum is 0. Ticks 2 to 4 book no spigot_in and the world's water
	## stays 393_216; the books hold at all five hash points. Break: leave
	## pending_spigot as it is when an event is refused (the pour runs on:
	## tick 2 books 393_216 more).
	var t := L.cauldron(8, 8)
	var pour := _pour(0)
	var in_wall := _spigot(1, POS_ONE + HALF, POS_ONE + HALF, 0, POS_ONE, H.WATER, RATE, true)
	t.apply_inputs([pour, in_wall])
	var books := PackedStringArray()
	var point := L.hash_point(t)
	point = L.tick_booked(t, point, books)
	var running := t.pending_spigot == _fields(pour)
	t.run_substeps()
	var spawned := _twin_holds(t, H.WATER)[0]
	point = L.tick_booked(t, point, books)
	var logged := t.inputs.size() == 2 and _entry(t, 0) == _logged(pour, true) and _entry(t, 1) == _logged(in_wall, false)
	var off := t.pending_spigot == CellTick.spigot_off() and _twin_spigot(t) == _state_of(CellTick.spigot_off(), 0)
	var booked := _book(t.bridge.ledger.spigot_in)
	t.run_substeps()
	var after: Array[int] = [_twin_holds(t, H.WATER)[0], _twin(t).state.spigot_amount]
	var later := []
	for _i in range(3):
		point = L.tick_booked(t, point, books)
		later.append([t.bridge.ledger.spigot_in.size(), t.bridge.ledger.spigot_energy_in, H.total_amount(t.world, H.WATER)])
		t.run_substeps()
	var ok := (running and spawned == RATE and logged and off and booked == [[H.WATER, RATE]] and after == [RATE, 0]
		and later == [[0, 0, RATE], [0, 0, RATE], [0, 0, RATE]] and books.is_empty())
	var msg := ("expected the pour pending at tick 0 and %d spawned, at tick 1 the pour logged applied and the wall event not "
		+ "applied, spigot_off() pending and in the twin, spigot_in [[4, %d]], then [the twin's water, its spigot sum] = [%d, "
		+ "0] after tick 1's substeps, [spigot_in size, spigot energy in, the world's water] = [0, 0, %d] at ticks 2 to 4 and "
		+ "the books ok; got running %s, spawned %d, logged %s (log %s), off %s (pending %s, the twin's %s), spigot_in %s, "
		+ "%s, later %s, books %s") % [
			RATE, RATE, RATE, RATE, str(running), spawned, str(logged), str(t.inputs), str(off), str(t.pending_spigot),
			str(_twin_spigot(t)), str(booked), str(after), str(later), str(books)]
	return H.result("inputs_spigot_refused_replaces_running", ok, msg)


static func _test_spigot_off_event_applied() -> Dictionary:
	## Ruling R43: an event with on false that passes the checks is applied,
	## stored as received, off; only a refused event leaves spigot_off().
	## The cauldron given the scenes' event at tick 0 and, at tick 1, an off
	## event with fields of its own: the nozzle (327_687, 196_617) in the
	## open cell (5, 3), aimed (-65_536, 16_384), mercury, 131_072 a tick,
	## on false. At tick 1 the log's second entry is that event with
	## "applied" true, pending_spigot is its seven fields, which is not
	## spigot_off(), and the twin's spigot carries them; tick 1's substeps
	## spawn nothing (the twin holds the first tick's 393_216 of water, no
	## mercury, and a spigot sum of 0), and tick 2 books no spigot_in.
	## Break: store spigot_off() for every event that is off (the fields as
	## received are lost), or refuse an event because it is off.
	var t := L.cauldron(8, 8)
	var pour := _pour(0)
	var off := _spigot(1, 5 * POS_ONE + 7, 3 * POS_ONE + 9, -POS_ONE, POS_ONE / 4, H.MERCURY, 131_072, false)
	t.apply_inputs([pour, off])
	L.run(t, 1)
	t.run_tick()
	var logged := t.inputs.size() == 2 and _entry(t, 1) == _logged(off, true)
	var stored := (t.pending_spigot == _fields(off) and t.pending_spigot != CellTick.spigot_off()
		and _twin_spigot(t) == _state_of(_fields(off), 0))
	t.run_substeps()
	var after: Array[int] = [_twin_holds(t, H.WATER)[0], _twin_holds(t, H.MERCURY)[0], _twin(t).state.spigot_amount]
	t.run_tick()
	var unbooked := t.bridge.ledger.spigot_in.is_empty() and t.bridge.ledger.spigot_energy_in == 0
	var ok := logged and stored and after == [RATE, 0, 0] and unbooked
	var msg := ("expected the off event logged with applied true, pending and in the twin as received (not spigot_off()), "
		+ "[the twin's water, its mercury, its spigot sum] = [%d, 0, 0] after tick 1's substeps and no spigot_in at tick 2; "
		+ "got logged %s (log %s), stored %s (pending %s, the twin's %s), %s, unbooked %s") % [
			RATE, str(logged), str(t.inputs), str(stored), str(t.pending_spigot), str(_twin_spigot(t)), str(after), str(unbooked)]
	return H.result("inputs_spigot_off_event_applied", ok, msg)


static func _test_spigot_rate_zero_spawns_nothing() -> Dictionary:
	## Ruling R43's lower bound through a whole tick: rate_q 0 is a rate,
	## and a spigot that is on at rate 0 spawns nothing. The cauldron given
	## the scenes' event with rate_q 0 at tick 0, beside a cauldron given
	## nothing. The event is logged applied and stored, on true, in
	## pending_spigot and in the twin; each substep's total is 0 + carry 0,
	## so after the twelve the twin holds no particle, its spigot sums are 0
	## and its carry is 0; tick 1's build books no spigot_in; the books hold
	## at both hash points; and the world hashes as the one given nothing at
	## tick 1 while the tick does not (the solver's hash folds the spigot's
	## fields). Break: refuse a rate of 0 (the entry reads applied false and
	## the tick hashes as the quiet one).
	var t := L.cauldron(8, 8)
	var quiet := L.cauldron(8, 8)
	var event := _but(_pour(0), {"rate_q": 0})
	var fields := _fields(event)
	t.apply_inputs([event])
	var books := PackedStringArray()
	var point := L.hash_point(t)
	point = L.tick_booked(t, point, books)
	quiet.run_tick()
	var applied := (t.inputs.size() == 1 and _entry(t, 0) == _logged(event, true) and t.pending_spigot == fields
		and _twin_spigot(t) == _state_of(fields, 0))
	t.run_substeps()
	quiet.run_substeps()
	var none: Array[int] = [_twin(t).live_count(), _twin(t).state.spigot_amount, _twin(t).state.spigot_energy,
		int(_twin_spigot(t)["carry"])]
	point = L.tick_booked(t, point, books)
	quiet.run_tick()
	var unbooked := t.bridge.ledger.spigot_in.is_empty() and t.bridge.ledger.spigot_energy_in == 0
	var worlds_agree := t.world.state_hash() == quiet.world.state_hash()
	var ticks_differ := t.state_hash() != quiet.state_hash()
	var ok := applied and none == [0, 0, 0, 0] and unbooked and worlds_agree and ticks_differ and books.is_empty()
	var msg := ("expected the rate 0 event logged applied and stored on in pending_spigot and the twin, [live, spigot_amount, "
		+ "spigot_energy, carry] = [0, 0, 0, 0] after the substeps, no spigot_in at tick 1, the world's hash that of the "
		+ "cauldron given nothing and the tick's hash another, the books ok; got applied %s (log %s, pending %s), %s, "
		+ "unbooked %s, worlds agree %s, ticks differ %s, books %s") % [
			str(applied), str(t.inputs), str(t.pending_spigot), str(none), str(unbooked), str(worlds_agree), str(ticks_differ),
			str(books)]
	return H.result("spigot_rate_zero_spawns_nothing", ok, msg)


static func _test_spigot_books_chain() -> Dictionary:
	## Design 7.4's identity with the spigot as an input (ruling R34: the
	## ledger is the tick's own and the identity is chained between hash
	## points). The cauldron given the scenes' event at tick 1 and the same
	## event with on false at tick 4, seven ticks. The applies of ticks 1,
	## 2 and 3 hand the solver the spigot on, so the substeps of those three
	## ticks spawn 393_216 each; tick 4's apply hands it off. Each build
	## books what the substeps before it spawned: the rows [spigot_in[water],
	## spigot_energy_in] read at the hash points of ticks 0 to 6 are [0, 0],
	## [0, 0], three times [393_216, 1_800_192], then [0, 0] twice: nothing
	## is booked in a tick after the off event's substeps. books_hold is ok
	## at all seven hash points, per substance and for the energy; after the
	## run the world's water is the three spawning ticks' 3 * 393_216 =
	## 1_179_648 with none handed, and the twin holds the same. Break: book
	## the event's rate as spigot_in at the input as well (the build books
	## what the substeps spawned: tick 1's identity is off by 393_216 of
	## water), or drop a spigot event that is off instead of applying it
	## (the pour runs on: ticks 5 and 6 book 393_216 each).
	var t := L.cauldron(8, 8)
	t.apply_inputs([_pour(1), _pour(4, false)])
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var rows := []
	for _i in range(7):
		point = L.tick_booked(t, point, books)
		rows.append([int(t.bridge.ledger.spigot_in.get(H.WATER, 0)), t.bridge.ledger.spigot_energy_in])
		t.run_substeps()
	var spawn := [RATE, RATE_ENERGY]
	var expected := [[0, 0], [0, 0], spawn, spawn, spawn, [0, 0], [0, 0]]
	var totals: Array[int] = [H.total_amount(t.world, H.WATER), int(t.bridge.ledger.handed.get(H.WATER, 0)),
		_twin_holds(t, H.WATER)[0], t.inputs.size()]
	var ok := rows == expected and books.is_empty() and totals == [3 * RATE, 0, 3 * RATE, 2]
	var msg := ("expected [spigot_in water, spigot energy in] at the hash points of ticks 0 to 6 = %s, the books ok at each, "
		+ "and [the world's water, the water handed, the twin's water, the log's size] = [%d, 0, %d, 2]; got %s, books %s, "
		+ "%s") % [str(expected), 3 * RATE, 3 * RATE, str(rows), str(books), str(totals)]
	return H.result("inputs_spigot_books_chain", ok, msg)


static func _test_spigot_replay() -> Dictionary:
	## P1 for the spigot: the log replays the run. The cauldron given the
	## scenes' event at tick 1 and the same event with on false at tick 6,
	## ten ticks, the state hash read at every hash point; a second cauldron
	## fed that run's log through apply_inputs before its first tick (the
	## entries carry their ticks; the "applied" key is ignored) reads the
	## same ten hashes and logs the same two entries. The run is not empty:
	## its last hash differs from that of a cauldron given nothing, and its
	## world holds the 5 * 393_216 = 1_966_080 of water the substeps of
	## ticks 1 to 5 spawned. Break: log a spigot event without its tick or
	## with a field left out (the replay raises or spawns elsewhere), or log
	## nothing for the off event (the replay pours on: its hashes differ
	## from tick 6 on).
	var a := L.cauldron(8, 8)
	a.apply_inputs([_pour(1), _pour(6, false)])
	var run := _run_hashes(a, 10)
	var b := L.cauldron(8, 8)
	b.apply_inputs(a.inputs.duplicate(true))
	var replay := _run_hashes(b, 10)
	var quiet := _run_hashes(L.cauldron(8, 8), 10)
	var water := H.total_amount(a.world, H.WATER)
	var ok := (run == replay and a.inputs.size() == 2 and a.inputs == b.inputs and run[9] != quiet[9] and water == 5 * RATE)
	var msg := ("expected the replay's ten hashes equal to the run's, both logs the same two entries, the last hash unlike "
		+ "the quiet cauldron's %d and the world's water %d; got run %s, replay %s, logs %s and %s, water %d") % [
			quiet[9], 5 * RATE, str(run), str(replay), str(a.inputs), str(b.inputs), water]
	return H.result("inputs_spigot_replay", ok, msg)


static func _test_liquid_paint_requests() -> Dictionary:
	## Design 7.3 and ruling R44: liquid painted into a cell is a spawn
	## request there at ambient, booked as the tick's paint, and the cell is
	## unchanged until the solver returns the liquid. The cauldron given a
	## paint event of water ONE as OWNER_LIQUID on the well's floor cell (4,
	## 6) = 52 for tick 0: the cell holds air ONE (gas takes no room), so
	## the figure is min(ONE, room ONE) = ONE and its energy
	## ambient_energy_of(ONE, water) = 4_800_512. After tick 0 the log holds
	## the event with amount ONE, energy 4_800_512 and applied_for ONE; the
	## world's requests are the one row [52, water, KIND_LIQUID, ONE,
	## 4_800_512]; the ledger reads paint_in {water: ONE} at 4_800_512 and,
	## the apply having handed the request over, handed {water: ONE} at
	## 4_800_512; the cell is as it was, [count 1, energy 1378, air ONE as
	## gas]; and the twin holds ONE of water at 4_800_512 in cell 52. After
	## the substeps and tick 1 the merge has returned it: the cell holds
	## water ONE as OWNER_LIQUID and no gas, and paint_in, handed and the
	## requests are empty. A second event of water ONE on the cell at tick
	## 2 finds room 0: it is logged with amount 0, energy 0 and applied_for
	## 0, appends no request and books nothing, and the twin still holds
	## ONE. The books hold at all three hash points. Break: enter the water
	## into the cell at the input (the cell reads two slots at tick 0),
	## append the request without booking paint_in (tick 0's identity is
	## off by ONE of water), or append a request of amount 0 (the spawn
	## stage's assert).
	var t := L.cauldron(8, 8)
	var event := _paint(0, WELL, H.WATER, ONE, LIQUID)
	var again := _paint(2, WELL, H.WATER, ONE, LIQUID)
	t.apply_inputs([event, again])
	var ledger := t.bridge.ledger
	var books := PackedStringArray()
	var point := L.hash_point(t)
	point = L.tick_booked(t, point, books)
	var logged := t.inputs.size() == 1 and _entry(t, 0) == _painted(event, ONE, E_WATER, ONE)
	var requested := _requests(t.world)
	var booked := [_book(ledger.paint_in), ledger.paint_energy_in, _book(ledger.handed), ledger.handed_energy]
	var untouched := _slots(t.world, WELL)
	var in_twin := _twin_holds(t, H.WATER, WELL)
	t.run_substeps()
	point = L.tick_booked(t, point, books)
	var returned: Array[int] = [_held(t.world, WELL, H.WATER, LIQUID), t.world.gas_quantity(WELL), ledger.paint_in.size(),
		ledger.paint_energy_in, ledger.handed.size(), t.world.spawn_requests.size()]
	t.run_substeps()
	point = L.tick_booked(t, point, books)
	var refused := t.inputs.size() == 2 and _entry(t, 1) == _painted(again, 0, 0, 0)
	var nothing: Array[int] = [t.world.spawn_requests.size(), ledger.paint_in.size(), ledger.paint_energy_in, ledger.handed.size(),
		_twin_holds(t, H.WATER)[0]]
	var ok := (logged and requested == [[WELL, H.WATER, KIND_LIQUID, ONE, E_WATER]]
		and booked == [[[H.WATER, ONE]], E_WATER, [[H.WATER, ONE]], E_WATER] and untouched == [1, E_AIR, H.AIR, ONE, GAS]
		and in_twin == [ONE, E_WATER] and returned == [ONE, 0, 0, 0, 0, 0] and refused and nothing == [0, 0, 0, 0, ONE]
		and books.is_empty())
	var msg := ("expected at tick 0 the entry %s, the requests [[52, 4, 0, %d, %d]], [paint_in, its energy, handed, its "
		+ "energy] = [[[4, %d]], %d, [[4, %d]], %d], the cell [1, 1378, 1, %d, 2] and the twin's water in it [%d, %d]; at "
		+ "tick 1 [the cell's liquid water, its gas, paint_in size, paint energy, handed size, requests] = [%d, 0, 0, 0, 0, "
		+ "0]; at tick 2 the second event logged with 0, 0, 0 and [requests, paint_in size, paint energy, handed size, the "
		+ "twin's water] = [0, 0, 0, 0, %d]; the books ok; got logged %s (log %s), requests %s, booked %s, cell %s, twin %s; "
		+ "%s; refused %s, %s; books %s") % [
			str(_painted(event, ONE, E_WATER, ONE)), ONE, E_WATER, ONE, E_WATER, ONE, E_WATER, ONE, ONE, E_WATER, ONE, ONE,
			str(logged), str(t.inputs), str(requested), str(booked), str(untouched), str(in_twin), str(returned), str(refused),
			str(nothing), str(books)]
	return H.result("inputs_liquid_paint_requests", ok, msg)


static func _twin_rows(t: CellTick) -> Array:
	## The twin's particles as [cell, x, y, vel_x, vel_y, substance, kind,
	## amount, energy] rows in index order.
	var s := _twin(t).state
	var rows := []
	for i in range(s.live):
		rows.append([s.cell_of_particle(i), s.particle(i, LiquidConstants.W_POS_X), s.particle(i, LiquidConstants.W_POS_Y),
			s.particle(i, LiquidConstants.W_VEL_X), s.particle(i, LiquidConstants.W_VEL_Y),
			s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, LiquidConstants.W_KIND),
			s.particle(i, LiquidConstants.W_AMOUNT), s.particle(i, LiquidConstants.W_ENERGY)])
	return rows


static func _sent_rows(t: CellTick) -> Array:
	## The edits the tick's apply sent as [cell, kind, a, b, c, d] rows in
	## their order.
	var e := t.bridge.sent
	var rows := []
	for i in range(e.size()):
		rows.append([e.cell[i], e.kind[i], e.a[i], e.b[i], e.c[i], e.d[i]])
	return rows


static func _test_liquid_paint_into_sky_cell_leaves() -> Dictionary:
	## Ruling R82 (design 7.3 and 7.4 step 3, with ruling R76): liquid
	## painted into a sky cell stays an input. Its request spawns at the
	## apply, stands in the solver for the tick's substeps, and what the
	## next build finds in the sky cell leaves the world, booked; nothing
	## is refused. The cauldron given a paint event of water ONE as
	## OWNER_LIQUID on the sky cell (1, 0) = 1 for tick 0, a sky cell over
	## the wall's top, where nothing moves (Task 16's review, minor 6: over
	## the vessel's interior the tick-1 figures rested on the solver's
	## motion inside the cell). The cell holds
	## air ONE (gas takes no room), so the figure is min(ONE, room ONE) =
	## ONE and its energy ambient_energy_of(ONE, water) = 4_800_512: the
	## log holds the event with amount ONE, energy 4_800_512 and
	## applied_for ONE, the world's requests are the one row [1, water,
	## KIND_LIQUID, ONE, 4_800_512], and the ledger reads paint_in {water:
	## ONE} at 4_800_512 and, the apply having handed the request over,
	## handed {water: ONE} at 4_800_512, with nothing out by the sky. The
	## request is one particle (it is not above a cell) at the halves of
	## FixedMath.hash32(42, 0, 1, 0) = 3_687_036_481, 46_657 and 56_259,
	## past the cell's corner, (112_193, 56_259); the boundary's split
	## then halves it (the cell holds one particle, under SPLIT_BELOW, of
	## more than SPAWN_AMOUNT_Q), the new half offset by 8192 on the axis
	## hash32(42, 0, 1, 0x5157) = 1_515_853_788 draws, even, so x: at tick
	## 0's hash point the twin holds two waters of 524_288 at 2_400_256 at
	## rest in the sky cell, at (112_193, 56_259) and (120_385, 56_259),
	## and the cell itself is as it was, [count 1, energy 1378, air ONE as
	## gas]. Through tick 0's substeps the two stand in the solver. The
	## cell holds a whole cell of water on a floor (the wall's top, an
	## obstacle, 6.8) beside the empty sky cell (0, 0) = 0 on the same
	## floor, and the settle stage levels the pair (stage 14b, the
	## settling plan's Task 14): one half moves whole into cell 0, to
	## (18_878, 56_259), and the other stands at (120_385, 56_259) (the
	## replay's places, re-taken in the plan's amendment Task A7; under
	## the laws before the settle stage the full cell was design 6.4's
	## fixed point and both stood). So after the substeps the twin holds
	## two waters of 524_288 at 2_400_256, one in each sky cell, and half
	## a cell, 524_288 at 2_400_256, in the painted one. Tick 1's build
	## finds them there as each cell's one merge slot, water KIND_LIQUID
	## 524_288 at 2_400_256, and the sky takes both: sky_out reads {water:
	## ONE} and sky_energy_out 4_800_512, the apply sends the two removes
	## [0, REMOVE, water, KIND_LIQUID, 524_288, 524_288] and [1, ...], and
	## at tick 1's hash point the twin holds no
	## particle, the world no water, nothing is handed or painted, no
	## request stands and the cell is as it was. Tick 2 books nothing and
	## sends nothing. The books hold at the three hash points: the water
	## entered as paint and left by the sky. Break: refuse a liquid paint
	## on a sky cell (no entry is logged and nothing is requested), or
	## drop the requests of sky cells at the apply (the twin holds no
	## particle at tick 0's hash point and the water's identity is short
	## by ONE at tick 1).
	var t := L.cauldron(8, 8)
	var sky := t.world.idx(1, 0)
	var event := _paint(0, sky, H.WATER, ONE, LIQUID)
	t.apply_inputs([event])
	var ledger := t.bridge.ledger
	var books := PackedStringArray()
	var point := L.hash_point(t)
	point = L.tick_booked(t, point, books)
	var is_sky := t.world.mask[sky] == CellWorld.MASK_SKY
	var logged := t.inputs.size() == 1 and _entry(t, 0) == _painted(event, ONE, E_WATER, ONE)
	var requested := _requests(t.world)
	var booked := [_book(ledger.paint_in), ledger.paint_energy_in, _book(ledger.handed), ledger.handed_energy,
		_book(ledger.sky_out), ledger.sky_energy_out]
	var spawned := _twin_rows(t)
	var cell_0 := _slots(t.world, sky)
	var h := FixedMath.hash32(t.run_seed, 0, sky, 0)
	var axis := FixedMath.hash32(t.run_seed, 0, sky, LiqMergeSplit.SPLIT_AXIS_SALT) & 1
	var at: Array[int] = [POS_ONE + (h & 0xFFFF), (h >> 16) & 0xFFFF, axis]
	t.run_substeps()
	var stood_rows := _twin_rows(t)
	var stood: Array[int] = [_twin(t).live_count()]
	stood.append_array(_twin_holds(t, H.WATER, sky))
	point = L.tick_booked(t, point, books)
	var left := [_book(ledger.sky_out), ledger.sky_energy_out, _sent_rows(t), _twin(t).live_count(),
		H.total_amount(t.world, H.WATER), ledger.paint_in.size(), ledger.handed.size(), t.world.spawn_requests.size()]
	var cell_1 := _slots(t.world, sky)
	t.run_substeps()
	point = L.tick_booked(t, point, books)
	var after: Array[int] = [ledger.sky_out.size(), ledger.sky_energy_out, t.bridge.sent.size(), _twin(t).live_count(),
		H.total_amount(t.world, H.WATER), t.inputs.size()]
	var half := ONE / 2
	var expected_spawned := [
		[sky, 112_193, 56_259, 0, 0, H.WATER, KIND_LIQUID, half, E_WATER / 2],
		[sky, 120_385, 56_259, 0, 0, H.WATER, KIND_LIQUID, half, E_WATER / 2],
	]
	var expected_stood := [
		[sky - 1, 18_878, 56_259, 0, 0, H.WATER, KIND_LIQUID, half, E_WATER / 2],
		[sky, 120_385, 56_259, 0, 0, H.WATER, KIND_LIQUID, half, E_WATER / 2],
	]
	var expected_left := [[[H.WATER, ONE]], E_WATER, [[sky - 1, LiquidEdits.REMOVE, H.WATER, KIND_LIQUID, half, half],
		[sky, LiquidEdits.REMOVE, H.WATER, KIND_LIQUID, half, half]], 0, 0, 0, 0, 0]
	var air: Array[int] = [1, E_AIR, H.AIR, ONE, GAS]
	var ok := (is_sky and logged and requested == [[sky, H.WATER, KIND_LIQUID, ONE, E_WATER]]
		and booked == [[[H.WATER, ONE]], E_WATER, [[H.WATER, ONE]], E_WATER, [], 0]
		and at == [112_193, 56_259, 0] and spawned == expected_spawned and cell_0 == air
		and stood == [2, half, E_WATER / 2] and stood_rows == expected_stood and left == expected_left and cell_1 == air
		and after == [0, 0, 0, 0, 0, 1] and books.is_empty())
	var msg := ("expected a sky cell; at tick 0 the entry %s, the requests [[1, 4, 0, %d, %d]], [paint_in, its energy, "
		+ "handed, its energy, sky_out, its energy] = [[[4, %d]], %d, [[4, %d]], %d, [], 0], the spawn's place and the "
		+ "split's axis [112193, 56259, 0], the twin's particles %s and the cell %s; after the substeps the particles %s and "
		+ "[live, the water in the sky cell, its energy] = [2, %d, %d]; at tick 1 [sky_out, its energy, the edits sent, live, the world's water, "
		+ "paint_in keys, handed keys, requests] = %s and the cell %s; at tick 2 [sky_out keys, sky energy, edits sent, live, "
		+ "the world's water, log entries] = [0, 0, 0, 0, 0, 1]; the books ok; got sky %s, logged %s (log %s), requests %s, "
		+ "booked %s, place %s, particles %s, cell %s; %s; %s, cell %s; %s; books %s") % [
			str(_painted(event, ONE, E_WATER, ONE)), ONE, E_WATER, ONE, E_WATER, ONE, E_WATER, str(expected_spawned), str(air),
			str(expected_stood), half, E_WATER / 2, str(expected_left), str(air), str(is_sky), str(logged), str(t.inputs), str(requested), str(booked),
			str(at), str(spawned), str(cell_0), str(stood) + " " + str(stood_rows), str(left), str(cell_1), str(after), str(books)]
	return H.result("inputs_liquid_paint_into_sky_cell_leaves", ok, msg)


static func _test_liquid_paint_second_event_same_cell() -> Dictionary:
	## Ruling R44: the world does not change at a liquid paint, so the room
	## a later liquid paint of the tick finds is world.room(cell) less the
	## requests already made for the cell, whatever their substance, and two
	## events cannot ask together for more than the cell holds. The cauldron
	## given three liquid paints on the well's floor cell 52 (room ONE) for
	## tick 0: water 524_288, mercury ONE, water 1. The first's figure is
	## 524_288 at floor(524_288 * 293 / 64) = 2_400_256. The second's is
	## min(ONE, ONE - 524_288) = 524_288, at mercury's ambient energy:
	## density_q 14_155_776 times heat_capacity_q 34_603 is
	## 489_832_316_928, so thermal_mass_of(ONE) = that >> 20 = 467_140,
	## e_full = (467_140 * 19_202_048) >> 22 = 2_138_625, fine(ONE) = that
	## product >> 10 = 478_351_872 and fine(524_288) = it >> 11 =
	## 239_175_936, exactly half, so the energy is floor(2_138_625 / 2) =
	## 1_069_312. The third's is min(1, ONE - 524_288 - 524_288) = 0: logged
	## with amount 0, energy 0 and applied_for 0, no request. The log holds
	## the three in arrival order; the requests are [52, water, KIND_LIQUID,
	## 524_288, 2_400_256] and [52, mercury, KIND_LIQUID, 524_288,
	## 1_069_312]; paint_in is {water: 524_288, mercury: 524_288} at
	## 3_469_568 and handed the same; after the substeps and tick 1 the
	## world holds 524_288 of each; the books hold at both hash points.
	## Break: take the room from the world alone (the mercury event asks
	## for ONE and the cell is requested a cell and a half), or count only
	## the requests of the event's own substance (the same).
	var t := L.cauldron(8, 8)
	var first := _paint(0, WELL, H.WATER, ONE / 2, LIQUID)
	var second := _paint(0, WELL, H.MERCURY, ONE, LIQUID)
	var third := _paint(0, WELL, H.WATER, 1, LIQUID)
	t.apply_inputs([first, second, third])
	var ledger := t.bridge.ledger
	var books := PackedStringArray()
	var point := L.hash_point(t)
	point = L.tick_booked(t, point, books)
	var logged := (t.inputs.size() == 3 and _entry(t, 0) == _painted(first, ONE / 2, 2_400_256, ONE / 2)
		and _entry(t, 1) == _painted(second, ONE / 2, 1_069_312, ONE / 2) and _entry(t, 2) == _painted(third, 0, 0, 0))
	var requested := _requests(t.world)
	var booked := [_book(ledger.paint_in), ledger.paint_energy_in, _book(ledger.handed), ledger.handed_energy]
	t.run_substeps()
	point = L.tick_booked(t, point, books)
	var totals: Array[int] = [H.total_amount(t.world, H.WATER), H.total_amount(t.world, H.MERCURY)]
	var both := [[H.WATER, ONE / 2], [H.MERCURY, ONE / 2]]
	var ok := (logged and requested == [[WELL, H.WATER, KIND_LIQUID, ONE / 2, 2_400_256], [WELL, H.MERCURY, KIND_LIQUID, ONE / 2, 1_069_312]]
		and booked == [both, 3_469_568, both, 3_469_568] and totals == [ONE / 2, ONE / 2] and books.is_empty())
	var msg := ("expected the three events logged with [amount, energy, applied_for] = [524288, 2400256, 524288], [524288, "
		+ "1069312, 524288] and [0, 0, 0], the requests [[52, 4, 0, 524288, 2400256], [52, 8, 0, 524288, 1069312]], "
		+ "[paint_in, its energy, handed, its energy] = [[[4, 524288], [8, 524288]], 3469568, the same, 3469568], the "
		+ "world's [water, mercury] = [524288, 524288] at tick 1 and the books ok; got logged %s (log %s), requests %s, "
		+ "booked %s, totals %s, books %s") % [
			str(logged), str(t.inputs), str(requested), str(booked), str(totals), str(books)]
	return H.result("inputs_liquid_paint_second_event_same_cell", ok, msg)


static func _test_liquid_paint_room_counts_world() -> Dictionary:
	## Ruling R44: the room a liquid paint finds is the room the world
	## shows at the input, powder and the liquid the tick's build returned
	## taken off, gas not. (a) Powder: a cauldron whose cell (4, 5) = 44
	## holds sand 786_432, three quarters of a cell, as powder beside its
	## air: the room is ONE - 786_432 = 262_144, so water ONE painted there
	## at tick 0 is a request of 262_144 at floor(262_144 * 293 / 64) =
	## 1_200_128, logged with those figures and the only request of the
	## tick. (b) The
	## liquid the build returned: a cauldron whose well cell 52 is laid with
	## five water particles of ONE / 8 (_lay_water), which tick 0's build
	## enters as water 655_360 and tick 1's returns again, the film being
	## at rest; at tick 1's input, after that build (ruling R71), the room
	## is ONE - 655_360 = 393_216, so water ONE painted there is a request
	## of 393_216 at floor(393_216 * 293 / 64) = 1_800_192; tick 2's build
	## returns it and the cell holds water ONE with room 0; the books hold
	## at all three hash points. Break: take the room as FRAC_ONE whatever
	## the cell holds (each figure reads ONE).
	var a := L.cauldron(8, 8)
	a.world.add_portion(OVER_WELL, H.SAND, 786_432, POWDER)
	a.world.set_ambient(OVER_WELL, a.props)
	var on_powder := _paint(0, OVER_WELL, H.WATER, ONE, LIQUID)
	a.apply_inputs([on_powder])
	a.run_tick()
	var powder_ok := (a.inputs.size() == 1 and _entry(a, 0) == _painted(on_powder, 262_144, 1_200_128, 262_144)
		and _requests(a.world) == [[OVER_WELL, H.WATER, KIND_LIQUID, 262_144, 1_200_128]])
	var b := L.cauldron(8, 8)
	_lay_water(b, 4, 6, 5)
	var on_liquid := _paint(1, WELL, H.WATER, ONE, LIQUID)
	b.apply_inputs([on_liquid])
	var books := PackedStringArray()
	var point := L.scene_point(b)
	point = L.tick_booked(b, point, books)
	var merged := _held(b.world, WELL, H.WATER, LIQUID)
	b.run_substeps()
	point = L.tick_booked(b, point, books)
	var liquid_ok := (b.inputs.size() == 1 and _entry(b, 0) == _painted(on_liquid, 393_216, 1_800_192, 393_216)
		and _requests(b.world) == [[WELL, H.WATER, KIND_LIQUID, 393_216, 1_800_192]])
	b.run_substeps()
	point = L.tick_booked(b, point, books)
	var full: Array[int] = [_held(b.world, WELL, H.WATER, LIQUID), b.world.room(WELL)]
	var ok := powder_ok and merged == 655_360 and liquid_ok and full == [ONE, 0] and books.is_empty()
	var msg := ("expected (a) the event on the cell of sand logged with [262144, 1200128, 262144] and the one request [44, "
		+ "4, 0, 262144, 1200128]; (b) water 655360 in cell 52 after tick 0, the event of tick 1 logged with [393216, "
		+ "1800192, 393216] and the one request [52, 4, 0, 393216, 1800192], then [the cell's water, its room] = [%d, 0] at "
		+ "tick 2 and the books ok; got (a) %s (log %s, requests %s); (b) merged %d, %s (log %s, requests %s), %s, books %s") % [
			ONE, str(powder_ok), str(a.inputs), str(_requests(a.world)), merged, str(liquid_ok), str(b.inputs),
			str(_requests(b.world)), str(full), str(books)]
	return H.result("inputs_liquid_paint_room_counts_world", ok, msg)


static func _test_liquid_paint_not_an_input() -> Dictionary:
	## Rulings R44 and R51: a paint event with OWNER_LIQUID is an input only
	## on a cell that is not a wall and for a substance of the liquid phase.
	## The cauldron given, for tick 0, four liquid-owned events of ONE that
	## are not: water on the wall cell (1, 2) = 17, sand (a powder) on (4,
	## 5) = 44, steam (a gas) on (4, 4) = 36 and iron (a solid) on (4, 3) =
	## 28; beside a cauldron given nothing, two ticks each. The log stays
	## empty, no request is made, paint_in and handed stay empty, the twin
	## holds no particle and at both hash points the cauldron hashes as the
	## one given nothing. The control: water on cell 44 in a third cauldron
	## is logged and requested, and that cauldron hashes elsewhere. Break:
	## admit any substance under OWNER_LIQUID (the sand becomes a KIND_LIQUID
	## particle of a powder, which the next build's kind assert refuses), or
	## drop the wall test for the liquid owner.
	var t := L.cauldron(8, 8)
	var quiet := L.cauldron(8, 8)
	var control := L.cauldron(8, 8)
	t.apply_inputs([_paint(0, WALL, H.WATER, ONE, LIQUID), _paint(0, OVER_WELL, H.SAND, ONE, LIQUID),
		_paint(0, 36, H.STEAM, ONE, LIQUID), _paint(0, 28, H.IRON, ONE, LIQUID)])
	control.apply_inputs([_paint(0, OVER_WELL, H.WATER, ONE, LIQUID)])
	var ledger := t.bridge.ledger
	var rows := []
	var quiet_hashes: Array[int] = []
	var same := true
	for _i in range(2):
		t.run_tick()
		quiet.run_tick()
		rows.append([t.inputs.size(), t.world.spawn_requests.size(), ledger.paint_in.size(), ledger.paint_energy_in,
			ledger.handed.size(), _twin(t).live_count()])
		quiet_hashes.append(quiet.state_hash())
		same = same and t.state_hash() == quiet.state_hash()
		t.run_substeps()
		quiet.run_substeps()
	control.run_tick()
	var taken := (control.inputs.size() == 1 and control.world.spawn_requests.size() == 1
		and control.state_hash() != quiet_hashes[0])
	var none := [0, 0, 0, 0, 0, 0]
	var ok := rows == [none, none] and same and taken
	var msg := ("expected [log size, requests, paint_in size, paint energy, handed size, the twin's live] = [0, 0, 0, 0, 0, "
		+ "0] at ticks 0 and 1 with the hash of the cauldron given nothing, and the control's water event logged and "
		+ "requested; got %s, same hash %s, control taken %s (log %s)") % [
			str(rows), str(same), str(taken), str(control.inputs)]
	return H.result("inputs_liquid_paint_not_an_input", ok, msg)


static func _test_liquid_paint_world_untouched_at_input() -> Dictionary:
	## Ruling R44: a liquid paint changes nothing in the world at the input,
	## no portion, no energy, no displacement, no sleep mark, and joins no
	## blob; the liquid displaces the cell's gas when the merge returns it,
	## at the next build. The cauldron given water ONE as liquid on the
	## well's floor cell 52 for tick 2, beside a cauldron given nothing;
	## both run ticks 0 and 1 first, after which the quiet cauldron's one
	## chunk is asleep (the guard: no chunk of it is active at tick 2, so a
	## mark made at the input would show). After tick 2, inputs and passes
	## run, the two worlds hash equal and their sleep trackers agree
	## (changed and active), the cell is [count 1, energy 1378, air ONE as
	## gas] with its gas ONE, and the ticks hash apart, the twin holding the
	## request's water. Then the substeps, and tick 3 by hand up to its
	## build (the messages' clear, the world's begin, the ledger's clear,
	## the bridge's build): the merge closes the cell (room ONE less the
	## merge's ONE is 0, with ONE of liquid), which joins the build's blob;
	## its one open neighbour, (4, 5) = 44 above it, is the exit and takes
	## all of its air with the cell's whole energy (the air was the cell's
	## whole thermal mass), so cell 44 reads [1, 1378 + 1378 = 2756, air 2 *
	## ONE as gas] and the cell reads [1, 4_800_512, water ONE as
	## OWNER_LIQUID] with no gas. Break: add the water to the cell at the
	## input, displace the cell's gas at the input as a powder paint does
	## (the cell keeps its pore share, 52_428, after tick 2), or mark the
	## cell at the input (the chunk is active at tick 2).
	var t := L.cauldron(8, 8)
	var quiet := L.cauldron(8, 8)
	t.apply_inputs([_paint(2, WELL, H.WATER, ONE, LIQUID)])
	L.run(t, 2)
	L.run(quiet, 2)
	t.run_tick()
	quiet.run_tick()
	var asleep := quiet.sleep.active_count() == 0
	var worlds_agree := t.world.state_hash() == quiet.world.state_hash()
	var marks_agree := t.sleep.changed == quiet.sleep.changed and t.sleep.active == quiet.sleep.active
	var at_input := _slots(t.world, WELL)
	var gas_at_input := t.world.gas_quantity(WELL)
	var ticks_differ := t.state_hash() != quiet.state_hash() and t.inputs.size() == 1
	t.run_substeps()
	t.messages.clear()
	t.world.begin_tick()
	t.bridge.ledger.clear()
	t.bridge.take_readback(t.solver)
	t.bridge.build(t.sleep, t.messages)
	var built := _slots(t.world, WELL)
	var above := _slots(t.world, OVER_WELL)
	var ok := (asleep and worlds_agree and marks_agree and at_input == [1, E_AIR, H.AIR, ONE, GAS] and gas_at_input == ONE
		and ticks_differ and built == [1, E_WATER, H.WATER, ONE, LIQUID] and t.world.gas_quantity(WELL) == 0
		and above == [1, 2 * E_AIR, H.AIR, 2 * ONE, GAS])
	var msg := ("expected the quiet cauldron asleep at tick 2 and, after tick 2, its world's hash and its sleep marks in the "
		+ "painted one, the cell [1, 1378, 1, %d, 2] with gas %d and another tick hash; after tick 3's build the cell [1, %d, "
		+ "4, %d, 3] with no gas and the cell above [1, 2756, 1, %d, 2]; got asleep %s, worlds agree %s, marks agree %s "
		+ "(active %s), cell %s with gas %d, ticks differ %s; built %s with gas %d, above %s") % [
			ONE, ONE, E_WATER, ONE, 2 * ONE, str(asleep), str(worlds_agree), str(marks_agree), str(t.sleep.active), str(at_input),
			gas_at_input, str(ticks_differ), str(built), t.world.gas_quantity(WELL), str(above)]
	return H.result("inputs_liquid_paint_world_untouched_at_input", ok, msg)


static func _test_liquid_paint_books_chain() -> Dictionary:
	## Design 7.4's identity with the paint as an input (ruling R34), from
	## the paint through the spawn and the merge. The cauldron given, for
	## tick 1, water ONE as liquid on (4, 2) = 20, high in the well's
	## column, and mercury 524_288 as liquid on (3, 3) = 27; eight ticks,
	## so the liquids fall, close cells and push or trap their air. The row
	## [paint_in, paint_energy_in] read at each hash point is [{water: ONE,
	## mercury: 524_288}, 4_800_512 + 1_069_312 = 5_869_824] at tick 1
	## (the energies of inputs_liquid_paint_second_event_same_cell) and
	## [{}, 0] at every other tick: the paint is booked in its own tick and
	## absent after. At tick 1 handed reads the two requests as well, which
	## the apply has passed to the solver. books_hold is ok at all eight
	## hash points, per substance and for the energy; after the run the
	## world holds water ONE and mercury 524_288 with none handed. Break:
	## append the request without booking it as the tick's paint (tick 1's
	## identity is short of ONE of water), or book another energy than the
	## request carries (tick 1's energy identity is off by the difference).
	var t := L.cauldron(8, 8)
	t.apply_inputs([_paint(1, 20, H.WATER, ONE, LIQUID), _paint(1, 27, H.MERCURY, ONE / 2, LIQUID)])
	var ledger := t.bridge.ledger
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var rows := []
	var handed_at_paint := []
	for tick in range(8):
		point = L.tick_booked(t, point, books)
		rows.append([_book(ledger.paint_in), ledger.paint_energy_in])
		if tick == 1:
			handed_at_paint = [_book(ledger.handed), ledger.handed_energy]
		t.run_substeps()
	var painted := [[H.WATER, ONE], [H.MERCURY, ONE / 2]]
	var unpainted := [[], 0]
	var expected := [unpainted, [painted, 5_869_824], unpainted, unpainted, unpainted, unpainted, unpainted, unpainted]
	var totals: Array[int] = [H.total_amount(t.world, H.WATER), H.total_amount(t.world, H.MERCURY),
		int(ledger.handed.get(H.WATER, 0)), int(ledger.handed.get(H.MERCURY, 0))]
	var ok := (rows == expected and handed_at_paint == [painted, 5_869_824] and books.is_empty()
		and totals == [ONE, ONE / 2, 0, 0])
	var msg := ("expected [paint_in, paint energy in] at the hash points of ticks 0 to 7 = %s, handed at tick 1 [%s, "
		+ "5869824], the books ok at each, and the world's [water, mercury, water handed, mercury handed] = [%d, %d, 0, 0]; "
		+ "got %s, handed %s, books %s, %s") % [
			str(expected), str(painted), ONE, ONE / 2, str(rows), str(handed_at_paint), str(books), str(totals)]
	return H.result("inputs_liquid_paint_books_chain", ok, msg)


static func _pairing_events(w: CellWorld) -> Array:
	## One paint event of ONE for tick 0 per pairing of an owner (powder,
	## gas, liquid) with a phase (sand a powder, steam a gas, water a
	## liquid, iron a solid), on twelve separate open cells of the 24x12
	## cauldron, in an arrival order that mixes them. The three whose owner
	## agrees with the phase are entries 1 (sand as powder on (11, 3)), 5
	## (steam as gas on (13, 5)) and 8 (water as liquid on (12, 9)); the
	## sand's and the steam's cells lie in chunk 1 (x 8 to 15, y 0 to 7),
	## the water's in chunk 4 (x 8 to 15, y 8 to 11), and the nine others
	## in chunks 0 (x 0 to 7) and 2 (x 16 to 23), none beside the sand's
	## cell.
	return [
		_paint(0, w.idx(3, 3), H.STEAM, ONE, POWDER),
		_paint(0, w.idx(11, 3), H.SAND, ONE, POWDER),
		_paint(0, w.idx(5, 5), H.SAND, ONE, GAS),
		_paint(0, w.idx(17, 5), H.SAND, ONE, LIQUID),
		_paint(0, w.idx(5, 3), H.WATER, ONE, POWDER),
		_paint(0, w.idx(13, 5), H.STEAM, ONE, GAS),
		_paint(0, w.idx(17, 3), H.WATER, ONE, GAS),
		_paint(0, w.idx(19, 5), H.STEAM, ONE, LIQUID),
		_paint(0, w.idx(12, 9), H.WATER, ONE, LIQUID),
		_paint(0, w.idx(3, 5), H.IRON, ONE, POWDER),
		_paint(0, w.idx(19, 3), H.IRON, ONE, GAS),
		_paint(0, w.idx(21, 4), H.IRON, ONE, LIQUID),
	]


static func _test_paint_owner_agrees_with_phase() -> Dictionary:
	## Ruling R51, the entry rule of the kind-from-phase invariant: a paint
	## event is an input only when its owner agrees with its substance's
	## phase, powder with a powder, gas with a gas and, with a solver,
	## liquid with a liquid; any other pairing is neither applied nor
	## logged, as an event on a wall cell is. Four parts on the 24x12
	## cauldron (six chunks of 8x8 cells), given the twelve events of
	## _pairing_events.
	## (1) The input alone (_apply_due after the sleep flags' begin, so the
	## marks read are the input's): the log holds the three agreeing events
	## in their arrival order, sand as powder (ONE at 2_400_251, applied_for
	## ONE), steam as gas (ONE at 1437) and water as liquid (ONE at
	## 4_800_512); each of the nine other cells is still [count 1, energy
	## 1378, air ONE as gas]; the one request is the water's, [(12, 9),
	## water, KIND_LIQUID, ONE, 4_800_512], and paint_in is {water: ONE} at
	## 4_800_512; the chunks' changed flags read [0, 1, 0, 0, 0, 0]: the
	## sand and the steam marked chunk 1, the nine marked nothing in chunks
	## 0 and 2, and the liquid paint marked nothing in chunk 4.
	## (2) A whole tick: the cauldron given the twelve hashes as the one
	## given the three agreeing events alone, with the same log.
	## (3) Without a solver (the vessel alone): only the sand and the steam
	## are logged, no request is made, and the world hashes as the one
	## given those two events.
	## (4) The blob: sand as powder on (10, 3) and (12, 3) with water
	## painted as powder on (11, 3) between them, through _apply_due, beside
	## the same without the water event. The water event does not join the
	## blob: the worlds hash equal, the logs are the same two entries, and
	## cell (11, 3), an exit of both sand cells, holds its air ONE plus
	## 249_037 from each (tick_powder_input_law's share: each sand cell
	## keeps 52_428 and gives 996_148 / 4 to each of its four exits),
	## 1_546_650. Break: admit a paint event by its owner alone, as before
	## the ruling (the water enters as powder and joins the blob, which
	## then holds cell (11, 3): its gas is displaced, 52_428 kept), or test
	## the phase in _apply_paint only (the event shapes the blob and is
	## then dropped).
	var t := L.cauldron(24, 12)
	var w := t.world
	var events := _pairing_events(w)
	var agreeing: Array[int] = [1, 5, 8]
	t.sleep.begin_tick()
	t.apply_inputs(events.duplicate(true))
	t._apply_due()
	var logged := (t.inputs.size() == 3 and _entry(t, 0) == _painted(events[1], ONE, E_SAND, ONE)
		and _entry(t, 1) == _painted(events[5], ONE, E_STEAM, ONE) and _entry(t, 2) == _painted(events[8], ONE, E_WATER, ONE))
	var touched := PackedInt32Array()
	for k in range(events.size()):
		var cell: int = events[k]["cell"]
		if not agreeing.has(k) and _slots(w, cell) != [1, E_AIR, H.AIR, ONE, GAS]:
			touched.append(cell)
	var requested := _requests(w)
	var booked := [_book(t.bridge.ledger.paint_in), t.bridge.ledger.paint_energy_in]
	var marks := t.sleep.changed.duplicate()
	var input_ok := (logged and touched.is_empty() and requested == [[w.idx(12, 9), H.WATER, KIND_LIQUID, ONE, E_WATER]]
		and booked == [[[H.WATER, ONE]], E_WATER] and marks == PackedInt32Array([0, 1, 0, 0, 0, 0]))
	var all := L.cauldron(24, 12)
	all.apply_inputs(events.duplicate(true))
	all.run_tick()
	var three := L.cauldron(24, 12)
	three.apply_inputs([events[1].duplicate(), events[5].duplicate(), events[8].duplicate()])
	three.run_tick()
	var tick_ok := all.state_hash() == three.state_hash() and all.inputs == three.inputs and all.inputs.size() == 3
	var bare := _vessel(24, 12)
	bare.apply_inputs(events.duplicate(true))
	bare.run_tick()
	var two := _vessel(24, 12)
	two.apply_inputs([events[1].duplicate(), events[5].duplicate()])
	two.run_tick()
	var bare_ok := (bare.inputs.size() == 2 and bare.inputs == two.inputs and bare.state_hash() == two.state_hash()
		and bare.world.spawn_requests.is_empty() and bare.pending_spigot == CellTick.spigot_off())
	var sands := [_paint(0, w.idx(10, 3), H.SAND, ONE, POWDER), _paint(0, w.idx(12, 3), H.SAND, ONE, POWDER)]
	var with_water := L.cauldron(24, 12)
	with_water.apply_inputs([sands[0].duplicate(), _paint(0, w.idx(11, 3), H.WATER, ONE, POWDER), sands[1].duplicate()])
	with_water._apply_due()
	var without := L.cauldron(24, 12)
	without.apply_inputs(sands.duplicate(true))
	without._apply_due()
	var between := H.gas_of(with_water.world, 11, 3, H.AIR)
	var blob_ok := (with_water.world.state_hash() == without.world.state_hash() and with_water.inputs == without.inputs
		and with_water.inputs.size() == 2 and between == 1_546_650)
	var ok := input_ok and tick_ok and bare_ok and blob_ok
	var msg := ("expected (1) the sand, the steam and the water logged in that order with [ONE, 2400251, ONE], [ONE, 1437, "
		+ "ONE] and [ONE, 4800512, ONE], the nine other cells untouched, the one request [228, 4, 0, %d, 4800512], [paint_in, "
		+ "its energy] = [[[4, %d]], 4800512] and the chunks' changed flags [0, 1, 0, 0, 0, 0]; (2) the tick's hash and log "
		+ "those of the three agreeing events; (3) without a solver the two logged, no request, the hash of those two; (4) "
		+ "the water painted as powder outside the blob, cell (11, 3) holding air 1546650; got (1) %s: logged %s (log %s), "
		+ "touched cells %s, requests %s, booked %s, marks %s; (2) %s (log %s); (3) %s (log %s); (4) %s (log %s, air %d)") % [
			ONE, ONE, str(input_ok), str(logged), str(t.inputs), str(touched), str(requested), str(booked), str(marks),
			str(tick_ok), str(all.inputs), str(bare_ok), str(bare.inputs), str(blob_ok), str(with_water.inputs), between]
	return H.result("inputs_paint_owner_agrees_with_phase", ok, msg)


static func _test_no_solver_liquid_events_ignored() -> Dictionary:
	## Ruling R45: without a solver the tick is as it was; a spigot event
	## and a liquid paint are neither applied nor logged, pending_spigot
	## stays as it is and no request is appended (a request with no taker
	## would leave every book). The vessel without a solver given, for tick
	## 0, the scenes' spigot event and water ONE as liquid on the well's
	## floor cell 52, beside a vessel given nothing: the log is empty,
	## pending_spigot is spigot_off(), no request is made and no message
	## raised, paint_in is empty and the two hash equal. "As it is": a
	## second vessel whose pending_spigot was set by hand to a spigot of its
	## own (the scenes' fields at 131_072 a tick), given the scenes' event
	## and one with its nozzle in a wall, keeps the fields it had. The
	## control: the cauldron, a solver attached, given the first two events
	## logs both, stores the spigot and makes the request. Break: drop the
	## solver's clause from the liquid branch of _is_input (the paint is
	## logged and the tick reports a spawn request with no solver to take
	## it), or from the spigot's arm (the event is logged and stored).
	var events := [_pour(0), _paint(0, WELL, H.WATER, ONE, LIQUID)]
	var t := _vessel(8, 8)
	var quiet := _vessel(8, 8)
	t.apply_inputs(events.duplicate(true))
	t.run_tick()
	quiet.run_tick()
	var ignored := (t.inputs.is_empty() and t.pending_spigot == CellTick.spigot_off() and t.world.spawn_requests.is_empty()
		and t.messages.is_empty() and t.bridge.ledger.paint_in.is_empty() and t.bridge.ledger.paint_energy_in == 0
		and t.state_hash() == quiet.state_hash())
	var kept := _vessel(8, 8)
	var standing := _fields(_but(_pour(0), {"rate_q": 131_072}))
	kept.pending_spigot = standing.duplicate()
	kept.apply_inputs([_pour(0), _spigot(0, POS_ONE + HALF, POS_ONE + HALF, 0, POS_ONE, H.WATER, RATE, true)])
	kept.run_tick()
	var stays := kept.pending_spigot == standing and kept.inputs.is_empty()
	var control := L.cauldron(8, 8)
	control.apply_inputs(events.duplicate(true))
	control.run_tick()
	var taken := (control.inputs.size() == 2 and control.pending_spigot == _fields(_pour(0))
		and control.world.spawn_requests.size() == 1)
	var ok := ignored and stays and taken
	var msg := ("expected without a solver an empty log, spigot_off() pending, no request, no message, no paint booked and "
		+ "the hash of the vessel given nothing; a pending spigot set by hand kept through a tick given two spigot events; "
		+ "and with a solver both events logged, the spigot stored and one request; got ignored %s (log %s, pending %s, "
		+ "requests %d, messages %s), stays %s (pending %s, log %s), control taken %s (log %s)") % [
			str(ignored), str(t.inputs), str(t.pending_spigot), t.world.spawn_requests.size(), str(t.messages), str(stays),
			str(kept.pending_spigot), str(kept.inputs), str(taken), str(control.inputs)]
	return H.result("inputs_no_solver_liquid_events_ignored", ok, msg)


static func _test_late_liquid_events_dropped() -> Dictionary:
	## P1 for the liquid inputs: an event stamped with a tick already run
	## is dropped and counted in the tick's message, whatever its type. The
	## cauldron after two whole ticks, given the scenes' spigot event
	## stamped 0 and water ONE as liquid on the well's floor cell stamped 1:
	## tick 2 reports "tick 2: 2 input events for a tick already run,
	## dropped", logs nothing, leaves pending_spigot spigot_off(), makes no
	## request, books no paint, keeps none of the two queued and hashes as
	## the cauldron given nothing. The control: the same two events stamped
	## 2 are both logged at tick 2. Break: apply a late spigot event at the
	## next tick (the spigot starts at tick 2), or count late paint events
	## alone (the message reads 1).
	var t := L.cauldron(8, 8)
	var quiet := L.cauldron(8, 8)
	var control := L.cauldron(8, 8)
	L.run(t, 2)
	L.run(quiet, 2)
	L.run(control, 2)
	t.apply_inputs([_pour(0), _paint(1, WELL, H.WATER, ONE, LIQUID)])
	control.apply_inputs([_pour(2), _paint(2, WELL, H.WATER, ONE, LIQUID)])
	t.run_tick()
	quiet.run_tick()
	control.run_tick()
	var reported := t.messages.has("tick 2: 2 input events for a tick already run, dropped")
	var dropped := (t.inputs.is_empty() and t.pending_spigot == CellTick.spigot_off() and t.world.spawn_requests.is_empty()
		and t.bridge.ledger.paint_in.is_empty() and t.pending.is_empty() and t.state_hash() == quiet.state_hash())
	var taken := control.inputs.size() == 2 and control.messages.is_empty()
	var ok := reported and dropped and taken
	var msg := ("expected the message \"tick 2: 2 input events for a tick already run, dropped\", an empty log, spigot_off() "
		+ "pending, no request, no paint booked, nothing left queued and the hash of the cauldron given nothing, and the "
		+ "control's two events stamped 2 logged; got reported %s (messages %s), dropped %s (log %s, pending %s), control "
		+ "taken %s (log %s, messages %s)") % [
			str(reported), str(t.messages), str(dropped), str(t.inputs), str(t.pending_spigot), str(taken), str(control.inputs),
			str(control.messages)]
	return H.result("inputs_late_liquid_events_dropped", ok, msg)


static func _test_mixed_arrival_order() -> Dictionary:
	## The tick's events of every type are applied and logged in arrival
	## order, and a powder paint and a liquid paint on one cell each take
	## their own room (ruling R44: the powder paint law is unchanged, a
	## pending liquid request does not shrink its figure; the liquid paint
	## reads the room the world shows less the cell's pending requests).
	## The cauldron given, for tick 0, in this order: a burner event (on);
	## sand 300_000 as powder on (4, 4) = 36; water ONE as liquid on the
	## same cell; the scenes' spigot event; water 400_000 as liquid on (2,
	## 4) = 34; sand ONE as powder on that cell; and water ONE as liquid on
	## it once more. The sand on 36 enters
	## whole, 300_000, at ambient_energy_of(300_000, sand): sand's
	## density_q 2_621_440 times heat_capacity_q 209_715 is
	## 549_755_289_600, fine(ONE) = that >> 10 = 536_870_400, fine(300_000)
	## = (300_000 * 549_755_289_600) >> 30 = 153_599_853 and e_full
	## 2_400_251, so floor(2_400_251 * 153_599_853 / 536_870_400) = 686_717.
	## The water on 36 finds the room the sand left, ONE - 300_000 =
	## 748_576, at floor(748_576 * 293 / 64) = 3_427_074. The water on 34
	## is a request of 400_000 at 400_000 * 293 / 64 = 1_831_250. The sand
	## on 34 then takes its figure from the world, min(ONE, room ONE) = ONE
	## at 2_400_251: the pending request does not shrink it. The second
	## water on 34 finds the room the sand left, 0, less the 400_000 already
	## requested: under 0, so its figure is 0 (never below) and it is logged
	## with amount 0, energy 0 and applied_for 0. The log holds the seven in
	## arrival order (the burner's entry, two paints, the spigot's entry
	## with "applied" true, three paints, each paint with those figures);
	## the requests are
	## [34, water, KIND_LIQUID, 400_000, 1_831_250] and [36, water,
	## KIND_LIQUID, 748_576, 3_427_074]; paint_in is {water: 1_148_576} at
	## 5_258_324 (the powder is not the bridge's paint); the burner is on
	## and the spigot pending; and the books hold over six ticks, the cell
	## asked for liquid on top of its powder included. Break: shrink a
	## powder paint's figure by the cell's pending requests (the sand on 34
	## reads 648_576), apply the tick's liquid paints in a pass of their
	## own before its other events (the water on 36 reads ONE and the log's
	## order changes), apply its spigot events after the others (the
	## spigot's entry moves to the end), or leave a liquid paint's figure
	## unclamped (the second water on 34 is logged with -400_000).
	var t := L.cauldron(8, 8)
	var events := [
		_burner(0, true),
		_paint(0, 36, H.SAND, 300_000, POWDER),
		_paint(0, 36, H.WATER, ONE, LIQUID),
		_pour(0),
		_paint(0, 34, H.WATER, 400_000, LIQUID),
		_paint(0, 34, H.SAND, ONE, POWDER),
		_paint(0, 34, H.WATER, ONE, LIQUID),
	]
	t.apply_inputs(events.duplicate(true))
	var ledger := t.bridge.ledger
	var books := PackedStringArray()
	var point := L.hash_point(t)
	point = L.tick_booked(t, point, books)
	var expected_log := [
		_burner(0, true),
		_painted(events[1], 300_000, 686_717, 300_000),
		_painted(events[2], 748_576, 3_427_074, 748_576),
		_logged(events[3], true),
		_painted(events[4], 400_000, 1_831_250, 400_000),
		_painted(events[5], ONE, E_SAND, ONE),
		_painted(events[6], 0, 0, 0),
	]
	var logged := t.inputs == expected_log
	var requested := _requests(t.world)
	var booked := [_book(ledger.paint_in), ledger.paint_energy_in]
	var switched := t.heat.burner_on and t.pending_spigot == _fields(events[3])
	for _i in range(5):
		t.run_substeps()
		point = L.tick_booked(t, point, books)
	var ok := (logged and requested == [[34, H.WATER, KIND_LIQUID, 400_000, 1_831_250], [36, H.WATER, KIND_LIQUID, 748_576, 3_427_074]]
		and booked == [[[H.WATER, 1_148_576]], 5_258_324] and switched and books.is_empty())
	var msg := ("expected the log %s, the requests [[34, 4, 0, 400000, 1831250], [36, 4, 0, 748576, 3427074]], [paint_in, its "
		+ "energy] = [[[4, 1148576]], 5258324], the burner on with the spigot pending and the books ok over six ticks; got "
		+ "logged %s (log %s), requests %s, booked %s, switched %s, books %s") % [
			str(expected_log), str(logged), str(t.inputs), str(requested), str(booked), str(switched), str(books)]
	return H.result("inputs_mixed_arrival_order", ok, msg)


static func _every_type_events() -> Array:
	## The events of inputs_log_complete_with_liquids for the 8x8 cauldron,
	## sixteen over six ticks: every type the tick accepts (the burner, on
	## and off; powder, gas and liquid paint; the spigot applied on, refused
	## and applied off) and two the tick takes no notice of (a liquid paint
	## on the wall cell (1, 2), water painted as powder on (5, 2)). Tick 0:
	## the burner on, sand as powder on (3, 3), steam as gas on (5, 1),
	## water as liquid on the well's floor cell, the two that are not
	## inputs, the scenes' spigot. Tick 1: mercury 524_288 and then water
	## ONE as liquid on (5, 5), the second finding the room the first's
	## request left. Tick 2: a spigot with its nozzle in the wall cell (1,
	## 2), which switches the pour off; sand as powder on (4, 4), in the
	## stream's column. Tick 3: a mercury spigot from the centre of (2, 1),
	## aimed (32_768, 0), 131_072 a tick; water ONE as liquid on the well's
	## floor cell again. Tick 4: steam 300_000 as gas on (3, 4). Tick 5:
	## the mercury spigot with on false; the burner off.
	var side := _spigot(3, 2 * POS_ONE + HALF, POS_ONE + HALF, POS_ONE / 2, 0, H.MERCURY, 131_072, true)
	return [
		_burner(0, true),
		_paint(0, 27, H.SAND, ONE, POWDER),
		_paint(0, 13, H.STEAM, ONE, GAS),
		_paint(0, WELL, H.WATER, ONE, LIQUID),
		_paint(0, WALL, H.WATER, ONE, LIQUID),
		_paint(0, 21, H.WATER, ONE, POWDER),
		_pour(0),
		_paint(1, 45, H.MERCURY, ONE / 2, LIQUID),
		_paint(1, 45, H.WATER, ONE, LIQUID),
		_spigot(2, POS_ONE + HALF, 2 * POS_ONE + HALF, 0, POS_ONE, H.WATER, RATE, true),
		_paint(2, 36, H.SAND, ONE, POWDER),
		side,
		_paint(3, WELL, H.WATER, ONE, LIQUID),
		_paint(4, 35, H.STEAM, 300_000, GAS),
		_but(side, {"tick": 5, "on": false}),
		_burner(5, false),
	]


static func _census(entries: Array) -> Array[int]:
	## How many entries of a log are [burner events, spigot events applied,
	## spigot events refused, powder paints, gas paints, liquid paints].
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	for e: Dictionary in entries:
		match String(e["type"]):
			"burner":
				counts[0] += 1
			"spigot":
				var applied: bool = e["applied"]
				counts[1 if applied else 2] += 1
			"paint":
				var own: int = e["owner"]
				counts[3 if own == POWDER else (4 if own == GAS else 5)] += 1
	return counts


static func _without(entries: Array, type: String, own: int) -> Array:
	## A deep copy of a log without its entries of the given type and, for
	## paint entries, of the given owner (-1 for any).
	var kept := []
	for e: Dictionary in entries:
		if String(e["type"]) == type and (own < 0 or int(e.get("owner", -1)) == own):
			continue
		kept.append(e.duplicate(true))
	return kept


static func _test_log_complete_with_liquids() -> Dictionary:
	## P1 with a solver attached: the log is the complete replay record of
	## every event type the tick accepts (the cell tick suite's
	## tick_input_log_complete is the same promise without a solver, for
	## powder paint). The cauldron given the sixteen events of
	## _every_type_events, eight ticks, the state hash read at every hash
	## point and the T2 identity at each. The log holds fourteen entries,
	## the two events that are not inputs left out: [burner events, spigot
	## events applied, spigot events refused, powder paints, gas paints,
	## liquid paints] = [2, 3, 1, 2, 2, 4]. A second cauldron fed that log
	## through apply_inputs before its first tick (each entry as it was
	## logged: a paint's amount is what entered or was requested, a
	## spigot's "applied" key is ignored) reads the same eight hashes and
	## logs the same fourteen entries. The record needs each of the liquid
	## types: the log without its spigot entries, and the log without its
	## liquid paints, each replay to another last hash, and the run's last
	## hash is not the quiet cauldron's. The books hold at all eight hash
	## points of the run: at tick 2 the sand painted on (4, 4) pushes air
	## into (4, 3), which holds the stream's water, and with the inputs
	## before the build that tick's energy identity was off by 2 quanta
	## (ruling R71). Break: leave a refused spigot event out of the log
	## (the replay's pour is never switched off at tick 2 and its hashes
	## differ from there on), log no liquid paint (the replay holds none of
	## the painted liquid), or apply the tick's inputs before the bridge's
	## build (tick 2's identity fails).
	var a := L.cauldron(8, 8)
	a.apply_inputs(_every_type_events())
	var books := PackedStringArray()
	var point := L.hash_point(a)
	var run: Array[int] = []
	for _i in range(8):
		point = L.tick_booked(a, point, books)
		run.append(a.state_hash())
		a.run_substeps()
	var b := L.cauldron(8, 8)
	b.apply_inputs(a.inputs.duplicate(true))
	var replay := _run_hashes(b, 8)
	var no_spigot := L.cauldron(8, 8)
	no_spigot.apply_inputs(_without(a.inputs, "spigot", -1))
	var dry := L.cauldron(8, 8)
	dry.apply_inputs(_without(a.inputs, "paint", LIQUID))
	var others: Array[int] = [_run_hashes(no_spigot, 8)[7], _run_hashes(dry, 8)[7], _run_hashes(L.cauldron(8, 8), 8)[7]]
	var census := _census(a.inputs)
	var ok := (run == replay and a.inputs == b.inputs and a.inputs.size() == 14 and census == [2, 3, 1, 2, 2, 4]
		and not others.has(run[7]) and books.is_empty())
	var msg := ("expected the replay's eight hashes equal to the run's, both logs the same fourteen entries, [burner, spigot "
		+ "applied, spigot refused, powder, gas, liquid] = [2, 3, 1, 2, 2, 4], the last hash unlike those of the replays "
		+ "without the spigot entries, without the liquid paints and of the quiet cauldron, and the books ok; got run %s, "
		+ "replay %s, %d and %d entries (equal %s), census %s, the other last hashes %s, books %s") % [
			str(run), str(replay), a.inputs.size(), b.inputs.size(), str(a.inputs == b.inputs), str(census), str(others),
			str(books)]
	return H.result("inputs_log_complete_with_liquids", ok, msg)


static func _test_paint_into_liquid_cell_books_hold() -> Dictionary:
	## Ruling R71: the bridge's build runs before the tick's inputs, so the
	## liquid's share it drops from a cell is the share the last apply gave
	## the solver, and powder or gas painted into a cell that holds liquid
	## moves no energy off the books. The pool (_pool): half a cell of water
	## in the well's floor cell 52 beside half a cell of air, at ambient
	## (four particles at 600_064) and hot (four at 763_904). The ambient
	## cell holds 686 (its air: mass (524_288 * 1258) >> 20 = 629, thermal
	## mass (629 * 251_658) >> 20 = 150, (150 * 19_202_048) >> 22) plus 4 *
	## 600_064 = 2_400_942 over a thermal mass of 150 + 524_288 = 524_438,
	## which reads (2_400_942 << 22) / 524_438 = 19_202_042, 292 whole
	## degrees (six temperature quanta under 293 by the energy's floor). The
	## hot cell enters at 686 + 4 * 763_904 = 3_056_302, 372 degrees, and
	## after tick 0's conduction into the iron around it reads 358 (pinned
	## by replay: the guard that the hot case is hot). At tick 1 one event
	## is painted into the cell, four cases: sand ONE as powder, which finds
	## the room the water leaves, 524_288, and enters at half a full cell's
	## 2_400_251 (fine(524_288) = 268_435_200 is half of fine(ONE) =
	## 536_870_400), floor 1_200_125; and steam ONE as gas, which takes no
	## room and enters whole at 1437; each on the ambient and on the hot
	## pool. In every case the T2 identity holds at the hash points of
	## ticks 0 to 3, the paint's tick and the two after it among them, per
	## substance and for the energy (tick_booked adds the logged paint to
	## the start). With the inputs before the build, as at 77c8b2a, the
	## energy identity of tick 1 was off by -2 and +2 quanta on the ambient
	## pool and by +177_712 (sand) and +322 (steam) on the hot one: cold
	## matter lowered the cell's one temperature, and the build then gave
	## the liquid back the energy the solver still held. Break: apply the
	## tick's inputs before the bridge's build in run_tick.
	var sand := _paint(1, WELL, H.SAND, ONE, POWDER)
	var steam := _paint(1, WELL, H.STEAM, ONE, GAS)
	var cases := [
		["ambient pool, sand as powder", E_WATER / 8, sand, _painted(sand, ONE / 2, 1_200_125, ONE / 2), 292],
		["hot pool, sand as powder", HOT_EIGHTH, sand, _painted(sand, ONE / 2, 1_200_125, ONE / 2), 358],
		["ambient pool, steam as gas", E_WATER / 8, steam, _painted(steam, ONE, E_STEAM, ONE), 292],
		["hot pool, steam as gas", HOT_EIGHTH, steam, _painted(steam, ONE, E_STEAM, ONE), 358],
	]
	var wrong := PackedStringArray()
	for case: Array in cases:
		var got := _pool_books(case[1], case[2])
		var books: PackedStringArray = got[0]
		var entries: Array = got[1]
		var degrees: int = got[2]
		if not books.is_empty() or entries != [case[3]] or degrees != int(case[4]):
			wrong.append("%s (books %s, log %s, %d degrees)" % [case[0], str(books), str(entries), degrees])
	var ok := wrong.is_empty()
	var msg := ("expected, for sand as powder and steam as gas painted at tick 1 into the pool at ambient (292 degrees) and "
		+ "hot (358), the event logged with [524288, 1200125, 524288] for the sand and [%d, 1437, %d] for the steam and "
		+ "the books ok at the hash points of ticks 0 to 3; got %d of 4 cases wrong: %s") % [
			ONE, ONE, wrong.size(), "; ".join(wrong)]
	return H.result("inputs_paint_into_liquid_cell_books_hold", ok, msg)


static func _test_displaced_gas_into_liquid_cell_books_hold() -> Dictionary:
	## Ruling R71, the second path to the same defect: a powder paint's
	## displacement law pushes the gas of its cell into the open cells
	## around it, and one of them may hold liquid. The pool (_pool) at
	## ambient and hot, with sand ONE painted as powder at tick 1 on (4, 5)
	## = 44, the cell above the pool: it holds air ONE, the sand finds room
	## ONE and enters at 2_400_251, and the cell keeps its pore share 52_428
	## and gives 996_148 / 4 = 249_037 to each of its four open neighbours
	## (tick_powder_input_law's figures), the pool's cell below it among
	## them. The guard that the scene is the one meant, on the ambient pool
	## with tick 1 run by hand up to its inputs (the clears, the build, the
	## inputs): the pool's cell holds its water, 524_288, and air 524_288 +
	## 249_037 = 773_325. In both cases the T2 identity holds at the hash
	## points of ticks 0 to 3, per substance and for the energy. With the
	## inputs before the build the energy identity of tick 1 was off by +1
	## quantum on the ambient pool and by +23 on the hot one. Break: apply
	## the tick's inputs before the bridge's build in run_tick.
	var beside := _paint(1, OVER_WELL, H.SAND, ONE, POWDER)
	var entry := _painted(beside, ONE, E_SAND, ONE)
	var wrong := PackedStringArray()
	for energy_each: int in [E_WATER / 8, HOT_EIGHTH]:
		var got := _pool_books(energy_each, beside)
		var books: PackedStringArray = got[0]
		var entries: Array = got[1]
		if not books.is_empty() or entries != [entry]:
			wrong.append("particles at %d (books %s, log %s)" % [energy_each, str(books), str(entries)])
	var t := _pool(E_WATER / 8)
	t.apply_inputs([beside])
	L.run(t, 1)
	t.messages.clear()
	t.world.begin_tick()
	t.bridge.ledger.clear()
	t.bridge.take_readback(t.solver)
	t.bridge.build(t.sleep, t.messages)
	t._apply_due()
	var pushed: Array[int] = [_held(t.world, WELL, H.WATER, LIQUID), H.gas_of(t.world, 4, 6, H.AIR), H.gas_of(t.world, 4, 5, H.AIR)]
	var ok := wrong.is_empty() and pushed == [ONE / 2, 773_325, 52_428]
	var msg := ("expected, for sand painted as powder at tick 1 on the cell above the pool, at ambient and hot, the event "
		+ "logged with [%d, 2400251, %d] and the books ok at the hash points of ticks 0 to 3, and after tick 1's inputs "
		+ "by hand [the pool cell's water, its air, the painted cell's air] = [524288, 773325, 52428]; got %d of 2 cases "
		+ "wrong: %s; %s") % [ONE, ONE, wrong.size(), "; ".join(wrong), str(pushed)]
	return H.result("inputs_displaced_gas_into_liquid_cell_books_hold", ok, msg)


static func _test_liquid_paint_consecutive_ticks() -> Dictionary:
	## Rulings R44 and R71: a liquid paint's room is this tick's. The build
	## runs before the inputs, so the world a paint reads shows the liquid
	## the solver holds now, the paint of the tick before included, and
	## liquid painted into one cell tick after tick is asked for one cell,
	## not two. The cauldron given water as liquid on the well's floor cell
	## 52 at four ticks running: 393_216 at tick 0, then ONE at ticks 1, 2
	## and 3. Tick 0: the cell holds air alone, room ONE, so the figure is
	## 393_216 at floor(393_216 * 293 / 64) = 1_800_192. Tick 1: the build
	## has returned those 393_216 as the cell's liquid, so the room is ONE -
	## 393_216 = 655_360 and the figure 655_360 at floor(655_360 * 293 / 64)
	## = 3_000_320. Ticks 2 and 3: the cell holds water ONE, the room is 0
	## and the figure 0, logged with amount 0, energy 0 and applied_for 0.
	## The four figures sum to ONE. The rows [the tick's requests, the
	## cell's water in the world, the twin's water in the cell, the twin's
	## water anywhere], read at the hash points of ticks 0 to 3: the one
	## request of each of the first two ticks and none after; 0, 393_216,
	## ONE, ONE in the world (a tick behind the twin until the merge
	## returns the request); 393_216, then ONE three times in the twin's
	## cell and in the twin, never more than the cell holds. The books hold
	## at all four hash points. With the inputs before the build tick 1 read
	## the room of the build before it, ONE, and tick 2 read 655_360: the
	## figures were 393_216, ONE, 655_360 and 0, two cells asked of one
	## cell. Break: apply the tick's inputs before the bridge's build in
	## run_tick, or take a liquid paint's room as FRAC_ONE less the tick's
	## requests.
	var t := L.cauldron(8, 8)
	var events := [_paint(0, WELL, H.WATER, 393_216, LIQUID), _paint(1, WELL, H.WATER, ONE, LIQUID),
		_paint(2, WELL, H.WATER, ONE, LIQUID), _paint(3, WELL, H.WATER, ONE, LIQUID)]
	t.apply_inputs(events.duplicate(true))
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var rows := []
	for _i in range(4):
		point = L.tick_booked(t, point, books)
		rows.append([_requests(t.world), _held(t.world, WELL, H.WATER, LIQUID), _twin_holds(t, H.WATER, WELL)[0],
			_twin_holds(t, H.WATER)[0]])
		t.run_substeps()
	var expected_log := [_painted(events[0], 393_216, 1_800_192, 393_216), _painted(events[1], 655_360, 3_000_320, 655_360),
		_painted(events[2], 0, 0, 0), _painted(events[3], 0, 0, 0)]
	var expected := [
		[[[WELL, H.WATER, KIND_LIQUID, 393_216, 1_800_192]], 0, 393_216, 393_216],
		[[[WELL, H.WATER, KIND_LIQUID, 655_360, 3_000_320]], 393_216, ONE, ONE],
		[[], ONE, ONE, ONE],
		[[], ONE, ONE, ONE],
	]
	var asked := 0
	for e: Dictionary in t.inputs:
		asked += int(e["amount"])
	var ok := t.inputs == expected_log and rows == expected and asked == ONE and books.is_empty()
	var msg := ("expected the four events logged with [amount, energy, applied_for] = [393216, 1800192, 393216], [655360, "
		+ "3000320, 655360], [0, 0, 0] and [0, 0, 0], %d asked in all, the rows [requests, the cell's water in the world, "
		+ "the twin's in the cell, the twin's anywhere] of ticks 0 to 3 = %s and the books ok; got log %s, %d asked, rows "
		+ "%s, books %s") % [ONE, str(expected), str(t.inputs), asked, str(rows), str(books)]
	return H.result("inputs_liquid_paint_consecutive_ticks", ok, msg)


static func _bad_id_events(cell_count: int, table: int) -> Array:
	## Paint events of ONE for tick 0 whose cell is off the grid or whose
	## substance id is outside the table, for a world of cell_count cells
	## and a table of `table` ids (0, the empty id, to table - 1), under
	## each owner: the cell -1 and the cell cell_count; the substances -1,
	## `table` and 0. The cells of the substance cases are open cells of
	## the fixture, one each.
	var events := []
	var owners: Array[int] = [POWDER, GAS, LIQUID]
	var agreeing: Array[int] = [H.SAND, H.STEAM, H.WATER]
	for k in range(owners.size()):
		events.append(_paint(0, -1, agreeing[k], ONE, owners[k]))
		events.append(_paint(0, cell_count, agreeing[k], ONE, owners[k]))
		events.append(_paint(0, 17 + 3 * k, -1, ONE, owners[k]))
		events.append(_paint(0, 18 + 3 * k, table, ONE, owners[k]))
		events.append(_paint(0, 19 + 3 * k, 0, ONE, owners[k]))
	return events


static func _test_paint_ids_outside_the_table() -> Dictionary:
	## Ruling R73: a paint event whose cell is off the grid (below 0, or at
	## or above cell_count) or whose substance id is outside the table (at
	## or below 0, the empty id, or at or above its size) is no input: it
	## is neither applied nor logged and raises nothing, the test coming
	## before the mask and the phase are read. The fixture is an 8 wide, 6
	## high world of open cells full of air (_open_world), with a twin and
	## without, given the fifteen events of _bad_id_events for tick 0: under
	## each of the three owners, a paint on cell -1, on cell 48 (the grid
	## has cells 0 to 47), of substance -1, of substance 9 (the table has
	## ids 0 to 8) and of substance 0, beside the same world given nothing.
	## After the tick the log is empty, no request is made, no message is
	## raised, no paint is booked and the tick hashes as the one given
	## nothing, with the solver and without. The control, at the accepted
	## side of each bound: sand as powder on cell 0, air (id 1, the lowest)
	## as gas on cell 1, steam as gas on cell 47, the last, and mercury (id
	## 8, the table's last) as liquid on cell 46 are all logged, at ONE
	## each with 2_400_251, 1378, 1437 and mercury's 2_138_625
	## (inputs_liquid_paint_second_event_same_cell derives it). What the
	## guard keeps out: a negative index reads the arrays
	## from their end, so cell -1 would be painted as the world's last
	## cell, which is open here, and substance -1 would read the phase of
	## the table's last id, mercury, a liquid; an index past the end raises.
	## Break: drop the cell's lower bound or the substance's (the event on
	## cell -1, or the liquid of substance -1, is applied and logged), drop
	## an upper bound (the read past the array raises), or draw a bound one
	## id too tight (a control event is refused).
	var wrong := PackedStringArray()
	for with_solver: bool in [true, false]:
		var t := _open_world(with_solver)
		var quiet := _open_world(with_solver)
		t.apply_inputs(_bad_id_events(t.world.cell_count, t.props.size()))
		t.run_tick()
		quiet.run_tick()
		var none := (t.inputs.is_empty() and t.world.spawn_requests.is_empty() and t.messages.is_empty()
			and t.bridge.ledger.paint_in.is_empty() and t.bridge.ledger.paint_energy_in == 0 and t.pending.is_empty())
		if not none or t.state_hash() != quiet.state_hash():
			wrong.append("%s a solver (log %s, %d requests, messages %s, same hash %s)" % [
				"with" if with_solver else "without", str(t.inputs), t.world.spawn_requests.size(), str(t.messages),
				str(t.state_hash() == quiet.state_hash())])
	var control := _open_world(true)
	var good := [_paint(0, 0, H.SAND, ONE, POWDER), _paint(0, 1, H.AIR, ONE, GAS), _paint(0, 47, H.STEAM, ONE, GAS),
		_paint(0, 46, H.MERCURY, ONE, LIQUID)]
	control.apply_inputs(good.duplicate(true))
	control.run_tick()
	var taken := control.inputs == [_painted(good[0], ONE, E_SAND, ONE), _painted(good[1], ONE, E_AIR, ONE),
		_painted(good[2], ONE, E_STEAM, ONE), _painted(good[3], ONE, 2_138_625, ONE)]
	var ok := wrong.is_empty() and taken
	var msg := ("expected the fifteen events with a cell off the grid or a substance outside the table to leave an empty "
		+ "log, no request, no message, no paint booked and the hash of the world given nothing, with a solver and "
		+ "without, and the control's four events at the bounds logged with [%d, 2400251], [%d, 1378], [%d, 1437] and [%d, "
		+ "2138625]; got %d wrong: %s; control taken %s (log %s)") % [
			ONE, ONE, ONE, ONE, wrong.size(), "; ".join(wrong), str(taken), str(control.inputs)]
	return H.result("inputs_paint_ids_outside_the_table", ok, msg)


static func _test_inputs_wake_their_chunk_in_their_tick() -> Dictionary:
	## Ruling R71 moves the inputs behind the build and keeps them before
	## the sleep flags: an input's marks are read by its own tick's
	## sleep.begin_tick, so that tick's passes run on what it changed. The
	## cauldron after two ticks is asleep (the guard: the cauldron given
	## nothing has no active chunk at tick 2). Given sand ONE as powder on
	## (4, 2) = 20 for tick 2, the tick wakes its one chunk and its powder
	## pass moves the grain: after the tick the chunk is active, cell 20
	## holds no sand and the world holds ONE of it. Break: apply the
	## inputs after the sleep flags in run_tick (the chunk sleeps through
	## tick 2 and the sand is still in cell 20).
	var t := L.cauldron(8, 8)
	var quiet := L.cauldron(8, 8)
	t.apply_inputs([_paint(2, 20, H.SAND, ONE, POWDER)])
	L.run(t, 2)
	L.run(quiet, 2)
	t.run_tick()
	quiet.run_tick()
	var got: Array[int] = [quiet.sleep.active_count(), t.sleep.active_count(), _held(t.world, 20, H.SAND, POWDER),
		H.total_amount(t.world, H.SAND), t.inputs.size()]
	var ok := got == [0, 1, 0, ONE, 1]
	var msg := ("expected [the quiet cauldron's active chunks, the painted one's, the sand left in cell 20, the world's "
		+ "sand, the log's size] = [0, 1, 0, %d, 1] after tick 2; got %s") % [ONE, str(got)]
	return H.result("inputs_wake_their_chunk_in_their_tick", ok, msg)


static func _test_timings_leave_the_inputs_out() -> Dictionary:
	## Ruling R71's clause on the timings: with a solver, bridge still sums
	## the build and the apply, and the inputs' time, which now falls
	## between them, is in no figure, total included. So total is exactly
	## the sum of the six others, whatever the clock read: bridge is the
	## build's span plus the apply's, sleep runs from the inputs' end, and
	## heat, powder, gas and handoffs are the spans between; the inputs'
	## span is left out of the sum and of total alike. The cauldron given,
	## for tick 0, sand ONE as powder on each of its twenty interior cells
	## and the scenes' spigot event (twenty-one inputs, the powder a blob
	## of twenty cells whose gas is displaced, so the inputs take time):
	## after the tick timings_us holds the seven keys, none negative, and
	## total == sleep + heat + powder + gas + bridge + handoffs. Break:
	## start sleep's span at the build's end, or total's subtraction left
	## out (either side then carries the microseconds of the inputs).
	var t := L.cauldron(8, 8)
	var events := [_pour(0)]
	for cell in range(t.world.cell_count):
		if t.world.mask[cell] == CellWorld.MASK_OPEN:
			events.append(_paint(0, cell, H.SAND, ONE, POWDER))
	t.apply_inputs(events)
	t.run_tick()
	var parts: Array[String] = ["sleep", "heat", "powder", "gas", "bridge", "handoffs"]
	var sum := 0
	var present := t.timings_us.size() == 7 and t.timings_us.has("total") and int(t.timings_us.get("total", -1)) >= 0
	for key in parts:
		present = present and t.timings_us.has(key) and int(t.timings_us.get(key, -1)) >= 0
		sum += int(t.timings_us.get(key, 0))
	var total := int(t.timings_us.get("total", -1))
	var ok := present and sum == total and t.inputs.size() == 21
	var msg := ("expected the seven timing keys, none negative, total equal to sleep + heat + powder + gas + bridge + "
		+ "handoffs, and twenty-one inputs logged; got %s (the six sum to %d, total %d), %d logged") % [
			str(t.timings_us), sum, total, t.inputs.size()]
	return H.result("inputs_timings_leave_the_inputs_out", ok, msg)


static func _delivery(t: CellTick, setting: Dictionary) -> Array[int]:
	## Runs tick 0 of a cauldron already given its events and returns [the
	## rate handed, 1 when pending_spigot is still the setting's seven
	## fields, 1 when the event handed is the setting but for its rate (the
	## twin's spigot with carry 0), what the tick's substeps spawned].
	t.run_tick()
	var handed := _handed(t)
	var kept := 1 if t.pending_spigot == _fields(setting) else 0
	var same := 1 if _twin_spigot(t) == _state_of(_but(_fields(setting), {"rate_q": handed}), 0) else 0
	t.run_substeps()
	return [handed, kept, same, _twin(t).state.spigot_amount]


static func _test_spigot_delivers_into_room() -> Dictionary:
	## Ruling R74: the spigot delivers into room, as paint does. The
	## player's event is the setting and stays as it is; just before the
	## apply the tick hands the solver the setting with rate_q replaced by
	## max(0, min(rate_q, room(nozzle) - requested(nozzle))), read on the
	## world as the tick's passes left it. Seven cauldrons, tick 0, the
	## scenes' nozzle in cell (4, 2) = 20 but for the last, each row [the
	## rate handed, the setting kept, the event handed is the setting but
	## for its rate, what the substeps spawned]. (a) An empty nozzle cell
	## and a setting of half a cell a tick: the room is ONE, so the event
	## carries the setting's 524_288 and the substeps spawn it. (b) A
	## setting of four cells a tick into the empty cell: min(4 * ONE, ONE)
	## = ONE, a cell, whatever the setting asks above it. (c) The same
	## setting with the nozzle's cell holding three quarters of a cell of
	## water (six particles of ONE / 8 laid in it, which the tick's build
	## enters as 786_432): ONE - 786_432 = 262_144, a quarter. (d) The
	## empty cell with water 524_288 painted as liquid into it in the same
	## tick: the paint is a request of 524_288, so the spigot is handed
	## ONE - 524_288 = 524_288. (e) Both, the spigot's event queued before
	## the paint's: the paint finds the quarter the water leaves and
	## requests 262_144 (logged at floor(262_144 * 293 / 64) = 1_200_128),
	## and the spigot is handed 262_144 - 262_144 = 0: the figure is formed
	## after the tick's inputs and passes, whatever the arrival order. (f)
	## The figure is never below 0: the nozzle's cell laid full of water
	## (eight particles, room 0) under half a cell of sand in (4, 1), which
	## the tick's powder pass hands to the liquid below it whole, a
	## sediment request of 524_288 into the nozzle's cell: the room less
	## the requests is -524_288 and the spigot is handed 0. (g) The
	## requests of the handoff pass count too, the figure being formed
	## after it: the nozzle at the centre of (4, 5) = 44, which holds half
	## a cell of water (four particles laid) over a pile of ash ONE in the
	## well's floor cell (the ash well of the cell tick suite's
	## tick_order_with_solver); the tick's handoff pass lifts the pile into
	## the water above it, the request [44, ash, KIND_SEDIMENT, ONE,
	## 480_042], so the cell's room, 524_288, less that request is under 0
	## and the spigot is handed 0. Break: hand the solver the setting as it
	## is (rows b to g read 4 * ONE), take the room without the tick's
	## requests (d reads ONE, e 262_144), write the figure back into
	## pending_spigot (the setting is not kept), leave the figure unclamped
	## (f hands the solver a negative rate), or form the figure before the
	## handoff pass (g reads 524_288).
	var half := _but(_pour(0), {"rate_q": ONE / 2})
	var four := _but(_pour(0), {"rate_q": 4 * ONE})
	var over := _paint(0, NOZZLE_CELL, H.WATER, ONE / 2, LIQUID)
	var a := L.cauldron(8, 8)
	a.apply_inputs([half.duplicate()])
	var b := L.cauldron(8, 8)
	b.apply_inputs([four.duplicate()])
	var c := L.cauldron(8, 8)
	_lay_water(c, 4, 2, 6)
	c.apply_inputs([four.duplicate()])
	var d := L.cauldron(8, 8)
	d.apply_inputs([over.duplicate(), four.duplicate()])
	var e := L.cauldron(8, 8)
	_lay_water(e, 4, 2, 6)
	e.apply_inputs([four.duplicate(), over.duplicate()])
	var f := L.cauldron(8, 8)
	_lay_water(f, 4, 2, 8)
	f.world.add_portion(12, H.SAND, ONE / 2, POWDER)
	f.world.set_ambient(12, f.props)
	f.apply_inputs([four.duplicate()])
	var g := L.cauldron(8, 8)
	g.world.amount[WELL * CellWorld.SLOTS] = CellWorld.R_MIN_Q
	g.world.add_portion(WELL, H.ASH, ONE, POWDER)
	g.world.set_ambient(WELL, g.props)
	_lay_water(g, 4, 5, 4)
	var over_pile := _but(four, {"y_q": 5 * POS_ONE + HALF})
	g.apply_inputs([over_pile.duplicate()])
	var rows := [_delivery(a, half), _delivery(b, four), _delivery(c, four), _delivery(d, four), _delivery(e, four),
		_delivery(f, four), _delivery(g, over_pile)]
	var expected := [[ONE / 2, 1, 1, ONE / 2], [ONE, 1, 1, ONE], [ONE / 4, 1, 1, ONE / 4], [ONE / 2, 1, 1, ONE / 2], [0, 1, 1, 0],
		[0, 1, 1, 0], [0, 1, 1, 0]]
	var lifted := _requests(g.world) == [[OVER_WELL, H.ASH, LiquidConstants.KIND_SEDIMENT, ONE, 480_042]]
	var painted := _entry(e, 1) == _painted(over, ONE / 4, 1_200_128, ONE / 4)
	var handed_off := 0
	for r: Array in _requests(f.world):
		if r[0] == NOZZLE_CELL and r[1] == H.SAND and r[2] == LiquidConstants.KIND_SEDIMENT:
			handed_off += int(r[3])
	var ok := (rows == expected and painted and handed_off == ONE / 2 and f.world.room(NOZZLE_CELL) == 0 and lifted
		and g.world.room(OVER_WELL) == ONE / 2)
	var msg := ("expected the rows [rate handed, setting kept, event handed is the setting but for its rate, spawned] of (a) "
		+ "half a cell into an empty cell, (b) four cells into it, (c) four into a cell three quarters full, (d) four beside "
		+ "a paint of half a cell, (e) four beside that paint into the cell three quarters full, (f) four into a full cell "
		+ "that is handed half a cell of sediment, (g) four into a half-full cell that lifts a pile = %s, the paint of (e) "
		+ "logged with [262144, 1200128, 262144], (f)'s cell at room 0 with 524288 of sand requested into it, and (g)'s "
		+ "cell at room 524288 with the request [44, 3, 2, %d, 480042]; got %s, painted %s (log %s), requested %d, room %d, "
		+ "(g) requests %s, room %d") % [
			str(expected), ONE, str(rows), str(painted), str(e.inputs), handed_off, f.world.room(NOZZLE_CELL),
			str(_requests(g.world)), g.world.room(OVER_WELL)]
	return H.result("inputs_spigot_delivers_into_room", ok, msg)


static func _test_spigot_full_cell_hands_nothing() -> Dictionary:
	## Ruling R74: a tap fills what has room. A full nozzle cell is handed
	## 0 and the solver spawns nothing in the tick; the setting is not
	## changed, so the next tick forms its own figure, and the delivery
	## comes back with the room. The cauldron whose nozzle cell (4, 2) is
	## laid full of water (eight particles of ONE / 8), with a setting of
	## four cells a tick aimed straight down at the speed cap, 655_360, so
	## that what the spigot spawns leaves the cell in the substep it is
	## born in (a particle moves 655_360 / 12 = 54_613 a substep from the
	## cell's centre, 32_768 from its edge) and the cell's content is the
	## laid water alone. Each row [the rate handed, the cell's water in the
	## world, the room left in it, what the substeps spawned]. Tick 0: the
	## build enters the laid water, ONE, the room is 0 and the tick hands
	## 0: nothing is spawned. Tick 1: the laid water is falling out; two of
	## its eight particles are still in the cell (pinned by replay: the
	## solver's fall of a full cell from rest, re-taken in the settling
	## plan's amendment Task A7 under stage 14b; six, 786_432, under the
	## laws before it), 262_144, so the room is 786_432 and the tick hands
	## exactly that. Tick 2: the cell is empty,
	## the room ONE, and the tick hands ONE of the four cells asked. The
	## setting is the event's seven fields at every tick, on, at 4 * ONE.
	## The books hold at the three hash points. Break: hand the setting's
	## rate whatever the room (tick 0 spawns four cells into the full
	## cell), or switch the setting off when the figure is 0 (the setting
	## is not kept, and ticks 1 and 2 spawn nothing).
	var t := L.cauldron(8, 8)
	_lay_water(t, 4, 2, 8)
	var setting := _but(_pour(0), {"rate_q": 4 * ONE, "vel_y_q": CAP})
	t.apply_inputs([setting])
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var rows := []
	var kept := true
	for _i in range(3):
		point = L.tick_booked(t, point, books)
		var row: Array[int] = [_handed(t), _held(t.world, NOZZLE_CELL, H.WATER, LIQUID), _room_left(t, NOZZLE_CELL)]
		kept = kept and t.pending_spigot == _fields(setting)
		t.run_substeps()
		row.append(_twin(t).state.spigot_amount)
		rows.append(row)
	var expected := [[0, ONE, 0, 0], [786_432, ONE / 4, 786_432, 786_432], [ONE, 0, ONE, ONE]]
	var ok := rows == expected and kept and books.is_empty()
	var msg := ("expected the rows [rate handed, the nozzle cell's water in the world, the room left, spawned] of ticks 0 to "
		+ "2 = %s, the setting kept on at four cells a tick and the books ok; got %s, kept %s (pending %s), books %s") % [
			str(expected), str(rows), str(kept), str(t.pending_spigot), str(books)]
	return H.result("inputs_spigot_full_cell_hands_nothing", ok, msg)


static func _pile_tick(sand: int, cell: int = WELL) -> CellTick:
	## The cauldron with a pile of sand laid by hand as powder beside the
	## cell's air, at ambient, in the given cell, and the scenes' spigot
	## moved into the well's floor cell 52: the nozzle at its centre,
	## (294_912, 425_984), a setting of four cells a tick, on from tick 0.
	## Laid in the floor cell the pile lies on the floor wall, so tick 0's
	## powder pass leaves it where it is and marks it settled. Laid in (4,
	## 3) = 28, three cells above, it falls PowderPass.FALL_SUBSTEPS = 3
	## cells in tick 0's powder pass, into the floor cell, and a cell that
	## powder arrived in during a tick is not marked settled in that tick.
	var t := L.cauldron(8, 8)
	t.world.add_portion(cell, H.SAND, sand, POWDER)
	t.world.set_ambient(cell, t.props)
	t.apply_inputs([_but(_pour(0), {"y_q": 6 * POS_ONE + HALF, "rate_q": 4 * ONE})])
	return t


static func _test_spigot_nozzle_in_obstacle_hands_nothing() -> Dictionary:
	## Ruling R74: when the nozzle's cell is an obstacle of the mask the
	## apply is about to send (design 6.8: a wall, or a cell whose settled
	## powder is at or above POWDER_SOLID_Q, half a cell), the tick hands
	## the solver a rate of 0, whatever room the cell reads. The cauldron
	## with a settled pile of sand in the well's floor cell and the nozzle
	## in that cell, a setting of four cells a tick (_pile_tick), tick 0,
	## each row [the rate handed, the cell's settled flag, its entry of the
	## uploaded mask, its room]. A pile of 524_288, half a cell: the cell
	## has room for 524_288 more, but it is settled and at the threshold,
	## so the mask marks it and the tick hands 0; after the substeps the
	## twin holds no particle. A pile of 524_287, one quantum under: the
	## mask leaves the cell open and the tick hands its room, ONE - 524_287
	## = 524_289. The pile of half a cell again, laid three cells above
	## the floor cell, in (4, 3): tick 0's powder pass drops it into the
	## floor cell, where it lies when the figure is formed, 524_288 of
	## sand, at the threshold, but arrived in this tick and so not settled:
	## the mask leaves the cell open and the tick hands its room, 524_288
	## (its row leads with the cell's powder). Break: form the figure from
	## the room alone (the settled pile's row reads 524_288 and the solver
	## spawns into an obstacle), test the wall alone (the same), or leave
	## the settled flag out of the rule (the falling pile's cell is masked
	## and handed 0).
	var pile := _pile_tick(ONE / 2)
	pile.run_tick()
	var blocked: Array[int] = [_handed(pile), pile.world.settled[WELL], pile.bridge.obstacle_mask[WELL], pile.world.room(WELL)]
	pile.run_substeps()
	blocked.append(_twin(pile).live_count())
	var loose := _pile_tick(ONE / 2 - 1)
	loose.run_tick()
	var open: Array[int] = [_handed(loose), loose.world.settled[WELL], loose.bridge.obstacle_mask[WELL], loose.world.room(WELL)]
	var falling := _pile_tick(ONE / 2, 28)
	falling.run_tick()
	var moving: Array[int] = [falling.world.powder_amount(WELL), _handed(falling), falling.world.settled[WELL],
		falling.bridge.obstacle_mask[WELL], falling.world.room(WELL)]
	var ok := (blocked == [0, 1, 1, ONE / 2, 0] and open == [ONE / 2 + 1, 1, 0, ONE / 2 + 1]
		and moving == [ONE / 2, ONE / 2, 0, 0, ONE / 2])
	var msg := ("expected [rate handed, settled, the mask's entry, the room, the twin's live after the substeps] = [0, 1, 1, "
		+ "524288, 0] for the pile of half a cell, [rate handed, settled, the mask's entry, the room] = [524289, 1, 0, "
		+ "524289] for the pile a quantum under, and [the cell's powder, rate handed, settled, the mask's entry, the room] = "
		+ "[524288, 524288, 0, 0, 524288] for the pile that fell into the cell in the tick; got %s, %s and %s") % [
			str(blocked), str(open), str(moving)]
	return H.result("inputs_spigot_nozzle_in_obstacle_hands_nothing", ok, msg)


static func _test_spigot_throttled_replay() -> Dictionary:
	## Ruling R74 with P1: the figure the tick hands the solver is a
	## function of the state and is not logged; the log holds the setting,
	## and a replay of the log forms the same figures. The cauldron given a
	## setting of four cells a tick at tick 0 and the same event with on
	## false at tick 6, ten ticks. The rates handed at ticks 0 to 5 are
	## throttled by the stream's own water in the nozzle's cell: tick 0
	## hands ONE, of which the last five substeps' spawn, 87_381 + 87_382 +
	## 87_381 + 87_381 + 87_382 = 436_907, is still in the cell at the
	## tick's end (_last_five), so tick 1 hands 1_048_576 - 436_907 =
	## 611_669; of that the last five substeps spawn 50_973 + 50_972 +
	## 50_973 + 50_972 + 50_973 = 254_863, so tick 2 hands 793_713; and so
	## on by the same step, 717_862, 749_466 and 736_298: under a cell a
	## tick each, where the setting asks for four. From tick 6 the setting
	## is off and is handed as it is, 4 * ONE with on false. The log holds
	## the two events as received, each with rate_q 4 * ONE and "applied"
	## true; a second cauldron fed that log reads the same ten hashes and
	## logs the same. Break: cut a setting that is off to the room as well
	## (ticks 6 to 9 hand the room in place of the setting's 4 * ONE), or
	## write the figure back into the setting (tick 2 hands 611_669 again,
	## where the room is 793_713).
	var a := L.cauldron(8, 8)
	var on := _but(_pour(0), {"rate_q": 4 * ONE})
	var off := _but(on, {"tick": 6, "on": false})
	a.apply_inputs([on, off])
	var run: Array[int] = []
	var handed: Array[int] = []
	for _i in range(10):
		a.run_tick()
		run.append(a.state_hash())
		handed.append(_handed(a))
		a.run_substeps()
	var b := L.cauldron(8, 8)
	b.apply_inputs(a.inputs.duplicate(true))
	var replay := _run_hashes(b, 10)
	var expected: Array[int] = [ONE]
	for _i in range(5):
		expected.append(ONE - _last_five(expected[-1]))
	for _i in range(4):
		expected.append(4 * ONE)
	var derived := expected.slice(0, 6) == [1_048_576, 611_669, 793_713, 717_862, 749_466, 736_298]
	var logged := a.inputs == [_logged(on, true), _logged(off, true)] and a.inputs == b.inputs
	var ok := handed == expected and derived and logged and run == replay
	var msg := ("expected the rates handed at ticks 0 to 9 = %s (the first six by the last-five step), the log the two "
		+ "events at four cells a tick, and the replay's ten hashes equal to the run's; got handed %s, derived %s, logged %s "
		+ "(log %s), run %s, replay %s") % [
			str(expected), str(handed), str(derived), str(logged), str(a.inputs), str(run), str(replay)]
	return H.result("inputs_spigot_throttled_replay", ok, msg)


static func _held_on(rate: int, ticks: int) -> Dictionary:
	## The cauldron with the scenes' spigot held on at the given rate from
	## tick 0, run for `ticks` whole ticks. Returns "hashes", the state
	## hash at each hash point; "handed", the rate handed at each tick;
	## "law", how many ticks handed something else than min(rate, the room
	## left in the nozzle's cell); "spawned", how many ticks' substeps
	## spawned something else than they were handed; "sky" and
	## "sky_energy", what the bridge's ledger booked as left by the sky at
	## each tick, the water and its energy; "peak", [the largest
	## room-taking fill any cell held at a hash point, its tick, its
	## cell]; "over_two", how many (cell, hash point) pairs held two cells
	## or more; "above", how many particles above FRAC_ONE the twin held
	## over the hash points; "books", the lines of the identities that
	## failed.
	var t := L.cauldron(8, 8)
	t.apply_inputs([_but(_pour(0), {"rate_q": rate})])
	var books := PackedStringArray()
	var point := L.hash_point(t)
	var hashes: Array[int] = []
	var handed: Array[int] = []
	var sky: Array[int] = []
	var sky_energy: Array[int] = []
	var law := 0
	var spawned := 0
	var over_two := 0
	var above := 0
	var peak: Array[int] = [0, -1, -1]
	for tick in range(ticks):
		point = L.tick_booked(t, point, books)
		hashes.append(t.state_hash())
		handed.append(_handed(t))
		sky.append(int(t.bridge.ledger.sky_out.get(H.WATER, 0)))
		sky_energy.append(t.bridge.ledger.sky_energy_out)
		if handed[-1] != mini(rate, _room_left(t, NOZZLE_CELL)):
			law += 1
		for cell in range(t.world.cell_count):
			var fill := _fill(t.world, cell)
			if fill >= 2 * ONE:
				over_two += 1
			if fill > peak[0]:
				peak = [fill, tick, cell]
		var state := _twin(t).state
		for i in range(state.live):
			if state.particle(i, LiquidConstants.W_AMOUNT) > ONE:
				above += 1
		t.run_substeps()
		if state.spigot_amount != handed[-1]:
			spawned += 1
	return {"hashes": hashes, "handed": handed, "law": law, "spawned": spawned, "sky": sky, "sky_energy": sky_energy,
		"peak": peak, "over_two": over_two, "above": above, "books": books}


static func _test_spigot_held_on_in_the_cauldron() -> Dictionary:
	## A spigot left on, under the three laws that meet there: the spigot
	## delivers into the room of its nozzle's cell (ruling R74), the merge
	## mends particles up to the spawn amount, so that no particle passes a
	## cell (R75 and R78), and what the merge reports in a sky cell leaves
	## the world (R76). The 8x8 cauldron (twenty cells under the sky row)
	## with the scenes' spigot held on at 2^31 - 1 quanta a tick, the
	## largest setting a word holds, for 72 ticks (the length ruling R80
	## keeps). At every one of the 72 hash points: the tick hands min(the
	## setting, the room left in the nozzle's cell) and its substeps spawn
	## exactly what was handed; the books hold with the sky term; the twin
	## holds no particle above FRAC_ONE; nothing is raised. While the
	## stream falls freely the figures follow the last-five step of
	## inputs_spigot_throttled_replay, 1_048_576, 611_669, 793_713 and on
	## to 740_171, the step's fixed point from tick 15 (at that rate the
	## last five substeps spawn 61_681 each, and 1_048_576 - 308_405 is
	## 740_171 again). Pinned by replay under the flat settle law of
	## amendment 3 (Task F6, the replay run twice; a spigot that is on
	## keeps the solver awake, so the run has no skip to turn off): the
	## figures follow the step through tick 11, and at tick 12 the
	## nozzle's cell holds more than the stream's own tail and the figure
	## is 616_821; the pool rises to the nozzle and over it, and from tick
	## HELD_ON_FULL_TICK = 29 to the run's end the nozzle's cell, (4, 2),
	## has no room and every tick hands nothing: the vessel is full to the
	## row of the nozzle, its sixteen cells of rows 2 to 6 at a cell each
	## to the dead band (1_047_688 to 1_049_586 at the end) under a layer
	## of 1.06 cells in the four cells of the rim row; the run delivers
	## 17_895_627 quanta, 17.07 cells of the vessel's twenty, all of it by
	## tick 28; the state hash stands still from tick 35; the sky takes
	## no water at any of the 72 ticks, so the list of its ticks is empty
	## and what left is 0 at an energy of 0; the largest room-taking fill
	## a cell holds at a hash point is 1_079_965, 1.03 cells, at tick 20 in
	## cell 21, (5, 2), and no (cell, hash point) pair is at two cells or
	## more; the last tick's hash is HELD_ON_HASH. Under the settle
	## stage's first law (the settling plan's amendment Task A7) the
	## figure at tick 12 was 678_500, the 72 ticks delivered 16_813_865
	## quanta, 16.03 cells, no tick of the 72 handed nothing (the nozzle's
	## cell kept some room to the end) and the largest fill was 1_077_475
	## at tick 70 in cell 35, (3, 4). Under the laws before
	## the settle stage (fix round 1 of plan Task 15b, ruling R78) the
	## figures followed the step through tick 16 and tick 17's was
	## 616_809, the run delivered 16_247_138, the first tick handing
	## nothing was 25 and the largest fill 1_594_852 at tick 22 in cell
	## 28; the history before that ruling follows. The cause of the
	## figures' move from those of the merge up to a cell (19_244_866
	## delivered, the sky taking 123_790 at tick 64, one pair at 2.07
	## cells): the two runs part at tick 5, the first boundary with a
	## crowded cell, in cell 44, (4, 5), of 18 live particles. The merge up
	## to a cell joined its two lowest indices, 87_381 + 87_381 = 174_762,
	## and that one again with 87_382 into 262_144, a quarter of a cell in
	## one particle; the ruling's merge finds them without a partner
	## (87_381 + 50_972 = 138_353 is above 131_072 already) and joins
	## 50_972 + 50_973 = 101_945 and 50_972 + 66_143 = 117_115. No bound on
	## a cell's fill is a law here: the laws bound what a tick delivers, a
	## particle and the vessel, not what the solver piles into one cell
	## (ruling R65's item), and the figure of 1.03 cells is a pin. The
	## three settings of one cell, four cells and 2^31 - 1 quanta a tick
	## are one run, every figure being at most the room: their first twelve
	## hashes are equal. These 72 ticks do not reach the sky's taking: that
	## law's tests are the bridge suite's four of the sky cell and
	## tick_liquid_thrown_into_sky_leaves. Break: hand the solver the
	## setting's rate (the three runs differ; at 2^31 - 1 the solver's
	## spigot sums pass a signed word and its asserts raise), or let the
	## merge join a pair up to a cell (the run is the one before the
	## ruling, with its figures as listed above).
	var most := _held_on(RATE_WORD_MAX, 72)
	var one := _held_on(ONE, 12)
	var four := _held_on(4 * ONE, 12)
	var hashes: Array[int] = most["hashes"]
	var hashes_one: Array[int] = one["hashes"]
	var hashes_four: Array[int] = four["hashes"]
	var same := hashes.slice(0, 12) == hashes_one and hashes.slice(0, 12) == hashes_four and hashes_one.size() == 12
	var handed: Array[int] = most["handed"]
	var falling: Array[int] = [ONE]
	for _i in range(16):
		falling.append(ONE - _last_five(falling[-1]))
	var followed: Array[int] = falling.slice(0, 12)
	var sky: Array[int] = most["sky"]
	var sky_energy: Array[int] = most["sky_energy"]
	var total := 0
	var left := 0
	var left_energy := 0
	var sky_ticks: Array[int] = []
	for tick in range(handed.size()):
		total += handed[tick]
		left += sky[tick]
		left_energy += sky_energy[tick]
		if sky[tick] > 0:
			sky_ticks.append(tick)
	var first_none := handed.find(0)
	var none_after := handed.slice(HELD_ON_FULL_TICK).count(0)
	var books: PackedStringArray = most["books"]
	var peak: Array[int] = most["peak"]
	var ok := (same and int(most["law"]) == 0 and int(most["spawned"]) == 0 and int(most["above"]) == 0 and books.is_empty()
		and handed.slice(0, 12) == followed and falling[15] == 740_171 and falling[16] == 740_171 and handed[12] == 616_821
		and total == 17_895_627 and first_none == HELD_ON_FULL_TICK and none_after == 72 - HELD_ON_FULL_TICK
		and sky_ticks.is_empty() and left == 0 and left_energy == 0
		and peak == [1_079_965, 20, 21] and int(most["over_two"]) == 0 and hashes[71] == HELD_ON_HASH)
	var msg := ("expected the three settings' first twelve hashes equal, no tick off the law, no tick spawning another amount "
		+ "than it was handed, no particle above FRAC_ONE, the books ok, the first twelve figures %s (the step's 740171 at "
		+ "ticks 15 and 16 of a free fall) and 616821 at tick 12, 17895627 delivered in all, the first tick handing nothing %d "
		+ "and each of the %d ticks from it handing nothing, the sky taking "
		+ "water at no tick, 0 at 0 in all, the largest fill [1079965, 20, 21] with no (cell, hash point) pair at two cells "
		+ "or more, and the last hash %d; got "
		+ "same %s, off the law %d, misspawned %d, above %d, books %s, handed %s, total %d, first none %d, none from tick %d on at %d ticks, sky ticks %s, left "
		+ "%d at %d, peak %s, pairs at two cells %d, last hash %d") % [
			str(followed), HELD_ON_FULL_TICK, 72 - HELD_ON_FULL_TICK, HELD_ON_HASH, str(same), int(most["law"]), int(most["spawned"]), int(most["above"]), str(books),
			str(handed), total, first_none, HELD_ON_FULL_TICK, none_after, str(sky_ticks), left, left_energy, str(peak), int(most["over_two"]), hashes[71]]
	return H.result("inputs_spigot_held_on_in_the_cauldron", ok, msg)
