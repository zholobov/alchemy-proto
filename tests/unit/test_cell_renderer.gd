class_name TestCellRenderer
extends RefCounted
## Unit tests for the cell-layer encoding and palette (spec 11.1) over the
## integer world. Textures are not created here because the headless runner
## has no rendering device. Colours are compared exactly against the same
## RGBA8 quantisation the palette image applies (_rgba8), amounts and bytes
## as integers, so no tolerance is needed.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE


static func run_tests() -> Array:
	return [
		_test_encode_cells(),
		_test_palette(),
		_test_encode_thresholds(),
		_test_palette_tone(),
		_test_setup_and_overlay(),
		_test_update_liquid(),
	]


static func _cell_bytes(bytes: PackedByteArray, cell: int) -> String:
	## One cell's four bytes as "[r g b a]".
	var o := cell * 4
	return "[%d %d %d %d]" % [bytes[o], bytes[o + 1], bytes[o + 2], bytes[o + 3]]


static func _color(c: Color) -> String:
	## A colour as its four bytes, for a result message.
	return "(%d, %d, %d, %d)" % [c.r8, c.g8, c.b8, c.a8]


static func _rgba8(c: Color) -> Color:
	## The colour as an RGBA8 image stores it: written to and read back from
	## a one-pixel image, so a palette pixel can be compared exactly.
	var img := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, c)
	return img.get_pixel(0, 0)


static func _test_encode_cells() -> Dictionary:
	## Solid id with the partial flag, the wall flag, the gas id and the
	## quantity byte: sand ONE draws full, ONE / 2 partial, ONE / 5 empty; an
	## iron wall carries the wall flag; air ONE with steam ONE gives B steam
	## and A ONE * 255 / (2 * ONE) = 127 (floor of 127.5); ash 3 * ONE / 10
	## under sand 3 * ONE / 5 draws the larger, partial. Break: compare the
	## gas id against air by amount, or skip the wall flag.
	var w := CellWorld.new(3, 2)
	var p := H.make_props()
	w.add_portion(w.idx(0, 0), H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.SAND, ONE / 5, CellWorld.OWNER_POWDER)
	w.mask[w.idx(0, 1)] = CellWorld.MASK_WALL
	w.wall_substance[w.idx(0, 1)] = H.IRON
	w.add_portion(w.idx(1, 1), H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(1, 1), H.STEAM, ONE, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(2, 1), H.ASH, 3 * ONE / 10, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 1), H.SAND, 3 * ONE / 5, CellWorld.OWNER_POWDER)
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
	## 256 x 2: row 0 holds the substance colour as RGBA8 stores it (sand
	## (0.85, 0.75, 0.45) opaque), row 1 a darker tone (its red byte below
	## row 0's) opaque, and id 0 is transparent. Break: store the colour's
	## own alpha, or skip id 0.
	var p := H.make_props()
	var img := CellRenderer.build_palette(p)
	var full := img.get_pixel(H.SAND, 0)
	var partial := img.get_pixel(H.SAND, 1)
	var expected := _rgba8(Color(0.85, 0.75, 0.45, 1.0))
	var ok := img.get_width() == 256 and img.get_height() == 2
	ok = ok and full == expected and full.a8 == 255
	ok = ok and partial.r8 < full.r8 and partial.a8 == 255
	ok = ok and img.get_pixel(0, 0).a8 == 0
	var msg := ("expected 256 x 2, sand row 0 %s, row 1 red below row 0 with alpha 255, id 0 alpha 0; "
		+ "got %d x %d, row 0 %s, row 1 %s, id 0 alpha %d") % [_color(expected), img.get_width(),
		img.get_height(), _color(full), _color(partial), img.get_pixel(0, 0).a8]
	return H.result("renderer_palette", ok, msg)


