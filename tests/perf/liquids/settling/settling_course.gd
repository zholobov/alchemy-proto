class_name SettlingCourse
extends RefCounted
## The course of a scene as the player sees it, a line a tick (amendment 3
## of the settling design, 2026-12-26, C38; taken from spike 7's
## spk_course.gd, tests/perf/liquids/settling_spikes/spike-7/spike-4.diff,
## line for line in its prints, so that spike 7's tools, tools/verdict.py
## among them, read the tree's logs). The settling probe and its 96 by 72
## runner print these lines for every scene they run.
##
## A cell's drawn state is SettlingSeen.codes' (the renderer's own rule).
##
## Lines (fields split by " | "):
##   CRSH <scene> | w <w> | h <h> | pal <id>:<rrggbb>:<rrggbb> ...
##        (the palette's full and partial tone by substance id; none for a
##        state with no world)
##   CRS <scene> | t <tick> | live <n> | unsorted <q> | spread <q> | over <n> | holes <n> | nonzero <n> | mom <px>,<py> | subs <sub>:<amount>:<sum x>:<sum y> ... | g <rle>
##        (sum x, sum y: the sums of amount * (position >> 8); the grid's
##        run-length code: <code>*<count> runs joined by ",", row-major)
##   CRSW <scene> | <rle of the support: 1 wall, 2 a powder or body in an open cell, 0 else>
##   CRSE <scene> | cells <idx>:<fill>:<substances in the cell> ... | subs <sub>:<amount> ...
##   CRSR <scene> | stop <n> | rest <n> | sorted_from <n> | books <n> | first_sleep <n> | ticks_run <n> | hash <h> | over <n> | holes <n> | short <n> | spread <q> | unsorted <q> | live <n>
## The run rule's two arguments (the probe's --past and --shift, decision 7
## of amendment 3's plan) are the probe's and the runner's; shift_inputs is
## the second's work on a world scene's queue.

var _scene := ""


func _init(scene: String) -> void:
	_scene = scene


static func shift_inputs(t: CellTick, by: int) -> void:
	## Every queued input of the world scene `by` ticks later (--shift).
	for e: Dictionary in t.pending:
		e["tick"] = int(e["tick"]) + by


func header(s: LiquidState, props: CellProps) -> void:
	var pal := PackedStringArray()
	if props != null:
		for id in range(1, props.size()):
			var c: Color = props.colors[id]
			c.a = 1.0
			pal.append("%d:%s:%s" % [id, c.to_html(false), c.darkened(CellRenderer.PARTIAL_DARKEN).to_html(false)])
	print("CRSH %s | w %d | h %d | pal %s" % [_scene, s.width, s.height, " ".join(pal)])


static func rle(a: PackedInt32Array) -> String:
	## The run-length code of a grid: <value>*<count> runs joined by ",".
	var out := PackedStringArray()
	var k := 0
	while k < a.size():
		var v := a[k]
		var j := k
		while j < a.size() and a[j] == v:
			j += 1
		out.append("%d*%d" % [v, j - k])
		k = j
	return ",".join(out)


func tick(index: int, s: LiquidState, m: Dictionary) -> void:
	## A tick's CRS line; `m` the probe's measure of the state.
	var code: PackedInt32Array = SettlingSeen.codes(s)[0]
	var sums := {}
	var px := 0
	var py := 0
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a <= 0:
			continue
		var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
		if not sums.has(sub):
			sums[sub] = [0, 0, 0]
		var e: Array = sums[sub]
		e[0] += a
		e[1] += a * (s.particle(i, LiquidConstants.W_POS_X) >> 8)
		e[2] += a * (s.particle(i, LiquidConstants.W_POS_Y) >> 8)
		px += a * s.particle(i, LiquidConstants.W_VEL_X)
		py += a * s.particle(i, LiquidConstants.W_VEL_Y)
	var subs := PackedStringArray()
	var keys := sums.keys()
	keys.sort()
	for sub: int in keys:
		var e: Array = sums[sub]
		subs.append("%d:%d:%d:%d" % [sub, e[0], e[1], e[2]])
	print("CRS %s | t %d | live %d | unsorted %d | spread %d | over %d | holes %d | nonzero %d | mom %d,%d | subs %s | g %s" % [_scene, index,
		int(m.get("live", -1)), int(m.get("unsorted_q", -1)), int(m.get("spread_q", -1)), int(m.get("over", -1)), int(m.get("holes", -1)),
		int(m.get("nonzero", -1)), px, py, " ".join(subs), rle(code)])


func walls_of_world(world: CellWorld) -> void:
	var a := PackedInt32Array()
	a.resize(world.cell_count)
	for cell in range(world.cell_count):
		if world.mask[cell] == CellWorld.MASK_WALL:
			a[cell] = 1
			continue
		for k in range(CellWorld.SLOTS):
			var o := world.owner[cell * CellWorld.SLOTS + k]
			if world.amount[cell * CellWorld.SLOTS + k] > 0 and (o == CellWorld.OWNER_POWDER or o >= CellWorld.OWNER_BODY_BASE):
				a[cell] = 2
	print("CRSW %s | %s" % [_scene, rle(a)])


func walls_of_state(s: LiquidState) -> void:
	var a := PackedInt32Array()
	a.resize(s.cell_count)
	for cell in range(s.cell_count):
		a[cell] = 1 if s.obstacle[cell] != 0 else 0
	print("CRSW %s | %s" % [_scene, rle(a)])


func end(s: LiquidState) -> void:
	var c: Array = SettlingSeen.codes(s)
	var fill: PackedInt64Array = c[1]
	var kinds: PackedInt32Array = c[2]
	var cells := PackedStringArray()
	for cell in range(s.cell_count):
		if fill[cell] > 0:
			cells.append("%d:%d:%d" % [cell, fill[cell], kinds[cell]])
	var by := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a > 0:
			var sub := s.particle(i, LiquidConstants.W_SUBSTANCE)
			by[sub] = int(by.get(sub, 0)) + a
	var subs := PackedStringArray()
	for sub: int in by:
		subs.append("%d:%d" % [sub, by[sub]])
	print("CRSE %s | cells %s | subs %s" % [_scene, " ".join(cells), " ".join(subs)])


static func result(row: Dictionary) -> void:
	## The scene's CRSR line from its row (the probe's, or the runner's).
	var m: Dictionary = row.get("m", {})
	print("CRSR %s | stop %d | rest %d | sorted_from %d | books %d | first_sleep %d | ticks_run %d | hash %d | over %d | holes %d | short %d | spread %d | unsorted %d | live %d" % [
		str(row.get("scene", "?")), int(row.get("stop", -9)), int(row.get("rest", -9)), int(row.get("sorted_from", -9)), int(row.get("books", -9)),
		int(row.get("first_sleep", -9)), int(row.get("ticks_run", -9)), int(row.get("hash", 0)), int(m.get("over", -1)), int(m.get("holes", -1)),
		int(m.get("short", -1)), int(m.get("spread_q", -1)), int(m.get("unsorted_q", -1)), int(m.get("live", -1))])
