class_name CellRenderer
extends TextureRect
## Draws the integer cell world through one composition shader (spec 11.1).
## The cell layer and temperature textures are rewritten per tick; the
## body layer is empty until plan 3 fills it. The liquid layer
## (LiquidLayer's RGBA8 a cell: R the dominant substance, G the fill, B
## the dominant gas or sediment, A the particle count) is written by
## update_liquid, which the sandbox calls at the frame's rate with the
## layer the GPU solver made a frame before (plan Task 23b,
## LiquidLayerPacer), and, with no solver or one that hands no layer, once
## a tick after run_tick with the layer encoded from the bridge's readback
## (plan Task 23a, ruling R167). The display boundary: amounts are compared
## as quanta and the temperature texture is the one place the world's
## integers become float32 degrees.

const SHADER := preload("res://src/cells/cell_compose.gdshader")
## Powder amount (FRAC) from which a cell draws as solid, a quarter of a
## cell; below it the cell draws empty.
const RENDER_SOLID_Q := FixedMath.FRAC_ONE / 4
## Powder amount (FRAC) below which a solid cell draws in the darker partial
## tone, three quarters of a cell.
const PARTIAL_BELOW_Q := 3 * FixedMath.FRAC_ONE / 4
## G-channel flag bits of the cell layer.
const FLAG_PARTIAL := 1
const FLAG_WALL := 2
## How much darker the partial tone (palette row 1) is than the full tone.
const PARTIAL_DARKEN := 0.3
## Cells of gas that map to a full alpha byte; the shader's
## GAS_QUANTITY_SCALE must equal it.
const GAS_QUANTITY_SCALE := 2
## Degrees taken off the absolute temperature for the shader's heat ramp,
## whose HEAT_T0 is ambient 20: 293 absolute reads 20.
const CELSIUS_OFFSET := 273.0

## Blends the temperature ramp over the composed colour when true.
var heat_overlay: bool = false:
	set(value):
		heat_overlay = value
		if material:
			(material as ShaderMaterial).set_shader_parameter("heat_overlay", value)

var _props: CellProps
var _w: int
var _h: int
## Staging bytes of the cell layer, RGBA8 per cell (see encode_cells).
var _cell_bytes := PackedByteArray()
## Staging floats of the temperature texture, one per cell (see
## _temperature_bytes).
var _temp_floats := PackedFloat32Array()
var _cell_img: Image
var _cell_tex: ImageTexture
var _temp_img: Image
var _temp_tex: ImageTexture
## The liquid layer's texture, its image and its staging bytes: zeros
## (no liquid) from setup until update_liquid writes a layer.
var _liquid_tex: ImageTexture
var _liquid_bytes := PackedByteArray()
var _liquid_img: Image
## Empty until plan 3 writes the body ids.
var _body_img: Image
var _body_tex: ImageTexture
var _palette_tex: ImageTexture


func setup(world: CellWorld, props: CellProps) -> void:
	## Sizes the control to the world, builds the textures and the material,
	## and uploads the first cell layer.
	_props = props
	_w = world.width
	_h = world.height
	custom_minimum_size = Vector2(_w * CellWorld.CELL_PX, _h * CellWorld.CELL_PX)
	size = custom_minimum_size
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cell_bytes.resize(_w * _h * 4)
	_temp_floats.resize(_w * _h)
	_cell_img = Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _cell_bytes)
	_cell_tex = ImageTexture.create_from_image(_cell_img)
	_temp_img = Image.create_from_data(_w, _h, false, Image.FORMAT_RF, _temperature_bytes(world))
	_temp_tex = ImageTexture.create_from_image(_temp_img)
	_liquid_bytes = PackedByteArray()
	_liquid_bytes.resize(_w * _h * 4)
	_liquid_img = Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _liquid_bytes)
	_liquid_tex = ImageTexture.create_from_image(_liquid_img)
	var empty_r := PackedByteArray()
	empty_r.resize(_w * _h)
	_body_img = Image.create_from_data(_w, _h, false, Image.FORMAT_R8, empty_r)
	_body_tex = ImageTexture.create_from_image(_body_img)
	_palette_tex = ImageTexture.create_from_image(build_palette(props))
	texture = _cell_tex
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("cell_tex", _cell_tex)
	mat.set_shader_parameter("liquid_tex", _liquid_tex)
	mat.set_shader_parameter("body_tex", _body_tex)
	mat.set_shader_parameter("palette_tex", _palette_tex)
	mat.set_shader_parameter("temp_tex", _temp_tex)
	mat.set_shader_parameter("grid_size", Vector2(_w, _h))
	mat.set_shader_parameter("heat_overlay", heat_overlay)
	material = mat
	update_cells(world)


