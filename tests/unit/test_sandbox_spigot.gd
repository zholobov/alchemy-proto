class_name TestSandboxSpigot
extends RefCounted
## Unit tests for the sandbox's spigot (liquids design 6.7; plan Task 23):
## the nozzle fixed at the rim's centre, the aim from the nozzle to the
## pointer scaled to SPIGOT_SPEED_Q = 4 * POS_ONE = 262_144 a tick, and
## the event CellTick.apply_inputs takes, on and off. Every figure is
## derived in the test's comment; POS_ONE = 65_536.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const POS := FixedMath.POS_ONE


static func run_tests() -> Array:
	return [
		_test_spigot_nozzle_and_aim(),
		_test_spigot_events(),
	]


static func _test_spigot_nozzle_and_aim() -> Dictionary:
	## The nozzle of the sandbox's 96x72 vessel: the centre of cell (96 /
	## 2, rim_y) = (48, 72 / 6 = 12), (48 * 65_536 + 32_768, 12 * 65_536 +
	## 32_768) = (3_178_496, 819_200); of the 16x12 cauldron (8, 2):
	## (557_056, 163_840). The aim to a pointer 3 cells right and 4 down,
	## (dx, dy) = (196_608, 262_144): length isqrt(196_608^2 + 262_144^2) =
	## 5 * 65_536 = 327_680 exactly, vel_x = 196_608 * 262_144 / 327_680 =
	## floor(157_286.4) = 157_286, vel_y = floor(209_715.2) = 209_715; 3
	## left and 4 up, oriented: (-157_286, -209_715) (each magnitude
	## divided, then the sign); straight right by 10 cells: (262_144, 0);
	## the pointer on the nozzle: straight down, (0, 262_144). Break: shift
	## a negative numerator, or aim at the raw vector.
	var big := CellWorld.new()
	var big_nozzle := SandboxSpigot.nozzle_of(big, Vessel.build(big, H.IRON))
	var small := CellWorld.new(16, 12)
	var small_nozzle := SandboxSpigot.nozzle_of(small, Vessel.build(small, H.IRON))
	var n := big_nozzle
	var aims := [
		SandboxSpigot.aim_of(n, n + Vector2i(3 * POS, 4 * POS)),
		SandboxSpigot.aim_of(n, n + Vector2i(-3 * POS, -4 * POS)),
		SandboxSpigot.aim_of(n, n + Vector2i(10 * POS, 0)),
		SandboxSpigot.aim_of(n, n),
	]
	var want_aims := [Vector2i(157_286, 209_715), Vector2i(-157_286, -209_715), Vector2i(262_144, 0),
		Vector2i(0, 262_144)]
	var ok := (big_nozzle == Vector2i(3_178_496, 819_200) and small_nozzle == Vector2i(557_056, 163_840)
		and aims == want_aims and SandboxSpigot.SPIGOT_SPEED_Q == 262_144)
	var msg := "expected nozzles (3178496, 819200) and (557056, 163840), aims %s; got %s, %s, %s" % [
		str(want_aims), str(big_nozzle), str(small_nozzle), str(aims)]
	return H.result("spigot_nozzle_and_aim", ok, msg)


static func _test_spigot_events() -> Dictionary:
	## The event of tick 5 at the cauldron's nozzle aimed (157_286,
	## 209_715) with water: {tick 5, type "spigot", x_q 557_056, y_q
	## 163_840, vel_x_q 157_286, vel_y_q 209_715, substance 4, rate_q
	## FRAC_ONE = 1_048_576 (a cell a tick), on true}; the off event the
	## same fields with on false. Handed to the cauldron's tick at tick 0
	## (the on event, then at tick 1 the off event), each is applied (the
	## tick's _spigot_applies passes every field: the nozzle's cell (8, 2)
	## is open rim, water is a liquid, the rate a word, each aim component
	## inside VEL_CAP_Q 655_360): the input log reads "applied" true for
	## both and pending_spigot holds the on event's seven fields after
	## tick 0 and the off event's after tick 1. Break: give the event a
	## key the tick does not read, or a rate of FRAC_ONE / 2.
	var w := CellWorld.new(16, 12)
	var nozzle := SandboxSpigot.nozzle_of(w, Vessel.build(w, H.IRON))
	var aim := Vector2i(157_286, 209_715)
	var on := SandboxSpigot.event(5, nozzle, aim, H.WATER, true)
	var off := SandboxSpigot.event(5, nozzle, aim, H.WATER, false)
	var want_on := {"tick": 5, "type": "spigot", "x_q": 557_056, "y_q": 163_840, "vel_x_q": 157_286,
		"vel_y_q": 209_715, "substance": H.WATER, "rate_q": 1_048_576, "on": true}
	var want_off := want_on.duplicate()
	want_off["on"] = false
	## The tick is handed the events only when they hold the fields it
	## reads (a malformed event would stop the runner on its missing key).
	var setting_on := {}
	var setting_off := {}
	var applied: Array = []
	if on == want_on and off == want_off:
		var t := L.cauldron(16, 12)
		t.apply_inputs([SandboxSpigot.event(0, nozzle, aim, H.WATER, true)])
		t.run_tick()
		setting_on = t.pending_spigot.duplicate()
		t.run_substeps()
		t.apply_inputs([SandboxSpigot.event(1, nozzle, aim, H.WATER, false)])
		t.run_tick()
		setting_off = t.pending_spigot.duplicate()
		for e: Dictionary in t.inputs:
			if e["type"] == "spigot":
				applied.append(e["applied"])
	var fields_on := want_on.duplicate()
	fields_on.erase("tick")
	fields_on.erase("type")
	var fields_off := fields_on.duplicate()
	fields_off["on"] = false
	var ok := (on == want_on and off == want_off and applied == [true, true] and setting_on == fields_on
		and setting_off == fields_off)
	var msg := "expected %s and its off twin, applied [true, true], the settings %s then %s; got %s, %s, %s, %s, %s" % [
		str(want_on), str(fields_on), str(fields_off), str(on), str(off), str(applied), str(setting_on),
		str(setting_off)]
	return H.result("spigot_events", ok, msg)
