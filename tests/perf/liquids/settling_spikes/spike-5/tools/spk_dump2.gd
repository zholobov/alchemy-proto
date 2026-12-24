extends SceneTree
## Spike 5, part 2: spk_dump.gd (part 1's, left as it was) with two things
## more: every DUMP line names the beads (the liquid of the columns whose
## floor is at or above the pool's top), and after the ticks carried
## under SPK_THEN's arm the cells whose particles changed are printed
## again (CELL2), with the measures at the end.
## SPK_THEN=R0 names the laws in the tree.
##   [LIQ_SPIKE=flat,...] [SPK_THEN=R0 SPK_THEN_TICKS=60] timeout 3000 godot --path . --headless --script <this file> -- <scene> [ticks] < /dev/null

const L := preload("res://tests/unit/liquid_test_helpers.gd")
var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var args := OS.get_cmdline_user_args()
	var scene := str(args[0])
	var ticks := int(args[1]) if args.size() > 1 else SettlingScenes.ticks(scene)
	var t := SettlingScenes.build(scene)
	var twin := t.solver as LiquidTwinSolver
	var s := twin.state
	var run := {}
	var books := PackedStringArray()
	var point := L.scene_point(t)
	var asleep: Array[bool] = [false]
	for tick in range(ticks):
		if tick > 0:
			var skip0 := twin.substeps_skipped()
			for k in range(12):
				t.run_substeps(k, 1)
			var stop := SettlingScenes.stop_tick(scene)
			asleep.append(stop >= 0 and tick > stop and twin.substeps_skipped() - skip0 == 12)
		SettlingScenes.step(t, scene, tick, run)
		point = L.tick_booked(t, point, books)
		if OS.has_environment("SPK_TRACE"):
			## A line a tick: the probe's measures and the stage's tally.
			if twin.settle_tally == null:
				twin.settle_tally = LiqSettleTally.new()
			var mt0 := SettlingMeasure.measure(t)
			print("TRACE %s tick %d: unsorted %d q, spread %d q, over %d, holes %d, short %d, moving %d, nonzero %d, taken %s, waits %d" % [scene, tick, mt0["unsorted_q"],
				mt0["spread_q"], mt0["over"], mt0["holes"], mt0["short"], mt0["moving"], mt0["nonzero"], str(twin.settle_tally.taken), twin.settle_tally.waits])
		if SettlingMeasure.rest_tick(asleep) >= 0:
			print("DUMP %s: at rest from tick %d, stopped at tick %d" % [scene, SettlingMeasure.rest_tick(asleep), tick])
			break
	var m := SettlingMeasure.measure(t)
	print("DUMP %s arm '%s': unsorted %d q, spread %d q, beads %d q, over %d, holes %d, short %d, live %d" % [scene, LiqSpike.arm(), m["unsorted_q"], m["spread_q"],
		m["beads_q"], m["over"], m["holes"], m["short"], m["live"]])
	print("DUMP %s steps: the greatest of one pair thread %d, the greatest sum of a substep %d, the most particles of a pair %d, the most steps a particle of its pair %d.%02d (a pair of %d)" % [
		scene, LiqSpike.steps_most, LiqSpike.sum_most, LiqSpike.members_most, LiqSpike.per_member_most / 100, LiqSpike.per_member_most % 100, LiqSpike.per_member_at])
	print("DUMP %s exchanges of the flat stage: wanted %d (in a paced pair %d), made %d (paced %d), given up unequal after the rounds %d, nothing deliverable on a side %d, under the dead band %d" % [
		scene, LiqSettleFlat.x_wanted, LiqSettleFlat.x_wanted_paced, LiqSettleFlat.x_made, LiqSettleFlat.x_made_paced, LiqSettleFlat.x_uneven,
		LiqSettleFlat.x_nothing, LiqSettleFlat.x_dead])
	var by_cell := {}
	for i in range(s.live):
		var a := s.particle(i, LiquidConstants.W_AMOUNT)
		if a <= 0:
			continue
		var c := s.cell_of_particle(i)
		if not by_cell.has(c):
			by_cell[c] = []
		by_cell[c].append("%d:%d" % [s.particle(i, LiquidConstants.W_SUBSTANCE), a])
	for y in range(s.height):
		for x in range(s.width):
			var c := y * s.width + x
			if by_cell.has(c):
				var fill := 0
				for e: String in by_cell[c]:
					fill += int(e.split(":")[1])
				print("CELL (%d, %d) #%d fill %d type %d p %d | %s" % [x, y, c, fill, s.type[c], s.p[c], " ".join(by_cell[c])])
	if OS.has_environment("SPK_THEN"):
		## The end state carried on under another arm (SPK_THEN names it,
		## empty for R0) for SPK_THEN_TICKS ticks, the boundary each tick.
		var then := OS.get_environment("SPK_THEN")
		if then == "R0":
			then = ""
		LiqSpike.set_arm(then)
		var more := int(OS.get_environment("SPK_THEN_TICKS"))
		var woke := -1
		var slept := -1
		twin.skip_enabled = false
		var tally := LiqSettleTally.new()
		twin.settle_tally = tally
		var taken_before := tally.taken.duplicate()
		for tick in range(more):
			var hash0 := twin.state_hash()
			for k in range(12):
				t.run_substeps(k, 1)
			var moved := twin.state_hash() != hash0
			if moved and woke < 0:
				woke = tick
			if not moved and woke >= 0 and slept < 0:
				slept = tick
			SettlingScenes.step(t, scene, ticks + tick, run)
			point = L.tick_booked(t, point, books)
			if tally.taken != taken_before and tick < 6:
				print("THEN '%s' tick +%d: taken so far [NONE, MOVE_AB, MOVE_BA, SWAP, EXCHANGE, SHARE, XSHARE, CHANGE] %s, waits %d" % [then, tick, str(tally.taken), tally.waits])
				taken_before = tally.taken.duplicate()
			if tick % 10 == 9 or tick == more - 1:
				var mt := SettlingMeasure.measure(t)
				print("THEN '%s' +%d ticks: unsorted %d q, spread %d q, over %d, nonzero %d, the hash first moved at +%d, first stood again at +%d (the skip off)" % [then, tick + 1,
					mt["unsorted_q"], mt["spread_q"], mt["over"], mt["nonzero"], woke, slept])
		var after := {}
		for i in range(s.live):
			var a2 := s.particle(i, LiquidConstants.W_AMOUNT)
			if a2 <= 0:
				continue
			var c2 := s.cell_of_particle(i)
			if not after.has(c2):
				after[c2] = []
			after[c2].append("%d:%d" % [s.particle(i, LiquidConstants.W_SUBSTANCE), a2])
		for y in range(s.height):
			for x in range(s.width):
				var c3 := y * s.width + x
				var was: Array = by_cell.get(c3, [])
				var now: Array = after.get(c3, [])
				if was != now:
					var fill2 := 0
					for e: String in now:
						fill2 += int(e.split(":")[1])
					print("CELL2 (%d, %d) #%d fill %d | %s" % [x, y, c3, fill2, " ".join(now)])
		var m2 := SettlingMeasure.measure(t)
		print("DUMP %s after the carried ticks: unsorted %d q, spread %d q, beads %d q, over %d, holes %d, short %d, live %d" % [scene, m2["unsorted_q"], m2["spread_q"],
			m2["beads_q"], m2["over"], m2["holes"], m2["short"], m2["live"]])
	var dbg := OS.get_environment("SPK_DBG_CELL")
	if not dbg.is_empty():
		LiqSettleFlat.dbg_cell = int(dbg)
		twin.skip_enabled = false
		t.run_substeps(0, 1)
	quit(0)
	return false
