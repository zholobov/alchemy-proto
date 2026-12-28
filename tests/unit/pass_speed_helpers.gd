class_name PassSpeedHelpers
extends RefCounted
## The pass-speed plan's differential soak (gate E1; Task 6), its helpers.
## Not a suite: no test_ prefix. set_rules writes the plan's four switches
## on a tick's own pass objects (W1 PowderPass.pass_by_empty, W2
## GasPass.pass_by_dead, which the gas pass hands its advection at every
## run, W3 GasPass.sole_first, W4 HeatPass.by_marks); vessel_tick is the
## sandbox's starting world at a size; fields_differ compares two gas
## fields array by array; run_pair runs two ticks in step, every rule on
## against every rule off, and stops at the first difference.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func set_rules(t: CellTick, on: bool) -> void:
	## The four switches of the plan's rules, all on or all off, on the
	## tick's own passes. The advection's own switch is not written: the gas
	## pass writes it from pass_by_dead before every advection run.
	t.powder.pass_by_empty = on
	t.gas.pass_by_dead = on
	t.gas.sole_first = on
	t.heat.by_marks = on


static func vessel_tick(width: int, height: int) -> CellTick:
	## An iron vessel of the given size full of air at ambient (the sandbox's
	## starting world at that size) under a CellTick with no solver, the
	## burner off and the switches as a new tick has them.
	var w := CellWorld.new(width, height)
	var p: CellProps = H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	return CellTick.new(w, p, v)


static func fields_differ(a: GasField, b: GasField) -> String:
	## "" when the two fields hold the same arrays, else the name of the
	## first that differs, in the order kind, tau, capacity, quantity,
	## density, perm, sole, body_of, sky_adjacent, body_cells, body_start,
	## body_size, body_touches_sky, body_count; "field" when one of the two
	## is null and the other is not (no gas run has made it yet).
	if a == null or b == null:
		return "" if a == b else "field"
	if a.kind != b.kind:
		return "kind"
	if a.tau != b.tau:
		return "tau"
	if a.capacity != b.capacity:
		return "capacity"
	if a.quantity != b.quantity:
		return "quantity"
	if a.density != b.density:
		return "density"
	if a.perm != b.perm:
		return "perm"
	if a.sole != b.sole:
		return "sole"
	if a.body_of != b.body_of:
		return "body_of"
	if a.sky_adjacent != b.sky_adjacent:
		return "sky_adjacent"
	if a.body_cells != b.body_cells:
		return "body_cells"
	if a.body_start != b.body_start:
		return "body_start"
	if a.body_size != b.body_size:
		return "body_size"
	if a.body_touches_sky != b.body_touches_sky:
		return "body_touches_sky"
	if a.body_count != b.body_count:
		return "body_count"
	return ""


static func sleepers_differ(a: ChunkSleep, b: ChunkSleep) -> String:
	## "" when the two sleepers hold the same flags, else the first that
	## differs, with its two values: changed, active, heat_active,
	## neighbour_woken, heat_cycles, heat_ticks (ledger ruling PS-R18: the
	## tick's hash holds none of them).
	if a.changed != b.changed:
		return "sleep.changed %s against %s" % [str(a.changed), str(b.changed)]
	if a.active != b.active:
		return "sleep.active %s against %s" % [str(a.active), str(b.active)]
	if a.heat_active != b.heat_active:
		return "sleep.heat_active %s against %s" % [str(a.heat_active), str(b.heat_active)]
	if a.neighbour_woken != b.neighbour_woken:
		return "sleep.neighbour_woken %s against %s" % [str(a.neighbour_woken), str(b.neighbour_woken)]
	if a.heat_cycles != b.heat_cycles:
		return "sleep.heat_cycles %d against %d" % [a.heat_cycles, b.heat_cycles]
	if a.heat_ticks != b.heat_ticks:
		return "sleep.heat_ticks %d against %d" % [a.heat_ticks, b.heat_ticks]
	return ""


