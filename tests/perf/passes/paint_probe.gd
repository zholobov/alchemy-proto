extends SceneTree
## The paint probe (pass-speed design 2026-12-28, sections 9 and 15; the
## record tests/perf/passes/REPORT.md, section (8)): what the powder pass's
## form F9 and the paint's displacement (CellTick._displace_blob_gas, which
## runs GasDisplacement.run over a powder paint's blob) cost against their
## references, in two scenes that paint sand through CellTick.apply_inputs.
## Headless, run by hand, not a unit test and in no runner; it quits 0
## whatever its figures say.
## Usage (no -d for a figure of record):
##   godot --path . --headless --script tests/perf/passes/paint_probe.gd
##   godot --path . --headless --script tests/perf/passes/paint_probe.gd -- --only=stroke
##   godot --path . --headless --script tests/perf/passes/paint_probe.gd -- --only=pour
##
## The world of every scene: the sandbox's 96x72 iron vessel full of air at
## ambient under a CellTick with no solver (PassSpeedHelpers.vessel_tick).
## The scenes, each laid by _lay alone, so the forms and the references are
## handed the same events (the modes of the sand block probe kept under
## docs/superpowers/sdd-records/2026-12-28-pass-speed-round-2/sand-block/):
##   stroke  the vessel's lowest STROKE_ROWS rows of open cells painted as a
##           hand would: two 3x3 blobs of sand a tick, from the floor up,
##           until the block is full; STROKE_TICKS ticks in all.
##   pour    a 3x3 blob of sand painted at (48, 30) in each of the first
##           POUR_PAINT_TICKS ticks, the sand falling and heaping;
##           POUR_TICKS ticks in all.
## Each cell is painted by a powder paint event of sand ONE, stamped with
## the tick it enters.
##
## A scene is run four times in this order, each from a scene laid anew:
## with the forms (the tick as built), with the references
## (PassSpeedHelpers.set_references: the heat, powder and gas passes of the
## round's start), with the forms, with the references. The first take of
## each is warm-up, its figures not printed. Printed for the scene: the two
## kept takes' state hashes behind their last tick, then one line, either
## that the four takes left equal states (the four hashes equal, and the two
## kept ticks alike by PassSpeedHelpers.ticks_differ) or HASHES DIFFER (or
## STATES DIFFER where only the gas field or the sleepers' flags part them)
## and no ratio; for each kept take the mean and the max of the tick's
## total, powder, gas and heat (CellTick.timings_us) over the ticks in which
## paint events were applied and over the ticks after them; what the powder
## pass walked (the chunks active in the tick's passes, the cells of them
## that hold powder, and the form's fall_walks and roll_walks, which a
## reference reads 0 in); and, when the states are equal, the ratios forms
## over references of the means of powder and total in each window.
##
## The paint's displacement alone: in the forms' warm-up take, before each
## paint tick, the world is copied and the blob that tick's events form is
## listed by the paint's own rule (a powder event whose cell is no wall and
## has room forms the blob, the cells ascending); behind the tick the blob
## is held to the cells the tick's input log says entered with a figure
## above 0. Then GasDisplacement.run and ReferenceGasDisplacement.run are
## run over every blob of the scene, each on a fresh copy of its world with
## a fresh sleeper whose changed flags are 0, the paint's arguments
## (keep_pore_gas true, every cell a target), TURNS turns each in turn (the
## product's turn, then the reference's), each run timed alone; behind each
## reference run the two worlds left are compared array by array and the
## two sleepers flag by flag. Printed: each form's microseconds a blob
## (mean, median, max) and a turn (mean), the line on the worlds left and,
## when they are all equal, the ratio of the means.

const H := preload("res://tests/unit/cell_test_helpers.gd")

