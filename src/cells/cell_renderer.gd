class_name CellRenderer
extends TextureRect
## Draws the cell world through one composition shader (spec 11.1). The cell
## layer and temperature textures are rewritten per tick; the liquid and body
## layers are empty until plans 2 and 3 fill them.

const SHADER := preload("res://src/cells/cell_compose.gdshader")
## Powder amount from which a cell draws as solid; below it the cell draws empty.
const RENDER_SOLID := 0.25
## Powder amount below which a solid cell draws in the darker partial tone.
const PARTIAL_BELOW := 0.75
## G-channel flag bits of the cell layer.
const FLAG_PARTIAL := 1
const FLAG_WALL := 2
## How much darker the partial tone (palette row 1) is than the full tone.
const PARTIAL_DARKEN := 0.3
## Gas quantity that maps to a full alpha byte; the shader's GAS_QUANTITY_SCALE
## must equal it.
const GAS_QUANTITY_SCALE := 2.0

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
var _cell_img: Image
var _cell_tex: ImageTexture
var _temp_img: Image
var _temp_tex: ImageTexture
## Empty until plan 2 supplies the liquid layer.
var _liquid_tex: ImageTexture
## Empty until plan 3 writes the body ids.
var _body_img: Image
var _body_tex: ImageTexture
var _palette_tex: ImageTexture


func setup(world: CellWorldF, props: CellProps) -> void:
	## Sizes the control to the world, builds the textures and the material,
	## and uploads the first cell layer.
	_props = props
	_w = world.width
	_h = world.height
	custom_minimum_size = Vector2(_w * CellWorldF.CELL_PX, _h * CellWorldF.CELL_PX)
	size = custom_minimum_size
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cell_bytes.resize(_w * _h * 4)
	_cell_img = Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, _cell_bytes)
	_cell_tex = ImageTexture.create_from_image(_cell_img)
	_temp_img = Image.create_from_data(_w, _h, false, Image.FORMAT_RF, world.temperature.to_byte_array())
	_temp_tex = ImageTexture.create_from_image(_temp_img)
	var empty_rgba := PackedByteArray()
	empty_rgba.resize(_w * _h * 4)
	_liquid_tex = ImageTexture.create_from_image(Image.create_from_data(_w, _h, false, Image.FORMAT_RGBA8, empty_rgba))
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


func update_cells(world: CellWorldF) -> void:
	## Rewrites the cell layer and temperature textures from the world. Called
	## once per tick.
	encode_cells(world, _props, _cell_bytes)
	_cell_img.set_data(_w, _h, false, Image.FORMAT_RGBA8, _cell_bytes)
	_cell_tex.update(_cell_img)
	_temp_img.set_data(_w, _h, false, Image.FORMAT_RF, world.temperature.to_byte_array())
	_temp_tex.update(_temp_img)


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


static func encode_cells(world: CellWorldF, props: CellProps, out: PackedByteArray) -> void:
	## RGBA8 per cell: R largest powder substance at or above RENDER_SOLID (walls:
	## the wall material), G flags, B dominant non-air gas, A gas quantity 0..2.
	for cell in range(world.cell_count):
		var r := 0
		var g := 0
		var b := 0
		var a := 0
		if world.mask[cell] == CellWorldF.MASK_WALL:
			r = world.wall_substance[cell]
			g = FLAG_WALL
		else:
			var best_amt := 0.0
			var gas_amt := 0.0
			var base := cell * CellWorldF.SLOTS
			for s in range(world.count[cell]):
				var i := base + s
				var own := world.owner[i]
				if own == CellWorldF.OWNER_POWDER and world.solvent[i] == -1:
					if world.amount[i] > best_amt:
						best_amt = world.amount[i]
						r = world.substance[i]
				elif own == CellWorldF.OWNER_GAS and world.substance[i] != props.air_id:
					if world.amount[i] > gas_amt:
						gas_amt = world.amount[i]
						b = world.substance[i]
			if best_amt < RENDER_SOLID:
				r = 0
			elif best_amt < PARTIAL_BELOW:
				g = FLAG_PARTIAL
			a = int(clampf(gas_amt / GAS_QUANTITY_SCALE, 0.0, 1.0) * 255.0)
		var o := cell * 4
		out[o] = r
		out[o + 1] = g
		out[o + 2] = b
		out[o + 3] = a
