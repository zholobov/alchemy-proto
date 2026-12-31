class_name PassSpeedHelpers
extends RefCounted
## The pass-speed plan's differential soak (gate E1; Task 6), its helpers.
## Not a suite: no test_ prefix. set_rules writes the plan's rules'
## switches on a tick's own pass objects (W1 PowderPass.pass_by_empty, W2
## GasPass.pass_by_dead, which the gas pass hands its advection at every
## run, W3 GasPass.sole_first, W4 HeatPass.by_marks, and round 3's);
## vessel_tick is the sandbox's starting world at a size; fields_differ
## compares two gas fields array by array; run_pair runs two ticks in
## step, every rule on against every rule off, and stops at the first
## difference. Round 2
## (the forms F1 to F9, design 2026-12-28, section 15) adds
## set_references, which puts the reference of every form into a tick in
## its pass's place (the tick the round started from), fast_counts, the
## forms' counts of a tick, worlds_differ, the comparison of a form's
## differential test, and run_pair's third tick, the references' tick
## stepped with the pair and held to its rules-on member. Round 3 (the
## rules W6 to W10, design 2026-12-28, section 16; plan R3-L6) adds
## PASSED_KEYS and no_passed, the keys of run_pair's passed and their sum
## at 0, which each rule of the round extends by its key.

const H := preload("res://tests/unit/cell_test_helpers.gd")
## The keys of run_pair's passed, one a rule that passes work by: w1 to w4
## of round 1, then w6 (rule W6), w7 (rule W7), w8 (rule W8), w9 (rule W9)
## and w10 (rule W10).
const PASSED_KEYS: PackedStringArray = ["w1", "w2", "w3", "w4", "w6", "w7", "w8", "w9", "w10"]


static func no_passed() -> Dictionary:
	## Every key of PASSED_KEYS at 0: run_pair's passed before its first
	## tick, and the start of a sum over pairs.
	var passed := {}
	for key in PASSED_KEYS:
		passed[key] = 0
	return passed


static func set_rules(t: CellTick, on: bool) -> void:
	## The switches of the plan's rules, all on or all off, on the tick's
	## own passes and its sleeper: round 1's four, then round 3's (W6
	## PowderPass.head_return, W7 PowderPass.skip_unheld, W8
	## ChunkSleep.quiet_fill, on the tick's sleeper: a loaded tick has a new
	## sleeper, so the call is made again on it; W9 HeatPass.relax_by_marks;
	## W10 GasPass.snap_by_marks). The advection's own switch is not
	## written: the gas pass writes it from pass_by_dead before every
	## advection run.
	t.powder.pass_by_empty = on
	t.powder.head_return = on
	t.powder.skip_unheld = on
	t.sleep.quiet_fill = on
	t.gas.pass_by_dead = on
	t.gas.sole_first = on
	t.gas.snap_by_marks = on
	t.heat.by_marks = on
	t.heat.relax_by_marks = on


static func vessel_tick(width: int, height: int) -> CellTick:
	## An iron vessel of the given size full of air at ambient (the sandbox's
	## starting world at that size) under a CellTick with no solver, the
	## burner off and the switches as a new tick has them.
	var w := CellWorld.new(width, height)
	var p: CellProps = H.make_props()
	var v := Vessel.build(w, H.IRON)
	H.fill_air(w, p)
	return CellTick.new(w, p, v)