const ONE := FixedMath.FRAC_ONE
## The scenes by name, in the order they are run.
const SCENES: PackedStringArray = ["stroke", "pour"]
## The stroke: the block's rows and the ticks run.
const STROKE_ROWS := 12
const STROKE_TICKS := 200
## The pour: its blob's centre, the ticks that paint and the ticks run.
const POUR_X := 48
const POUR_Y := 30
const POUR_PAINT_TICKS := 80
const POUR_TICKS := 120
## The vessel's size, the sandbox's.
const WIDTH := 96
const HEIGHT := 72
## The turns of each displacement form.
const TURNS := 30
## The spans of CellTick.timings_us printed.
const SPANS: PackedStringArray = ["total", "powder", "gas", "heat"]
## The windows of a take: the ticks that apply paint, the ticks after them.
const WINDOWS: PackedStringArray = ["paint", "after"]
## The state arrays of a world (CellWorld.copy_from's list), compared by
## name.
const WORLD_ARRAYS: PackedStringArray = ["substance", "amount", "owner", "solvent", "count", "energy", "mask",
	"wall_substance", "fall_carry", "rise_carry_sub", "rise_carry", "settled", "stamp_body", "stamp_cell",
	"stamp_cov", "stamp_count"]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7).split(",")
	print("=== passes: paint_probe (the powder form F9 and the paint's displacement, each against its reference) ===")
	print(ProbeLines.environment())
	for scene_name in SCENES:
		if not only.is_empty() and not only.has(scene_name):
			continue
		_scene(scene_name)
	print("=== done (load %s) ===" % ProbeLines.load_average())
	quit(0)


func _lay(scene_name: String) -> Dictionary:
	## The scene's tick, untouched, and what is painted in it: {tick,
	## strokes (the cells painted in each of the first ticks, a list a
	## tick), ticks (the ticks the scene runs), said}.
	var t := PassSpeedHelpers.vessel_tick(WIDTH, HEIGHT)
	var w := t.world
	var strokes: Array[PackedInt32Array] = []
	var ticks := 0
	var said := ""
	if scene_name == "stroke":
		var inside := {}
		for y in range(w.height - STROKE_ROWS, w.height):
			for x in range(w.width):
				var cell := w.idx(x, y)
				if w.mask[cell] != CellWorld.MASK_WALL and w.count[cell] != 0:
					inside[cell] = true
		var centres: Array[Vector2i] = []
		var cy := w.height - 2
		while cy >= w.height - STROKE_ROWS:
			for cx in range(1, w.width, 3):
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if w.in_bounds(cx + dx, cy + dy) and inside.has(w.idx(cx + dx, cy + dy)):
							if centres.is_empty() or centres[-1] != Vector2i(cx, cy):
								centres.append(Vector2i(cx, cy))
			cy -= 3
		var k := 0
		while k < centres.size():
			var one := PackedInt32Array()
			for j in range(2):
				if k + j >= centres.size():
					break
				var centre: Vector2i = centres[k + j]
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if w.in_bounds(centre.x + dx, centre.y + dy) and inside.has(w.idx(centre.x + dx, centre.y + dy)):
							one.append(w.idx(centre.x + dx, centre.y + dy))
			strokes.append(one)
			k += 2
		ticks = STROKE_TICKS
		said = "the lowest %d rows of open cells (%d cells) painted with sand ONE, two 3x3 blobs a tick from the floor up, in %d ticks; %d ticks in all" % [
			STROKE_ROWS, inside.size(), strokes.size(), ticks]
	else:
		for _n in range(POUR_PAINT_TICKS):
			var one := PackedInt32Array()
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					one.append(w.idx(POUR_X + dx, POUR_Y + dy))
			strokes.append(one)
		ticks = POUR_TICKS
		said = "a 3x3 blob of sand ONE painted at (%d, %d) in each of the first %d ticks; %d ticks in all" % [
			POUR_X, POUR_Y, POUR_PAINT_TICKS, ticks]
	return {"tick": t, "strokes": strokes, "ticks": ticks, "said": said}


static func _events(t: CellTick, cells: PackedInt32Array) -> Array:
	## A powder paint event of sand ONE for each cell, stamped with the
	## tick that runs next.
	var events: Array = []
	for cell in cells:
		events.append({"tick": t.tick_index, "type": "paint", "cell": cell, "substance": H.SAND, "amount": ONE,
			"owner": CellWorld.OWNER_POWDER})
	return events


