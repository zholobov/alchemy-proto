class_name CellInspector
extends PanelContainer
## Hover panel listing a cell's portions, temperature and gas pressure
## (spec 11.2). Pinning keeps one cell on screen while the pointer moves.

## Cell kept on screen regardless of the pointer, -1 when none.
var pinned_cell := -1

## The panel's text, built by _ready and rewritten by show_cell.
var _label: Label


func _ready() -> void:
	custom_minimum_size = Vector2(300, 160)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.7)
	style.set_corner_radius_all(4)
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	add_child(_label)


func show_cell(world: CellWorldF, props: CellProps, sleep: ChunkSleep, cell: int) -> void:
	## Replaces the panel text with describe() for cell; the sandbox calls it
	## every frame with the hovered or pinned cell.
	_label.text = describe(world, props, sleep, cell)


static func describe(world: CellWorldF, props: CellProps, sleep: ChunkSleep, cell: int) -> String:
	## One line of coordinates, mask and chunk state; one of temperature, room
	## and pressure; the wall material for a wall; then one line per portion
	## with substance, amount, owner and, for a dissolved one, its solvent slot.
	var mask_names := PackedStringArray(["open", "wall", "sky"])
	var lines := PackedStringArray()
	var state := "active" if sleep.is_active(cell) else "asleep"
	lines.append("cell (%d, %d)  %s  chunk %s" % [world.cell_x(cell), world.cell_y(cell), mask_names[world.mask[cell]], state])
	lines.append("T %.1f  room %.2f  P %.2f" % [world.temperature[cell], world.room(cell), GasPassF.pressure(world, cell)])
	if world.mask[cell] == CellWorldF.MASK_WALL:
		lines.append("wall material %s" % props.names[world.wall_substance[cell]])
	var base := cell * CellWorldF.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		var suffix := ""
		if world.solvent[i] >= 0:
			suffix = "  dissolved in slot %d" % world.solvent[i]
		lines.append("  %s %.2f %s%s" % [props.names[world.substance[i]], world.amount[i], owner_name(world.owner[i]), suffix])
	return "\n".join(lines)


static func owner_name(own: int) -> String:
	## An owner code as a word: powder, gas, liquid, "body N", or none.
	match own:
		CellWorldF.OWNER_POWDER:
			return "powder"
		CellWorldF.OWNER_GAS:
			return "gas"
		CellWorldF.OWNER_LIQUID:
			return "liquid"
	if own >= CellWorldF.OWNER_BODY_BASE:
		return "body %d" % (own - CellWorldF.OWNER_BODY_BASE)
	return "none"
