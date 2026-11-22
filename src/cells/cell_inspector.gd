class_name CellInspector
extends PanelContainer
## Hover panel listing a cell's portions, temperature and gas pressure
## (spec 11.2) over the integer world, and for a cell with liquid
## portions what the liquid solver's readback says of it (liquids design
## 7.6; plan Task 23a): its velocity, its particles, the solver's live
## count and the spawn entries waiting in the bridge. Pinning keeps one
## cell on screen while the pointer moves. The display boundary: the
## world's quanta become floats here, for the text only.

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


func show_cell(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int, rb: BridgeReadback = null,
		waiting: int = 0) -> void:
	## Replaces the panel text with describe() for cell; the sandbox calls it
	## every frame with the hovered or pinned cell, the bridge's readback
	## (null without a solver or before the first build) and the count of
	## spawn entries waiting in the bridge.
	_label.text = describe(world, props, sleep, cell, rb, waiting)


static func describe(world: CellWorld, props: CellProps, sleep: ChunkSleep, cell: int, rb: BridgeReadback = null,
		waiting: int = 0) -> String:
	## One line of coordinates, mask and chunk state; one of temperature
	## (absolute degrees, temperature_q over TEMP_ONE), room and gas
	## pressure (pressure_q over FRAC_ONE); the wall material for a wall;
	## then one line per portion with substance, amount in cells (quanta
	## over FRAC_ONE), owner and, for a dissolved one, its solvent slot.
	## With a readback, a cell holding a liquid-owned portion adds
	## "liquid v (vel_x, vel_y) particles n", the readback's velocity words
	## of the cell (POS_ONE per tick, as they are) and the sum of its
	## slots' particle counts, and under it "live n", the readback's live
	## count, with "  waiting n" when waiting is not 0.
	var mask_names := PackedStringArray(["open", "wall", "sky"])
	var lines := PackedStringArray()
	var state := "active" if sleep.is_active(cell) else "asleep"
	lines.append("cell (%d, %d)  %s  chunk %s" % [world.cell_x(cell), world.cell_y(cell), mask_names[world.mask[cell]], state])
	lines.append("T %.1f  room %.2f  P %.2f" % [
		float(world.temperature_q(cell, props)) / float(FixedMath.TEMP_ONE),
		float(world.room(cell)) / float(FixedMath.FRAC_ONE),
		float(pressure_q(world, props, cell)) / float(FixedMath.FRAC_ONE)])
	if world.mask[cell] == CellWorld.MASK_WALL:
		lines.append("wall material %s" % props.names[world.wall_substance[cell]])
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		var i := base + s
		var suffix := ""
		if world.solvent[i] >= 0:
			suffix = "  dissolved in slot %d" % world.solvent[i]
		lines.append("  %s %.2f %s%s" % [props.names[world.substance[i]],
			float(world.amount[i]) / float(FixedMath.FRAC_ONE), owner_name(world.owner[i]), suffix])
	if rb != null and _holds_liquid(world, cell):
		var particles := 0
		for k in range(BridgeReadback.SLOTS):
			var at := cell * BridgeReadback.SLOTS + k
			if rb.slot_substance[at] != 0:
				particles += rb.slot_count[at]
		lines.append("liquid v (%d, %d) particles %d" % [rb.vel_x[cell], rb.vel_y[cell], particles])
		lines.append("live %d" % rb.live if waiting == 0 else "live %d  waiting %d" % [rb.live, waiting])
	return "\n".join(lines)


static func _holds_liquid(world: CellWorld, cell: int) -> bool:
	## Whether one of the cell's portions is owned by the liquid.
	var base := cell * CellWorld.SLOTS
	for s in range(world.count[cell]):
		if world.owner[base + s] == CellWorld.OWNER_LIQUID:
			return true
	return false


static func pressure_q(world: CellWorld, props: CellProps, cell: int) -> int:
	## FRAC: the cell's gas pressure as the gas field defines it, the gas
	## quantity over capacity_of, mul_div(Q, FRAC_ONE, C), floor; 0 when the
	## capacity is 0.
	var c := GasField.capacity_of(world, cell, props)
	if c <= 0:
		return 0
	return FixedMath.mul_div(world.gas_quantity(cell), FixedMath.FRAC_ONE, c)


static func owner_name(own: int) -> String:
	## An owner code as a word: powder, gas, liquid, "body N", or none.
	match own:
		CellWorld.OWNER_POWDER:
			return "powder"
		CellWorld.OWNER_GAS:
			return "gas"
		CellWorld.OWNER_LIQUID:
			return "liquid"
	if own >= CellWorld.OWNER_BODY_BASE:
		return "body %d" % (own - CellWorld.OWNER_BODY_BASE)
	return "none"
