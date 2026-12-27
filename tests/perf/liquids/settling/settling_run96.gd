extends SceneTree
## The settling probe's 96 by 72 runner (amendment 3 of the settling
## design, 2026-12-26, C38; taken from spike 7's spk_run96.gd, tests/perf/
## liquids/settling_spikes/spike-7/spike-4.diff, as a tool of the tree):
## runs one scene of the game's own size, or a bare box, on the twin,
## headless, and prints SettlingCourse's lines (CRSH, a CRS line a tick,
## CRSW, CRSE, and the closing CRSR, which the comparer reads: H9) and a
## RUN96END line. Not part of the unit suite.
##
## Usage (no -d: a run of record carries no debugger):
##   timeout 7200 godot --path . --headless --script
##     tests/perf/liquids/settling/settling_run96.gd -- --scene=<scene>
##     [--ticks=<n>] [--past=<n>] [--shift=<n>] < /dev/null > logs/<run>/run96__<scene>.log
## --past (default 100) the ticks a game scene g:<name> runs past its own
## ticks; --shift (default 0) every queued input of a world scene n ticks
## later, its stop with them (decision 7 of amendment 3's plan); --ticks
## cuts or lengthens the run to n ticks (a smoke run's; a run of record
## leaves it off). A scene that is not one of the list, or an argument
## that is not a count, is refused with one line and exit status 2.
## Under -d the runner refuses to run unless started through
## tests/godot_safe.sh.
##
## Scenes:
##   g:<name>          TestLiquidScenariosGpu.scene(name) (fill, wash, laid,
##                     poured, ...), run its ticks + --past
##   w:second:<liquid> the probe's pour:Water (the sandbox, 60 ticks of
##                     water), then 30 ticks of <liquid> from tick 130; 410
##                     ticks
##   w:pour2:<first>:<second>  60 ticks of the first, then 30 of the second
##                     from tick 130; 410 ticks
##   w:three           the sandbox: 30 ticks of mercury, 30 of water, 30 of
##                     oil; 440 ticks
##   w:four[:<n>]      the sandbox: 30 (or n, a count above 0) ticks each of
##                     mercury, water, oil and acid in turn; 600 ticks; the
##                     end state's rows printed (LAYER lines, each row's
##                     amount of every substance). Four liquids as record
##                     scenes (rulings R413 and R415), as Task F4's scratch
##                     copy built them (logs/amendment3/law_check/four/
##                     a3dev_four.patch)
##   w:idle            pour:Water run 660 ticks
##   w:bowl:<w>:<h>    the vessel (Vessel.build) on a w by h grid, water
##                     laid full in every open cell below its widest row
##                     (the lowest of the rows with the most open cells),
##                     the pressure from 0, and the scenes' spigot (half a
##                     cell a tick, aimed down) in the rim row over the
##                     middle column from tick 0 until the widest row's
##                     cells are in; then BOWL_AFTER ticks more
##                     (w:bowl:96:72 the vessel, w:bowl:32:72 the deep bowl)
##   b:column[:m]      a bare twin 17x14 (a ring of wall), water laid full at
##                     x 7 to 9, rows 2 to 12, let go; 200 ticks (":m" the
##                     same mirrored)
##   b:sink:<liquid>   a bare twin 7x30: water full in rows 6 to 28, one cell
##                     of <liquid> in (3, 6) in place of the water's; 300
##                     ticks
##   b:rise:<liquid>   the same with the cell of <liquid> in (3, 28)
##   b:fall:<liquid>   the same box without water, the cell in (3, 6)
##   b:rise:<liquid>@<row>, b:sink:<liquid>@<row>  the cell laid in row <row>
##   b:sinkrow:<liquid>, b:riserow:<liquid>  a whole row of <liquid> (5
##                     cells) in row 6, in row 28
##   b:dam:<liquid>[:m] a bare twin 32x12: <liquid> full in x 1 to 6, rows 3
##                     to 10 (":m" mirrored: x 25 to 30); 300 ticks
##   b:film:<w>:<depth>:<cols>:<eighths>[:one]  a box w wide inside its ring
##                     of wall, water full in its lowest <depth> rows, and on
##                     top of that pool a layer <eighths> eighths of a cell
##                     high along the <cols> columns next to each side wall
##                     (":one": the left wall only); 300 ticks
## A bare box takes no tick boundary (the spike's runs of record did not).

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const L := preload("res://tests/unit/liquid_test_helpers.gd")
const SUBSTEPS := LiquidConstants.SUBSTEPS_PER_TICK
const POS := FixedMath.POS_ONE
## The ticks a bowl runs after its pour (the spike's P4_AFTER, 140 by
## default): the vessel's run of record, w:bowl:96:72, took the default
## (184 + 140 = 324 ticks); the deep bowl's, w:bowl:32:72, ran with
## P4_AFTER=90 (56 + 90 = 146 ticks), which --ticks=146 gives (run_arm.sh's
## job w:bowl:32:72@146; Task F5's review, I1).
const BOWL_AFTER := 140
## --past's default (decision 7).
const PAST := 100
const WORLDS: PackedStringArray = ["second", "pour2", "three", "four", "idle", "bowl"]
const BOXES: PackedStringArray = ["column", "sink", "rise", "fall", "sinkrow", "riserow", "dam", "film"]