static func _test_encode_thresholds() -> Dictionary:
	## The encoding thresholds in quanta: sand ONE / 4 draws (RENDER_SOLID_Q
	## is inclusive) with the partial flag, 3 * ONE / 4 draws full (partial
	## is below PARTIAL_BELOW_Q), ONE / 4 - 1 draws empty; B is the larger of
	## two non-air gases and A its quantity over two cells as a byte, floor:
	## ash 4 * ONE / 5 = 838_860 gives 838_860 * 255 / 2_097_152 = 101,
	## steam 3 * ONE clamps to 255, no gas gives 0; air alone gives B 0 and
	## A 0; RENDER_SOLID_Q is 262_144 and PARTIAL_BELOW_Q 786_432. Break:
	## use < RENDER_SOLID_Q, or skip the clamp.
	var w := CellWorld.new(4, 2)
	var p := H.make_props()
	w.add_portion(w.idx(0, 0), H.SAND, ONE / 4, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(1, 0), H.SAND, 3 * ONE / 4, CellWorld.OWNER_POWDER)
	w.add_portion(w.idx(2, 0), H.STEAM, 3 * ONE / 10, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(2, 0), H.ASH, 4 * ONE / 5, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(3, 0), H.STEAM, 3 * ONE, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(1, 1), H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(2, 1), H.SAND, ONE / 4 - 1, CellWorld.OWNER_POWDER)
	var bytes := PackedByteArray()
	bytes.resize(w.cell_count * 4)
	CellRenderer.encode_cells(w, p, bytes)
	var ok := bytes[0] == H.SAND and bytes[1] == CellRenderer.FLAG_PARTIAL
	ok = ok and bytes[4] == H.SAND and bytes[5] == 0
	ok = ok and bytes[8] == 0 and bytes[10] == H.ASH and bytes[11] == 101
	ok = ok and bytes[14] == H.STEAM and bytes[15] == 255
	ok = ok and bytes[16] == 0 and bytes[18] == 0 and bytes[19] == 0
	ok = ok and bytes[20] == 0 and bytes[22] == 0 and bytes[23] == 0
	ok = ok and bytes[24] == 0 and bytes[25] == 0
	ok = ok and CellRenderer.RENDER_SOLID_Q == 262_144 and CellRenderer.PARTIAL_BELOW_Q == 786_432
	var cells := PackedStringArray()
	for cell in range(w.cell_count):
		cells.append(_cell_bytes(bytes, cell))
	var msg := ("expected [r g b a] (. not asserted): sand ONE/4 [%d %d . .], sand 3ONE/4 [%d 0 . .], steam 3ONE/10 + "
		+ "ash 4ONE/5 [0 . %d 101], steam 3ONE [. . %d 255], empty [0 . 0 0], air only [0 . 0 0], sand ONE/4 - 1 "
		+ "[0 0 . .], RENDER_SOLID_Q 262_144, PARTIAL_BELOW_Q 786_432; got %s, RENDER_SOLID_Q %d, PARTIAL_BELOW_Q %d") % [
			H.SAND, CellRenderer.FLAG_PARTIAL, H.SAND, H.ASH, H.STEAM, " ".join(cells),
			CellRenderer.RENDER_SOLID_Q, CellRenderer.PARTIAL_BELOW_Q]
	return H.result("renderer_encode_thresholds", ok, msg)


static func _test_palette_tone() -> Dictionary:
	## Row 1 is row 0 darkened by PARTIAL_DARKEN (0.3), as RGBA8 stores it:
	## sand's row 1 equals the stored (0.85, 0.75, 0.45).darkened(0.3); a
	## translucent colour (glass, alpha 0.3) is stored opaque on both rows,
	## row 0 the stored opaque colour and row 1 its darkened tone. Break:
	## change PARTIAL_DARKEN, or keep the alpha.
	var p := H.make_props()
	var glass := p.add_ppm("Glass", SubstanceDef.Phase.SOLID, 2_000_000, 800_000, 500_000, 10_000_000,
		Color(0.5, 0.5, 1.0, 0.3), 1_000_000)
	var img := CellRenderer.build_palette(p)
	var sand_partial := img.get_pixel(H.SAND, 1)
	var glass_full := img.get_pixel(glass, 0)
	var glass_partial := img.get_pixel(glass, 1)
	var sand_expected := _rgba8(Color(0.85, 0.75, 0.45, 1.0).darkened(CellRenderer.PARTIAL_DARKEN))
	var glass_opaque := Color(0.5, 0.5, 1.0, 1.0)
	var glass_full_expected := _rgba8(glass_opaque)
	var glass_partial_expected := _rgba8(glass_opaque.darkened(CellRenderer.PARTIAL_DARKEN))
	var ok := (sand_partial == sand_expected and glass_full == glass_full_expected
		and glass_partial == glass_partial_expected and glass_full.a8 == 255 and glass_partial.a8 == 255
		and CellRenderer.PARTIAL_DARKEN == 0.3)
	var msg := ("expected sand row 1 %s, glass row 0 %s and row 1 %s, both opaque, PARTIAL_DARKEN 0.3; "
		+ "got sand row 1 %s, glass row 0 %s, row 1 %s, PARTIAL_DARKEN %s") % [
			_color(sand_expected), _color(glass_full_expected), _color(glass_partial_expected),
			_color(sand_partial), _color(glass_full), _color(glass_partial), str(CellRenderer.PARTIAL_DARKEN)]
	return H.result("renderer_palette_tone", ok, msg)


