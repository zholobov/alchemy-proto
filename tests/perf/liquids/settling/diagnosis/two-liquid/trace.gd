extends SceneTree
## Diagnosis seat's tracer (two-liquid settling). Not part of the tree.
## godot --path . --headless --script <this> -- --scene=<name> [--warm=N] [--ticks=M]
##   [--r24=on|off] [--size=on|off] [--dump=t1,t2,...] [--sub=on] [--rows=y0:y1]
## scene: a SettlingScenes family name, or wl:<sixteenths>:<m|w>[:flat] (water of
## 11*<sixteenths>/16 cells laid from the left of row 8 over a floor of mercury or
## water; flat = the same amount in every cell).

const L := preload("res://tests/unit/liquid_test_helpers.gd")
const H := preload("res://tests/unit/cell_test_helpers.gd")
const ONE := FixedMath.FRAC_ONE
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const KIND_NAMES: PackedStringArray = ["NONE", "MOVE_AB", "MOVE_BA", "SWAP", "EXCHANGE", "SHARE", "XSHARE", "CHANGE"]


func _init() -> void:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			opts[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	var scene := str(opts.get("scene", "lay:4:m"))
	var warm := int(opts.get("warm", "0"))
	var ticks := int(opts.get("ticks", "300"))
	LiqMass.r24 = str(opts.get("r24", "on")) != "off"
	LiquidTwinSolver.size_rule = str(opts.get("size", "on")) != "off"
	var per_sub := str(opts.get("sub", "off")) == "on"
	var by_row := str(opts.get("byrow", "off")) == "on"
	var hold := int(opts.get("hold", "20"))
	var show_mend := str(opts.get("mend", "off")) == "on"
	_only = int(opts.get("only", "8"))
	var run := {}
	var dumps := {}
	for d in str(opts.get("dump", "")).split(",", false):
		dumps[int(d)] = true
	var rows := str(opts.get("rows", "7:10")).split(":")
	var y0 := int(rows[0])
	var y1 := int(rows[1])
	print("TRACE %s warm %d ticks %d r24 %s size %s" % [scene, warm, ticks, LiqMass.r24, LiquidTwinSolver.size_rule])
	var t := _build(scene)
	var twin := t.solver as LiquidTwinSolver
	var tally := LiqSettleTally.new()
	twin.settle_tally = tally
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var asleep_run := 0
	var first_sleep := -1
	var taken_before := tally.taken.duplicate()
	var prev_type := PackedInt32Array()
	for tick in range(warm + ticks):
		var traced := tick >= warm
		var flips := 0
		var ran := 0
		var top_most := 0
		if tick > 0:
			var run0 := twin.substeps_run()
			for k in range(SUBSTEPS):
				var r0 := twin.substeps_run()
				var before_type := prev_type.duplicate()
				var before_cell := _cells(twin.state) if traced and per_sub else PackedInt32Array()
				t.run_substeps(k, 1)
				var did := twin.substeps_run() > r0
				var s := twin.state
				var f := 0
				if did and prev_type.size() == s.type.size():
					for c in range(s.cell_count):
						if s.type[c] != prev_type[c]:
							f += 1
				if did:
					prev_type = s.type.duplicate()
				flips += f
				if traced and per_sub and did:
					var mv := _moving(s)
					print("  t%d s%d flips %d moving %d top %d | %s | %s" % [tick, k, f, mv[0], mv[1], _took(tally, taken_before), _types(s, y0, y1) if s.width <= 16 else ""])
					print("      flipped: %s | movers: %s | crossed: %s" % [_flipped(s, before_type), _movers(s), _crossed(s, before_cell)])
					taken_before = tally.taken.duplicate()
			ran = twin.substeps_run() - run0
		var s2 := twin.state
		var mv2 := _moving(s2)
		if ran == 0 and tick > 11:
			asleep_run += 1
			if first_sleep < 0:
				first_sleep = tick
		else:
			asleep_run = 0
			first_sleep = -1
		if traced:
			print("T %d ran %d live %d moving %d top %d flips %d fluid %d | %s | waits %d norecv %d capped %d | iface %d" % [tick, ran, s2.live, mv2[0], mv2[1], flips, _fluid(s2),
				_took(tally, taken_before), tally.waits, tally.no_receiver, tally.pairs_capped, SettlingMeasure.interface_row(s2)])
			taken_before = tally.taken.duplicate()
		if traced and by_row:
			print("   rows: %s | unsorted %d spread %d" % [_by_row(s2, y0, y1), SettlingMeasure.measure_state(s2)["unsorted_q"], SettlingMeasure.measure_state(s2)["spread_q"]])
		if dumps.has(tick):
			_dump(s2, y0, y1, "tick %d before its boundary" % tick)
		SettlingScenes.step(t, scene if not scene.begins_with("wl:") else "x", tick, run)
		var parts_before := _parts_by_cell(twin.state, y0, y1) if traced and show_mend else {}
		point = L.tick_booked(t, point, books)
		if traced and show_mend:
			var parts_after := _parts_by_cell(twin.state, y0, y1)
			for key: Array in parts_before:
				var b: Array = parts_before[key]
				var a: Array = parts_after.get(key, [])
				if a != b:
					print("   boundary %d: s%d at (%d,%d): %s -> %s" % [tick, key[0], int(key[1]) % twin.state.width, int(key[1]) / twin.state.width, b, a])
		if asleep_run >= hold and not scene.begins_with("pour2:"):
			print("REST: asleep from tick %d (held %d)" % [first_sleep, hold])
			break
	_dump(twin.state, y0, y1, "the end")
	print("END first_sleep %d books %d hash %d" % [first_sleep, books.size(), twin.state_hash()])
	quit(0)


func _build(scene: String) -> CellTick:
	var p := scene.split(":")
	if p[0] != "wl":
		return SettlingScenes.build(scene)
	var t := L.cauldron(16, 12)
	var w := t.world
	var below := H.MERCURY if p[2] == "m" else H.WATER
	var events := SettlingScenes._floor(t, below, ONE)
	var total := 11 * ONE * int(p[1]) / 16
	var flat := p.size() > 3 and p[3] == "flat"
	for x in range(3, 14):
		var part := (ONE * int(p[1]) / 16) if flat else mini(ONE, total)
		total -= part
		if part > 0:
			events.append(SettlingScenes._paint(10, w.idx(x, 8), H.WATER, part))
	t.apply_inputs(events)
	return t


func _moving(s: LiquidState) -> Array[int]:
	var n := 0
	var top := 0
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		var v := maxi(absi(s.particle(i, LiquidConstants.W_VEL_X)), absi(s.particle(i, LiquidConstants.W_VEL_Y)))
		if v > 0:
			n += 1
		top = maxi(top, v)
	return [n, top]


func _fluid(s: LiquidState) -> int:
	var n := 0
	for c in range(s.cell_count):
		if s.type[c] == LiquidConstants.TYPE_FLUID:
			n += 1
	return n


func _took(tally: LiqSettleTally, before: Array) -> String:
	var parts := PackedStringArray()
	for k in range(1, KIND_NAMES.size()):
		var d: int = tally.taken[k] - before[k]
		if d > 0:
			parts.append("%s %d" % [KIND_NAMES[k], d])
	return " ".join(parts)


func _types(s: LiquidState, y0: int, y1: int) -> String:
	var out := PackedStringArray()
	for y in range(y0, y1 + 1):
		var row := ""
		for x in range(s.width):
			var c := y * s.width + x
			row += "#" if s.obstacle[c] == 1 else ("F" if s.type[c] == LiquidConstants.TYPE_FLUID else ".")
		out.append(row)
	return " ".join(out)


func _dump(s: LiquidState, y0: int, y1: int, title: String) -> void:
	print("DUMP %s" % title)
	var subs := {}
	var amt := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0:
			continue
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		subs[sub] = true
		var key := [sub, s.cell_of_particle(i)]
		amt[key] = int(amt.get(key, 0)) + a
	for sub: int in subs:
		print("  substance %d amount by cell" % sub)
		for y in range(y0, y1 + 1):
			var row := "  y%2d" % y
			for x in range(s.width):
				var c := y * s.width + x
				row += "       #" if s.obstacle[c] == 1 else "%8d" % int(amt.get([sub, c], 0))
			print(row)
	print("  type / fill_all / p (stage 3 and 8 of the last substep run)")
	for y in range(y0, y1 + 1):
		var row := "  y%2d" % y
		for x in range(s.width):
			var c := y * s.width + x
			row += "       #" if s.obstacle[c] == 1 else "%8d" % s.p[c]
		print(row + "   " + _types(s, y, y))


func _cells(s: LiquidState) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(s.live):
		out.append(s.cell_of_particle(i) if s.particle(i, LiquidConstants.W_AMOUNT) > 0 else -1)
	return out


func _flipped(s: LiquidState, before: PackedInt32Array) -> String:
	var out := PackedStringArray()
	if before.size() != s.type.size():
		return "?"
	for c in range(s.cell_count):
		if s.type[c] != before[c]:
			out.append("(%d,%d)%s fill %d" % [c % s.width, c / s.width, "F" if s.type[c] == LiquidConstants.TYPE_FLUID else "A", s.fill_all[c]])
	return " ".join(out.slice(0, 12))


func _movers(s: LiquidState) -> String:
	var out := PackedStringArray()
	for i in range(s.live):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0:
			continue
		var vx := s.particle(i, LiquidConstants.W_VEL_X)
		var vy := s.particle(i, LiquidConstants.W_VEL_Y)
		if vx != 0 or vy != 0:
			var c := s.cell_of_particle(i)
			out.append("p%d(s%d %d)@(%d,%d)v(%d,%d)" % [i, s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, LiquidConstants.W_AMOUNT), c % s.width, c / s.width, vx, vy])
	return " ".join(out.slice(0, 14)) + (" ...%d" % out.size() if out.size() > 14 else "")


