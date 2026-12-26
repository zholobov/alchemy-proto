extends SceneTree
## Spike 8 (spike 6's runner, copied and extended): `arm=<f9|fx|c1|c2|c3|c4|lz>`
## names the twin's arm (fx is F9 + loudx; c1 to c4 add the cures in the brief's
## order, rounds4, seatshare, loudway, liqfall; lz is the arm LZ, c4 + lone);
## `loudx` alone is fx, as before. The twin's counts of the five cures
## (LiqSpike.cure_line) are printed for each state compared (what the twin's five
## stage runs of the state took) and over all of them at the end. `scene=<name>@<tick>`
## adds a state: a scene of TestLiquidScenariosGpu, or `pour2` (spk_run96's
## w:pour2:Oil:Water), reached on the device as poured and fill are.
## `bare=<kind>:<liquid>@<tick>` adds a state of spk_run96's bare scenes (kind
## sink, rise, fall, sinkrow or riserow, the 7x30 box of water with a cell or a
## row of the liquid; `@row` after the liquid as spk_run96 reads it), reached on
## the twin under the arm with no boundary (spk_run96's own run) to the end of
## the tick given, then the twin's stages to the settle stage on a copy.
## `bare=<kind>:<liquid>@<ticks>@<count>@<k>` runs the same scene up to <ticks>
## ticks and compares the first <k> states, taken at a substep's settle stage
## (the substep's state, the twin's stages to the settle stage on a copy), on
## which the twin's settle stage raises the count named (round4, seats,
## fall_pairs or way_skips); the search runs the stage on a copy, uncounted.
## Spike 6: the flat settle stage's device form (liq_flat_plan, liq_flat_apply)
## against the twin's LiqSettleFlat, phase by phase and the stage whole, on one
## uploaded state, compared word for word (the count of differing words over
## every array of the state, the scalars and the changed flag). Windowed (needs a
## device). Run from the worktree through tests/godot_safe.sh:
##   -- [loudx] [states] [poured] [fill] [crowd] [repeat]
## poured: poured on the device (the tree's law) to the hash point of tick 57,
## the twin's stages to the settle stage on a copy; fill: the same at tick 52;
## crowd: one cell of 64 and of 256 slivers (crowd_scale's form); states: every
## state of LiquidSettleStates.cases(). Without `loudx` the arm is F9, with it
## F9 + loudx. `repeat` runs each device check twice and compares the two.

const T := preload("res://tests/integration/liquids/test_liquid_scenarios_gpu.gd")
const C := preload("res://tests/integration/liquids/liquid_scenarios_96.gd")
const F9 := "flat,change,both,paceup,paydue"
const ARMS := {"f9": F9, "fx": F9 + ",loudx", "c1": F9 + ",loudx,rounds4", "c2": F9 + ",loudx,rounds4,seatshare",
	"c3": F9 + ",loudx,rounds4,seatshare,loudway", "c4": F9 + ",loudx,rounds4,seatshare,loudway,liqfall",
	"lz": "flat,change,both,paceup,paydue,loudx,liqfall,lone,loudway,rounds4,seatshare"}
const POS_ONE := FixedMath.POS_ONE
var _started := false
var _flat := "liq_flat"
var _repeat := false
var _total_runs := 0
var _total_diff := 0
var _repeat_diff := 0
var _moved_total := 0
var _tree_course := false
var _arm := ""
var _moved_runs := 0
## Spike 8: stage runs whose device state was missing (diff_count's -1), which
## spike 6's total counted as 0 differing words; and states with no device.
var _missing := 0
var _no_device := 0