static func run_pair(on: CellTick, off: CellTick, ticks: int, until_asleep: bool) -> Dictionary:
	## Runs `on` and `off` in step, tick for tick, up to `ticks` ticks (with
	## until_asleep, also stopping behind the first tick whose passes ran
	## over no active chunk: on.sleep.active_count() 0 after run_tick, the
	## count begin_tick set for that tick's passes). After every tick it
	## compares, in this order, the two ticks' state_hash(), the two worlds'
	## state_hash() (the same number without a solver), the two gas fields
	## (fields_differ) and the two sleepers' flags (sleepers_differ), and
	## stops at the first difference; it stops as well when the off run's
	## gas.same_sole_pairs is not 0 or, once its gas pass has made its
	## advection, its gas.advection.passed_segments is not 0: an off run
	## whose rules are on would make the comparison empty (PS-R12). On
	## every tick in which the on run's world hash changed it adds to
	## passed: w1 off.powder.walked_chunks - on.powder.walked_chunks; w2
	## on.gas.advection.passed_segments, only when the tick's gas pass ran
	## its advection (an advection made and some chunk active this tick:
	## the gas pass returns before its advection when no chunk is active,
	## and the count then still holds an earlier run's figure); w3
	## on.gas.same_sole_pairs; w4 off.heat.visited_chunks -
	## on.heat.visited_chunks. Returns {diff_tick (the index of the tick
	## behind which the first difference was seen, -1 when none), what
	## ("" when none), ticks (the ticks run), asleep_tick (-1 when it never
	## slept), passed {w1, w2, w3, w4}}.
	var passed := {"w1": 0, "w2": 0, "w3": 0, "w4": 0}
	var out := {"diff_tick": -1, "what": "", "ticks": 0, "asleep_tick": -1, "passed": passed}
	var before := on.world.state_hash()
	for n in range(ticks):
		var tick := on.tick_index
		on.run_tick()
		off.run_tick()
		out["ticks"] = n + 1
		var what := ""
		var hs_on := on.state_hash()
		var hs_off := off.state_hash()
		var hw_on := hs_on if on.solver == null else on.world.state_hash()
		var hw_off := hs_off if off.solver == null else off.world.state_hash()
		if hs_on != hs_off:
			what = "state_hash %d against %d" % [hs_on, hs_off]
		elif hw_on != hw_off:
			what = "world state_hash %d against %d" % [hw_on, hw_off]
		else:
			var field := fields_differ(on.gas.field, off.gas.field)
			if field != "":
				what = "gas field %s" % field
			else:
				what = sleepers_differ(on.sleep, off.sleep)
		if what == "" and off.gas.same_sole_pairs != 0:
			what = "the off run's gas.same_sole_pairs is %d, not 0" % off.gas.same_sole_pairs
		if what == "" and off.gas.advection != null and off.gas.advection.passed_segments != 0:
			what = "the off run's gas.advection.passed_segments is %d, not 0" % off.gas.advection.passed_segments
		if what != "":
			out["diff_tick"] = tick
			out["what"] = what
			return out
		if hw_on != before:
			passed["w1"] += off.powder.walked_chunks - on.powder.walked_chunks
			if on.gas.advection != null and on.sleep.active_count() > 0:
				passed["w2"] += on.gas.advection.passed_segments
			passed["w3"] += on.gas.same_sole_pairs
			passed["w4"] += off.heat.visited_chunks - on.heat.visited_chunks
		before = hw_on
		if until_asleep and on.sleep.active_count() == 0:
			out["asleep_tick"] = tick
			return out
	return out


static func said(r: Dictionary) -> String:
	## A pair's result as one line for a test's message.
	var p: Dictionary = r["passed"]
	return "diff_tick %d (%s), %d ticks, asleep_tick %d, passed w1 %d w2 %d w3 %d w4 %d" % [
		r["diff_tick"], r["what"], r["ticks"], r["asleep_tick"], p["w1"], p["w2"], p["w3"], p["w4"]]