func _crossed(s: LiquidState, before: PackedInt32Array) -> String:
	var out := PackedStringArray()
	for i in range(mini(s.live, before.size())):
		if s.particle(i, LiquidConstants.W_AMOUNT) == 0 or before[i] < 0:
			continue
		var c := s.cell_of_particle(i)
		if c != before[i]:
			out.append("p%d(s%d %d)(%d,%d)>(%d,%d)" % [i, s.particle(i, LiquidConstants.W_SUBSTANCE), s.particle(i, LiquidConstants.W_AMOUNT), before[i] % s.width, before[i] / s.width, c % s.width, c / s.width])
	return " ".join(out.slice(0, 14)) + (" ...%d" % out.size() if out.size() > 14 else "")


func _by_row(s: LiquidState, y0: int, y1: int) -> String:
	## Per row y0..y1: FLUID cells / open cells, and per substance the row's amount and its cells holding a 64th or more.
	var amt := {}
	var cells := {}
	var per := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0:
			continue
		var c := s.cell_of_particle(i)
		var key := [s.particle(i, LiquidConstants.W_SUBSTANCE), c]
		per[key] = int(per.get(key, 0)) + a
	for key: Array in per:
		var y: int = int(key[1]) / s.width
		var k2 := [key[0], y]
		amt[k2] = int(amt.get(k2, 0)) + int(per[key])
		if int(per[key]) >= 16384:
			cells[k2] = int(cells.get(k2, 0)) + 1
	var out := PackedStringArray()
	for y in range(y0, y1 + 1):
		var fl := 0
		var open := 0
		for x in range(s.width):
			var c := y * s.width + x
			if s.obstacle[c] == 0:
				open += 1
				if s.type[c] == LiquidConstants.TYPE_FLUID:
					fl += 1
		var part := "y%d F%d/%d" % [y, fl, open]
		for k2: Array in amt:
			if int(k2[1]) == y:
				part += " s%d:%d(%d)" % [k2[0], amt[k2], int(cells.get(k2, 0))]
		out.append(part)
	return " ; ".join(out)


var _only := 8


func _parts_by_cell(s: LiquidState, y0: int, y1: int) -> Dictionary:
	## [substance, cell] -> the sorted amounts of its live particles, for the densest substance's rows y0..y1 (mercury, id 8, by default).
	var out := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a == 0 or s.particle(i, LiquidConstants.W_SUBSTANCE) != _only:
			continue
		var c := s.cell_of_particle(i)
		if c / s.width < y0 or c / s.width > y1:
			continue
		var key := [_only, c]
		if not out.has(key):
			out[key] = []
		out[key].append(a)
	for key: Array in out:
		out[key].sort()
	return out
