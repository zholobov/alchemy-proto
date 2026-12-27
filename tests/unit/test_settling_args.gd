class_name TestSettlingArgs
extends RefCounted
## Unit tests for what the settling probe and its 96 by 72 runner are
## asked to run (amendment 3 of the settling design; its plan's Task F7,
## rulings R413, R415 and R433): the probe's switch --shuffled, which runs
## the order set's second walk in the seeded shuffle (H6 shuffled), and
## the runner's scene w:four, four liquids poured in turn into the
## sandbox's vessel. Each reads the two entry points' static functions;
## neither runs a scene (a run of record is the probe's own, headless).

const H := preload("res://tests/unit/cell_test_helpers.gd")
const PROBE := preload("res://tests/perf/liquids/settling/settling_probe.gd")
const RUN96 := preload("res://tests/perf/liquids/settling/settling_run96.gd")


static func run_tests() -> Array:
	return [
		_test_probe_shuffled_second_walk(),
		_test_run96_four_is_a_scene(),
		_test_run96_four_queues_four_liquids(),
	]


static func _test_probe_shuffled_second_walk() -> Dictionary:
	## The order set runs each scene twice and compares the hashes (H6);
	## its second walk is LiqSettle.REVERSED (1), and under --shuffled the
	## seeded shuffle, REVERSED | SHUFFLED (1 | 4 = 5; the plan's decision
	## 4: SHUFFLED with or without REVERSED walks the ascending order
	## shuffled, with the spike's seeds; ruling R433). The switch is a bare
	## argument: (a) absent, off; (b) "--shuffled" with --set=order, on;
	## (c) on any other set, refused with one line naming the order set
	## (it would change nothing there and say so nowhere); (d)
	## "--shuffled=on", refused, the switch taking no value (a key the
	## probe does not read would otherwise pass in silence). The row's key
	## stays hash_reversed, so a shuffled run's row is compared with a
	## plain run's key for key. The test holds the two static functions,
	## second_walk_flags and shuffled_switch. Break: SHUFFLED without
	## REVERSED (5 read as 4), the switch taken on a set it does nothing
	## to, a value let through. The hand-over (_init setting _shuffled
	## from shuffled_switch, _run passing second_walk_flags(_shuffled) to
	## the second walk) is read, not tested: no row carries the second
	## walk's flags, and H6's hashes are equal under either walk.
	var flags := [PROBE.second_walk_flags(false), PROBE.second_walk_flags(true)]
	var off: Dictionary = PROBE.shuffled_switch(PackedStringArray(["--set=order"]), "order")
	var on: Dictionary = PROBE.shuffled_switch(PackedStringArray(["--set=order", "--shuffled"]), "order")
	var elsewhere: Dictionary = PROBE.shuffled_switch(PackedStringArray(["--set=pours", "--shuffled"]), "pours")
	var valued: Dictionary = PROBE.shuffled_switch(PackedStringArray(["--set=order", "--shuffled=on"]), "order")
	var ok: bool = flags == [1, 5] and LiqSettle.REVERSED == 1 and LiqSettle.SHUFFLED == 4
	ok = ok and off.get("on") == false and str(off.get("refused")) == "" and on.get("on") == true and str(on.get("refused")) == ""
	ok = ok and str(elsewhere.get("refused")).contains("--shuffled") and str(elsewhere.get("refused")).contains("order set")
	ok = ok and str(valued.get("refused")).contains("takes no value")
	return H.result("probe_shuffled_second_walk", ok, "expected the flags [1, 5], off and on unrefused, the pours refused naming the order set, a value refused; got %s, %s, %s, %s, %s" % [
		str(flags), str(off), str(on), str(elsewhere), str(valued)])


static func _test_run96_four_is_a_scene() -> Dictionary:
	## The runner's scenes (settling_run96.gd's header) take w:four and
	## w:four:<n>, n a count above 0 (the ticks each liquid pours), as
	## they take w:three; anything else of the form is refused (the runner
	## prints one line and exits with status 2). Taken: w:four, w:four:15,
	## w:three. Refused: w:four:0 (no pour), w:four:x, w:four:-3,
	## w:four:15:1, w:three:5. Break: a count of 0 taken, a fourth part
	## taken, w:four not known.
	var cases := {"w:four": true, "w:four:15": true, "w:three": true, "w:four:0": false, "w:four:x": false, "w:four:-3": false, "w:four:15:1": false,
		"w:three:5": false}
	var got := {}
	for scene: String in cases:
		got[scene] = RUN96._known(scene)
	return H.result("run96_four_is_a_scene", got == cases, "expected %s; got %s" % [str(cases), str(got)])


static func _test_run96_four_queues_four_liquids() -> Dictionary:
	## w:four (rulings R413 and R415, as Task F4's scratch copy built it,
	## law_check/four/a3dev_four.patch): the sandbox, the spigot pouring
	## mercury, water, oil and acid in turn, each `each` ticks, aimed
	## straight down from the vessel's nozzle; the pour stops at 4 * each.
	## The queued events, as [tick, substance, on] in the order queued: the
	## mercury's pour (SettlingScenes.pour_scene: on at 0, off at each),
	## then for each later liquid k = 1, 2, 3 on at k * each and off at
	## (k + 1) * each. each 30: [0, Hg, on], [30, Hg, off], [30, W, on],
	## [60, W, off], [60, Oil, on], [90, Oil, off], [90, Acid, on], [120,
	## Acid, off]; each 15 the same at 15, 30, 45, 60; the stop 120 and
	## 60. Break: a liquid dropped or out of turn, an off queued at the
	## next liquid's on tick less one, the stop not 4 * each.
	var props := SettlingScenes.registry_props()
	var ids := [props.id_of("Mercury"), props.id_of("Water"), props.id_of("Oil"), props.id_of("Acid")]
	var got := []
	var want := []
	for each: int in [30, 15]:
		var made: Array = RUN96.four_scene(each)
		var t: CellTick = made[0]
		var queued := []
		for e: Dictionary in t.pending:
			queued.append([int(e["tick"]), int(e["substance"]), bool(e["on"])])
		got.append([queued, made[1]])
		var expect := []
		for k in range(4):
			expect.append([k * each, ids[k], true])
			expect.append([(k + 1) * each, ids[k], false])
		want.append([expect, 4 * each])
	return H.result("run96_four_queues_four_liquids", got == want, "expected %s; got %s" % [str(want), str(got)])