var _started := false


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh (CLAUDE.md, Key Commands): under a debugger (-d) a script error with no terminal aborts the engine.")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			opts[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
		else:
			print("settling_run96: an argument is --key=value, not '%s'" % arg)
			quit(2)
			return true
	for key: String in opts:
		if not (key in ["scene", "ticks", "past", "shift"]):
			print("settling_run96: no argument --%s (the arguments: --scene, --ticks, --past, --shift)" % key)
			quit(2)
			return true
	for key in ["ticks", "past", "shift"]:
		if opts.has(key) and not _count(str(opts[key])):
			print("settling_run96: --%s takes a count, 0 or more, not '%s'" % [key, opts[key]])
			quit(2)
			return true
	var scene_name := str(opts.get("scene", ""))
	if not _known(scene_name):
		print("settling_run96: no scene '%s' (g:<name> of TestLiquidScenariosGpu.SCENES, w:%s, b:%s)" % [scene_name, "|".join(WORLDS), "|".join(BOXES)])
		quit(2)
		return true
	var past := int(opts.get("past", str(PAST)))
	var shift := int(opts.get("shift", "0"))
	var forced := int(opts.get("ticks", "0"))
	print("RUN96 %s on the twin, past %d, shift %d" % [scene_name, past, shift])
	if scene_name.begins_with("b:"):
		_bare(scene_name, forced)
	else:
		_world(scene_name, forced, past, shift)
	quit(0)
	return false


static func _count(text: String) -> bool:
	## Whether the text is a count, 0 or more, in decimal digits.
	return text.is_valid_int() and not text.begins_with("-") and not text.begins_with("+")


static func _known(scene_name: String) -> bool:
	## Whether the scene is one of the header's list, its liquids among the
	## registry's substances and its sizes counts.
	var p := scene_name.split(":")
	if p.size() < 2:
		return false
	match p[0]:
		"g":
			for r: Array in T.SCENES:
				if r[0] == p[1]:
					return p.size() == 2
			return false
		"w":
			match p[1]:
				"second":
					return p.size() == 3 and _liquid(p[2])
				"pour2":
					return p.size() == 4 and _liquid(p[2]) and _liquid(p[3])
				"three", "idle":
					return p.size() == 2
				"four":
					return p.size() == 2 or (p.size() == 3 and _count(p[2]) and int(p[2]) > 0)
				"bowl":
					return p.size() == 4 and _count(p[2]) and _count(p[3]) and int(p[2]) > 0 and int(p[3]) > 0
			return false
		"b":
			match p[1]:
				"column":
					return p.size() == 2 or (p.size() == 3 and p[2] == "m")
				"sink", "rise", "fall", "sinkrow", "riserow":
					var spec := p[2].split("@") if p.size() == 3 else PackedStringArray()
					return spec.size() >= 1 and _liquid(spec[0]) and (spec.size() == 1 or (spec.size() == 2 and _count(spec[1])))
				"dam":
					return (p.size() == 3 or (p.size() == 4 and p[3] == "m")) and _liquid(p[2])
				"film":
					return (p.size() == 6 or (p.size() == 7 and p[6] == "one")) and _count(p[2]) and _count(p[3]) and _count(p[4]) and _count(p[5])
	return false


