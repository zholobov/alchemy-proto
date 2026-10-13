class_name TestCellInspector
extends RefCounted
## Unit tests for the inspector text (spec 11.2).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_describe_lists_portions(),
		_test_owner_names(),
	]


static func _one_line(text: String) -> String:
	## A multi-line description on one line for a result message.
	return text.replace("\n", " | ")


static func _test_describe_lists_portions() -> Dictionary:
	## coordinates, temperature, room, every portion with owner
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(2, 1)
	w.add_portion(c, H.SAND, 0.4, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(c, H.IRON, 0.25, CellWorld.OWNER_BODY_BASE + 3)
	w.temperature[c] = 42.5
	var text := CellInspector.describe(w, p, H.all_active(w), c)
	var ok := (text.contains("(2, 1)") and text.contains("42.5") and text.contains("Sand 0.40 powder")
		and text.contains("Air 1.00 gas") and text.contains("Iron 0.25 body 3")
		and text.contains("room 0.35") and text.contains("active"))
	w.mask[c] = CellWorld.MASK_WALL
	w.wall_substance[c] = H.IRON
	var wall_text := CellInspector.describe(w, p, H.all_active(w), c)
	ok = ok and wall_text.contains("wall") and wall_text.contains("Iron")
	var msg := ("expected open text containing \"(2, 1)\", \"42.5\", \"Sand 0.40 powder\", "
		+ "\"Air 1.00 gas\", \"Iron 0.25 body 3\", \"room 0.35\", \"active\" and wall text "
		+ "containing \"wall\", \"Iron\"; got open \"%s\", wall \"%s\"") % [_one_line(text),
		_one_line(wall_text)]
	return H.result("inspector_describe", ok, msg)


static func _test_owner_names() -> Dictionary:
	## owner codes read as words
	var ok := (CellInspector.owner_name(CellWorld.OWNER_POWDER) == "powder"
		and CellInspector.owner_name(CellWorld.OWNER_GAS) == "gas"
		and CellInspector.owner_name(CellWorld.OWNER_LIQUID) == "liquid"
		and CellInspector.owner_name(CellWorld.OWNER_BODY_BASE) == "body 0"
		and CellInspector.owner_name(CellWorld.OWNER_NONE) == "none")
	var msg := ("expected powder, gas, liquid, body 0, none for OWNER_POWDER, OWNER_GAS, "
		+ "OWNER_LIQUID, OWNER_BODY_BASE, OWNER_NONE; got %s, %s, %s, %s, %s") % [
		CellInspector.owner_name(CellWorld.OWNER_POWDER), CellInspector.owner_name(CellWorld.OWNER_GAS),
		CellInspector.owner_name(CellWorld.OWNER_LIQUID),
		CellInspector.owner_name(CellWorld.OWNER_BODY_BASE), CellInspector.owner_name(CellWorld.OWNER_NONE)]
	return H.result("inspector_owner_names", ok, msg)
