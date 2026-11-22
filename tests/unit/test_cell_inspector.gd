class_name TestCellInspector
extends RefCounted
## Unit tests for the inspector text (spec 11.2) over the integer world.
## The expected strings are derived from the quanta in each test's comment.

const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const DEG := FixedMath.TEMP_ONE


static func run_tests() -> Array:
	return [
		_test_describe_lists_portions(),
		_test_owner_names(),
		_test_wall_material_and_mask_names(),
		_test_pressure_line(),
		_test_dissolved_suffix(),
		_test_pinned_cell(),
		_test_inspector_liquid_lines(),
	]


static func _one_line(text: String) -> String:
	## A multi-line description on one line for a result message.
	return text.replace("\n", " | ")


static func _test_describe_lists_portions() -> Dictionary:
	## Coordinates, temperature, room, every portion with its owner: sand
	## 2 * ONE / 5 = 419_430 reads 0.40, air ONE 1.00, iron ONE / 4 as body
	## 3 reads 0.25, the room ONE - 419_430 - 262_144 = 367_002 reads 0.35,
	## and the cell set to energy_at(thermal_mass, 573 << 16) reads T 573.0
	## (the floor of the energy loses under 64 / thermal_mass of a degree).
	## A wall cell names its material. Break: print quanta.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(2, 1)
	w.add_portion(c, H.SAND, 2 * ONE / 5, CellWorld.OWNER_POWDER)
	w.add_portion(c, H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(c, H.IRON, ONE / 4, CellWorld.OWNER_BODY_BASE + 3)
	w.energy[c] = w.energy_at(w.thermal_mass(c, p), 573 * DEG)
	var text := CellInspector.describe(w, p, H.all_active(w), c)
	var ok := (text.contains("(2, 1)") and text.contains("T 573.0") and text.contains("Sand 0.40 powder")
		and text.contains("Air 1.00 gas") and text.contains("Iron 0.25 body 3")
		and text.contains("room 0.35") and text.contains("active"))
	w.mask[c] = CellWorld.MASK_WALL
	w.wall_substance[c] = H.IRON
	var wall_text := CellInspector.describe(w, p, H.all_active(w), c)
	ok = ok and wall_text.contains("wall") and wall_text.contains("Iron")
	var msg := ("expected open text containing \"(2, 1)\", \"T 573.0\", \"Sand 0.40 powder\", "
		+ "\"Air 1.00 gas\", \"Iron 0.25 body 3\", \"room 0.35\", \"active\" and wall text "
		+ "containing \"wall\", \"Iron\"; got open \"%s\", wall \"%s\"") % [_one_line(text),
		_one_line(wall_text)]
	return H.result("inspector_describe", ok, msg)


static func _test_owner_names() -> Dictionary:
	## Owner codes read as words.
	var ok := (CellInspector.owner_name(CellWorld.OWNER_POWDER) == "powder"
		and CellInspector.owner_name(CellWorld.OWNER_GAS) == "gas"
		and CellInspector.owner_name(CellWorld.OWNER_LIQUID) == "liquid"
		and CellInspector.owner_name(CellWorld.OWNER_BODY_BASE) == "body 0"
		and CellInspector.owner_name(CellWorld.OWNER_NONE) == "none")
	var msg := ("expected powder, gas, liquid, body 0, none for OWNER_POWDER, OWNER_GAS, "
		+ "OWNER_LIQUID, OWNER_BODY_BASE, OWNER_NONE; got %s, %s, %s, %s, %s") % [
		CellInspector.owner_name(CellWorld.OWNER_POWDER), CellInspector.owner_name(CellWorld.OWNER_GAS),
		CellInspector.owner_name(CellWorld.OWNER_LIQUID),
		CellInspector.owner_name(CellWorld.OWNER_BODY_BASE), CellInspector.owner_name(CellWorld.OWNER_NONE)]
	return H.result("inspector_owner_names", ok, msg)


static func _test_wall_material_and_mask_names() -> Dictionary:
	## The first line names the mask (open, wall, sky) and the chunk state
	## (active, asleep); a wall cell adds the line "wall material Iron".
	## Break: print the mask code, or the wall's substance id.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 1)
	var open_text := CellInspector.describe(w, p, H.all_active(w), c)
	w.mask[c] = CellWorld.MASK_WALL
	w.wall_substance[c] = H.IRON
	var wall_text := CellInspector.describe(w, p, H.all_active(w), c)
	w.mask[c] = CellWorld.MASK_SKY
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
	## The second line carries the temperature, the room and the gas
	## pressure of the field's chain, quantity over capacity_of. Air ONE at
	## ambient (energy 1378) reads "T 293.0  room 1.00  P 1.00"; with its
	## energy doubled to 2756, tau = mul_div(1378, ONE, 2756) = 2^19, the
	## capacity (ONE * 2^19) >> 20 = 2^19 and P = mul_div(ONE, ONE, 2^19) =
	## 2 * ONE, "P 2.00", at T (2756 << 22) / 301 = 38_403_660 quanta,
	## 585.99 degrees, "T 586.0"; air ONE over sand ONE / 2 at ambient has
	## room 524_288, capacity (524_288 * ONE) >> 20 = 524_288 and P 2 * ONE:
	## "T 293.0  room 0.50  P 2.00". Break: print the gas quantity for P.
	var w := CellWorld.new(3, 1)
	var p := H.make_props()
	for x in range(3):
		w.add_portion(w.idx(x, 0), H.AIR, ONE, CellWorld.OWNER_GAS)
	w.add_portion(w.idx(2, 0), H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	w.reset_energy_ambient(p)
	w.energy[w.idx(1, 0)] = 2 * w.energy[w.idx(1, 0)]
	var s := H.all_active(w)
	var ambient := CellInspector.describe(w, p, s, w.idx(0, 0))
	var hot := CellInspector.describe(w, p, s, w.idx(1, 0))
	var half := CellInspector.describe(w, p, s, w.idx(2, 0))
	var ok := (ambient.contains("T 293.0  room 1.00  P 1.00") and hot.contains("T 586.0  room 1.00  P 2.00")
		and half.contains("T 293.0  room 0.50  P 2.00") and w.energy[w.idx(1, 0)] == 2756)
	var msg := ("expected \"T 293.0  room 1.00  P 1.00\", \"T 586.0  room 1.00  P 2.00\" at energy 2756, "
		+ "\"T 293.0  room 0.50  P 2.00\"; got \"%s\", \"%s\" at energy %d, \"%s\"") % [
			_one_line(ambient), _one_line(hot), w.energy[w.idx(1, 0)], _one_line(half)]
	return H.result("inspector_pressure_line", ok, msg)


static func _test_dissolved_suffix() -> Dictionary:
	## A dissolved portion's line ends with "dissolved in slot N" naming its
	## solvent slot; the solvent's own line has no suffix: sand ONE / 5 reads
	## 0.20, water ONE / 2 0.50 and ash ONE / 10 = 104_857 reads 0.10. Break:
	## drop the suffix.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(2, 2)
	w.add_portion(c, H.SAND, ONE / 5, CellWorld.OWNER_POWDER)
	var water := w.add_portion(c, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.add_portion(c, H.ASH, ONE / 10, CellWorld.OWNER_LIQUID, water)
	var text := CellInspector.describe(w, p, H.all_active(w), c)
	var ok := (text.contains("  Ash 0.10 liquid  dissolved in slot 1") and text.contains("  Water 0.50 liquid\n")
		and text.count("dissolved") == 1)
	var msg := ("expected \"  Ash 0.10 liquid  dissolved in slot 1\", a water line without a suffix and one "
		+ "\"dissolved\" in all; got \"%s\" with %d") % [_one_line(text), text.count("dissolved")]
	return H.result("inspector_dissolved_suffix", ok, msg)


static func _test_pinned_cell() -> Dictionary:
	## pinned_cell starts at -1, is kept across show_cell calls (the sandbox
	## shows the pinned cell instead of the hovered one while it is set),
	## and is cleared to -1. _ready is called directly: the headless runner
	## has no scene tree to enter. Break: reset pinned_cell in show_cell.
	var w := CellWorld.new(4, 4)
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


static func _test_inspector_liquid_lines() -> Dictionary:
	## For a cell with liquid portions, the bridge's readback adds "liquid v
	## (vel_x, vel_y) particles n": the cell's velocity words as they are
	## (POS_ONE per tick) and the sum of its slots' counts, and under it the
	## readback's live, with the spawn entries waiting in the bridge when
	## there are any. A 4x4 world: cell (1, 2) = 9 holds water ONE / 2 as
	## liquid; the readback's slots of cell 9 are water 6 particles and a
	## steam bubble of 1, vel (-1234, 5678), live 7: "liquid v (-1234, 5678)
	## particles 7" and "live 7", or "live 7  waiting 3" with 3 waiting.
	## Cell (2, 2) = 10 holds only sand: no liquid line, readback or not;
	## cell 9 without a readback: none either. Break: read the counts of
	## another cell, or print the waiting count when it is 0.
	var w := CellWorld.new(4, 4)
	var p := H.make_props()
	var c := w.idx(1, 2)
	var dry := w.idx(2, 2)
	w.add_portion(c, H.WATER, ONE / 2, CellWorld.OWNER_LIQUID)
	w.add_portion(dry, H.SAND, ONE / 2, CellWorld.OWNER_POWDER)
	var rb := BridgeReadback.new()
	rb.width = 4
	rb.height = 4
	var n := 16 * BridgeReadback.SLOTS
	rb.slot_substance.resize(n)
	rb.slot_kind.resize(n)
	rb.slot_count.resize(n)
	rb.slot_amount.resize(n)
	rb.vel_x.resize(16)
	rb.vel_y.resize(16)
	var at := c * BridgeReadback.SLOTS
	rb.slot_substance[at] = H.WATER
	rb.slot_kind[at] = LiquidConstants.KIND_LIQUID
	rb.slot_count[at] = 6
	rb.slot_amount[at] = 786_432
	rb.slot_substance[at + 1] = H.STEAM
	rb.slot_kind[at + 1] = LiquidConstants.KIND_GAS
	rb.slot_count[at + 1] = 1
	rb.slot_amount[at + 1] = 131_072
	rb.slot_count[dry * BridgeReadback.SLOTS] = 9
	rb.vel_x[c] = -1234
	rb.vel_y[c] = 5678
	rb.live = 7
	var s := H.all_active(w)
	var wet := CellInspector.describe(w, p, s, c, rb, 0)
	var wet_waiting := CellInspector.describe(w, p, s, c, rb, 3)
	var dry_text := CellInspector.describe(w, p, s, dry, rb, 3)
	var bare := CellInspector.describe(w, p, s, c)
	var ok := (wet.contains("\nliquid v (-1234, 5678) particles 7\nlive 7") and not wet.contains("waiting")
		and wet_waiting.contains("\nliquid v (-1234, 5678) particles 7\nlive 7  waiting 3")
		and not dry_text.contains("liquid v") and not dry_text.contains("live ")
		and not bare.contains("liquid v") and bare.contains("Water 0.50 liquid"))
	var msg := ("expected \"liquid v (-1234, 5678) particles 7\" then \"live 7\" (\"live 7  waiting 3\" with 3 "
		+ "waiting), no liquid line for the sand cell nor without a readback; got \"%s\", \"%s\", \"%s\", \"%s\"") % [
		_one_line(wet), _one_line(wet_waiting), _one_line(dry_text), _one_line(bare)]
	return H.result("inspector_liquid_lines", ok, msg)