static func _liquid(liquid_name: String) -> bool:
	## Whether the registry holds a substance of the name (CellProps.id_of
	## reads 0 for none; SettlingScenes.registry_props, its public accessor).
	return SettlingScenes.registry_props().id_of(liquid_name) > 0


func _world(scene_name: String, forced: int, past: int, shift: int) -> void:
	var p := scene_name.split(":")
	var t: CellTick = null
	var ticks := 0
	var stop := 0
	var laid := false
	var bowl_widest := [-1, 0]
	if p[0] == "g":
		for r: Array in T.SCENES:
			if r[0] == p[1]:
				ticks = int(r[1]) + past
				laid = bool(r[2])
		t = T.scene(p[1])
		stop = {"poured": T.POURED_OFF_TICK, "fill": T.FILL_OFF_TICK, "wash": T.WASH_OFF_TICK, "laid": C.LAID_TICK}.get(p[1], 0)
	elif p[1] == "second":
		t = SettlingScenes.pour_scene("Water")
		var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
		var aim := SettlingScenes.pour_aim(nozzle)
		var sub := t.props.id_of(p[2])
		t.apply_inputs([SandboxSpigot.event(130, nozzle, aim, sub, true), SandboxSpigot.event(160, nozzle, aim, sub, false)])
		ticks = 410
		stop = 160
	elif p[1] == "pour2":
		t = SettlingScenes.pour_scene(p[2])
		var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
		var aim := SettlingScenes.pour_aim(nozzle)
		var sub := t.props.id_of(p[3])
		t.apply_inputs([SandboxSpigot.event(130, nozzle, aim, sub, true), SandboxSpigot.event(160, nozzle, aim, sub, false)])
		ticks = 410
		stop = 160
	elif p[1] == "three":
		t = SettlingScenes.pour_scene("Mercury", 30)
		var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
		var aim := SettlingScenes.pour_aim(nozzle)
		t.apply_inputs([SandboxSpigot.event(30, nozzle, aim, t.props.id_of("Water"), true), SandboxSpigot.event(60, nozzle, aim, t.props.id_of("Water"), false),
			SandboxSpigot.event(60, nozzle, aim, t.props.id_of("Oil"), true), SandboxSpigot.event(90, nozzle, aim, t.props.id_of("Oil"), false)])
		ticks = 440
		stop = 90
	elif p[1] == "four":
		var made := four_scene(int(p[2]) if p.size() > 2 else 30)
		t = made[0]
		stop = made[1]
		ticks = 600
	elif p[1] == "idle":
		t = SettlingScenes.pour_scene("Water")
		ticks = 660
		stop = 60
	elif p[1] == "bowl":
		var made := _bowl(int(p[2]), int(p[3]))
		t = made[0]
		stop = made[1]
		bowl_widest = made[2]
		ticks = stop + BOWL_AFTER
		laid = true
	if forced > 0:
		ticks = forced
	if p[1] == "bowl":
		print("RUN96 bowl %s by %s: rim row %d, widest row %d of %d cells, pour until tick %d, %d ticks" % [p[2], p[3], t.vessel.rim_y, int(bowl_widest[0]),
			int(bowl_widest[1]), stop, ticks])
	if shift > 0:
		SettlingCourse.shift_inputs(t, shift)
		stop += shift
	var run := C.begin(t, laid)
	var course := SettlingCourse.new(scene_name)
	var first := true
	var slept := PackedStringArray()
	for _n in range(ticks):
		var at := C.advance(t, run)
		var s: LiquidState = at["state"]
		if first:
			course.header(s, t.props)
			first = false
		course.tick(int(at["tick"]), s, SettlingMeasure.measure_state(s))
		if int(at["tick"]) > 0 and int(at["ran"]) == 0:
			slept.append(str(at["tick"]))
	var s_end := C.state_of(t)
	course.walls_of_world(t.world)
	course.end(s_end)
	if p[1] == "four":
		_layers(scene_name, s_end, t.props)
	var m := SettlingMeasure.measure_state(s_end)
	SettlingCourse.result({"scene": scene_name, "stop": stop, "rest": -9, "sorted_from": -9, "books": (run["books"] as PackedStringArray).size(),
		"first_sleep": int(slept[0]) if slept.size() > 0 else -1, "ticks_run": ticks, "hash": t.state_hash(), "m": m})
	print("RUN96END %s | books %s | ticks asleep %d | final hash %d" % [scene_name, str(run["books"]), slept.size(), t.state_hash()])