static func set_references(t: CellTick) -> void:
	## Puts the reference of each form of round 2 into the tick in its
	## pass's place, each carrying over the public settings of the object it
	## replaces (R2-L3): the heat pass by ReferenceHeatPass (burner_on,
	## burner_temperature_q, substeps, by_marks, relax_by_marks: its
	## relaxation is the product's, rule W9 included), the powder pass by
	## ReferencePowderPass (reverse_units, pass_by_empty, head_return,
	## skip_unheld: its run is the product's, rules W6 and W7 included) and
	## the gas pass by ReferenceGasPass (sole_first, pass_by_dead,
	## snap_by_marks; its first run makes a ReferenceGasField, a
	## ReferenceGasAdvection and a ReferenceGasPooling, and the gas pass
	## writes its advection's pass_by_dead before every advection run; its
	## links and diffusion are the round's-start walks; its snapshot is the
	## product's, but its run makes its field before GasPass.run's test of
	## the world, so GasPass._start_chain is never called in it and rule
	## W10 passes nothing by in a reference, whatever the switch holds)
	## and, when the tick has a solver, the bridge by ReferenceBridgeWalks
	## made on the tick's world and props (its apply's two walks and its
	## build's blob the round's-start walks, the blob's displacement law
	## ReferenceGasDisplacement.run). The bridge has no public setting
	## to carry: its public members are state (the ledger, the readback,
	## the edits, the obstacle mask, the rows that wait or are carried), so
	## the replacement is sound only on a tick that has not run, where every
	## caller stands. Called before the tick's first run_tick, and again on a
	## loaded tick, whose passes are new; a loaded tick with a solver takes
	## the save of the bridge of the tick that was saved behind the call
	## (LiquidTestHelpers.loaded(t, "bridge"), set_references, then
	## loaded.bridge.load(t.bridge.save(), loaded.solver)).
	var heat := ReferenceHeatPass.new()
	heat.burner_on = t.heat.burner_on
	heat.burner_temperature_q = t.heat.burner_temperature_q
	heat.substeps = t.heat.substeps
	heat.by_marks = t.heat.by_marks
	heat.relax_by_marks = t.heat.relax_by_marks
	t.heat = heat
	var powder := ReferencePowderPass.new()
	powder.reverse_units = t.powder.reverse_units
	powder.pass_by_empty = t.powder.pass_by_empty
	powder.head_return = t.powder.head_return
	powder.skip_unheld = t.powder.skip_unheld
	t.powder = powder
	var gas := ReferenceGasPass.new()
	gas.sole_first = t.gas.sole_first
	gas.pass_by_dead = t.gas.pass_by_dead
	gas.snap_by_marks = t.gas.snap_by_marks
	t.gas = gas
	if t.solver != null:
		t.bridge = ReferenceBridgeWalks.new(t.world, t.props)


static func fast_counts(t: CellTick) -> Dictionary[String, int]:
	## The counts of the forms as the tick's passes hold them behind their
	## last run, by name (R2-L5, R3-L3): each is incremented only by its
	## form's own text, so a tick of references (set_references) reads 0 in
	## every one. "conductivities_formed", HeatPass.conductivities_formed;
	## "clamped_pairs", HeatPass.clamped_pairs (form F10), which _enter sets
	## to 0 and the walk a ReferenceHeatPass overrides never increments;
	## "fall_walks" and "roll_walks", PowderPass.fall_walks and roll_walks
	## (not settle_walks, which _settle counts, the product's own in a
	## reference too); "speed_walks", PowderPass.speed_walks (form F12),
	## which PowderPass.run sets to 0 at its head and the two walks a
	## ReferencePowderPass overrides never increment; "unwalked_origins",
	## GasAdvection.unwalked_origins (form F2), read as 0 while the gas pass
	## has made no advection; "rise_origins", GasAdvection.rise_origins
	## (form F11), read as 0 while the gas pass has made no advection, which
	## GasAdvection.run sets to 0 at its head and the rise a
	## ReferenceGasAdvection overrides never increments; "link_calls" and
	## "diffusion_calls", GasPass.link_calls (form F4's links) and
	## diffusion_calls (form F8), which GasPass.run sets to 0 at its head, a
	## reference's run included; "fast_deliveries",
	## GasPooling.fast_deliveries (form F4's pooling), read as 0 while the
	## gas pass has made no pooling, which GasPooling.run sets to 0 at its
	## head and a ReferenceGasPooling never increments; "flood_cells" and
	## "list_refreshed", GasField.flood_cells and list_refreshed (forms F6
	## and F7), read as 0 while the gas pass has made no field, which the
	## field's last rebuild_bodies and refresh_touched set and a
	## ReferenceGasField never writes; "shares_in_place",
	## LiquidBridge.shares_in_place (form F5), which the bridge's
	## _form_set_energy sets to 0 at its head and a ReferenceBridgeWalks
	## never writes (0 on a tick without a solver, whose bridge makes no
	## apply); "blob_tested", LiquidBridge.blob_tested (form F1's first
	## half), which the bridge's _displace sets to 0 at its head and a
	## ReferenceBridgeWalks never writes (0 on a tick without a solver,
	## whose bridge makes no build); "entered_alone", "entered_open" and
	## "dropped_in_place", LiquidBridge.entered_alone, entered_open and
	## dropped_in_place (form F1's second half: the two direct entries of
	## the build's step 3 and the drop in step 1's walk of the bridge's
	## list), which the bridge's build sets to 0 at its head, a build that
	## is not made included, and a ReferenceBridgeWalks' build never
	## increments (0 on a tick without a solver).
	var counts: Dictionary[String, int] = {}
	counts["conductivities_formed"] = t.heat.conductivities_formed
	counts["clamped_pairs"] = t.heat.clamped_pairs
	counts["fall_walks"] = t.powder.fall_walks
	counts["roll_walks"] = t.powder.roll_walks
	counts["speed_walks"] = t.powder.speed_walks
	counts["unwalked_origins"] = 0 if t.gas.advection == null else t.gas.advection.unwalked_origins
	counts["rise_origins"] = 0 if t.gas.advection == null else t.gas.advection.rise_origins
	counts["link_calls"] = t.gas.link_calls
	counts["diffusion_calls"] = t.gas.diffusion_calls
	counts["fast_deliveries"] = 0 if t.gas.pooling == null else t.gas.pooling.fast_deliveries
	counts["flood_cells"] = 0 if t.gas.field == null else t.gas.field.flood_cells
	counts["list_refreshed"] = 0 if t.gas.field == null else t.gas.field.list_refreshed
	counts["shares_in_place"] = t.bridge.shares_in_place
	counts["blob_tested"] = t.bridge.blob_tested
	counts["entered_alone"] = t.bridge.entered_alone
	counts["entered_open"] = t.bridge.entered_open
	counts["dropped_in_place"] = t.bridge.dropped_in_place
	return counts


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
	## tick's hash holds none of them). It compares every array
	## ChunkSleep.begin_tick's walk writes (changed, active and
	## neighbour_woken; the walk's counts, ticks and quiet_begin, are
	## compared by the W8 test itself), and a new array the walk comes to
	## write is added here in the same change: W8's test
	## (chunk_sleep_quiet_fill_is_the_walk) compares no array of the two
	## sleepers but through this function.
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