static func _blob(w: CellWorld, cells: PackedInt32Array) -> PackedInt32Array:
	## The blob the paint forms of powder events of amount ONE on these
	## cells, by CellTick._apply_due's rule: a cell that is no wall and whose
	## figure min(ONE, room) is above 0, once, the cells ascending.
	var blob := PackedInt32Array()
	for cell in cells:
		if w.mask[cell] == CellWorld.MASK_WALL or mini(ONE, w.room(cell)) <= 0 or blob.has(cell):
			continue
		blob.append(cell)
	blob.sort()
	return blob


static func _entered(t: CellTick, tick: int) -> PackedInt32Array:
	## The cells of the tick's paint inputs whose figure (applied_for) was
	## above 0, ascending: the blob the tick formed, read off its input log.
	var cells := PackedInt32Array()
	for e: Dictionary in t.inputs:
		if int(e["tick"]) == tick and String(e.get("type", "paint")) == "paint" and int(e["applied_for"]) > 0:
			var cell: int = e["cell"]
			if not cells.has(cell):
				cells.append(cell)
	cells.sort()
	return cells


static func _census(t: CellTick) -> Vector2i:
	## The chunks active in the tick's passes and the cells of them that
	## hold powder (TimedPowderPass.census's two counts).
	var chunks := 0
	var powder_cells := 0
	var w := t.world
	var sleep := t.sleep
	for c in range(sleep.chunk_count):
		if sleep.active[c] == 0:
			continue
		chunks += 1
		var x0 := (c % sleep.chunks_x) * CellWorld.CHUNK
		var y0 := (c / sleep.chunks_x) * CellWorld.CHUNK
		for y in range(y0, mini(y0 + CellWorld.CHUNK, w.height)):
			for x in range(x0, mini(x0 + CellWorld.CHUNK, w.width)):
				if w.powder_amount(y * w.width + x) > 0:
					powder_cells += 1
	return Vector2i(chunks, powder_cells)


func _take(scene_name: String, references: bool, capture: bool) -> Dictionary:
	## One take of the scene: laid by _lay, the references installed when
	## asked, its ticks run with the paint of each tick queued before it.
	## Returns {tick, spans (by "<window>_<name>"), paint_ticks, captured
	## (with `capture`: a {world, blob} a paint tick, the world copied before
	## the tick), blob_mismatch (the paint ticks whose listed blob is not
	## the one their input log shows), props}.
	var laid := _lay(scene_name)
	var t: CellTick = laid["tick"]
	if references:
		PassSpeedHelpers.set_references(t)
	var strokes: Array[PackedInt32Array] = laid["strokes"]
	var ticks: int = laid["ticks"]
	var spans: Dictionary[String, PackedInt64Array] = {}
	var captured: Array[Dictionary] = []
	var blob_mismatch := 0
	for n in range(ticks):
		var painting := n < strokes.size()
		var blob := PackedInt32Array()
		if painting:
			if capture:
				var copy := CellWorld.new(t.world.width, t.world.height)
				copy.copy_from(t.world)
				blob = _blob(t.world, strokes[n])
				captured.append({"world": copy, "blob": blob})
			t.apply_inputs(_events(t, strokes[n]))
		var tick := t.tick_index
		t.run_tick()
		if painting and capture and _entered(t, tick) != blob:
			blob_mismatch += 1
		var window := "paint" if painting else "after"
		for key in SPANS:
			ProbeLines.note(spans, window + "_" + key, int(t.timings_us[key]))
		var census := _census(t)
		ProbeLines.note(spans, window + "_chunks", census.x)
		ProbeLines.note(spans, window + "_powder_cells", census.y)
		ProbeLines.note(spans, window + "_fall_walks", t.powder.fall_walks)
		ProbeLines.note(spans, window + "_roll_walks", t.powder.roll_walks)
	return {"tick": t, "spans": spans, "paint_ticks": strokes.size(), "captured": captured, "blob_mismatch": blob_mismatch,
		"props": t.props, "said": laid["said"]}


