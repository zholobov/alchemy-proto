class_name TestVessel
extends RefCounted
## Unit tests for the vessel mask (spec 4.4).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")


static func run_tests() -> Array:
	return [
		_test_shape_at_full_size(),
		_test_sky_edge_and_burner_cells(),
		_test_small_world_builds(),
		_test_burner_not_boundary(),
		_test_one_burner_per_column(),
		_test_build_writes_mask_only(),
	]


static func _mask_name(m: int) -> String:
	## OPEN, WALL or SKY for a result message; the raw value when out of range.
	match m:
		CellWorldF.MASK_OPEN:
			return "OPEN"
		CellWorldF.MASK_WALL:
			return "WALL"
		CellWorldF.MASK_SKY:
			return "SKY"
	return str(m)


static func _probes(w: CellWorldF, points: Array[Vector2i]) -> String:
	## "(x,y)=NAME" for each point, for a result message.
	var parts := PackedStringArray()
	for p in points:
		parts.append("(%d,%d)=%s" % [p.x, p.y, _mask_name(w.mask[w.idx(p.x, p.y)])])
	return ", ".join(parts)


static func _test_shape_at_full_size() -> Dictionary:
	## Straight walls above cy, ellipse below, open above the rim.
	var w := CellWorldF.new()
	var v := Vessel.build(w, H.IRON)
	var ok := v.rim_y == 12
	ok = ok and w.mask[w.idx(48, 40)] == CellWorldF.MASK_OPEN
	ok = ok and w.mask[w.idx(2, 39)] == CellWorldF.MASK_OPEN
	ok = ok and w.mask[w.idx(1, 39)] == CellWorldF.MASK_WALL
	ok = ok and w.mask[w.idx(48, 70)] == CellWorldF.MASK_OPEN
	ok = ok and w.mask[w.idx(48, 71)] == CellWorldF.MASK_WALL
	ok = ok and w.mask[w.idx(5, 65)] == CellWorldF.MASK_WALL
	ok = ok and w.mask[w.idx(0, 5)] == CellWorldF.MASK_SKY
	ok = ok and w.mask[w.idx(0, 12)] == CellWorldF.MASK_WALL
	ok = ok and w.mask[w.idx(40, 3)] == CellWorldF.MASK_OPEN
	ok = ok and w.wall_substance[w.idx(1, 39)] == H.IRON
	var points: Array[Vector2i] = [Vector2i(48, 40), Vector2i(2, 39), Vector2i(1, 39), Vector2i(48, 70),
		Vector2i(48, 71), Vector2i(5, 65), Vector2i(0, 5), Vector2i(0, 12), Vector2i(40, 3)]
	var msg := ("expected rim_y 12, (48,40)=OPEN, (2,39)=OPEN, (1,39)=WALL, (48,70)=OPEN, (48,71)=WALL, "
		+ "(5,65)=WALL, (0,5)=SKY, (0,12)=WALL, (40,3)=OPEN, wall_substance(1,39) %d; "
		+ "got rim_y %d, %s, wall_substance(1,39) %d") % [
			H.IRON, v.rim_y, _probes(w, points), w.wall_substance[w.idx(1, 39)]]
	return H.result("vessel_shape", ok, msg)


static func _test_sky_edge_and_burner_cells() -> Dictionary:
	## Sky on top and above the rim, burner under the lowest open row.
	var w := CellWorldF.new()
	var v := Vessel.build(w, H.IRON)
	var ok := v.sky_cells.size() == 96 + 2 * 11
	ok = ok and v.burner_cells.has(w.idx(48, 71))
	for cell in v.burner_cells:
		ok = ok and w.mask[cell] == CellWorldF.MASK_WALL
		ok = ok and w.mask[cell - w.width] == CellWorldF.MASK_OPEN
	ok = ok and v.edge_wall_cells.has(w.idx(0, 71)) and v.edge_wall_cells.has(w.idx(95, 12))
	ok = ok and not v.edge_wall_cells.has(w.idx(0, 5))
	ok = ok and v.boundary_cells.size() == v.edge_wall_cells.size() + v.sky_cells.size()
	# First burner cell that is not a wall with an open cell above it, for the message.
	var bad_burner := "none"
	for cell in v.burner_cells:
		if w.mask[cell] != CellWorldF.MASK_WALL or w.mask[cell - w.width] != CellWorldF.MASK_OPEN:
			bad_burner = "(%d,%d)=%s above=%s" % [w.cell_x(cell), w.cell_y(cell),
				_mask_name(w.mask[cell]), _mask_name(w.mask[cell - w.width])]
			break
	var msg := ("expected sky 118, burner has (48,71), every burner WALL with OPEN above, "
		+ "edge has (0,71) and (95,12) not (0,5), boundary = edge + sky; "
		+ "got sky %d, burner has (48,71) %s, bad burner %s, edge has (0,71) %s (95,12) %s (0,5) %s, "
		+ "boundary %d, edge %d, burner count %d") % [
			v.sky_cells.size(), str(v.burner_cells.has(w.idx(48, 71))), bad_burner,
			str(v.edge_wall_cells.has(w.idx(0, 71))), str(v.edge_wall_cells.has(w.idx(95, 12))),
			str(v.edge_wall_cells.has(w.idx(0, 5))), v.boundary_cells.size(),
			v.edge_wall_cells.size(), v.burner_cells.size()]
	return H.result("vessel_sky_edge_burner", ok, msg)


