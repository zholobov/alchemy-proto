class_name TestCellTick
extends RefCounted
## Unit tests for the tick order, timings and determinism (spec 6.7, 10.2).

const H := preload("res://tests/unit/cell_test_helpers.gd")
## Ticks after a pile's rest within which every chunk must be asleep (the final
## fix wave's ruling: at most 200; measured 69 for the dropped 4x4 block).
const SLEEP_WINDOW := 200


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


static func _world_diff(a: CellWorld, b: CellWorld) -> String:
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


static func _scene(seed_value: int) -> CellTick:
	## A 16x16 iron vessel full of air, a row of sand over a row of ash, one hot
	## steam portion, the burner on and the given run seed.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	for x in range(5, 11):
		w.add_portion(w.idx(x, 3), H.SAND, 1.0, CellWorld.OWNER_POWDER)
		w.add_portion(w.idx(x, 4), H.ASH, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(8, 9), H.STEAM, 1.0, CellWorld.OWNER_GAS)
	w.temperature[w.idx(8, 9)] = 100.0
	var t := CellTick.new(w, p, v)
	t.run_seed = seed_value
	t.heat.burner_on = true
	return t


static func _piling_scene(seed_value: int) -> CellTick:
	## The brief's slab plus a piling column of eight sand grains at (8, 5..12)
	## below it, on the same vessel and atmosphere as _scene: grains landing on
	## the stack are blocked straight down and pick a diagonal from the powder
	## RNG, so the pile's shape follows the seed from the first tick. (A column
	## of four stacked without a diagonal; its seeds differed only in plan 1's
	## path-dependent air, which pooling now levels to the same state.)
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	for x in range(5, 11):
		w.add_portion(w.idx(x, 3), H.SAND, 1.0, CellWorld.OWNER_POWDER)
		w.add_portion(w.idx(x, 4), H.ASH, 1.0, CellWorld.OWNER_POWDER)
	for y in range(5, 13):
		w.add_portion(w.idx(8, y), H.SAND, 1.0, CellWorld.OWNER_POWDER)
	var t := CellTick.new(w, p, v)
	t.run_seed = seed_value
	return t


static func _test_runs_and_reports() -> Dictionary:
	## one tick moves sand and reports timings
	var t := _scene(1)
	t.run_tick()
	var ok := t.tick_index == 1 and t.timings_ms.has("total") and t.timings_ms.has("powder")
	ok = ok and float(t.timings_ms["total"]) >= 0.0
	ok = ok and t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorld.OWNER_POWDER) == -1
	var msg := ("expected tick_index 1, timing keys total and powder, total at least 0 ms and no sand "
		+ "portion left at (8,3) after one tick; got tick_index %d, timings %s, sand slot at (8,3) %d") % [
			t.tick_index, str(t.timings_ms),
			t.world.find_portion(t.world.idx(8, 3), H.SAND, CellWorld.OWNER_POWDER)]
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
	t.world.add_portion(t.world.idx(8, 6), H.WATER, 1.0, CellWorld.OWNER_LIQUID)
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
	## same seed: seven identical arrays after 100 ticks; another seed: amount differs
	var a := _piling_scene(5)
	var b := _piling_scene(5)
	var c := _piling_scene(6)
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


static func _order_scene() -> CellTick:
	## A 16x16 iron vessel full of air with one hot sand grain at (8,3) and the
	## burner on: heat, powder and gas each leave a different mark in it.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(8, 3), H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.temperature[w.idx(8, 3)] = 100.0
	var t := CellTick.new(w, p, v)
	t.run_seed = 5
	t.heat.burner_on = true
	return t


static func _manual_tick(t: CellTick, order: PackedStringArray) -> void:
	## The plan-1 tick by hand with the tick's own passes: begin, seed, sleep
	## flags, then the named passes in the given order.
	var dt := CellWorld.TICK_DT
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
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	var full := w.idx(8, 8)
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL and cell != full:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	for k in range(CellWorld.SLOTS):
		w.add_portion(full, H.IRON, 0.01, CellWorld.OWNER_BODY_BASE + k)
	var t := CellTick.new(w, p, v)
	t.run_tick()
	var ok := w.overflow_count == 1 and t.messages.has("tick 0: 1 portion overflows") and w.count[full] == CellWorld.SLOTS
	var msg := "expected overflow 1, the message \"tick 0: 1 portion overflows\" and (8,8) still at six slots; got overflow %d, messages %s, count %d" % [
		w.overflow_count, str(t.messages), w.count[full]]
	return H.result("tick_reports_overflow", ok, msg)


