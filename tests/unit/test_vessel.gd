class_name TestVessel
extends RefCounted
## Unit tests for the vessel mask (spec 4.4).

const H := preload("res://tests/unit/cell_test_helpers.gd")


static func run_tests() -> Array:
	return [
		_test_shape_at_full_size(),
		_test_sky_edge_and_burner_cells(),
		_test_small_world_builds(),
		_test_burner_not_boundary(),
	]


static func _mask_name(m: int) -> String:
	## OPEN, WALL or SKY for a result message; the raw value when out of range.
	match m:
		CellWorld.MASK_OPEN:
			return "OPEN"
		CellWorld.MASK_WALL:
			return "WALL"
		CellWorld.MASK_SKY:
			return "SKY"
	return str(m)


static func _probes(w: CellWorld, points: Array[Vector2i]) -> String:
	## "(x,y)=NAME" for each point, for a result message.
	var parts := PackedStringArray()
	for p in points:
		parts.append("(%d,%d)=%s" % [p.x, p.y, _mask_name(w.mask[w.idx(p.x, p.y)])])
	return ", ".join(parts)


static func _test_shape_at_full_size() -> Dictionary:
	## Straight walls above cy, ellipse below, open above the rim.
	var w := CellWorld.new()
	var v := Vessel.build(w, H.IRON)
	var ok := v.rim_y == 12
	ok = ok and w.mask[w.idx(48, 40)] == CellWorld.MASK_OPEN
	ok = ok and w.mask[w.idx(2, 39)] == CellWorld.MASK_OPEN
	ok = ok and w.mask[w.idx(1, 39)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(48, 70)] == CellWorld.MASK_OPEN
	ok = ok and w.mask[w.idx(48, 71)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(5, 65)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(0, 5)] == CellWorld.MASK_SKY
	ok = ok and w.mask[w.idx(0, 12)] == CellWorld.MASK_WALL
	ok = ok and w.mask[w.idx(40, 3)] == CellWorld.MASK_OPEN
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
	var w := CellWorld.new()
	var v := Vessel.build(w, H.IRON)
	var ok := v.sky_cells.size() == 96 + 2 * 11
	ok = ok and v.burner_cells.has(w.idx(48, 71))
	for cell in v.burner_cells:
		ok = ok and w.mask[cell] == CellWorld.MASK_WALL
		ok = ok and w.mask[cell - w.width] == CellWorld.MASK_OPEN
	ok = ok and v.edge_wall_cells.has(w.idx(0, 71)) and v.edge_wall_cells.has(w.idx(95, 12))
	ok = ok and not v.edge_wall_cells.has(w.idx(0, 5))
	ok = ok and v.boundary_cells.size() == v.edge_wall_cells.size() + v.sky_cells.size()
	# First burner cell that is not a wall with an open cell above it, for the message.
	var bad_burner := "none"
	for cell in v.burner_cells:
		if w.mask[cell] != CellWorld.MASK_WALL or w.mask[cell - w.width] != CellWorld.MASK_OPEN:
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
	var w := CellWorld.new(8, 8)
	var v := Vessel.build(w, H.IRON)
	var walls := 0
	for cell in range(w.cell_count):
		if w.mask[cell] == CellWorld.MASK_WALL:
			walls += 1
	var ok := walls > 0 and walls < w.cell_count and v.burner_cells.size() > 0 and v.rim_y == 1
	var msg := ("expected 0 < walls < %d, burner cells > 0, rim_y 1; "
		+ "got walls %d, burner cells %d, rim_y %d") % [
			w.cell_count, walls, v.burner_cells.size(), v.rim_y]
	return H.result("vessel_small_world", ok, msg)


static func _test_burner_not_boundary() -> Dictionary:
	## A source is not a sink: no burner cell is an edge wall or a boundary cell.
	var w := CellWorld.new()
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