static func _test_small_world_builds() -> Dictionary:
	## 8x8 world has walls, open cells and burner cells.
	var w := CellWorldF.new(8, 8)
	var v := Vessel.build(w, H.IRON)
	var walls := 0
	for cell in range(w.cell_count):
		if w.mask[cell] == CellWorldF.MASK_WALL:
			walls += 1
	var ok := walls > 0 and walls < w.cell_count and v.burner_cells.size() > 0 and v.rim_y == 1
	var msg := ("expected 0 < walls < %d, burner cells > 0, rim_y 1; "
		+ "got walls %d, burner cells %d, rim_y %d") % [
			w.cell_count, walls, v.burner_cells.size(), v.rim_y]
	return H.result("vessel_small_world", ok, msg)


static func _test_burner_not_boundary() -> Dictionary:
	## A source is not a sink: no burner cell is an edge wall or a boundary cell.
	var w := CellWorldF.new()
	var v := Vessel.build(w, H.IRON)
	var ok := true
	var first_leak := "none"
	for cell in v.burner_cells:
		if v.edge_wall_cells.has(cell) or v.boundary_cells.has(cell):
			ok = false
			if first_leak == "none":
				first_leak = "(%d,%d)" % [w.cell_x(cell), w.cell_y(cell)]
	ok = ok and v.boundary_cells.size() == v.edge_wall_cells.size() + v.sky_cells.size()
	ok = ok and v.edge_wall_cells.has(w.idx(1, 71)) and v.edge_wall_cells.has(w.idx(0, 71))
	ok = ok and not v.edge_wall_cells.has(w.idx(48, 71))
	var msg := ("expected no burner cell in edge or boundary, boundary = edge + sky, edge has (1,71) "
		+ "and (0,71) not (48,71); got burner in edge/boundary %s, boundary %d, edge %d, sky %d, "
		+ "burner count %d, edge has (1,71) %s (0,71) %s (48,71) %s") % [
			first_leak, v.boundary_cells.size(), v.edge_wall_cells.size(), v.sky_cells.size(),
			v.burner_cells.size(), str(v.edge_wall_cells.has(w.idx(1, 71))),
			str(v.edge_wall_cells.has(w.idx(0, 71))), str(v.edge_wall_cells.has(w.idx(48, 71)))]
	return H.result("vessel_burner_not_boundary", ok, msg)


