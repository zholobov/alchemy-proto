class_name TestCellRenderer
extends RefCounted
## Unit tests for the cell-layer encoding and palette (spec 11.1). Textures are
## not created here because the headless runner has no rendering device.

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_encode_cells(),
		_test_palette(),
	]


static func _f(v: float) -> String:
	## Float for a result message: six decimals, trailing zeros trimmed
	## (GDScript's % operator has no %g).
	return String.num(v, 6)


static func _cell_bytes(bytes: PackedByteArray, cell: int) -> String:
	## One cell's four bytes as "[r g b a]".
	var o := cell * 4
	return "[%d %d %d %d]" % [bytes[o], bytes[o + 1], bytes[o + 2], bytes[o + 3]]


static func _color(c: Color) -> String:
	return "(%s, %s, %s, %s)" % [_f(c.r), _f(c.g), _f(c.b), _f(c.a)]


static func _test_encode_cells() -> Dictionary:
	## solid id with partial flag, wall flag, gas id and quantity byte
	var w := CellWorld.new(3, 2)
	var p := H.make_props()
	w.add_portion(w.idx(0, 0), H.SAND, 1.0, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, 0.5, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.SAND, 0.2, CellWorld.OWNER_POWDER)
	w.mask[w.idx(0, 1)] = CellWorld.MASK_WALL
	w.wall_substance[w.idx(0, 1)] = H.IRON
	w.add_portion(w.idx(1, 1), H.AIR, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(1, 1), H.STEAM, 1.0, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(2, 1), H.ASH, 0.3, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 1), H.SAND, 0.6, CellWorld.OWNER_POWDER)
	var bytes := PackedByteArray()
	bytes.resize(w.cell_count * 4)
	CellRenderer.encode_cells(w, p, bytes)
	var ok := bytes[0] == H.SAND and bytes[1] == 0 and bytes[2] == 0 and bytes[3] == 0
	ok = ok and bytes[4] == H.SAND and bytes[5] == CellRenderer.FLAG_PARTIAL
	ok = ok and bytes[8] == 0
	ok = ok and bytes[12] == H.IRON and bytes[13] == CellRenderer.FLAG_WALL
	ok = ok and bytes[16] == 0 and bytes[18] == H.STEAM and bytes[19] == 127
	ok = ok and bytes[20] == H.SAND and bytes[21] == CellRenderer.FLAG_PARTIAL
	var cells := PackedStringArray()
	for cell in range(w.cell_count):
		cells.append(_cell_bytes(bytes, cell))
	var msg := ("expected [r g b a] per cell (. not asserted): full sand [%d 0 0 0], half sand "
		+ "[%d %d . .], trace sand [0 . . .], iron wall [%d %d . .], air and steam [0 . %d 127], "
		+ "ash under sand [%d %d . .]; got %s") % [H.SAND, H.SAND, CellRenderer.FLAG_PARTIAL,
		H.IRON, CellRenderer.FLAG_WALL, H.STEAM, H.SAND, CellRenderer.FLAG_PARTIAL, " ".join(cells)]
	return H.result("renderer_encode", ok, msg)


static func _test_palette() -> Dictionary:
	## row 0 full tone, row 1 darker, id 0 transparent
	var p := H.make_props()
	var img := CellRenderer.build_palette(p)
	var full := img.get_pixel(H.SAND, 0)
	var partial := img.get_pixel(H.SAND, 1)
	var ok := img.get_width() == 256 and img.get_height() == 2
	ok = ok and absf(full.r - 0.85) <= 0.004 and absf(full.g - 0.75) <= 0.004 and absf(full.b - 0.45) <= 0.004 and full.a == 1.0
	ok = ok and partial.r < full.r and is_equal_approx(partial.a, 1.0)
	ok = ok and img.get_pixel(0, 0).a == 0.0
	var msg := ("expected 256 x 2, sand row 0 (0.85, 0.75, 0.45, 1) within 0.004 per channel, "
		+ "row 1 r below row 0 with a 1, id 0 alpha 0; got %d x %d, row 0 %s, row 1 %s, "
		+ "id 0 alpha %s") % [img.get_width(), img.get_height(), _color(full), _color(partial),
		_f(img.get_pixel(0, 0).a)]
	return H.result("renderer_palette", ok, msg)