func _scene(scene_name: String) -> void:
	## The scene's four takes, its figures and its displacement's.
	var forms_warm := _take(scene_name, false, true)
	var refs_warm := _take(scene_name, true, false)
	var forms := _take(scene_name, false, false)
	var refs := _take(scene_name, true, false)
	var t_forms: CellTick = forms["tick"]
	var t_refs: CellTick = refs["tick"]
	var hf := t_forms.state_hash()
	var hr := t_refs.state_hash()
	var hf_warm: int = (forms_warm["tick"] as CellTick).state_hash()
	var hr_warm: int = (refs_warm["tick"] as CellTick).state_hash()
	print("--- %s: %s ---" % [scene_name, str(forms["said"])])
	print("  state hash behind the last tick: forms %d, references %d (warm-up takes: forms %d, references %d)" % [hf, hr, hf_warm, hr_warm])
	var what := PassSpeedHelpers.ticks_differ(t_forms, t_refs)
	var equal := what == "" and hf_warm == hf and hr_warm == hr
	if equal:
		print("  the two state hashes are equal: the four takes left equal states (the kept pair alike by PassSpeedHelpers.ticks_differ)")
	elif hf != hr or hf_warm != hf or hr_warm != hr:
		print("  HASHES DIFFER (%s): no ratio is printed for this scene" % (what if what != "" else "a warm-up take against its kept take"))
	else:
		print("  STATES DIFFER (%s): no ratio is printed for this scene" % what)
	var paint_ticks: int = forms["paint_ticks"]
	print("  %d paint ticks, %d ticks after them; figures of the second take of each (the takes ran forms, references, forms, references; the first two are warm-up)" % [
		paint_ticks, int(t_forms.tick_index) - paint_ticks])
	var labels: PackedStringArray = ["forms", "references"]
	var kept: Array[Dictionary] = [forms, refs]
	for r in range(kept.size()):
		var label := labels[r]
		var spans: Dictionary[String, PackedInt64Array] = kept[r]["spans"]
		for window in WINDOWS:
			var parts := PackedStringArray()
			for key in SPANS:
				parts.append("%s %s" % [key, ProbeLines.time(ProbeLines.of(spans, window + "_" + key))])
			print("  %s, %s ticks: %s" % [label, window, "; ".join(parts)])
		for window in WINDOWS:
			print("  %s, %s ticks, what the powder pass walked: chunks active %s; cells of them holding powder %s; fall_walks %s; roll_walks %s" % [
				label, window, ProbeLines.count(ProbeLines.of(spans, window + "_chunks")),
				ProbeLines.count(ProbeLines.of(spans, window + "_powder_cells")),
				ProbeLines.count(ProbeLines.of(spans, window + "_fall_walks")),
				ProbeLines.count(ProbeLines.of(spans, window + "_roll_walks"))])
	if equal:
		var sf: Dictionary[String, PackedInt64Array] = forms["spans"]
		var sr: Dictionary[String, PackedInt64Array] = refs["spans"]
		for window in WINDOWS:
			var ratios := PackedStringArray()
			for key: String in ["powder", "total"]:
				var mf := ProbeLines.mean(ProbeLines.of(sf, window + "_" + key))
				var mr := ProbeLines.mean(ProbeLines.of(sr, window + "_" + key))
				ratios.append("%s %.3f / %.3f ms = %.4f" % [key, mf / 1000.0, mr / 1000.0, mf / maxf(1.0, mr)])
			print("  RATIO forms over references, %s ticks, of the means: %s" % [window, "; ".join(ratios)])
	_displacement(forms_warm)


