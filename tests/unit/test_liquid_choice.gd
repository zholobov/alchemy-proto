class_name TestLiquidChoice
extends RefCounted
## Unit tests for the sandbox's choice of liquid (ruling R167: KEY_M steps
## through the table's liquids). The table is the cell fixture's (ids 1 to
## 8, its liquids WATER 4 and MERCURY 8) and dense_props, the fixture with
## a ninth substance, Dense, a liquid.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_liquid_choice_order(),
	]


static func _test_liquid_choice_order() -> Dictionary:
	## liquids_of lists the ids whose phase is LIQUID, ascending, the empty
	## id 0 never: [4, 8] from the fixture (Air, Sand, Ash, Steam, Iron and
	## Gravel are not), [4, 8, 9] with Dense. next_of steps to the next id
	## and wraps: 4 -> 8 -> 4 in the fixture, 8 -> 9 -> 4 with Dense; an id
	## not in the list (Sand 2, or 0) steps to the first; an empty list
	## gives 0. Break: read the props' order by name, or not wrap.
	var fixture := LiquidChoice.liquids_of(H.make_props())
	var dense := LiquidChoice.liquids_of(L.dense_props())
	var steps := [
		LiquidChoice.next_of(fixture, H.WATER), LiquidChoice.next_of(fixture, H.MERCURY),
		LiquidChoice.next_of(dense, H.MERCURY), LiquidChoice.next_of(dense, L.DENSE),
		LiquidChoice.next_of(fixture, H.SAND), LiquidChoice.next_of(fixture, 0),
		LiquidChoice.next_of(PackedInt32Array(), H.WATER),
	]
	var want_steps := [H.MERCURY, H.WATER, L.DENSE, H.WATER, H.WATER, H.WATER, 0]
	var ok := (fixture == PackedInt32Array([H.WATER, H.MERCURY])
		and dense == PackedInt32Array([H.WATER, H.MERCURY, L.DENSE]) and steps == want_steps)
	var msg := "expected [4, 8], [4, 8, 9] and the steps %s; got %s, %s and %s" % [
		str(want_steps), str(fixture), str(dense), str(steps)]
	return H.result("liquid_choice_order", ok, msg)