static func four_scene(each: int) -> Array:
	## w:four:<each> (the header): [the scene, its stop]. The sandbox with
	## the spigot pouring mercury from tick 0 to each, then water, oil and
	## acid in turn, each liquid k (from 1) on at k * each and off at
	## (k + 1) * each; the stop 4 * each.
	var t := SettlingScenes.pour_scene("Mercury", each)
	var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
	var aim := SettlingScenes.pour_aim(nozzle)
	var later: Array[String] = ["Water", "Oil", "Acid"]
	var events := []
	for k in range(later.size()):
		events.append(SandboxSpigot.event(each * (k + 1), nozzle, aim, t.props.id_of(later[k]), true))
		events.append(SandboxSpigot.event(each * (k + 2), nozzle, aim, t.props.id_of(later[k]), false))
	t.apply_inputs(events)
	return [t, 4 * each]


func _layers(scene_name: String, s: LiquidState, props: CellProps) -> void:
	## w:four's end rows (the header): a LAYER line a row that holds
	## liquid, top row first, with the amount of every substance its
	## cells hold (FRAC_ONE a cell), in the order the particles meet them.
	var rows := {}
	for i in range(s.live):
		var amount := s.particle(i, LiquidConstants.W_AMOUNT)
		if amount <= 0:
			continue
		var y := s.cell_of_particle(i) / s.width
		var sub: String = props.names[s.particle(i, LiquidConstants.W_SUBSTANCE)]
		if not rows.has(y):
			rows[y] = {}
		rows[y][sub] = int(rows[y].get(sub, 0)) + amount
	var ys := rows.keys()
	ys.sort()
	for y: int in ys:
		var parts := PackedStringArray()
		for sub: String in rows[y]:
			parts.append("%s %d" % [sub, rows[y][sub]])
		print("LAYER %s row %d | %s" % [scene_name, y, ", ".join(parts)])


func _bowl(bw: int, bh: int) -> Array:
	## w:bowl:<w>:<h> (the header): [the scene, its stop, [the widest row,
	## its open cells]].
	var t := L.cauldron(bw, bh)
	var widest := [-1, 0]
	for y in range(t.vessel.rim_y, bh):
		var open := 0
		for x in range(bw):
			if t.world.mask[t.world.idx(x, y)] == CellWorld.MASK_OPEN:
				open += 1
		if open >= int(widest[1]):
			widest = [y, open]
	var water := t.props.id_of("Water")
	for y in range(int(widest[0]) + 1, bh):
		for x in range(bw):
			if t.world.mask[t.world.idx(x, y)] == CellWorld.MASK_OPEN:
				C.lay(t, x, y, water, 8)
	var stop := int(widest[1]) * FixedMath.FRAC_ONE / L.POUR_RATE_Q
	for on: bool in [true, false]:
		t.apply_inputs([{"tick": 0 if on else stop, "type": "spigot", "x_q": (bw / 2) * POS + POS / 2, "y_q": t.vessel.rim_y * POS + POS / 2,
			"vel_x_q": 0, "vel_y_q": L.POUR_AIM_Y_Q, "substance": water, "rate_q": L.POUR_RATE_Q, "on": on}])
	return [t, stop, widest]


