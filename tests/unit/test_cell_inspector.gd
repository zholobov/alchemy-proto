class_name TestCellInspector
extends RefCounted
## Unit tests for the inspector text (spec 11.2).

const H := preload("res://tests/unit/cell_test_helpers_f.gd")


static func run_tests() -> Array:
	return [
		_test_describe_lists_portions(),
		_test_owner_names(),
		_test_wall_material_and_mask_names(),
		_test_pressure_line(),
		_test_dissolved_suffix(),
		_test_pinned_cell(),
	]


static func _one_line(text: String) -> String:
	## A multi-line description on one line for a result message.
	return text.replace("\n", " | ")


static func _test_describe_lists_portions() -> Dictionary:
	## coordinates, temperature, room, every portion with owner
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(2, 1)
	w.add_portion(c, H.SAND, 0.4, CellWorldF.OWNER_POWDER)
	w.add_portion(c, H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.add_portion(c, H.IRON, 0.25, CellWorldF.OWNER_BODY_BASE + 3)
	w.temperature[c] = 42.5
	var text := CellInspector.describe(w, p, H.all_active(w), c)
	var ok := (text.contains("(2, 1)") and text.contains("42.5") and text.contains("Sand 0.40 powder")
		and text.contains("Air 1.00 gas") and text.contains("Iron 0.25 body 3")
		and text.contains("room 0.35") and text.contains("active"))
	w.mask[c] = CellWorldF.MASK_WALL
	w.wall_substance[c] = H.IRON
	var wall_text := CellInspector.describe(w, p, H.all_active(w), c)
	ok = ok and wall_text.contains("wall") and wall_text.contains("Iron")
	var msg := ("expected open text containing \"(2, 1)\", \"42.5\", \"Sand 0.40 powder\", "
		+ "\"Air 1.00 gas\", \"Iron 0.25 body 3\", \"room 0.35\", \"active\" and wall text "
		+ "containing \"wall\", \"Iron\"; got open \"%s\", wall \"%s\"") % [_one_line(text),
		_one_line(wall_text)]
	return H.result("inspector_describe", ok, msg)


static func _test_owner_names() -> Dictionary:
	## owner codes read as words
	var ok := (CellInspector.owner_name(CellWorldF.OWNER_POWDER) == "powder"
		and CellInspector.owner_name(CellWorldF.OWNER_GAS) == "gas"
		and CellInspector.owner_name(CellWorldF.OWNER_LIQUID) == "liquid"
		and CellInspector.owner_name(CellWorldF.OWNER_BODY_BASE) == "body 0"
		and CellInspector.owner_name(CellWorldF.OWNER_NONE) == "none")
	var msg := ("expected powder, gas, liquid, body 0, none for OWNER_POWDER, OWNER_GAS, "
		+ "OWNER_LIQUID, OWNER_BODY_BASE, OWNER_NONE; got %s, %s, %s, %s, %s") % [
		CellInspector.owner_name(CellWorldF.OWNER_POWDER), CellInspector.owner_name(CellWorldF.OWNER_GAS),
		CellInspector.owner_name(CellWorldF.OWNER_LIQUID),
		CellInspector.owner_name(CellWorldF.OWNER_BODY_BASE), CellInspector.owner_name(CellWorldF.OWNER_NONE)]
	return H.result("inspector_owner_names", ok, msg)


static func _test_wall_material_and_mask_names() -> Dictionary:
	## The first line names the mask (open, wall, sky) and the chunk state
	## (active, asleep); a wall cell adds the line "wall material Iron".
	## Break: print the mask code, or the wall's substance id.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	var open_text := CellInspector.describe(w, p, H.all_active(w), c)
	w.mask[c] = CellWorldF.MASK_WALL
	w.wall_substance[c] = H.IRON
	var wall_text := CellInspector.describe(w, p, H.all_active(w), c)
	w.mask[c] = CellWorldF.MASK_SKY
	w.wall_substance[c] = 0
	var quiet := ChunkSleep.new(w.width, w.height)
	quiet.begin_tick()
	quiet.begin_tick()
	var sky_text := CellInspector.describe(w, p, quiet, c)
	var ok := (open_text.contains("  open  chunk active") and not open_text.contains("wall material")
		and wall_text.contains("  wall  chunk active") and wall_text.contains("wall material Iron")
		and sky_text.contains("  sky  chunk asleep") and not sky_text.contains("wall material"))
	var msg := ("expected \"  open  chunk active\" without a material line, \"  wall  chunk active\" with "
		+ "\"wall material Iron\", \"  sky  chunk asleep\" without one; got open \"%s\", wall \"%s\", "
		+ "sky \"%s\"") % [_one_line(open_text), _one_line(wall_text), _one_line(sky_text)]
	return H.result("inspector_wall_material_and_mask_names", ok, msg)


static func _test_pressure_line() -> Dictionary:
	## The second line carries temperature, room and the gas pressure of 6.5:
	## air 1 at 20 reads "T 20.0  room 1.00  P 1.00", at 313 degrees "P 2.00",
	## and with sand 0.5 "room 0.50  P 2.00". Break: print gas quantity for P.
	var w := CellWorldF.new(3, 1)
	var p := H.make_props()
	for x in range(3):
		w.add_portion(w.idx(x, 0), H.AIR, 1.0, CellWorldF.OWNER_GAS)
	w.temperature[w.idx(1, 0)] = 313.0
	w.add_portion(w.idx(2, 0), H.SAND, 0.5, CellWorldF.OWNER_POWDER)
	var s := H.all_active(w)
	var ambient := CellInspector.describe(w, p, s, w.idx(0, 0))
	var hot := CellInspector.describe(w, p, s, w.idx(1, 0))
	var half := CellInspector.describe(w, p, s, w.idx(2, 0))
	var ok := (ambient.contains("T 20.0  room 1.00  P 1.00") and hot.contains("T 313.0  room 1.00  P 2.00")
		and half.contains("T 20.0  room 0.50  P 2.00"))
	var msg := ("expected \"T 20.0  room 1.00  P 1.00\", \"T 313.0  room 1.00  P 2.00\", "
		+ "\"T 20.0  room 0.50  P 2.00\"; got \"%s\", \"%s\", \"%s\"") % [
			_one_line(ambient), _one_line(hot), _one_line(half)]
	return H.result("inspector_pressure_line", ok, msg)


static func _test_dissolved_suffix() -> Dictionary:
	## A dissolved portion's line ends with "dissolved in slot N" naming its
	## solvent slot; the solvent's own line has no suffix. Break: drop the suffix.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var c := w.idx(2, 2)
	w.add_portion(c, H.SAND, 0.2, CellWorldF.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, 0.5, CellWorldF.OWNER_LIQUID)
	w.add_portion(c, H.ASH, 0.1, CellWorldF.OWNER_LIQUID, water)
	var text := CellInspector.describe(w, p, H.all_active(w), c)
	var ok := (text.contains("  Ash 0.10 liquid  dissolved in slot 1") and text.contains("  Water 0.50 liquid\n")
		and text.count("dissolved") == 1)
	var msg := ("expected \"  Ash 0.10 liquid  dissolved in slot 1\", a water line without a suffix and one "
		+ "\"dissolved\" in all; got \"%s\" with %d") % [_one_line(text), text.count("dissolved")]
	return H.result("inspector_dissolved_suffix", ok, msg)


static func _test_pinned_cell() -> Dictionary:
	## pinned_cell starts at -1, is kept across show_cell calls (the sandbox shows
	## the pinned cell instead of the hovered one while it is set), and is cleared
	## to -1. _ready is called directly: the headless runner has no scene tree to
	## enter. Break: reset pinned_cell in show_cell.
	var w := CellWorldF.new(4, 4)
	var p := H.make_props()
	var insp := CellInspector.new()
	insp._ready()
	var initial := insp.pinned_cell
	insp.pinned_cell = w.idx(1, 2)
	insp.show_cell(w, p, H.all_active(w), w.idx(3, 1))
	var kept := insp.pinned_cell
	var shown: String = insp._label.text
	insp.show_cell(w, p, H.all_active(w), insp.pinned_cell)
	var shown_pinned: String = insp._label.text
	insp.pinned_cell = -1
	var cleared := insp.pinned_cell
	insp.free()
	var ok := (initial == -1 and kept == w.idx(1, 2) and shown.contains("cell (3, 1)")
		and shown_pinned.contains("cell (1, 2)") and cleared == -1)
	var msg := ("expected pinned -1 at first, %d kept while showing (3, 1), the pinned cell shown as (1, 2), "
		+ "then -1; got %d, %d with \"%s\", \"%s\", %d") % [
			w.idx(1, 2), initial, kept, _one_line(shown), _one_line(shown_pinned), cleared]
	return H.result("inspector_pinned_cell", ok, msg)
