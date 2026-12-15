extends SceneTree
## Scratch (controller, 2026-12-14, for the design amendment's re-worded
## layering clause): a tick-form scene run as the probe runs it, to
## `ticks`; then the layering as integers: per row the amount of each
## substance, its fullest cell and its cells at a 64th or more; the cells
## of the rows about the interface; the particle sizes. args: scene ticks.
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const LAYER_Q := 16384


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	var scene := str(args[0])
	var ticks := int(args[1])
	var t: CellTick = SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var point := L.scene_point(t)
	var books := PackedStringArray()
	var run := {}
	print("LAYER %s %d ticks, variant %d" % [scene, ticks, LiqNormalise.diag_variant()])
	var rest_from := -1
	var last_moving := -1
	for tick in range(ticks + 1):
		var skipped := 0
		if tick > 0:
			var s0 := twin.substeps_skipped()
			for k in range(SUBSTEPS):
				t.run_substeps(k, 1)
			skipped = twin.substeps_skipped() - s0
		var nonzero := 0
		var st := twin.state
		for i in range(st.live):
			if st.particle(i, LiquidConstants.W_AMOUNT) == 0:
				continue
			if st.particle(i, LiquidConstants.W_VEL_X) != 0 or st.particle(i, LiquidConstants.W_VEL_Y) != 0:
				nonzero += 1
		if nonzero != 0:
			last_moving = tick
		if tick > 0 and skipped == SUBSTEPS and nonzero == 0:
			if rest_from < 0:
				rest_from = tick
		else:
			rest_from = -1
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
	print("REST from tick %d, last tick with a moving particle %d, run stop_tick %s" % [rest_from, last_moving, str(run.get("stop_tick", "?"))])
	var s := twin.state
	var m := SettlingMeasure.measure(t)
	print("MEASURE %s" % JSON.stringify(m))
	var subs := {}
	var cell := {}
	var least := {}
	var most := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0:
			continue
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		if not subs.has(sub):
			subs[sub] = s.substance_density[sub]
			var arr := PackedInt64Array()
			arr.resize(s.cell_count)
			cell[sub] = arr
			least[sub] = a
			most[sub] = a
		cell[sub][s.cell_of_particle(i)] += a
		least[sub] = mini(least[sub], a)
		most[sub] = maxi(most[sub], a)
	var ids: Array = subs.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return int(subs[a]) > int(subs[b]))
	for sub: int in ids:
		print("SUBSTANCE %d density_q %d particles from %d to %d q" % [sub, subs[sub], least[sub], most[sub]])
	if ids.size() < 2:
		quit(0)
		return
	var heavy: int = ids[0]
	var light: int = ids[ids.size() - 1]
	var heavy_top := s.height
	var light_low := -1
	for y in range(s.height):
		var line := "row %d:" % y
		var any := false
		for sub: int in ids:
			var total := 0
			var fullest := 0
			var cells := 0
			var holding := 0
			for x in range(s.width):
				var q: int = cell[sub][y * s.width + x]
				total += q
				fullest = maxi(fullest, q)
				if q >= LAYER_Q:
					cells += 1
				if q > 0:
					holding += 1
			if total > 0:
				any = true
			line += " | sub %d sum %d fullest %d cells>=64th %d holding %d" % [sub, total, fullest, cells, holding]
			if sub == heavy and cells > 0:
				heavy_top = mini(heavy_top, y)
			if sub == light and cells > 0:
				light_low = maxi(light_low, y)
		if any:
			print(line)
	print("CLAUSE as built: heavy_top %d light_low %d (unmet when light_low > heavy_top)" % [heavy_top, light_low])
	for r in range(maxi(0, heavy_top - 1), mini(s.height, light_low + 3)):
		var above := 0
		var above_cell := 0
		var below := 0
		var below_cell := 0
		for y in range(s.height):
			for x in range(s.width):
				if y < r:
					var q: int = cell[heavy][y * s.width + x]
					above += q
					above_cell = maxi(above_cell, q)
				elif y > r:
					var q2: int = cell[light][y * s.width + x]
					below += q2
					below_cell = maxi(below_cell, q2)
		print("SPLIT at row %d: heavy above %d q (fullest cell %d), light below %d q (fullest cell %d)" % [r, above, above_cell, below, below_cell])
	for y in range(maxi(0, heavy_top - 1), mini(s.height, light_low + 2)):
		var parts := PackedStringArray()
		for x in range(s.width):
			var hq: int = cell[heavy][y * s.width + x]
			var lq: int = cell[light][y * s.width + x]
			if hq > 0 or lq > 0:
				parts.append("%d:%d/%d" % [x, hq, lq])
		print("CELLS row %d (x:heavy/light): %s" % [y, " ".join(parts)])
	quit(0)
