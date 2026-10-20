class_name TestCellTickF
extends RefCounted
## Unit tests for the tick order, timings and determinism (spec 6.7, 10.2).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")
## Ticks after the settled pile's rest, after the thin pour's rest or after
## the steam puff has left within which every chunk must be asleep (gas
## design section 6: both probes asleep within 30 ticks; the kept
## settled-pile test holds the same bound, tightened from 200, now that a
## filled cell keeps its pore gas). Measured on this code: the dropped 4x4
## block rests at tick 7 and is asleep at tick 8, 1 after rest (69 after
## rest with empty pores); the pour rests at tick 1 and is asleep at tick
## 2, 1 after rest (1075 after rest before ruling R23 gave the filled cells
## their pore gas); the puff leaves at tick 12 and is asleep at tick 15, 3
## after leaving.
const SLEEP_WINDOW := 30


static func run_tests() -> Array:
	return [
		_test_runs_and_reports(),
		_test_deterministic_for_a_seed(),
		_test_reports_spawn_requests(),
		_test_seed_sensitive(),
		_test_seeding_contract(),
		_test_order(),
		_test_timings_keys(),
		_test_reports_overflow(),
		_test_conserves_matter_and_energy(),
		_test_settled_pile_sleeps(),
		_test_conserves_through_sky(),
		_test_thin_pour_sleeps(),
		_test_steam_puff_sleeps(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _first_diff_int(a: PackedInt32Array, b: PackedInt32Array) -> String:
	## "equal", or the sizes or the first index where two int arrays differ.
	if a.size() != b.size():
		return "sizes %d vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i] != b[i]:
			return "differs at %d (%d vs %d)" % [i, a[i], b[i]]
	return "equal"


static func _first_diff_float(a: PackedFloat32Array, b: PackedFloat32Array) -> String:
	## "equal", or the sizes or the first index where two float arrays differ.
	if a.size() != b.size():
		return "sizes %d vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i] != b[i]:
			return "differs at %d (%s vs %s)" % [i, _f(a[i]), _f(b[i])]
	return "equal"


static func _count_diff_float(a: PackedFloat32Array, b: PackedFloat32Array) -> int:
	## Number of indices where two float arrays differ, -1 when their sizes do.
	if a.size() != b.size():
		return -1
	var n := 0
	for i in range(a.size()):
		if a[i] != b[i]:
			n += 1
	return n


static func _world_diff(a: CellWorldF, b: CellWorldF) -> String:
	## "equal", or the first of the seven state arrays (substance, amount,
	## temperature, count, owner, settled, fall_carry) that differs, and where.
	var names := PackedStringArray(["substance", "amount", "temperature", "count", "owner", "settled", "fall_carry"])
	var diffs := PackedStringArray([
		_first_diff_int(a.substance, b.substance),
		_first_diff_float(a.amount, b.amount),
		_first_diff_float(a.temperature, b.temperature),
		_first_diff_int(a.count, b.count),
		_first_diff_int(a.owner, b.owner),
		_first_diff_int(a.settled, b.settled),
		_first_diff_float(a.fall_carry, b.fall_carry),
	])
	for k in range(names.size()):
		if diffs[k] != "equal":
			return "%s %s" % [names[k], diffs[k]]
	return "equal"


static func _scene(seed_value: int) -> CellTickF:
	## A 16x16 iron vessel full of air, a row of sand over a row of ash, one hot
	## steam portion, the burner on and the given run seed.
	var w := CellWorldF.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	for x in range(5, 11):
		w.add_portion(w.idx(x, 3), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
		w.add_portion(w.idx(x, 4), H.ASH, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(8, 9), H.STEAM, 1.0, CellWorldF.OWNER_GAS)
	w.temperature[w.idx(8, 9)] = 100.0
	var t := CellTickF.new(w, p, v)
	t.run_seed = seed_value
	t.heat.burner_on = true
	return t


static func _pairs_scene(seed_value: int) -> CellTickF:
	## Four columns of two sand grains, at x = 10, 13, 19 and 22 in rows 10
	## and 11 of a 32x16 iron vessel full of air, over its flat floor row 13
	## (open from x = 9 to 23) and clear of the floor notch at (16, 14). Each
	## column's second grain lands on its first, is blocked straight down with
	## both diagonals free and takes the side the powder RNG picks, so the
	## resting pairs follow four independent draws: two seeds coincide only
	## when all four agree, one chance in sixteen (seeds 5 and 6 differ at
	## the x = 13 pair: its two sand cells and the air they displaced, 4
	## amount elements; 5 and 7 at three pairs). The former slab-and-column
	## scene's seeds differed only in plan 1's path-dependent pore air, which
	## ruling R23 makes deterministic; its heaps were identical for every
	## seed.
	var w := CellWorldF.new(32, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	for x: int in [10, 13, 19, 22]:
		for y in range(10, 12):
			w.add_portion(w.idx(x, y), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	var t := CellTickF.new(w, p, v)
	t.run_seed = seed_value
	return t


static func _test_runs_and_reports() -> Dictionary:
	## one tick moves sand and reports timings
	var t := _scene(1)
	t.run_tick()
	var ok := t.tick_index == 1 and t.timings_ms.has("total") and t.timings_ms.has("powder")
	ok = ok and float(t.timings_ms["total"]) >= 0.0
	ok = ok and t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorldF.OWNER_POWDER) == -1
	var msg := ("expected tick_index 1, timing keys total and powder, total at least 0 ms and no sand "
		+ "portion left at (8,3) after one tick; got tick_index %d, timings %s, sand slot at (8,3) %d") % [
			t.tick_index, str(t.timings_ms),
			t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorldF.OWNER_POWDER)]
	return H.result("tick_runs", ok, msg)


static func _test_deterministic_for_a_seed() -> Dictionary:
	## same seed and inputs give identical arrays after 100 ticks
	var a := _scene(5)
	var b := _scene(5)
	for _i in range(100):
		a.run_tick()
		b.run_tick()
	var ok := (a.world.substance == b.world.substance and a.world.amount == b.world.amount
		and a.world.temperature == b.world.temperature and a.world.count == b.world.count)
	var msg := ("expected identical substance, amount, temperature and count arrays after 100 ticks "
		+ "with seed 5; got tick_index %d / %d, substance %s, amount %s, temperature %s, count %s") % [
			a.tick_index, b.tick_index,
			_first_diff_int(a.world.substance, b.world.substance),
			_first_diff_float(a.world.amount, b.world.amount),
			_first_diff_float(a.world.temperature, b.world.temperature),
			_first_diff_int(a.world.count, b.world.count)]
	return H.result("tick_deterministic", ok, msg)


static func _test_reports_spawn_requests() -> Dictionary:
	## sand reaching water produces a spawn request message
	var t := _scene(2)
	t.world.add_portion(t.world.idx(8, 6), H.WATER, 1.0, CellWorldF.OWNER_LIQUID)
	t.run_tick()
	var ok := false
	for m in t.messages:
		if m.contains("spawn request"):
			ok = true
	var msg := ("expected a message containing \"spawn request\" from the tick in which the sand reaches "
		+ "the water; got messages %s (%d spawn request(s) in the world after that tick)") % [
			str(t.messages), t.world.spawn_requests.size()]
	return H.result("tick_messages", ok, msg)


static func _test_seed_sensitive() -> Dictionary:
	## same seed: seven identical arrays after 100 ticks; another seed: amount
	## differs (the resting pairs of _pairs_scene)
	var a := _pairs_scene(5)
	var b := _pairs_scene(5)
	var c := _pairs_scene(6)
	for _i in range(100):
		a.run_tick()
		b.run_tick()
		c.run_tick()
	var ok := (a.world.substance == b.world.substance and a.world.amount == b.world.amount
		and a.world.temperature == b.world.temperature and a.world.count == b.world.count
		and a.world.owner == b.world.owner and a.world.settled == b.world.settled
		and a.world.fall_carry == b.world.fall_carry)
	var differing := _count_diff_float(a.world.amount, c.world.amount)
	ok = ok and differing > 0
	var msg := ("expected the two seed-5 worlds identical in substance, amount, temperature, count, owner, "
		+ "settled and fall_carry after 100 ticks, and the seed-6 world to differ in amount; got same seed %s, "
		+ "different seed %d of %d amount elements differ") % [
			_world_diff(a.world, b.world), differing, a.world.amount.size()]
	return H.result("tick_seed_sensitive", ok, msg)


static func _test_seeding_contract() -> Dictionary:
	## the powder RNG seed is hash([run_seed, tick_index]) of the tick just run
	var t := _scene(5)
	t.run_tick()
	var seed_first := t.powder.rng.seed
	var index_first := t.tick_index
	t.run_tick()
	var seed_second := t.powder.rng.seed
	var ok := seed_first == hash([5, 0]) and index_first == 1 and seed_second == hash([5, 1])
	var msg := ("expected powder RNG seed hash([5, 0]) = %d and tick_index 1 after one tick, then seed "
		+ "hash([5, 1]) = %d after a second; got seed %d, tick_index %d, then seed %d") % [
			hash([5, 0]), hash([5, 1]), seed_first, index_first, seed_second]
	return H.result("tick_seeding_contract", ok, msg)


static func _order_scene() -> CellTickF:
	## A 16x16 iron vessel full of air with one hot sand grain at (8,3) and the
	## burner on: heat, powder and gas each leave a different mark in it.
	var w := CellWorldF.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(8, 3), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.temperature[w.idx(8, 3)] = 100.0
	var t := CellTickF.new(w, p, v)
	t.run_seed = 5
	t.heat.burner_on = true
	return t


static func _manual_tick(t: CellTickF, order: PackedStringArray) -> void:
	## The plan-1 tick by hand with the tick's own passes: begin, seed, sleep
	## flags, then the named passes in the given order.
	var dt := CellWorldF.TICK_DT
	t.world.begin_tick()
	t.powder.rng.seed = hash([t.run_seed, t.tick_index])
	t.sleep.begin_tick()
	for pass_name in order:
		match pass_name:
			"heat":
				t.heat.run(t.world, t.props, t.vessel.burner_cells, t.vessel.boundary_cells, t.sleep, dt)
			"powder":
				t.powder.run(t.world, t.props, t.sleep, dt)
			"gas":
				t.gas.run(t.world, t.props, t.vessel.sky_cells, t.sleep, dt)


static func _test_order() -> Dictionary:
	## run_tick is begin_tick, RNG seed, sleep flags, heat, powder, gas: the same
	## sequence by hand reproduces its seven arrays exactly, while gas before
	## powder changes the amounts (the gas pass sees the air before the grain
	## displaces it) and powder before heat changes the temperatures (the grain
	## conducts from its new cell). Break: swap two passes in run_tick.
	var a := _order_scene()
	a.run_tick()
	var b := _order_scene()
	_manual_tick(b, PackedStringArray(["heat", "powder", "gas"]))
	var c := _order_scene()
	_manual_tick(c, PackedStringArray(["heat", "gas", "powder"]))
	var d := _order_scene()
	_manual_tick(d, PackedStringArray(["powder", "heat", "gas"]))
	var same := _world_diff(a.world, b.world)
	var gas_first := _count_diff_float(a.world.amount, c.world.amount)
	var powder_first := _count_diff_float(a.world.temperature, d.world.temperature)
	var ok := same == "equal" and gas_first > 0 and powder_first > 0
	var msg := ("expected the manual heat-powder-gas tick equal to run_tick in all seven arrays, gas-before-powder "
		+ "to differ in amount and powder-before-heat to differ in temperature; got %s, %d amount elements differ, "
		+ "%d temperature elements differ") % [same, gas_first, powder_first]
	return H.result("tick_order", ok, msg)


static func _test_timings_keys() -> Dictionary:
	## timings_ms carries sleep, heat, powder, gas and total in milliseconds, none
	## negative, the total at least the sum of the three passes.
	## Break: drop a key, or report microseconds for one pass.
	var t := _scene(3)
	t.run_tick()
	var keys := PackedStringArray(["sleep", "heat", "powder", "gas", "total"])
	var ok := t.timings_ms.size() == 5
	var sum := 0.0
	for key in keys:
		ok = ok and t.timings_ms.has(key) and float(t.timings_ms[key]) >= 0.0
		if key != "total" and key != "sleep" and t.timings_ms.has(key):
			sum += float(t.timings_ms[key])
	ok = ok and t.timings_ms.has("total") and float(t.timings_ms["total"]) + 1e-6 >= sum
	var msg := "expected the five keys sleep, heat, powder, gas, total, all at least 0, total at least heat + powder + gas (%s); got %s" % [
		_f(sum), str(t.timings_ms)]
	return H.result("tick_timings_keys", ok, msg)


static func _test_reports_overflow() -> Dictionary:
	## A tick in which a cell cannot take what the gas pass offers reports it:
	## (8,8) holds six body portions and no gas, a free cell of the sky body
	## 0.94 below its target, and pooling finds it has no slot for the pool's
	## air: one overflow (gas design 4.2, one count per ineligible deficit
	## cell) and the message "tick 0: 1 portion overflows"; nothing is added to
	## the cell, which keeps its six slots. Break: drop the overflow message.
	var w := CellWorldF.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	var full := w.idx(8, 8)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL and cell != full:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	for k in range(CellWorldF.SLOTS):
		w.add_portion(full, H.IRON, 0.01, CellWorldF.OWNER_BODY_BASE + k)
	var t := CellTickF.new(w, p, v)
	t.run_tick()
	var ok := w.overflow_count == 1 and t.messages.has("tick 0: 1 portion overflows") and w.count[full] == CellWorldF.SLOTS
	var msg := "expected overflow 1, the message \"tick 0: 1 portion overflows\" and (8,8) still at six slots; got overflow %d, messages %s, count %d" % [
		w.overflow_count, str(t.messages), w.count[full]]
	return H.result("tick_reports_overflow", ok, msg)


static func _subs() -> PackedInt32Array:
	## Every substance of the fixture props, for the conservation sums.
	return PackedInt32Array([H.AIR, H.SAND, H.ASH, H.WATER, H.STEAM, H.IRON, H.GRAVEL])


static func _sealed_mixed_scene(burner: bool) -> CellTickF:
	## A 16x16 iron vessel with its former sky cells opened (the gas field
	## reads kinds from the mask, so the air is one sealed body with no sky,
	## pooled to its mean) and its sky and boundary lists emptied, so nothing
	## leaves but through spawn requests and nothing enters but through the
	## burner: full of air, a hot sand slab over ash, a gravel column, a
	## half-water cell (handoff with room), a closed water cell holding steam
	## (trap) and a hot steam puff.
	var w := CellWorldF.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in v.sky_cells:
		w.mask[cell] = CellWorldF.MASK_OPEN
	v.sky_cells = PackedInt32Array()
	v.boundary_cells = PackedInt32Array()
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	for x in range(4, 12):
		w.add_portion(w.idx(x, 2), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
		w.temperature[w.idx(x, 2)] = 300.0
		w.add_portion(w.idx(x, 3), H.ASH, 0.7, CellWorldF.OWNER_POWDER)
	for y in range(4, 8):
		w.add_portion(w.idx(8, y), H.GRAVEL, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(6, 12), H.WATER, 0.5, CellWorldF.OWNER_LIQUID)
	w.add_portion(w.idx(9, 12), H.WATER, 1.0, CellWorldF.OWNER_LIQUID)
	w.add_portion(w.idx(9, 12), H.STEAM, 0.3, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(5, 9), H.STEAM, 1.0, CellWorldF.OWNER_GAS)
	w.temperature[w.idx(5, 9)] = 150.0
	var t := CellTickF.new(w, p, v)
	t.heat.burner_on = burner
	return t


static func _conservation(t: CellTickF, ticks: int) -> Dictionary:
	## Runs ticks and returns the worst drift over them of any substance's
	## amount and of the total energy, each credited with what the spawn
	## requests carried out (a request's energy is amount x density x heat
	## capacity x temperature) and, for energy, what the burner put in
	## (burner_power x dt per burner cell per tick); with the request and
	## overflow counts.
	var w := t.world
	var p := t.props
	var subs := _subs()
	var a0 := {}
	var out := {}
	for s in subs:
		a0[s] = H.total_amount(w, s)
		out[s] = 0.0
	var e0 := H.total_energy(w, p)
	var out_e := 0.0
	var burner_e := 0.0
	var worst_amount := 0.0
	var worst_sub := -1
	var worst_energy := 0.0
	var requests := 0
	var overflows := 0
	for _i in range(ticks):
		t.run_tick()
		overflows += w.overflow_count
		for r in w.spawn_requests:
			var s: int = r["substance"]
			out[s] += float(r["amount"])
			out_e += float(r["amount"]) * p.density[s] * p.heat_capacity[s] * float(r["temperature"])
			requests += 1
		if t.heat.burner_on:
			burner_e += t.heat.burner_power * CellWorldF.TICK_DT * t.vessel.burner_cells.size()
		for s in subs:
			var d: float = absf(H.total_amount(w, s) + out[s] - a0[s])
			if d > worst_amount:
				worst_amount = d
				worst_sub = s
		worst_energy = maxf(worst_energy, absf(H.total_energy(w, p) + out_e - e0 - burner_e))
	return {"amount": worst_amount, "sub": worst_sub, "energy": worst_energy, "e0": e0, "burner": burner_e,
		"requests": requests, "overflows": overflows}


static func _test_conserves_matter_and_energy() -> Dictionary:
	## Spec 13.3 at unit scale: over 300 ticks of the sealed mixed scene (one
	## body of air with no sky, pooled to its mean every tick it is out of
	## band) every substance's amount and the total energy change only through
	## the spawn requests, credited back, and in a second 100-tick run also
	## through the burner. Bounds from the measured drifts: amount within 1e-3
	## (the dust rule drops gas parcels at or below AMOUNT_EPS; measured 4.4e-4
	## of steam on plan 1), energy within 1e-5 of e0 plus the burner input
	## (measured 1.6e-3 of e0 2836 over 300 ticks without the burner and 1.7e-3
	## over 100 with it on plan 1: float32 rounding of the moved energies and
	## the M_MIN floor of the heat pass on nearly massless cells).
	## Break: drop the energy from a swap, move a spawn request's amount twice,
	## or add the burner energy to a cell the pass never writes back.
	var cold := _conservation(_sealed_mixed_scene(false), 300)
	var hot := _conservation(_sealed_mixed_scene(true), 100)
	var cold_bound := 1e-5 * float(cold["e0"])
	var hot_bound := 1e-5 * (float(hot["e0"]) + float(hot["burner"]))
	var cold_ok := float(cold["amount"]) <= 1e-3 and float(cold["energy"]) <= cold_bound
	var hot_ok := float(hot["amount"]) <= 1e-3 and float(hot["energy"]) <= hot_bound
	var ok := cold_ok and hot_ok and int(cold["requests"]) > 0
	var msg := ("expected over 300 ticks (burner off) a worst amount drift at most 1e-3 and a worst energy drift at "
		+ "most %s (1e-5 of e0 %s), over 100 ticks (burner on) at most 1e-3 and %s (1e-5 of e0 plus burner input %s), "
		+ "and at least one spawn request credited back; got burner off: amount %s (substance %d), energy %s, %d "
		+ "requests, %d overflows; burner on: amount %s (substance %d), energy %s, %d requests, %d overflows") % [
			String.num_scientific(cold_bound), _f(float(cold["e0"])), String.num_scientific(hot_bound),
			_f(float(hot["burner"])), String.num_scientific(float(cold["amount"])), int(cold["sub"]),
			String.num_scientific(float(cold["energy"])), int(cold["requests"]), int(cold["overflows"]),
			String.num_scientific(float(hot["amount"])), int(hot["sub"]), String.num_scientific(float(hot["energy"])),
			int(hot["requests"]), int(hot["overflows"])]
	return H.result("tick_conserves_matter_and_energy", ok, msg)


static func _sealed_air_world(size: int) -> CellWorldF:
	## A size x size world walled on the left, right and bottom (iron), the top
	## row the grid edge, air 1.0 in every open cell; used with an empty Vessel,
	## so no sky and no boundary relaxation.
	var w := CellWorldF.new(size, size)
	for y in range(size):
		for x: int in [0, size - 1]:
			w.mask[w.idx(x, y)] = CellWorldF.MASK_WALL
			w.wall_substance[w.idx(x, y)] = H.IRON
	for x in range(size):
		w.mask[w.idx(x, size - 1)] = CellWorldF.MASK_WALL
		w.wall_substance[w.idx(x, size - 1)] = H.IRON
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	return w


static func _powder_vector(w: CellWorldF) -> PackedFloat32Array:
	## Powder amount per cell, for the rest check.
	var v := PackedFloat32Array()
	for c in range(w.cell_count):
		v.append(w.powder_amount(c))
	return v


static func _test_settled_pile_sleeps() -> Dictionary:
	## Spec 6.7 / 10.3: a settled scene sleeps. A 4x4 sand block (its cells
	## without air) dropped from (14..17, 10..13) in a sealed 32x32 air world
	## lands on the floor and slides into a pile; it is at rest from the first
	## tick in which no powder amount changed. Within SLEEP_WINDOW ticks of that
	## rest every chunk is asleep (active_count 0 after the tick's begin_tick)
	## and it stays asleep to rest + SLEEP_WINDOW + 50. Measured: rest at tick
	## 7, asleep at tick 8 (1 after rest): each grain leaves R_MIN worth of
	## the air of the cell it enters in that cell's pore at pressure 1 and
	## sends the rest to the cell it left (ruling R23), so no pore is out of
	## band once the block has landed; the cells the block vacated hold 0.95
	## of air where the fixture removed 1, a deficit pooling levels across the
	## sealed body (one body, no sky) in the tick after rest, marking only the
	## cells that received more than PRESSURE_EPS of their capacity, and the
	## tick after that marks nothing. Before R23 the pores started empty and
	## the links filled them for 69 ticks after rest. Break: send back all of
	## the entered cell's gas (plan 1's taken / room) and drop the links'
	## PRESSURE_EPS check: the empty pores then creep until every move is
	## under MOVE_EPS of its portion.
	var w := _sealed_air_world(32)
	for x in range(14, 18):
		for y in range(10, 14):
			var c := w.idx(x, y)
			var a := w.find_portion(c, H.AIR, CellWorldF.OWNER_GAS)
			w.amount[c * CellWorldF.SLOTS + a] = 0.0
			w.compact(c)
			w.add_portion(c, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	var t := CellTickF.new(w, H.make_props(), Vessel.new())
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
		if tick > 2000:
			break
	var ok := (rest_tick >= 0 and asleep_tick >= 0 and asleep_tick - rest_tick <= SLEEP_WINDOW and woke_after < 0
		and H.near(H.total_amount(w, H.SAND), 16.0, 1e-6))
	var msg := ("expected the block at rest and every chunk asleep within %d ticks of rest, staying asleep to rest + %d, "
		+ "sand 16; got rest at tick %d, asleep at tick %d (%d after rest), woke again at %d, active %d/%d at tick %d, "
		+ "sand %s") % [
			SLEEP_WINDOW, SLEEP_WINDOW + 50, rest_tick, asleep_tick, asleep_tick - rest_tick, woke_after,
			t.sleep.active_count(), t.sleep.chunk_count, tick, _f(H.total_amount(w, H.SAND))]
	return H.result("tick_settled_pile_sleeps", ok, msg)


static func _vessel_air_scene() -> CellTickF:
	## The sandbox's starting world: the 96x72 iron vessel (CellWorldF's default
	## size) with air 1.0 in every non-wall cell, the sky cells included, the
	## burner off and both cell lists of the vessel in place.
	var w := CellWorldF.new()
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorldF.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	return CellTickF.new(w, p, v)


static func _paint_sand_blob(t: CellTickF, cx: int, cy: int) -> void:
	## The thin pour's paint, the sandbox's 3x3 blob without the flow out:
	## every in-bounds non-wall cell within one of (cx, cy) keeps R_MIN * tau
	## / C_before of each gas portion, the pore gas a filled cell holds at its
	## pressure (ruling R23; 0.05 of air 1.0 at ambient), the rest is
	## discarded (the fixture need not conserve during painting: the sandbox
	## would push that share into the cells around), then takes sand equal to
	## its room and is marked.
	var w := t.world
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var x := cx + dx
			var y := cy + dy
			if not w.in_bounds(x, y):
				continue
			var cell := w.idx(x, y)
			if w.mask[cell] == CellWorldF.MASK_WALL:
				continue
			var keep := GasPassF.R_MIN * GasPassF.tau(w, cell) / GasPassF.capacity(w, cell)
			var base := cell * CellWorldF.SLOTS
			for s in range(w.count[cell]):
				if w.owner[base + s] == CellWorldF.OWNER_GAS:
					w.amount[base + s] *= keep
			w.compact(cell)
			var r := w.room(cell)
			if r > 0.0:
				w.add_portion(cell, H.SAND, r, CellWorldF.OWNER_POWDER)
			t.sleep.mark_cell(cell)


static func _test_conserves_through_sky() -> Dictionary:
	## Gas design 4.2 at tick level: with the sky open, what the world loses
	## is exactly what the ledger books. The vessel full of air with a steam
	## puff of 1.0 at 150 degrees at (48, 50), the vessel's boundary list
	## emptied (the heat pass relaxes nothing toward ambient) and its sky list
	## kept, the burner off. Over 100 ticks the per-tick nets of the ledger
	## are summed: for air and steam the total left in the world plus the net
	## that left equals the start within 1e-3 (float32 rounding of the moved
	## amounts and dust dropped at compaction; measured 1.1e-6 of air and
	## 1.8e-4 of steam), the energy likewise within 1e-5 of e0 (measured
	## 1.8e-3 of e0 17192), and at least 0.9 of the steam is booked as left
	## through the sky (the puff rises the 50 rows in about ten ticks and the
	## sky reset and the sky body's exits remove it; measured 0.99982 left and
	## none in the world after 100 ticks). Break: skip the ledger on the exit
	## path of pooling, or on the sky reset.
	var t := _vessel_air_scene()
	var w := t.world
	var p := t.props
	var puff := w.idx(48, 50)
	w.add_portion(puff, H.STEAM, 1.0, CellWorldF.OWNER_GAS)
	w.temperature[puff] = 150.0
	t.vessel.boundary_cells = PackedInt32Array()
	var air0 := H.total_amount(w, H.AIR)
	var steam0 := H.total_amount(w, H.STEAM)
	var e0 := H.total_energy(w, p)
	var net_air := 0.0
	var net_steam := 0.0
	var net_energy := 0.0
	var steam_left := 0.0
	for _i in range(100):
		t.run_tick()
		net_air += t.gas.ledger.net(H.AIR)
		net_steam += t.gas.ledger.net(H.STEAM)
		net_energy += t.gas.ledger.energy_net()
		steam_left += float(t.gas.ledger.left.get(H.STEAM, 0.0))
	var air_drift := absf(H.total_amount(w, H.AIR) + net_air - air0)
	var steam_drift := absf(H.total_amount(w, H.STEAM) + net_steam - steam0)
	var energy_drift := absf(H.total_energy(w, p) + net_energy - e0)
	var energy_bound := 1e-5 * e0
	var ok := (air_drift <= 1e-3 and steam_drift <= 1e-3 and energy_drift <= energy_bound
		and steam_left >= 0.9 * steam0)
	var msg := ("expected after 100 ticks air and steam drifts (total now + net left - total at start) at most 1e-3, "
		+ "an energy drift at most %s (1e-5 of e0 %s) and at least %s of the steam %s booked as left through the "
		+ "sky; got air drift %s (net left %s of %s), steam drift %s (net left %s), energy drift %s (net left %s), "
		+ "steam left %s, steam still in the world %s") % [
			String.num_scientific(energy_bound), _f(e0), _f(0.9 * steam0), _f(steam0),
			String.num_scientific(air_drift), _f(net_air), _f(air0), String.num_scientific(steam_drift),
			_f(net_steam), String.num_scientific(energy_drift), _f(net_energy), _f(steam_left),
			String.num_scientific(H.total_amount(w, H.STEAM))]
	return H.result("tick_conserves_through_sky", ok, msg)


static func _test_thin_pour_sleeps() -> Dictionary:
	## Gas design section 6's thin-pour gate: the vessel full of air with 3x3
	## sand blobs painted at the centres x in 20, 23, ..., 74 and y in 60, 63,
	## 66 (a slab 57 wide and 9 tall over the oval's floor, cut by its walls:
	## 475 cells), each blob cell full of sand with its pore gas. The slab's
	## middle falls into the three rows of room beneath it; it is at rest from
	## the first tick in which no powder amount changed (the rule of
	## tick_settled_pile_sleeps; measured tick 1). Within SLEEP_WINDOW
	## ticks of rest every chunk is asleep (active_count 0 after the tick's
	## begin_tick), it stays asleep to rest + SLEEP_WINDOW + 50 and the
	## sand total is unchanged. The gas pass's milliseconds are recorded in
	## the message (the maximum of every tick, the first with its field build
	## included, and the maximum over the ticks after it) and not asserted:
	## the perf probe tests/perf/gas_probe.gd is the gate of record for them
	## (ruling R26, a unit test is deterministic across machines). Break:
	## revert the displacement law so a filled cell keeps no gas (plan 1's
	## taken / room push-back, and the paint keeping nothing) and drop the
	## links' PRESSURE_EPS check: the empty pores then creep until every move
	## is under MOVE_EPS of its portion (1075 ticks after rest measured).
	var t := _vessel_air_scene()
	for cx in range(20, 76, 3):
		for cy in range(60, 67, 3):
			_paint_sand_blob(t, cx, cy)
	var w := t.world
	var sand0 := H.total_amount(w, H.SAND)
	var prev := _powder_vector(w)
	var rest_tick := -1
	var asleep_tick := -1
	var woke_after := -1
	var max_gas_ms := 0.0
	var max_gas_tick := -1
	var later_gas_ms := 0.0
	var later_gas_tick := -1
	var tick := 0
	while rest_tick < 0 or tick <= rest_tick + SLEEP_WINDOW + 50:
		t.run_tick()
		var gas_ms := float(t.timings_ms["gas"])
		if gas_ms > max_gas_ms:
			max_gas_ms = gas_ms
			max_gas_tick = tick
		if tick > 0 and gas_ms > later_gas_ms:
			later_gas_ms = gas_ms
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
		if tick > 2000:
			break
	var sand1 := H.total_amount(w, H.SAND)
	var ok := (rest_tick >= 0 and asleep_tick >= 0 and asleep_tick - rest_tick <= SLEEP_WINDOW
		and woke_after < 0 and H.near(sand1, sand0, 1e-6))
	var msg := ("expected the slab at rest and every chunk asleep within %d ticks of rest, staying asleep to rest + %d "
		+ "and sand %s unchanged (gas milliseconds recorded, not asserted: the perf probe is their gate); got rest at "
		+ "tick %d, asleep at tick %d (%d after rest), woke again at %d, active %d/%d at tick %d, sand %s, max gas %s ms "
		+ "at tick %d (after the first tick %s ms at tick %d)") % [
			SLEEP_WINDOW, SLEEP_WINDOW + 50, _f(sand0), rest_tick, asleep_tick, asleep_tick - rest_tick,
			woke_after, t.sleep.active_count(), t.sleep.chunk_count, tick, _f(sand1), _f(max_gas_ms), max_gas_tick,
			_f(later_gas_ms), later_gas_tick]
	return H.result("tick_thin_pour_sleeps", ok, msg)


static func _test_steam_puff_sleeps() -> Dictionary:
	## Gas design section 6's steam-puff gate: the vessel full of air with
	## steam 1.0 added at (48, 50) at ambient temperature. The puff rises in
	## whole-cell steps and leaves through the sky; the world's steam total is
	## below 1e-3 from the leave tick, under 60. Within SLEEP_WINDOW ticks
	## of leaving every chunk is asleep, it stays asleep to leave +
	## SLEEP_WINDOW + 50. The gas pass's milliseconds are recorded in the
	## message (the maximum of every tick, the first with its field build
	## included, and the maximum over the ticks after it) and not asserted:
	## the perf probe tests/perf/gas_probe.gd is the gate of record for them
	## (ruling R26). Break: drop the sky reset's mark threshold (the top chunks
	## never sleep), or revisit risen parcels in the sweep.
	var t := _vessel_air_scene()
	var w := t.world
	w.add_portion(w.idx(48, 50), H.STEAM, 1.0, CellWorldF.OWNER_GAS)
	var leave_tick := -1
	var asleep_tick := -1
	var woke_after := -1
	var max_gas_ms := 0.0
	var max_gas_tick := -1
	var later_gas_ms := 0.0
	var later_gas_tick := -1
	var tick := 0
	while leave_tick < 0 or tick <= leave_tick + SLEEP_WINDOW + 50:
		t.run_tick()
		var gas_ms := float(t.timings_ms["gas"])
		if gas_ms > max_gas_ms:
			max_gas_ms = gas_ms
			max_gas_tick = tick
		if tick > 0 and gas_ms > later_gas_ms:
			later_gas_ms = gas_ms
			later_gas_tick = tick
		if leave_tick < 0 and H.total_amount(w, H.STEAM) < 1e-3:
			leave_tick = tick
		if leave_tick >= 0:
			if t.sleep.active_count() == 0:
				if asleep_tick < 0:
					asleep_tick = tick
			elif asleep_tick >= 0 and woke_after < 0:
				woke_after = tick
		tick += 1
		if tick > 2000:
			break
	var ok := (leave_tick >= 0 and leave_tick < 60 and asleep_tick >= 0 and asleep_tick - leave_tick <= SLEEP_WINDOW
		and woke_after < 0)
	var msg := ("expected the steam gone (total under 1e-3) before tick 60, every chunk asleep within %d ticks of that, "
		+ "staying asleep to leave + %d (gas milliseconds recorded, not asserted: the perf probe is their gate); got "
		+ "steam gone at tick %d, asleep at tick %d (%d after leaving), woke again at %d, active %d/%d at tick %d, steam "
		+ "left in the world %s, max gas %s ms at tick %d (after the first tick %s ms at tick %d)") % [
			SLEEP_WINDOW, SLEEP_WINDOW + 50, leave_tick, asleep_tick, asleep_tick - leave_tick, woke_after,
			t.sleep.active_count(), t.sleep.chunk_count, tick, String.num_scientific(H.total_amount(w, H.STEAM)),
			_f(max_gas_ms), max_gas_tick, _f(later_gas_ms), later_gas_tick]
	return H.result("tick_steam_puff_sleeps", ok, msg)