static func _test_one_burner_per_column() -> Dictionary:
	## Every interior column 2..93 has exactly one burner cell, directly below its
	## lowest non-wall cell; the edge columns have none: 92 in all. The lists:
	## 213 edge walls, 118 sky, 331 boundary cells = edge walls then sky, no
	## duplicate, no burner cell. Break: let a burner cell into edge_wall_cells, or
	## append a burner for every wall below an open cell instead of the lowest.
	var w := CellWorldF.new()
	var v := Vessel.build(w, H.IRON)
	var per_column := PackedInt32Array()
	per_column.resize(w.width)
	var misplaced := "none"
	for cell in v.burner_cells:
		var x := w.cell_x(cell)
		per_column[x] += 1
		var y_low := -1
		for y in range(w.height - 1, -1, -1):
			if w.mask[w.idx(x, y)] != CellWorldF.MASK_WALL:
				y_low = y
				break
		if w.cell_y(cell) != y_low + 1 and misplaced == "none":
			misplaced = "(%d,%d) with lowest open row %d" % [x, w.cell_y(cell), y_low]
	var bad_column := "none"
	for x in range(w.width):
		var interior := x >= Vessel.WALL_MARGIN and x < w.width - Vessel.WALL_MARGIN
		var want := 1 if interior else 0
		if per_column[x] != want and bad_column == "none":
			bad_column = "x %d has %d (want %d)" % [x, per_column[x], want]
	var seen := {}
	var duplicates := 0
	for cell in v.boundary_cells:
		if seen.has(cell):
			duplicates += 1
		seen[cell] = true
	var burners_in_boundary := 0
	for cell in v.burner_cells:
		if seen.has(cell):
			burners_in_boundary += 1
	var order_ok := (v.boundary_cells.slice(0, v.edge_wall_cells.size()) == v.edge_wall_cells
		and v.boundary_cells.slice(v.edge_wall_cells.size()) == v.sky_cells)
	var ok := (misplaced == "none" and bad_column == "none" and v.burner_cells.size() == 92
		and v.edge_wall_cells.size() == 213 and v.sky_cells.size() == 118 and v.boundary_cells.size() == 331
		and duplicates == 0 and burners_in_boundary == 0 and order_ok)
	var msg := ("expected one burner per column 2..93 below the lowest open row, 92 burners, 213 edge walls, "
		+ "118 sky, 331 boundary = edge walls then sky, 0 duplicates, 0 burners in the boundary; got "
		+ "misplaced %s, bad column %s, burners %d, edge %d, sky %d, boundary %d, order kept %s, "
		+ "duplicates %d, burners in boundary %d") % [
			misplaced, bad_column, v.burner_cells.size(), v.edge_wall_cells.size(), v.sky_cells.size(),
			v.boundary_cells.size(), str(order_ok), duplicates, burners_in_boundary]
	return H.result("vessel_one_burner_per_column", ok, msg)


static func _test_build_writes_mask_only() -> Dictionary:
	## build writes mask and wall_substance for every cell (iron on walls, 0
	## elsewhere) and nothing else: portions, temperature, carry and settled
	## survive; a second build gives the same mask and lists. Break: clear count
	## or temperature in build, or leave wall_substance stale on open cells.
	var w := CellWorldF.new(16, 16)
	var c := w.idx(8, 8)
	w.add_portion(c, H.SAND, 0.4, CellWorldF.OWNER_POWDER)
	w.temperature[c] = 50.0
	w.fall_carry[c] = 0.3
	w.settled[c] = 1
	w.mask.fill(CellWorldF.MASK_WALL)
	w.wall_substance.fill(H.ASH)
	var sub0: PackedInt32Array = w.substance.duplicate()
	var amt0: PackedFloat32Array = w.amount.duplicate()
	var own0: PackedInt32Array = w.owner.duplicate()
	var count0: PackedInt32Array = w.count.duplicate()
	var temp0: PackedFloat32Array = w.temperature.duplicate()
	var carry0: PackedFloat32Array = w.fall_carry.duplicate()
	var settled0: PackedInt32Array = w.settled.duplicate()
	var v := Vessel.build(w, H.IRON)
	var untouched := (w.substance == sub0 and w.amount == amt0 and w.owner == own0 and w.count == count0
		and w.temperature == temp0 and w.fall_carry == carry0 and w.settled == settled0)
	var walls := 0
	var bad_material := "none"
	for cell in range(w.cell_count):
		var want := H.IRON if w.mask[cell] == CellWorldF.MASK_WALL else 0
		if w.mask[cell] == CellWorldF.MASK_WALL:
			walls += 1
		if w.wall_substance[cell] != want and bad_material == "none":
			bad_material = "(%d,%d) mask %s material %d" % [w.cell_x(cell), w.cell_y(cell),
				_mask_name(w.mask[cell]), w.wall_substance[cell]]
	var mask1: PackedInt32Array = w.mask.duplicate()
	var material1: PackedInt32Array = w.wall_substance.duplicate()
	var v2 := Vessel.build(w, H.IRON)
	var idempotent := (w.mask == mask1 and w.wall_substance == material1 and v2.rim_y == v.rim_y
		and v2.burner_cells == v.burner_cells and v2.sky_cells == v.sky_cells
		and v2.edge_wall_cells == v.edge_wall_cells and v2.boundary_cells == v.boundary_cells)
	var ok := untouched and bad_material == "none" and walls > 0 and walls < w.cell_count and idempotent
	ok = ok and w.mask[c] == CellWorldF.MASK_OPEN and w.count[c] == 1
	var msg := ("expected portions, temperature, carry and settled untouched, iron on every wall and 0 "
		+ "elsewhere, 0 < walls < 256, (8,8) open with its portion, a second build identical; got "
		+ "untouched %s, bad material %s, walls %d, (8,8) mask %s count %d, idempotent %s") % [
			str(untouched), bad_material, walls, _mask_name(w.mask[c]), w.count[c], str(idempotent)]
	return H.result("vessel_build_writes_mask_only", ok, msg)