func update_cells(world: CellWorld) -> void:
	## Rewrites the cell layer and temperature textures from the world. Called
	## once per tick.
	encode_cells(world, _props, _cell_bytes)
	_cell_img.set_data(_w, _h, false, Image.FORMAT_RGBA8, _cell_bytes)
	_cell_tex.update(_cell_img)
	_temp_img.set_data(_w, _h, false, Image.FORMAT_RF, _temperature_bytes(world))
	_temp_tex.update(_temp_img)


func update_liquid(bytes: PackedByteArray) -> void:
	## Rewrites the liquid texture from a layer of width * height * 4
	## bytes (LiquidLayer.encode's); a layer of another size is an error
	## and changes nothing. Called a frame, or once a tick (the class
	## header).
	if bytes.size() != _w * _h * 4:
		push_error("CellRenderer.update_liquid: %d bytes for a %d by %d grid" % [bytes.size(), _w, _h])
		return
	_liquid_bytes = bytes.duplicate()
	_liquid_img.set_data(_w, _h, false, Image.FORMAT_RGBA8, _liquid_bytes)
	_liquid_tex.update(_liquid_img)


func _temperature_bytes(world: CellWorld) -> PackedByteArray:
	## Every cell's derived temperature_q as float32 degrees on the shader's
	## ramp, temperature_q / TEMP_ONE less CELSIUS_OFFSET: the display
	## conversion of the integer state. A cell without a thermal mass has
	## temperature_q 0 and draws cold.
	for cell in range(world.cell_count):
		_temp_floats[cell] = float(world.temperature_q(cell, _props)) / float(FixedMath.TEMP_ONE) - CELSIUS_OFFSET
	return _temp_floats.to_byte_array()


static func build_palette(props: CellProps) -> Image:
	## 256 x 2 RGBA8: row 0 the substance colour, row 1 a darker partial tone.
	var img := Image.create_empty(256, 2, false, Image.FORMAT_RGBA8)
	for id in range(mini(props.size(), 256)):
		var c := props.colors[id]
		if id == 0:
			img.set_pixel(0, 0, Color(0, 0, 0, 0))
			img.set_pixel(0, 1, Color(0, 0, 0, 0))
			continue
		c.a = 1.0
		img.set_pixel(id, 0, c)
		img.set_pixel(id, 1, c.darkened(PARTIAL_DARKEN))
	return img


static func encode_cells(world: CellWorld, props: CellProps, out: PackedByteArray) -> void:
	## RGBA8 per cell: R largest powder substance at or above RENDER_SOLID_Q
	## (walls: the wall material), G flags, B dominant non-air gas, A the
	## gas quantity over GAS_QUANTITY_SCALE cells as a byte,
	## min(255, quantity * 255 / (GAS_QUANTITY_SCALE * FRAC_ONE)), floor.
	for cell in range(world.cell_count):
		var r := 0
		var g := 0
		var b := 0
		var a := 0
		if world.mask[cell] == CellWorld.MASK_WALL:
			r = world.wall_substance[cell]
			g = FLAG_WALL
		else:
			var best_amt := 0
			var gas_amt := 0
			var base := cell * CellWorld.SLOTS
			for s in range(world.count[cell]):
				var i := base + s
				var own := world.owner[i]
				if own == CellWorld.OWNER_POWDER and world.solvent[i] == -1:
					if world.amount[i] > best_amt:
						best_amt = world.amount[i]
						r = world.substance[i]
				elif own == CellWorld.OWNER_GAS and world.substance[i] != props.air_id:
					if world.amount[i] > gas_amt:
						gas_amt = world.amount[i]
						b = world.substance[i]
			if best_amt < RENDER_SOLID_Q:
				r = 0
			elif best_amt < PARTIAL_BELOW_Q:
				g = FLAG_PARTIAL
			a = mini(gas_amt * 255 / (GAS_QUANTITY_SCALE * FixedMath.FRAC_ONE), 255)
		var o := cell * 4
		out[o] = r
		out[o + 1] = g
		out[o + 2] = b
		out[o + 3] = a