func _process(_delta: float) -> bool:
	if EngineDebugger.is_active() and OS.get_environment("GODOT_SAFE") != "1":
		print("REFUSED: run this through tests/godot_safe.sh")
		quit(2)
		return true
	if _started:
		return false
	_started = true
	var args := OS.get_cmdline_user_args()
	var arm := F9
	if args.has("loudx"):
		arm += ",loudx"
	for a: String in args:
		if a.begins_with("arm="):
			arm = ARMS[a.substr(4)]
	if arm.split(",").has("loudx"):
		_flat = "liq_flatx"
	LiqSpike.cure_reset()
	_repeat = args.has("repeat")
	_tree_course = args.has("tree_course")
	_arm = arm
	LiqSpike.set_arm(arm)
	print("FLAT arm %s, stage names %s_<phase> and %s" % [arm, _flat, _flat])
	var began := Time.get_ticks_msec()
	if args.has("poured"):
		_scene("poured", 57)
	if args.has("fill"):
		_scene("fill", 52)
	if args.has("crowd"):
		for count in [64, 256]:
			_crowd_case(count)
	for a: String in args:
		if a.begins_with("scene="):
			var at := a.substr(6).split("@")
			_scene(at[0], int(at[1]))
		elif a.begins_with("bare="):
			var parts := a.substr(5).split("@")
			if parts.size() >= 4:
				_bare(parts[0], int(parts[1]), parts[2], int(parts[3]))
			else:
				_bare(a.substr(5).rsplit("@", true, 1)[0], int(parts[parts.size() - 1]))
	if args.has("states"):
		_states()
	print("FLAT CURES over every state compared: %s" % LiqSpike.cure_line())
	print("FLAT TOTAL runs %d (in %d of them the twin changed particle words, %d words in all), differing words %d, repeat differences %d, %d ms (load %s)" % [_total_runs, _moved_runs, _moved_total, _total_diff, _repeat_diff,
		Time.get_ticks_msec() - began, TestLiquidParityTick.load_average()])
	print("FLAT MISSING stage runs with no device state %d, states with no device %d%s" % [_missing, _no_device,
		"" if _missing == 0 and _no_device == 0 and _total_runs > 0 else " (NOT A GREEN RUN)"])
	quit(0)
	return false


static func diff_count(a: LiquidState, b: LiquidState) -> Array:
	## [the count of differing words, the first few "array[index]: twin x, gpu y"].
	if a == null or b == null:
		return [-1, ["a state is missing"]]
	var n := 0
	var first: Array[String] = []
	for key in LiquidGpuFrame.SCALARS:
		if a.get(key) != b.get(key):
			n += 1
			if first.size() < 6:
				first.append("%s: twin %s, gpu %s" % [key, str(a.get(key)), str(b.get(key))])
	var rows := LiquidGpuFrame.buffer_rows(a.width, a.height, a.sub_cap, LiquidGpuFrame.capacity_of(a.width, a.height))
	for row: Array in rows:
		var name: String = row[0]
		var x: Variant = a.get(name)
		var y: Variant = b.get(name)
		if x == null or y == null:
			continue
		if x == y:
			continue
		var size := mini(x.size(), y.size())
		if name == LiquidGpuFrame.PARTICLES:
			size = mini(size, a.live * LiquidConstants.PARTICLE_WORDS)
		elif name == LiquidGpuFrame.CELL_PARTICLES:
			size = mini(size, a.cell_start[a.cell_count])
		for w in range(size):
			if x[w] != y[w]:
				n += 1
				if first.size() < 6:
					if name == LiquidGpuFrame.PARTICLES:
						first.append("particle %d word %d: twin %d, gpu %d" % [w / LiquidConstants.PARTICLE_WORDS, w % LiquidConstants.PARTICLE_WORDS, x[w], y[w]])
					else:
						first.append("%s[%d]: twin %d, gpu %d" % [name, w, x[w], y[w]])
	return [n, first]