func _displacement(take: Dictionary) -> void:
	## The paint's displacement over the take's captured blobs, the product
	## and the reference TURNS turns each in turn, each run on a fresh copy
	## of its world; the worlds left compared behind each reference run.
	var captured: Array[Dictionary] = take["captured"]
	var props: CellProps = take["props"]
	var mismatch: int = take["blob_mismatch"]
	var cells := 0
	for one in captured:
		var blob: PackedInt32Array = one["blob"]
		cells += blob.size()
	print("  the paint's displacement: %d blobs, %d cells in all, listed before each paint tick of the forms' warm-up take; %d of them not the blob the tick's input log shows" % [
		captured.size(), cells, mismatch])
	if captured.is_empty():
		return
	var to_every := func(_cell: int) -> bool: return true
	var us_product := PackedInt64Array()
	var us_reference := PackedInt64Array()
	var turn_product := PackedInt64Array()
	var turn_reference := PackedInt64Array()
	var unequal := 0
	var first := ""
	for _turn in range(TURNS):
		var left: Array[CellWorld] = []
		var left_sleep: Array[ChunkSleep] = []
		var turn_us := 0
		for one in captured:
			var blob: PackedInt32Array = one["blob"]
			var w := _fresh_world(one["world"])
			var s := _fresh_sleep(w)
			var began := Time.get_ticks_usec()
			GasDisplacement.run(w, props, s, blob, true, to_every)
			var took := Time.get_ticks_usec() - began
			us_product.append(took)
			turn_us += took
			left.append(w)
			left_sleep.append(s)
		turn_product.append(turn_us)
		turn_us = 0
		for i in range(captured.size()):
			var blob: PackedInt32Array = captured[i]["blob"]
			var w := _fresh_world(captured[i]["world"])
			var s := _fresh_sleep(w)
			var began := Time.get_ticks_usec()
			ReferenceGasDisplacement.run(w, props, s, blob, true, to_every)
			var took := Time.get_ticks_usec() - began
			us_reference.append(took)
			turn_us += took
			var differs := _word_for_word(left[i], w, left_sleep[i], s)
			if differs != "":
				unequal += 1
				if first == "":
					first = "blob %d: %s" % [i, differs]
		turn_reference.append(turn_us)
	print("    GasDisplacement.run (the product): %s a blob; mean %.1f us a turn of %d blobs (%d turns)" % [
		_us(us_product), ProbeLines.mean(turn_product), captured.size(), TURNS])
	print("    ReferenceGasDisplacement.run (the reference): %s a blob; mean %.1f us a turn of %d blobs (%d turns)" % [
		_us(us_reference), ProbeLines.mean(turn_reference), captured.size(), TURNS])
	if unequal == 0:
		print("    the worlds they left are equal word for word in every one of the %d pairs (every state array, and the sleepers' flags)" % us_reference.size())
		print("    RATIO product over reference of the means a blob: %.4f" % (ProbeLines.mean(us_product) / maxf(1.0, ProbeLines.mean(us_reference))))
	else:
		print("    WORLDS DIFFER in %d of %d pairs (first: %s): no ratio is printed" % [unequal, us_reference.size(), first])


static func _fresh_world(source: CellWorld) -> CellWorld:
	## A copy of the world, its state arrays duplicated.
	var w := CellWorld.new(source.width, source.height)
	w.copy_from(source)
	return w


static func _fresh_sleep(w: CellWorld) -> ChunkSleep:
	## A sleeper of the world's size whose changed flags are 0, so a run's
	## marks are its own.
	var s := ChunkSleep.new(w.width, w.height)
	s.changed.fill(0)
	return s


static func _word_for_word(a: CellWorld, b: CellWorld, sa: ChunkSleep, sb: ChunkSleep) -> String:
	## "" when the two worlds hold the same dimensions and every state array
	## alike, element for element, and the two sleepers the same flags; else
	## the first that differs.
	if a.width != b.width or a.height != b.height:
		return "dimensions"
	for array_name in WORLD_ARRAYS:
		if a.get(array_name) != b.get(array_name):
			return array_name
	return PassSpeedHelpers.sleepers_differ(sa, sb)


static func _us(values: PackedInt64Array) -> String:
	## "mean a us, median b us, max c us" for microseconds.
	var sorted := values.duplicate()
	sorted.sort()
	return "mean %.1f us, median %d us, max %d us" % [ProbeLines.mean(values), sorted[sorted.size() / 2], ProbeLines.most(values)]