func _bare(scene_name: String, forced: int) -> void:
	var p := scene_name.split(":")
	var props := SettlingScenes.registry_props()
	var water := props.id_of("Water")
	var w := 0
	var h := 0
	var cells: Array = []
	var ticks := 300
	var mirror := p[p.size() - 1] == "m"
	match p[1]:
		"column":
			w = 17
			h = 14
			ticks = 200
			for y in range(2, 13):
				for x in range(7, 10):
					cells.append([x, y, water])
		"sink", "rise", "fall", "sinkrow", "riserow":
			w = 7
			h = 30
			var spec := p[2].split("@")
			var other := props.id_of(spec[0])
			var at := Vector2i(3, 28 if p[1] in ["rise", "riserow"] else 6)
			if spec.size() > 1:
				at.y = int(spec[1])
			for y in range(6, 29):
				for x in range(1, 6):
					if Vector2i(x, y) == at or (p[1] == "sinkrow" and y == 6) or (p[1] == "riserow" and y == 28):
						cells.append([x, y, other])
					elif p[1] != "fall":
						cells.append([x, y, water])
		"dam":
			w = 32
			h = 12
			var liquid := props.id_of(p[2])
			for y in range(3, 11):
				for x in range(1, 7):
					cells.append([x, y, liquid])
		"film":
			var fw := int(p[2])
			var depth := int(p[3])
			var cols := int(p[4])
			var eighths := int(p[5])
			w = fw + 2
			h = depth + 5
			for y in range(h - 1 - depth, h - 1):
				for x in range(1, w - 1):
					cells.append([x, y, water])
			for x in range(1, w - 1):
				if x <= cols or (x >= w - 1 - cols and p[p.size() - 1] != "one"):
					cells.append([x, h - 2 - depth, water, eighths])
	if forced > 0:
		ticks = forced
	var solver := SettlingScenes.bare_twin(w, h, props)
	var s := solver.state
	var top := {}
	for c: Array in cells:
		var x: int = w - 1 - int(c[0]) if mirror else int(c[0])
		SettlingScenes.lay_eighths(solver, props, x, c[1], c[2], LiquidConstants.KIND_LIQUID, int(c[3]) if c.size() > 3 else 8)
		if c.size() <= 3:
			top[x] = mini(int(top.get(x, h)), int(c[1]))
	# The pressure laid hydrostatic, as the sink's well is (each column's
	# rows of liquid at or above the cell, by the cell's own density).
	for c: Array in cells:
		if c.size() > 3:
			continue
		var x: int = w - 1 - int(c[0]) if mirror else int(c[0])
		var y: int = c[1]
		s.p[y * w + x] = (LiquidConstants.GRAVITY_SUBSTEP_Q * (y - int(top[x]) + 1) * props.density_q[int(c[2])]) >> FixedMath.FRAC_SHIFT
	var course := SettlingCourse.new(scene_name)
	course.header(s, props)
	course.tick(0, s, SettlingMeasure.measure_state(s))
	var start := L.amounts_by_substance(s)
	var books := 0
	var slept := -1
	for tick in range(1, ticks + 1):
		var run0 := solver.substeps_run()
		for k in range(SUBSTEPS):
			solver.run_substeps(k, 1)
		if solver.substeps_run() == run0 and slept < 0:
			slept = tick
		s.clear_escaped()
		var now := L.amounts_by_substance(s)
		if now != start:
			books += 1
		course.tick(tick, s, SettlingMeasure.measure_state(s))
	course.walls_of_state(s)
	course.end(s)
	SettlingCourse.result({"scene": scene_name, "stop": 0, "rest": -9, "sorted_from": -9, "books": books, "first_sleep": slept, "ticks_run": ticks,
		"hash": solver.state_hash(), "m": SettlingMeasure.measure_state(s)})