func _check(gpu: LiquidGpuSolver, s: LiquidState, label: String) -> void:
	## Each phase alone (the lists, the plan, the apply) and the stage whole,
	## the device against the twin on copies of s.
	var names: Array[String] = []
	for phase in range(LiqSettle.PHASES):
		names.append("%s_%d" % [_flat, phase])
	names.append(_flat)
	var line := PackedStringArray()
	var case_diff := 0
	var cures_before := LiqSpike.cure_line()
	for stage in names:
		var twin := LiquidParity.copy_of(s)
		if stage == _flat:
			LiqSettleFlat.run(twin)
		else:
			LiqCellLists.run(twin)
			LiqSettleFlat.run_phase(twin, int(stage.substr(stage.length() - 1)), 0, null)
		gpu.upload_state(LiquidParity.copy_of(s))
		var t0 := Time.get_ticks_usec()
		gpu.run_stage(stage)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var got := gpu.download_state()
		var d := diff_count(twin, got)
		_total_runs += 1
		_total_diff += maxi(0, int(d[0]))
		if int(d[0]) < 0:
			_missing += 1
		case_diff += maxi(0, int(d[0]))
		var moved := 0
		for w in range(mini(s.live, twin.live) * LiquidConstants.PARTICLE_WORDS):
			if s.particles[w] != twin.particles[w]:
				moved += 1
		_moved_total += moved
		if moved > 0:
			_moved_runs += 1
		line.append("%s %d (the twin changed %d particle words; %.1f ms)" % [stage, d[0], moved, ms])
		if int(d[0]) != 0:
			print("FLAT_DIFF %s %s: %s" % [label, stage, str(d[1])])
		if _repeat:
			gpu.upload_state(LiquidParity.copy_of(s))
			gpu.run_stage(stage)
			var again := diff_count(got, gpu.download_state())
			_repeat_diff += maxi(0, int(again[0]))
			line.append("repeat %d" % again[0])
	print("FLAT %s: differing words %d | %s" % [label, case_diff, " | ".join(line)])
	var cures_after := LiqSpike.cure_line()
	if cures_after != cures_before:
		print("FLAT_CURES %s: before %s; after %s" % [label, cures_before, cures_after])


func _scene(scene_name: String, at_tick: int) -> void:
	var row: Array = [scene_name, 0, false]
	for r: Array in T.SCENES:
		if r[0] == scene_name:
			row = r
	# The device's substep rows are formed at setup from LiqSpike's arm: under
	# `tree_course` the scene runs to the tick under the tree's law, else under
	# the arm's flat stage.
	var course := "the tree's law" if _tree_course else "the arm's flat stage"
	if _tree_course:
		LiqSpike.set_arm("")
	var t: CellTick = _pour2() if scene_name == "pour2" else T.scene(scene_name)
	var run := C.begin(t, row[2])
	var gpu := TestLiquidParityBoundary.on_device(t)
	LiqSpike.set_arm(_arm)
	if not gpu.available():
		print("FLAT %s: no device" % scene_name)
		_no_device += 1
		return
	var index := -1
	var t0 := Time.get_ticks_msec()
	while index < at_tick:
		var at := C.advance(t, run)
		index = at["tick"]
	var s0 := gpu.download_state()
	var tw := LiquidParity.copy_of(s0)
	for stage: Array in LiquidParityScenes.twin_stages():
		if stage[0] == "liq_settle":
			break
		(stage[1] as Callable).call(tw)
	var live := 0
	for i in range(tw.live):
		if tw.particle(i, LiquidConstants.W_AMOUNT) > 0:
			live += 1
	print("FLAT %s at the hash point of tick %d after %d ms (%s on the device); slots %d, live particles %d" % [scene_name, index,
		Time.get_ticks_msec() - t0, course, tw.live, live])
	_check(gpu, tw, "%s tick %d" % [scene_name, index])
	gpu.cleanup()