static func _test_setup_and_overlay() -> Dictionary:
	## setup sizes the control to W * CELL_PX by H * CELL_PX, binds the
	## composition shader with its layer textures and grid size, and uploads
	## the first cell layer; heat_overlay sets the shader uniform;
	## update_cells re-encodes the layer and rewrites the temperature floats
	## as temperature_q / TEMP_ONE less CELSIUS_OFFSET (an empty cell reads
	## -273 exactly, a cell of sand at ambient reads the same float32 the
	## test derives); the shader's gas scale equals the renderer's. The
	## staging arrays are read directly because the headless runner has no
	## rendering device. Break: drop the set_shader_parameter in the
	## heat_overlay setter, or write absolute degrees to the texture.
	var w := CellWorld.new(4, 4)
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
	var empty_temp: float = r._temp_floats[c]
	w.add_portion(c, H.SAND, ONE, CellWorld.OWNER_POWDER)
	w.set_ambient(c, p)
	r.update_cells(w)
	var after: int = r._cell_bytes[c * 4]
	var expected_temp := PackedFloat32Array([
		float(w.temperature_q(c, p)) / float(FixedMath.TEMP_ONE) - CellRenderer.CELSIUS_OFFSET])
	var sand_temp: float = r._temp_floats[c]
	var temps_ok := empty_temp == -273.0 and sand_temp == expected_temp[0]
	var scale_ok := (CellRenderer.GAS_QUANTITY_SCALE == 2
		and CellRenderer.SHADER.code.contains("const float GAS_QUANTITY_SCALE = 2.0;"))
	r.free()
	var ok := sized and bound and not overlay_default and overlay_on and before == 0 and after == H.SAND and temps_ok and scale_ok
	var msg := ("expected size (32, 32), the composition shader bound with grid_size (4, 4) and textures, "
		+ "heat_overlay uniform false then true, cell byte 0 then %d after update_cells, temperature -273 then %s, "
		+ "gas scale 2 in both; got sized %s, bound %s, overlay %s then %s, cell byte %d then %d, temperature %s "
		+ "then %s, scale %s") % [
			H.SAND, str(expected_temp[0]), str(sized), str(bound), str(overlay_default), str(overlay_on), before, after,
			str(empty_temp), str(sand_temp), str(scale_ok)]
	return H.result("renderer_setup_and_overlay", ok, msg)


static func _test_update_liquid() -> Dictionary:
	## update_liquid takes the liquid layer (LiquidLayer's RGBA8 a cell) into
	## the staging bytes and the image of the texture the shader samples as
	## liquid_tex: a 4x2 world, 32 bytes of which cell 5 reads [4, 191, 5,
	## 7]; before any call the layer is 32 zero bytes. The staging array is
	## read directly: the headless runner has no rendering device. Break:
	## leave the texture's image unwritten.
	var w := CellWorld.new(4, 2)
	var p := H.make_props()
	var r := CellRenderer.new()
	r.setup(w, p)
	var zero := PackedByteArray()
	zero.resize(32)
	var before: PackedByteArray = r._liquid_bytes.duplicate()
	var bytes := zero.duplicate()
	bytes[20] = 4
	bytes[21] = 191
	bytes[22] = 5
	bytes[23] = 7
	r.update_liquid(bytes)
	var mat := r.material as ShaderMaterial
	var bound: bool = mat != null and mat.get_shader_parameter("liquid_tex") == r._liquid_tex
	var image_bytes: PackedByteArray = r._liquid_img.get_data() if r._liquid_img != null else PackedByteArray()
	var staged: PackedByteArray = r._liquid_bytes
	r.free()
	var ok := before == zero and staged == bytes and image_bytes == bytes and bound
	var msg := "expected 32 zero bytes, then the layer in the staging bytes and the image, liquid_tex bound; got %s, %s, %s, bound %s" % [
		str(before), str(staged), str(image_bytes), str(bound)]
	return H.result("renderer_update_liquid", ok, msg)