static func _subs() -> PackedInt32Array:
	## Every substance of the fixture props, for the conservation sums.
	return PackedInt32Array([H.AIR, H.SAND, H.ASH, H.WATER, H.STEAM, H.IRON, H.GRAVEL])


static func _sealed_mixed_scene(burner: bool) -> CellTick:
	## A 16x16 iron vessel with its former sky cells opened (the gas field
	## reads kinds from the mask, so the air is one sealed body with no sky,
	## pooled to its mean) and its sky and boundary lists emptied, so nothing
	## leaves but through spawn requests and nothing enters but through the
	## burner: full of air, a hot sand slab over ash, a gravel column, a
	## half-water cell (handoff with room), a closed water cell holding steam
	## (trap) and a hot steam puff.
	var w := CellWorld.new(16, 16)
	var p := H.make_props()
	var v := Vessel.build(w, H.IRON)
	for cell in v.sky_cells:
		w.mask[cell] = CellWorld.MASK_OPEN
	v.sky_cells = PackedInt32Array()
	v.boundary_cells = PackedInt32Array()
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	for x in range(4, 12):
		w.add_portion(w.idx(x, 2), H.SAND, 1.0, CellWorld.OWNER_POWDER)
		w.temperature[w.idx(x, 2)] = 300.0
		w.add_portion(w.idx(x, 3), H.ASH, 0.7, CellWorld.OWNER_POWDER)
	for y in range(4, 8):
		w.add_portion(w.idx(8, y), H.GRAVEL, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(6, 12), H.WATER, 0.5, CellWorld.OWNER_LIQUID)
	w.add_portion(w.idx(9, 12), H.WATER, 1.0, CellWorld.OWNER_LIQUID)
	w.add_portion(w.idx(9, 12), H.STEAM, 0.3, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(5, 9), H.STEAM, 1.0, CellWorld.OWNER_GAS)
	w.temperature[w.idx(5, 9)] = 150.0
	var t := CellTick.new(w, p, v)
	t.heat.burner_on = burner
	return t


static func _conservation(t: CellTick, ticks: int) -> Dictionary:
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
			burner_e += t.heat.burner_power * CellWorld.TICK_DT * t.vessel.burner_cells.size()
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


static func _sealed_air_world(size: int) -> CellWorld:
	## A size x size world walled on the left, right and bottom (iron), the top
	## row the grid edge, air 1.0 in every open cell; used with an empty Vessel,
	## so no sky and no boundary relaxation.
	var w := CellWorld.new(size, size)
	for y in range(size):
		for x: int in [0, size - 1]:
			w.mask[w.idx(x, y)] = CellWorld.MASK_WALL
			w.wall_substance[w.idx(x, y)] = H.IRON
	for x in range(size):
		w.mask[w.idx(x, size - 1)] = CellWorld.MASK_WALL
		w.wall_substance[w.idx(x, size - 1)] = H.IRON
	for cell in range(w.cell_count):
		if w.mask[cell] != CellWorld.MASK_WALL:
			w.add_portion(cell, H.AIR, 1.0, CellWorld.OWNER_GAS)
	return w


static func _powder_vector(w: CellWorld) -> PackedFloat32Array:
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
	## 7, asleep at tick 76 (69 after rest): the sealed world is one body with
	## no sky; the links draw air into the pile's pores until each pore is
	## within PRESSURE_EPS of its free neighbours, and pooling levels the
	## deficit they leave across the body in the same tick under its mark
	## threshold, so the last marks are the links'. Break: drop the
	## PRESSURE_EPS check of the links (the pores creep on until every move is
	## under MOVE_EPS of its portion), or the EQUALISE_FRACTION clamp (the
	## pre-fix limit cycle never sleeps).
	var w := _sealed_air_world(32)
	for x in range(14, 18):
		for y in range(10, 14):
			var c := w.idx(x, y)
			var a := w.find_portion(c, H.AIR, CellWorld.OWNER_GAS)
			w.amount[c * CellWorld.SLOTS + a] = 0.0
			w.compact(c)
			w.add_portion(c, H.SAND, 1.0, CellWorld.OWNER_POWDER)
	var t := CellTick.new(w, H.make_props(), Vessel.new())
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
