class_name TestCellRenderer
extends RefCounted
## Unit tests for the cell-layer encoding and palette (spec 11.1). Textures are
## not created here because the headless runner has no rendering device.

const H := preload("res://tests/unit/cell_test_helpers_f.gd")


static func run_tests() -> Array:
	return [
		_test_encode_cells(),
		_test_palette(),
		_test_encode_thresholds(),
		_test_palette_tone(),
		_test_setup_and_overlay(),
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
	var w := CellWorldF.new(3, 2)
	var p := H.make_props()
	w.add_portion(w.idx(0, 0), H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.SAND, 0.2, CellWorldF.OWNER_POWDER)
	w.mask[w.idx(0, 1)] = CellWorldF.MASK_WALL
	w.wall_substance[w.idx(0, 1)] = H.IRON
	w.add_portion(w.idx(1, 1), H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(1, 1), H.STEAM, 1.0, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(2, 1), H.ASH, 0.3, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(2, 1), H.SAND, 0.6, CellWorldF.OWNER_POWDER)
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


static func _test_encode_thresholds() -> Dictionary:
	## The encoding thresholds: sand 0.25 draws (RENDER_SOLID is inclusive) with
	## the partial flag, 0.75 draws full (partial is below PARTIAL_BELOW), 0.24
	## draws empty; B is the larger of two non-air gases and A its quantity over
	## 2 scaled to 255 (0.8 gives 102), clamped (3.0 gives 255, none gives 0);
	## air alone gives B 0 and A 0. Break: use <= RENDER_SOLID, or skip the clamp.
	var w := CellWorldF.new(4, 2)
	var p := H.make_props()
	w.add_portion(w.idx(0, 0), H.SAND, 0.25, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, 0.75, CellWorldF.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.STEAM, 0.3, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(2, 0), H.ASH, 0.8, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(3, 0), H.STEAM, 3.0, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(1, 1), H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.add_portion(w.idx(2, 1), H.SAND, 0.24, CellWorldF.OWNER_POWDER)
	var bytes := PackedByteArray()
	bytes.resize(w.cell_count * 4)
	CellRenderer.encode_cells(w, p, bytes)
	var ok := bytes[0] == H.SAND and bytes[1] == CellRenderer.FLAG_PARTIAL
	ok = ok and bytes[4] == H.SAND and bytes[5] == 0
	ok = ok and bytes[8] == 0 and bytes[10] == H.ASH and bytes[11] == 102
	ok = ok and bytes[14] == H.STEAM and bytes[15] == 255
	ok = ok and bytes[16] == 0 and bytes[18] == 0 and bytes[19] == 0
	ok = ok and bytes[20] == 0 and bytes[22] == 0 and bytes[23] == 0
	ok = ok and bytes[24] == 0 and bytes[25] == 0
	ok = ok and is_equal_approx(CellRenderer.RENDER_SOLID, 0.25) and is_equal_approx(CellRenderer.PARTIAL_BELOW, 0.75)
	var cells := PackedStringArray()
	for cell in range(w.cell_count):
		cells.append(_cell_bytes(bytes, cell))
	var msg := ("expected [r g b a] (. not asserted): sand 0.25 [%d %d . .], sand 0.75 [%d 0 . .], steam 0.3 + "
		+ "ash 0.8 [0 . %d 102], steam 3 [. . %d 255], empty [0 . 0 0], air only [0 . 0 0], sand 0.24 [0 0 . .], "
		+ "RENDER_SOLID 0.25, PARTIAL_BELOW 0.75; got %s, RENDER_SOLID %s, PARTIAL_BELOW %s") % [
			H.SAND, CellRenderer.FLAG_PARTIAL, H.SAND, H.ASH, H.STEAM, " ".join(cells),
			_f(CellRenderer.RENDER_SOLID), _f(CellRenderer.PARTIAL_BELOW)]
	return H.result("renderer_encode_thresholds", ok, msg)


static func _test_palette_tone() -> Dictionary:
	## Row 1 is row 0 darkened by PARTIAL_DARKEN (0.3): sand (0.85, 0.75, 0.45)
	## gives (0.595, 0.525, 0.315); a translucent colour (alpha 0.3) is stored
	## opaque on both rows. Break: change PARTIAL_DARKEN, or keep the alpha.
	var p := H.make_props()
	var glass := p.add("Glass", SubstanceDef.Phase.SOLID, 2.0, 0.8, 0.5, 10.0, Color(0.5, 0.5, 1.0, 0.3))
	var img := CellRenderer.build_palette(p)
	var sand_partial := img.get_pixel(H.SAND, 1)
	var glass_full := img.get_pixel(glass, 0)
	var glass_partial := img.get_pixel(glass, 1)
	var tol := 1.0 / 255.0
	var ok := (H.near(sand_partial.r, 0.595, tol) and H.near(sand_partial.g, 0.525, tol) and H.near(sand_partial.b, 0.315, tol)
		and H.near(glass_full.r, 0.5, tol) and H.near(glass_full.b, 1.0, tol) and glass_full.a == 1.0
		and H.near(glass_partial.r, 0.35, tol) and H.near(glass_partial.b, 0.7, tol) and glass_partial.a == 1.0
		and is_equal_approx(CellRenderer.PARTIAL_DARKEN, 0.3))
	var msg := ("expected sand row 1 (0.595, 0.525, 0.315), glass row 0 (0.5, 0.5, 1, 1) and row 1 (0.35, 0.35, "
		+ "0.7, 1) within 1/255, PARTIAL_DARKEN 0.3; got sand row 1 %s, glass row 0 %s, row 1 %s, PARTIAL_DARKEN %s") % [
			_color(sand_partial), _color(glass_full), _color(glass_partial), _f(CellRenderer.PARTIAL_DARKEN)]
	return H.result("renderer_palette_tone", ok, msg)


static func _test_setup_and_overlay() -> Dictionary:
	## setup sizes the control to W * CELL_PX by H * CELL_PX, binds the composition
	## shader with its layer textures and grid size, and uploads the first cell
	## layer; heat_overlay sets the shader uniform; update_cells re-encodes the
	## layer; the shader's gas scale equals the renderer's. The staging bytes are
	## read directly because the headless runner has no rendering device.
	## Break: drop the set_shader_parameter in the heat_overlay setter.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var r := CellRenderer.new()
	r.setup(w, p)
	var mat := r.material as ShaderMaterial
	var sized := r.custom_minimum_size == Vector2(32, 32) and r.size == Vector2(32, 32)
	var bound: bool = (mat != null and mat.shader == CellRenderer.SHADER
		and mat.get_shader_parameter("grid_size") == Vector2(4, 4)
		and mat.get_shader_parameter("cell_tex") != null and mat.get_shader_parameter("palette_tex") != null
		and mat.get_shader_parameter("temp_tex") != null and r.texture != null)
	var overlay_default: bool = mat.get_shader_parameter("heat_overlay") if mat != null else true
	r.heat_overlay = true
	var overlay_on: bool = mat.get_shader_parameter("heat_overlay") if mat != null else false
	var c := w.idx(1, 1)
	var before: int = r._cell_bytes[c * 4]
	w.add_portion(c, H.SAND, 1.0, CellWorldF.OWNER_POWDER)
	r.update_cells(w)
	var after: int = r._cell_bytes[c * 4]
	var scale_ok := (is_equal_approx(CellRenderer.GAS_QUANTITY_SCALE, 2.0)
		and CellRenderer.SHADER.code.contains("const float GAS_QUANTITY_SCALE = 2.0;"))
	r.free()
	var ok := sized and bound and not overlay_default and overlay_on and before == 0 and after == H.SAND and scale_ok
	var msg := ("expected size (32, 32), the composition shader bound with grid_size (4, 4) and textures, "
		+ "heat_overlay uniform false then true, cell byte 0 then %d after update_cells, gas scale 2 in both; "
		+ "got sized %s, bound %s, overlay %s then %s, cell byte %d then %d, scale %s") % [
			H.SAND, str(sized), str(bound), str(overlay_default), str(overlay_on), before, after, str(scale_ok)]
	return H.result("renderer_setup_and_overlay", ok, msg)