func _bare(spec: String, at_tick: int, want: String = "", most: int = 0) -> void:
	## spk_run96.gd's _bare, its box scenes alone: the 7x30 box, water full in
	## rows 6 to 28 of x 1 to 5 and the cell (or row) of the liquid; the
	## pressure laid hydrostatic; run on the twin under the arm to at_tick.
	var p := spec.split(":")
	var props := SettlingScenes._registry()
	var water := props.id_of("Water")
	var w := 7
	var h := 30
	var lq := p[1].split("@")
	var other := props.id_of(lq[0])
	var at := Vector2i(3, 28 if p[0] in ["rise", "riserow"] else 6)
	if lq.size() > 1:
		at.y = int(lq[1])
	var cells: Array = []
	for y in range(6, 29):
		for x in range(1, 6):
			if Vector2i(x, y) == at or (p[0] == "sinkrow" and y == 6) or (p[0] == "riserow" and y == 28):
				cells.append([x, y, other])
			elif p[0] != "fall":
				cells.append([x, y, water])
	var solver := SettlingScenes._twin(w, h, props, SettlingScenes._ring(w, h))
	var s := solver.state
	var top := {}
	for c: Array in cells:
		SettlingScenes._lay_eighths(solver, props, c[0], c[1], c[2], LiquidConstants.KIND_LIQUID, 8)
		top[c[0]] = mini(int(top.get(c[0], h)), int(c[1]))
	for c: Array in cells:
		var y: int = c[1]
		s.p[y * w + int(c[0])] = (LiquidConstants.GRAVITY_SUBSTEP_Q * (y - int(top[c[0]]) + 1) * props.density_q[int(c[2])]) >> FixedMath.FRAC_SHIFT
	var counts_before := LiqSpike.cure_line()
	if want != "":
		var found := 0
		for tick in range(at_tick):
			for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
				if found < most:
					var c := LiquidParity.copy_of(s)
					for stage: Array in LiquidParityScenes.twin_stages():
						if stage[0] == "liq_settle":
							break
						(stage[1] as Callable).call(c)
					var was := _count(want)
					var trial := LiquidParity.copy_of(c)
					LiqSettleFlat.run(trial)
					var took := _count(want) - was
					_restore_counts(counts_before)
					if took > 0:
						found += 1
						var gpu_f := LiquidGpuSolver.new()
						gpu_f.setup(w, h, props, 0)
						if not gpu_f.available():
							print("FLAT bare %s: no device" % spec)
							_no_device += 1
							continue
						print("FLAT bare %s: tick %d substep %d, the stage takes %s %d; live particles %d" % [spec, tick + 1, k, want, took, c.live])
						_check(gpu_f, c, "bare %s tick %d substep %d (%s)" % [spec, tick + 1, k, want])
						gpu_f.cleanup()
						counts_before = LiqSpike.cure_line()
				solver.run_substeps(k, 1)
			s.clear_escaped()
		_restore_counts(counts_before)
		print("FLAT bare %s: %d state(s) found that take %s in %d ticks" % [spec, found, want, at_tick])
		return
	for _tick in range(at_tick):
		for k in range(LiquidConstants.SUBSTEPS_PER_TICK):
			solver.run_substeps(k, 1)
		s.clear_escaped()
	if LiqSpike.cure_line() != counts_before:
		## The run to the tick is the twin's alone and no state compared: its
		## counts are not the parity's.
		print("FLAT bare %s: the run to tick %d took %s (not counted)" % [spec, at_tick, LiqSpike.cure_line()])
	var keep := [LiqSpike.round4, LiqSpike.turn4, LiqSpike.seats, LiqSpike.seat_orders, LiqSpike.fall_pairs, LiqSpike.way_skips, LiqSpike.way_avail]
	_restore_counts(counts_before)
	var tw := LiquidParity.copy_of(s)
	for stage: Array in LiquidParityScenes.twin_stages():
		if stage[0] == "liq_settle":
			break
		(stage[1] as Callable).call(tw)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(w, h, props, 0)
	if not gpu.available():
		print("FLAT bare %s: no device" % spec)
		_no_device += 1
		return
	print("FLAT bare %s at the end of tick %d (the twin's run, %d substeps run); live particles %d; the run took %s" % [spec, at_tick,
		solver.substeps_run(), tw.live, str(keep)])
	_check(gpu, tw, "bare %s tick %d" % [spec, at_tick])
	gpu.cleanup()


func _count(want: String) -> int:
	match want:
		"round4":
			return LiqSpike.round4
		"seats":
			return LiqSpike.seats
		"fall_pairs":
			return LiqSpike.fall_pairs
		"way_skips":
			return LiqSpike.way_skips
	return 0


