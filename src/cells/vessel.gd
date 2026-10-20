class_name Vessel
extends RefCounted
## Static mask of the cauldron (spec 4.4): wall, open interior, open sky above
## the rim, plus the cell lists the passes need. Built once per world.

## Wall thickness in cells on each side below the rim. receptacle.gd insets
## its oval's horizontal radius by the same 2 ("wall_margin used by
## set_boundary_oval").
const WALL_MARGIN := 2
## rim_y = height / RIM_DIVISOR: the rows above it are open air. The grid of
## receptacle.gd is all interior and draws its rim along the top edge; the
## cell grid keeps its top sixth above the rim as open air and sky (spec 4.4).
const RIM_DIVISOR := 6.0
## Oval centre row as a fraction of height: receptacle.gd
## `_oval_cy_px = h_px * 0.55`.
const OVAL_CY_FRACTION := 0.55
## Oval vertical radius as a fraction of height: receptacle.gd
## `_oval_ry_px = h_px * 0.45`.
const OVAL_RY_FRACTION := 0.45
## Cells taken off the vertical radius. The oval of receptacle.gd reaches the
## bottom edge of its grid (0.55 + 0.45 = 1); the inset keeps the bottom row
## wall under every interior column, so each column has a burner cell.
const OVAL_RY_INSET := 1

## First row at or below the rim; rows above it are open air.
var rim_y: int
## Wall cells directly below the lowest open cell of each interior column.
var burner_cells := PackedInt32Array()
## Open cells on the grid edge above the rim; they relax toward ambient air.
var sky_cells := PackedInt32Array()
## Wall cells on the grid edge that are not burner cells; they relax toward
## ambient temperature.
var edge_wall_cells := PackedInt32Array()
## edge_wall_cells followed by sky_cells, for the heat pass.
var boundary_cells := PackedInt32Array()


## Writes world.mask and world.wall_substance (wall_id on wall cells, 0
## elsewhere) and collects the cell lists; touches nothing else in the world.
## world is untyped: any world with width, height, idx(), mask and
## wall_substance serves, so the float and integer worlds share it.
static func build(world, wall_id: int) -> Vessel:
	var v := Vessel.new()
	var w: int = world.width
	var h: int = world.height
	v.rim_y = int(float(h) / RIM_DIVISOR)
	var cy := int(float(h) * OVAL_CY_FRACTION)
	var cx := int(float(w) / 2.0)
	var rx := int(float(w) / 2.0) - WALL_MARGIN
	var ry := int(float(h) * OVAL_RY_FRACTION) - OVAL_RY_INSET
	for y in range(h):
		for x in range(w):
			var cell: int = world.idx(x, y)
			var open := false
			if y < v.rim_y:
				open = true
			elif x >= WALL_MARGIN and x < w - WALL_MARGIN:
				if y < cy:
					open = true
				else:
					var dx := float(x - cx) / float(rx)
					var dy := float(y - cy) / float(ry)
					open = dx * dx + dy * dy <= 1.0
			if open:
				world.mask[cell] = CellWorldF.MASK_OPEN
				world.wall_substance[cell] = 0
			else:
				world.mask[cell] = CellWorldF.MASK_WALL
				world.wall_substance[cell] = wall_id
	for x in range(w):
		var top: int = world.idx(x, 0)
		world.mask[top] = CellWorldF.MASK_SKY
		v.sky_cells.append(top)
	for y in range(1, v.rim_y):
		for x: int in [0, w - 1]:
			var side: int = world.idx(x, y)
			world.mask[side] = CellWorldF.MASK_SKY
			v.sky_cells.append(side)
	for x in range(WALL_MARGIN, w - WALL_MARGIN):
		var y_low := -1
		for y in range(h - 1, -1, -1):
			if world.mask[world.idx(x, y)] != CellWorldF.MASK_WALL:
				y_low = y
				break
		if y_low >= 0 and y_low + 1 < h and world.mask[world.idx(x, y_low + 1)] == CellWorldF.MASK_WALL:
			v.burner_cells.append(world.idx(x, y_low + 1))
	for y in range(v.rim_y, h):
		for x: int in [0, w - 1]:
			var cell: int = world.idx(x, y)
			if world.mask[cell] == CellWorldF.MASK_WALL and not v.burner_cells.has(cell):
				v.edge_wall_cells.append(cell)
	for x in range(1, w - 1):
		var bottom: int = world.idx(x, h - 1)
		if world.mask[bottom] == CellWorldF.MASK_WALL and not v.burner_cells.has(bottom):
			v.edge_wall_cells.append(bottom)
	v.boundary_cells.append_array(v.edge_wall_cells)
	v.boundary_cells.append_array(v.sky_cells)
	return v