static func worlds_differ(a: CellWorld, b: CellWorld, sa: ChunkSleep, sb: ChunkSleep) -> String:
	## "" when the two worlds and their two sleepers are alike, else the
	## first of these that differs: the worlds' state_hash() (with its two
	## values), then by name the arrays energy, fall_carry, rise_carry and
	## settled (each folded into the hash: the name says which part moved),
	## then the sleepers' flags (sleepers_differ, with its two values). The
	## comparison of a form's differential test after every run of its pair
	## of passes (round 2, D2).
	if a.state_hash() != b.state_hash():
		return "state_hash %d against %d" % [a.state_hash(), b.state_hash()]
	if a.energy != b.energy:
		return "energy"
	if a.fall_carry != b.fall_carry:
		return "fall_carry"
	if a.rise_carry != b.rise_carry:
		return "rise_carry"
	if a.settled != b.settled:
		return "settled"
	return sleepers_differ(sa, sb)


static func ticks_differ(a: CellTick, b: CellTick) -> String:
	## "" when two ticks stepped alike hold the same state, else the first
	## difference, in this order: the two ticks' state_hash(), the two
	## worlds' state_hash() (the same number without a solver), the two gas
	## fields (fields_differ) and the two sleepers' flags (sleepers_differ).
	var hs_a := a.state_hash()
	var hs_b := b.state_hash()
	var hw_a := hs_a if a.solver == null else a.world.state_hash()
	var hw_b := hs_b if b.solver == null else b.world.state_hash()
	if hs_a != hs_b:
		return "state_hash %d against %d" % [hs_a, hs_b]
	if hw_a != hw_b:
		return "world state_hash %d against %d" % [hw_a, hw_b]
	var field := fields_differ(a.gas.field, b.gas.field)
	if field != "":
		return "gas field %s" % field
	return sleepers_differ(a.sleep, b.sleep)