func _restore_counts(line: String) -> void:
	## Puts the cure counts back to what cure_line printed (the run to a bare
	## state's tick is not part of the parity's counts).
	var n := []
	for part in line.split("|"):
		for word in part.strip_edges().split(" "):
			var bare := word.replace("(", "").replace(")", "")
			if bare.is_valid_int():
				n.append(int(bare))
	LiqSpike.round4 = n[0]
	LiqSpike.turn4 = n[1]
	LiqSpike.seats = n[2]
	LiqSpike.seat_orders = n[3]
	LiqSpike.fall_pairs = n[4]
	LiqSpike.way_skips = n[5]
	LiqSpike.way_avail = n[6]
	LiqSpike.lone_splits = n[7]
	LiqSpike.lone_flight = n[8]


func _pour2() -> CellTick:
	## spk_run96.gd's w:pour2:Oil:Water: 60 ticks of oil, then 30 of water from tick 130.
	var t := SettlingScenes._pour("Oil")
	var nozzle := SandboxSpigot.nozzle_of(t.world, t.vessel)
	var aim := SettlingScenes._aim(nozzle)
	var sub := t.props.id_of("Water")
	t.apply_inputs([SandboxSpigot.event(130, nozzle, aim, sub, true), SandboxSpigot.event(160, nozzle, aim, sub, false)])
	return t


func _crowd(count: int) -> LiquidState:
	var s := LiquidReadbackStates.blank(16, 16)
	var cell := 8 * 16 + 8
	var keys := LiquidReadbackStates.CROWD_KEYS
	for n in range(count):
		var key: Array = keys[n % keys.size()]
		var amount := 0 if n % 50 == 49 else 1000 + n % 7
		var i := LiquidReadbackStates.put(s, cell, key[0], key[1], amount, (1 << 20) + n)
		var base := i * LiquidConstants.PARTICLE_WORDS
		s.particles[base + LiquidConstants.W_POS_X] = 8 * POS_ONE + LiquidParityScenes.draw(21, n, POS_ONE)
		s.particles[base + LiquidConstants.W_POS_Y] = 8 * POS_ONE + LiquidParityScenes.draw(22, n, POS_ONE)
		if n % 3 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_A] = 5
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_A] = 10 + n % 11
		if n % 4 == 0:
			s.particles[base + LiquidConstants.W_SOLUTE_B] = 7
			s.particles[base + LiquidConstants.W_SOLUTE_AMT_B] = 20 + n % 13
	return s


func _crowd_case(count: int) -> void:
	var s := _crowd(count)
	for stage: Array in LiquidParityScenes.twin_stages():
		if stage[0] == "liq_settle":
			break
		(stage[1] as Callable).call(s)
	var gpu := LiquidGpuSolver.new()
	gpu.setup(s.width, s.height, LiquidTestHelpers.props(), LiquidParityScenes.HAND_SEED)
	if not gpu.available():
		print("FLAT crowd %d: no device" % count)
		_no_device += 1
		return
	_check(gpu, s, "crowd %d" % count)
	gpu.cleanup()


func _states() -> void:
	var solvers := {}
	var cases := LiquidSettleStates.cases()
	var bad := 0
	for row: Dictionary in cases:
		var s: LiquidState = row["state"]
		var props: CellProps = row["props"]
		if props.density_q.size() > 24:
			print("FLAT state %s: sub_cap %d is past the plan's FLAT_CLASSES 24" % [row["name"], props.density_q.size()])
		var key := TestLiquidParityStages.settle_key(s, props)
		if not solvers.has(key):
			var made := LiquidGpuSolver.new()
			made.setup(s.width, s.height, props, 0)
			solvers[key] = made
		var gpu: LiquidGpuSolver = solvers[key]
		if not gpu.available():
			print("FLAT state %s: no device" % row["name"])
			_no_device += 1
			bad += 1
			continue
		_check(gpu, s, "state %s" % row["name"])
	print("FLAT states: %d cases on %d solvers, %d without a device" % [cases.size(), solvers.size(), bad])
	for key: String in solvers:
		(solvers[key] as LiquidGpuSolver).cleanup()