static func run_pair(on: CellTick, off: CellTick, ticks: int, until_asleep: bool, was: CellTick = null,
		substeps: bool = false) -> Dictionary:
	## Runs `on` and `off` in step, tick for tick, up to `ticks` ticks (with
	## until_asleep, also stopping behind the first tick whose passes ran
	## over no active chunk: on.sleep.active_count() 0 after run_tick, the
	## count begin_tick set for that tick's passes). After every tick it
	## compares the two by ticks_differ (the two ticks' state_hash(), the
	## two worlds' state_hash(), the two gas fields, the two sleepers'
	## flags, in this order) and stops at the first difference; it stops as
	## well when the off run's gas.same_sole_pairs is not 0 or, once its gas
	## pass has made its advection, its gas.advection.passed_segments is not
	## 0, or its powder.substeps_walked differs from its
	## powder.substeps_begun (rule W7 passed a substep by): an off run whose
	## rules are on would make the comparison empty (PS-R12). An off run made
	## by set_rules(t, false) never reaches the last of these: its
	## pass_by_empty is false too, so _find_holders flags every chunk and W7
	## passes nothing by whatever skip_unheld holds; the stop holds an off
	## run whose W1 is on. It stops too when the off run's
	## sleep.quiet_begin is not 0 (rule W8 filled the off run's flags), or
	## its gas.snap_passed is not 0 (rule W10 passed a chunk by in the off
	## run's snapshot). With `was`
	## (round 2's third tick, R2-L6: the scene built a third time,
	## set_references, every rule on: the tick the round started from),
	## `was` is stepped with the pair and, behind the pair's
	## own checks, compared with `on` by ticks_differ after every tick; the
	## run stops at a difference there, or when a count of fast_counts(was)
	## is not 0 ("the reference tick's count <name> is not 0": a third tick
	## whose passes are the product's would make that comparison empty). On
	## every tick in which the on run's world hash changed it adds to
	## passed: w1 off.powder.walked_chunks - on.powder.walked_chunks; w2
	## on.gas.advection.passed_segments, only when the tick's gas pass ran
	## its advection (an advection made and some chunk active this tick:
	## the gas pass returns before its advection when no chunk is active,
	## and the count then still holds an earlier run's figure); w3
	## on.gas.same_sole_pairs; w4 off.heat.visited_chunks -
	## on.heat.visited_chunks; w7 on.powder.substeps_begun -
	## on.powder.substeps_walked (the on run's substeps whose walks rule W7
	## passed by); w10 on.gas.snap_passed, only when some chunk was active
	## this tick (the tick's gas pass made its snapshot: it returns before
	## the snapshot when no chunk is active, and the count then still holds
	## an earlier snapshot's figure). On every tick, the world changed or
	## not, it adds to
	## passed w6 off.powder.substeps_begun - on.powder.substeps_begun (rule
	## W6 acts in a tick with no chunk active, where nothing changes: the
	## substeps the on run did not begin; an off run whose W6 is on reads 0
	## there, and the scene's assertion of w6 above 0 fails, so no stop is
	## needed) and w8 on.sleep.quiet_begin (rule W8 acts in a begin_tick
	## that finds no chunk marked, where nothing was written since the
	## begin_tick before: 1 when the on run's sleeper filled) and w9
	## off.heat.relaxed_cells - on.heat.relaxed_cells (rule W9 acts on the
	## boundary cells of chunks neither active nor marked, where nothing
	## changes: the cells the on run's relaxation passed by; an off run whose
	## W9 is on reads 0 there, and the scene's assertion of w9 above 0
	## fails, so no stop is needed, as for w6). On every tick
	## it adds fast_counts(on) into
	## fast and, with `was`, fast_counts(was) into was_fast (a count holds
	## its last run's figure through a tick in which its pass returned
	## early, so a sum is read only as 0 or above 0). Returns {diff_tick
	## (the index of the tick behind which the first difference of the pair
	## was seen, -1 when none), what ("" when none), ticks (the ticks run),
	## asleep_tick (-1 when it never slept), passed (no_passed(), by the
	## keys of PASSED_KEYS), was_diff_tick (the same for `was`, -1 when
	## none or no `was`),
	## was_what, fast, was_fast (each by the names of fast_counts, 0 when
	## no tick added to it)}. With `substeps` each tick it steps (on, off
	## and `was`) runs its solver's substeps (CellTick.run_substeps) before
	## every run_tick but its first (tick_index above 0), as a loop runs a
	## tick's substeps behind its hash point and before the next boundary;
	## without it no substep runs (a stub's substeps change nothing).
	var passed := no_passed()
	var fast: Dictionary[String, int] = {}
	var was_fast: Dictionary[String, int] = {}
	for count_name: String in fast_counts(on):
		fast[count_name] = 0
		was_fast[count_name] = 0
	var out := {"diff_tick": -1, "what": "", "ticks": 0, "asleep_tick": -1, "passed": passed,
		"was_diff_tick": -1, "was_what": "", "fast": fast, "was_fast": was_fast}
	var before := on.world.state_hash()
	for n in range(ticks):
		var tick := on.tick_index
		if substeps:
			for stepped: CellTick in [on, off, was]:
				if stepped != null and stepped.tick_index > 0:
					stepped.run_substeps()
		on.run_tick()
		off.run_tick()
		if was != null:
			was.run_tick()
		out["ticks"] = n + 1
		var what := ticks_differ(on, off)
		if what == "" and off.gas.same_sole_pairs != 0:
			what = "the off run's gas.same_sole_pairs is %d, not 0" % off.gas.same_sole_pairs
		if what == "" and off.gas.advection != null and off.gas.advection.passed_segments != 0:
			what = "the off run's gas.advection.passed_segments is %d, not 0" % off.gas.advection.passed_segments
		if what == "" and off.powder.substeps_walked != off.powder.substeps_begun:
			what = "the off run's powder.substeps_walked is %d, not %d" % [off.powder.substeps_walked,
				off.powder.substeps_begun]
		if what == "" and off.sleep.quiet_begin != 0:
			what = "the off run's sleep.quiet_begin is %d, not 0" % off.sleep.quiet_begin
		if what == "" and off.gas.snap_passed != 0:
			what = "the off run's gas.snap_passed is %d, not 0" % off.gas.snap_passed
		if what != "":
			out["diff_tick"] = tick
			out["what"] = what
			return out
		if was != null:
			var was_what := ticks_differ(on, was)
			var was_counts := fast_counts(was)
			for count_name: String in was_counts:
				was_fast[count_name] += was_counts[count_name]
				if was_what == "" and was_counts[count_name] != 0:
					was_what = "the reference tick's count %s is not 0" % count_name
			if was_what != "":
				out["was_diff_tick"] = tick
				out["was_what"] = was_what
				return out
		var on_counts := fast_counts(on)
		for count_name: String in on_counts:
			fast[count_name] += on_counts[count_name]
		passed["w6"] += off.powder.substeps_begun - on.powder.substeps_begun
		passed["w8"] += on.sleep.quiet_begin
		passed["w9"] += off.heat.relaxed_cells - on.heat.relaxed_cells
		var hw_on := on.world.state_hash()
		if hw_on != before:
			passed["w1"] += off.powder.walked_chunks - on.powder.walked_chunks
			if on.gas.advection != null and on.sleep.active_count() > 0:
				passed["w2"] += on.gas.advection.passed_segments
			passed["w3"] += on.gas.same_sole_pairs
			passed["w4"] += off.heat.visited_chunks - on.heat.visited_chunks
			passed["w7"] += on.powder.substeps_begun - on.powder.substeps_walked
			if on.sleep.active_count() > 0:
				passed["w10"] += on.gas.snap_passed
		before = hw_on
		if until_asleep and on.sleep.active_count() == 0:
			out["asleep_tick"] = tick
			return out
	return out


static func said(r: Dictionary) -> String:
	## A pair's result as one line for a test's message, with the third
	## tick's difference and the forms' counts when the result holds them.
	var p: Dictionary = r["passed"]
	var line := "diff_tick %d (%s), %d ticks, asleep_tick %d, passed" % [
		r["diff_tick"], r["what"], r["ticks"], r["asleep_tick"]]
	for key in PASSED_KEYS:
		line += " %s %d" % [key, p[key]]
	if r.has("was_diff_tick"):
		line += "; was_diff_tick %d (%s), fast %s, was_fast %s" % [
			r["was_diff_tick"], r["was_what"], str(r["fast"]), str(r["was_fast"])]
	return line
